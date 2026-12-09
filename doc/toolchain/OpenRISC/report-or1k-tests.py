#!/usr/bin/env python3
"""OpenRISC ISA and performance reports for the split /opt/or1k toolchain.

Python 3.8+ and its standard library. Timing measures the host process.
Compare Or1ksim and Sail on the same ELF and report host timings per simulator.
"""

import argparse
import csv
import datetime as dt
import fnmatch
import hashlib
import json
import math
import os
import platform
import re
import shutil
import socket
import statistics
import struct
import subprocess
import sys
import tempfile
import time
from collections import Counter
from contextlib import nullcontext
from pathlib import Path

TARGET = "or1k-elf"
SIMULATORS = ("or1ksim", "sail")
ELF_TRACE_SCOPE = "elf_entry_to_guest_exit"
FAIL_REPORT = 0xBAAAAAAD
EXIT_WORD = 0x15000001
EXIT = re.compile(r"^exit\((-?(?:0x[0-9a-f]+|[0-9]+))\)$", re.I)
REPORT = re.compile(r"^report\((0x[0-9a-f]+)\);?$", re.I)
MODEL = re.compile(r"^\s*diff\s*:\s*cycles (\d+), insn #(\d+)\s*$")
TRACE = re.compile(r"^[SU]\s+([0-9a-f]{8}):\s+([0-9a-f]{8})(?:\s+(\S+))?", re.I)
DISASSEMBLY = re.compile(r"^\s*([0-9a-f]+):\s+((?:[0-9a-f]{2}[ \t]+){4}|[0-9a-f]{8}[ \t]+)", re.I)
CODE_SECTION = re.compile(
    r"^\s*\d+\s+\S+\s+([0-9a-f]+)(?:\s+[0-9a-f]+){3}\s+2\*\*\d+\s+.*\bCODE\s*$", re.I
)
SHA256 = re.compile(r"[0-9a-f]{64}")

def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def load_trace_reference(path):
    reference = json.loads(path.read_text(encoding="utf-8"))
    if (not isinstance(reference, dict) or reference.get("schema_version") != 1
            or reference.get("scope") != ELF_TRACE_SCOPE
            or not isinstance(reference.get("sim_config_sha256"), str)
            or not SHA256.fullmatch(reference["sim_config_sha256"])
            or not isinstance(reference.get("tests"), dict)):
        raise ValueError("Invalid installed-test trace reference")
    for name, test in reference["tests"].items():
        if (not isinstance(test, dict) or not isinstance(test.get("elf_sha256"), str)
                or not SHA256.fullmatch(test["elf_sha256"])
                or type(test.get("expected_region_instructions")) is not int
                or test["expected_region_instructions"] <= 0):
            raise ValueError(f"Invalid trace reference for {name}")
        if "elf_load_sha256" in test:
            fingerprint = test["elf_load_sha256"]
            if not isinstance(fingerprint, str) or not SHA256.fullmatch(fingerprint):
                raise ValueError(f"Invalid ELF load fingerprint for {name}")
    return reference


def elf_info(path):
    """Return the entry point and a fingerprint of the loadable image."""
    with path.open("rb") as stream:
        header = stream.read(52)
        if len(header) != 52 or header[:7] != b"\x7fELF\x01\x02\x01":
            raise ValueError("Expected a big-endian ELF32 executable")
        kind, machine, version, entry, phoff, _, flags, ehsize, phsize, phnum, *_ = (
            struct.unpack_from(">HHIIIIIHHHHHH", header, 16)
        )
        if (kind, machine, version) != (2, 92, 1):
            raise ValueError("Expected an OpenRISC ET_EXEC executable")
        size = path.stat().st_size
        if (ehsize != 52 or phsize != 32 or not phnum or phoff < ehsize
                or phoff + phnum * phsize > size):
            raise ValueError("Invalid ELF program header table")
        stream.seek(phoff)
        executable_entry = False
        segments = []
        for _ in range(phnum):
            segment, offset, vaddr, paddr, filesz, memsz, permissions, _ = struct.unpack(
                ">8I", stream.read(phsize)
            )
            if segment != 1:
                continue
            if filesz > memsz or offset + filesz > size:
                raise ValueError("Invalid ELF load segment")
            executable_entry |= bool(permissions & 1 and vaddr <= entry < vaddr + filesz)
            segments.append((offset, vaddr, paddr, filesz, memsz, permissions))
        if not executable_entry:
            raise ValueError("ELF entry point is outside executable load segments")
        digest = hashlib.sha256(b"or1k-elf-load-v1\0")
        digest.update(struct.pack(">3I", entry, flags, len(segments)))
        for offset, vaddr, paddr, filesz, memsz, permissions in segments:
            # Or1ksim reads complete words, with a signed 32-bit byte counter.
            rounded = (filesz + 3) & ~3 if filesz < 2**31 else 0
            load_bytes = min(rounded, (size - offset) & ~3)
            digest.update(struct.pack(">6I", vaddr, paddr, filesz, memsz, permissions, load_bytes))
            stream.seek(offset)
            while load_bytes:
                block = stream.read(min(load_bytes, 65536))
                if not block:
                    raise ValueError("Incomplete ELF load segment")
                digest.update(block)
                load_bytes -= len(block)
    return entry, digest.hexdigest()


def discover_tests(directory, patterns):
    selected, ignored, names = [], [], set()
    matched = set()
    for folder in (directory, directory / "or1k"):
        if not folder.is_dir():
            continue
        for path in sorted(folder.glob("or1k-*")):
            if not path.is_file():
                continue
            relative = path.relative_to(directory).as_posix()
            if path.name.endswith(".dump") or path.name in names:
                ignored.append(relative)
                continue
            names.add(path.name)
            matches = {pattern for pattern in patterns if any(
                fnmatch.fnmatchcase(name, pattern) for name in (path.name, relative)
            )}
            matched.update(matches)
            if not patterns or matches:
                selected.append(path)
    return selected, ignored, sorted(set(patterns) - matched)


def run(command, log, timeout, stderr_log=None):
    result = {"command": [str(arg) for arg in command], "log": str(log)}
    stderr_file = stderr_log.open("wb") if stderr_log else nullcontext(subprocess.STDOUT)
    if stderr_log:
        result["stderr_log"] = str(stderr_log)
    with stderr_file as errors, log.open("wb") as stream:
        start = time.perf_counter()
        try:
            proc = subprocess.run(result["command"], cwd=log.parent,
                                  stdin=subprocess.DEVNULL, stdout=stream,
                                  stderr=errors, timeout=timeout)
            result["returncode"] = proc.returncode
        except subprocess.TimeoutExpired:
            result.update(returncode=None, status="TIMEOUT", error=f"Exceeded {timeout:g} s")
        except OSError as error:
            result.update(returncode=None, status="ERROR", error=str(error))
        result["host_seconds"] = time.perf_counter() - start
    if "status" not in result:
        result["status"] = "PASS" if result["returncode"] == 0 else "FAIL"
        if result["status"] == "FAIL":
            result["error"] = f"Process exit status {result['returncode']}"
    return result


def code_section_bytes(log):
    with log.open(encoding="utf-8", errors="replace") as stream:
        sizes = [int(match[1], 16) for line in stream if (match := CODE_SECTION.match(line))]
    return sum(sizes) if sizes else None


def trace_metrics(log, entry):
    total = count = 0
    last_pc = last_word = None
    began = False
    opcodes = Counter()
    with log.open(encoding="utf-8", errors="replace") as stream:
        for line in stream:
            match = TRACE.match(line)
            if match is None:
                continue
            total += 1
            pc, word = int(match[1], 16), int(match[2], 16)
            last_pc, last_word = pc, word
            if pc == entry:
                began = True
            if began:
                count += 1
                opcodes[match[3] or "unknown"] += 1
    return dict(
        trace_status="PASS" if began else "FAIL",
        scope=ELF_TRACE_SCOPE,
        trace_kind="or1ksim_instruction_events",
        total_trace_records=total, region_trace_records=count if began else None,
        dynamic_instruction_bytes=4 * count if began else None,
        opcodes=dict(opcodes) if began else None, last_trace_pc=last_pc, last_trace_word=last_word,
    )


def guest_outcome(lines):
    exits, reports = [], []
    metrics = {}
    for line in lines:
        line = line.strip()
        match = EXIT.fullmatch(line)
        if match:
            value = match[1]
            exits.append(int(value, 16 if "x" in value.lower() else 10))
        match = REPORT.fullmatch(line)
        if match:
            reports.append(int(match[1], 16))
        match = MODEL.fullmatch(line)
        if match:
            metrics.update(model_cycles=int(match[1]), model_instructions=int(match[2]))
    return dict(guest_exit=exits[-1] if exits else None, guest_reports=reports, **metrics)


def simulate(command, log, timeout, runner=run, stderr_log=None):
    result = run(command, log, timeout, stderr_log) if stderr_log else runner(command, log, timeout)
    with log.open(encoding="utf-8", errors="replace") as stream:
        result.update(guest_outcome(stream))
    if result["status"] == "PASS":
        if result["guest_exit"] != 0 or FAIL_REPORT in result["guest_reports"]:
            result.update(status="FAIL", error="Guest failure marker, nonzero exit, or missing guest exit")
    return result


def guest_exited(result):
    return result["returncode"] == 0 and result["guest_exit"] is not None


def execute_sim(base, elf, folder, item, args, profiler=None, simulator="or1ksim"):
    folder.mkdir()
    command = [*base, "--nosrv", elf] if simulator == "or1ksim" else [*base, elf]
    warmups = [simulate(command, folder / f"warmup-{i + 1}.log", args.timeout)
               for i in range(args.warmups)]
    runner = profiler.timed_run if profiler else run
    repeats = [simulate(command, folder / f"repeat-{i + 1}.log", args.timeout, runner)
               for i in range(args.repeats)]
    traced = None
    if simulator == "or1ksim":
        trace_base = profiler.trace_base(base, folder) if profiler else base
        traced = simulate([*trace_base, "--nosrv", "--trace", "--trace-virtual", elf],
                          folder / "trace.log", args.timeout)
    elif args.sail_trace:
        traced = simulate([*base, "--trace", elf], folder / "trace-guest.log", args.timeout,
                          stderr_log=folder / "trace.log")
    observations = [*warmups, *repeats]
    outcome = traced or repeats[0]
    if traced:
        observations.append(traced)
    successful = [entry["host_seconds"] for entry in repeats if entry["status"] == "PASS"]
    completed = [entry["host_seconds"] for entry in repeats if guest_exited(entry)]
    measurements = successful or completed
    median = statistics.median(measurements) if measurements else None
    timing_basis = "PASSING_REPEATS" if successful else "COMPLETED_GUEST_RUNS" if completed else "NOT_AVAILABLE"
    failure = next((entry for entry in observations if entry["status"] != "PASS"), None)
    stable = all(guest_signature(entry) == guest_signature(outcome) for entry in observations)
    data = dict(
        status=failure["status"] if failure else "PASS", trace_status="NOT_AVAILABLE",
        scope=ELF_TRACE_SCOPE,
        host_median_seconds=median,
        host_min_seconds=min(measurements) if measurements else None,
        host_max_seconds=max(measurements) if measurements else None,
        successful_repeats=len(successful), timing_basis=timing_basis,
        timing_quality="UNAVAILABLE" if median is None else "SHORT_RUN" if median < 0.1 else "OK",
        warmups=warmups, repeats=repeats, trace=traced,
        **{key: outcome.get(key) for key in ("guest_exit", "guest_reports", "model_cycles", "model_instructions")},
    )
    if failure:
        data.update(error=failure["error"], failure_log=failure["log"])
    if not stable and not failure:
        data.update(status="FAIL", error="Guest outcome changed between runs")
    if traced is None:
        return data
    metrics = trace_metrics(Path(traced.get("stderr_log", traced["log"])), item["entry"])
    if simulator == "sail":
        metrics.update(trace_kind="sail_supervisor_fetch_events", opcodes=None)
    data.update(metrics)
    if not guest_exited(traced):
        data.update(trace_status="INCOMPLETE", region_trace_records=None,
                    dynamic_instruction_bytes=None, opcodes=None)
    if not metrics["total_trace_records"]:
        data["total_trace_records"] = None
    expected = item.get("expected_region_instructions") if simulator == "or1ksim" else None
    if expected is not None and data["trace_status"] == "PASS":
        count = data["region_trace_records"]
        data["trace_count_check"] = "PASS" if count == expected else "FAIL"
        if count != expected and data["status"] == "PASS":
            data.update(status="FAIL", error=f"Expected {expected} region events, observed {count}")
    elif simulator == "or1ksim" and item["test_kind"] == "installed" and data["trace_status"] == "PASS":
        data["trace_count_check"] = "NO_REFERENCE"
    if data["trace_status"] != "PASS" and data["status"] == "PASS":
        data.update(status="FAIL", error="Trace did not reach the expected instruction boundary")
    return data


def exit_breakpoint(log, sim):
    pc = sim.get("last_trace_pc")
    if pc is None:
        return None
    if sim.get("last_trace_word") == EXIT_WORD:
        return pc
    with log.open(encoding="utf-8", errors="replace") as stream:
        for line in stream:
            match = DISASSEMBLY.match(line)
            if match and int(match[1], 16) == pc + 4:
                if int("".join(match[2].split()), 16) == EXIT_WORD:
                    return pc + 4
    return None


def gdb_snapshot(gdb, base, elf, folder, stop_pc, registers, args):
    if stop_pc is None:
        return dict(status="SKIPPED", error="No confirmed GDB breakpoint")
    server_log = folder / "gdb-server.log"
    gdb_log = folder / "gdb.log"
    deadline = time.monotonic() + args.timeout
    try:
        with socket.socket() as local:
            local.bind(("127.0.0.1", 0))
            port = local.getsockname()[1]
        command = [*map(str, base), f"--srv={port}", str(elf)]
        with server_log.open("wb") as stream, subprocess.Popen(
            command, cwd=folder, stdin=subprocess.DEVNULL, stdout=stream, stderr=subprocess.STDOUT
        ) as server:
            try:
                ready = f"Listening for RSP on port {port}"
                while ready not in server_log.read_text(errors="replace"):
                    if server.poll() is not None:
                        raise RuntimeError("Or1ksim RSP server exited before listening")
                    if time.monotonic() >= deadline:
                        raise TimeoutError("Or1ksim RSP server did not start before timeout")
                    time.sleep(0.02)
                cmd = [gdb, "-nx", "-batch", elf]
                commands = [
                    "set pagination off", "set confirm off", "set tcp connect-timeout 2",
                    f"target remote 127.0.0.1:{port}", f"break *0x{stop_pc:x}", "continue",
                ]
                if args.gdb_protocol_trace:
                    commands.insert(0, "set debug remote 1")
                for register in ["pc", *registers]:
                    commands.append(f'printf "OR1K_REG {register} 0x%08x\\n", ${register}')
                for expression in commands:
                    cmd.extend(("-ex", expression))
                result = run(cmd, gdb_log, max(0.01, deadline - time.monotonic()))
            finally:
                if server.poll() is None:
                    server.terminate()
                    try:
                        server.wait(timeout=1)
                    except subprocess.TimeoutExpired:
                        server.kill()
    except (OSError, RuntimeError) as error:
        return dict(status="ERROR", error=str(error), server_log=str(server_log))
    log = gdb_log.read_text(errors="replace")
    actual = {reg: int(value, 16) for reg, value in re.findall(
        r"^OR1K_REG (\w+) (0x[0-9a-f]+)$", log, flags=re.M | re.I
    )}
    expected = dict(pc=stop_pc, **registers)
    if result["status"] == "PASS" and actual != expected:
        signal = re.search(r"received signal (\w+)", log)
        if signal and actual.get("pc") is not None and actual["pc"] != stop_pc:
            result.update(status="FAIL", stop_signal=signal[1],
                          error=f"{signal[1]} at 0x{actual['pc']:08x}, expected exit at 0x{stop_pc:08x}")
        else:
            result.update(status="FAIL", error="GDB PC or registers differ from expected values")
    return dict(result, server_log=str(server_log), registers=actual, expected_registers=expected)


def guest_signature(result):
    return result.get("guest_exit"), result.get("guest_reports")


def simulator_differential(results):
    baseline = results.get("or1ksim")
    candidate = results.get("sail")
    if not baseline or not candidate or any(result.get("guest_exit") is None
                                             for result in (baseline, candidate)):
        return dict(status="NOT_COMPARED", mismatch_count=None)
    mismatch = guest_signature(baseline) != guest_signature(candidate)
    return dict(status="FAIL" if mismatch else "PASS", mismatch_count=int(mismatch))


def workload(item, reference, tools, commands, folder, args, profiler=None):
    folder.mkdir()
    elf = Path(item["elf"])
    item["gdb_remote"] = dict(status="SKIPPED")
    try:
        entry, load_fingerprint = elf_info(elf)
        item.update(entry=entry, elf_sha256=sha256(elf), elf_load_sha256=load_fingerprint)
    except (OSError, ValueError) as error:
        item.update(status="ERROR", error=str(error))
        return

    inspection = {}
    for key, flags in (("nm", ["-n"]), ("objdump", ["-h", "-w", "-d"])):
        if tools[key]:
            inspection[key] = run([tools[key], *flags, elf], folder / f"{key}.log", args.timeout)
    item["inspection"] = inspection
    objdump = inspection.get("objdump", {})
    if objdump.get("status") == "PASS":
        item["static_region_bytes"] = code_section_bytes(Path(objdump["log"]))
    if item["test_kind"] == "installed":
        item.update(operations=1, operations_unit="isa_test_execution")
        if reference and (reference["elf_sha256"] == item["elf_sha256"]
                          or reference.get("elf_load_sha256") == item["elf_load_sha256"]):
            item["expected_region_instructions"] = reference["expected_region_instructions"]

    results = {name: execute_sim(command, elf, folder / name, item, args, profiler, name)
               for name, command in commands.items()}
    differential = simulator_differential(results)
    failure = next(((name, result) for name, result in results.items()
                    if result["status"] != "PASS"), None)
    item.update(status=failure[1]["status"] if failure else
                "FAIL" if differential["status"] == "FAIL" else "PASS",
                simulators=results, differential=differential)
    if failure and failure[1].get("error"):
        item["error"] = f"{failure[0]}: {failure[1]['error']}"
    elif differential["status"] == "FAIL":
        item["error"] = "Sail and Or1ksim guest exit or ordered reports differ"

    result = results.get("or1ksim")
    if result and item["test_kind"] == "installed" and guest_exited(result["trace"]):
        instructions = result["model_instructions"]
        if instructions is not None:
            item.update(algorithm_instructions=instructions, instructions_per_operation=float(instructions))

    if (args.gdb_remote or args.require_gdb_remote) and result and result["status"] == "PASS":
        if not tools["gdb"]:
            debug = dict(status="SKIPPED", error="OpenRISC GDB executable unavailable")
        elif objdump.get("status") != "PASS":
            debug = dict(status="SKIPPED", error="OpenRISC objdump unavailable or disassembly failed")
        else:
            stop_pc = exit_breakpoint(Path(objdump["log"]), result)
            debug = gdb_snapshot(tools["gdb"], commands["or1ksim"], elf, folder, stop_pc, {"r3": 0}, args)
        item["gdb_remote"] = debug
        if args.require_gdb_remote and debug["status"] != "PASS":
            item.update(status="FAIL", error=debug.get("error", "GDB snapshot failed"))


CSV_FIELDS = (
    "benchmark", "simulator", "benchmark_status", "status", "guest_exit", "differential_status",
    "trace_status", "scope", "trace_kind",
    "region_trace_records", "expected_region_instructions", "trace_count_check",
    "model_instructions", "model_cycles", "elf_code_section_bytes", "dynamic_instruction_bytes",
    "host_median_seconds", "timing_basis", "timing_quality", "gdb_remote_status", "gdb_error", "error",
)


def csv_row(item, simulator):
    sim = item.get("simulators", {}).get(simulator, {})
    row = {field: sim.get(field, item.get(field)) for field in CSV_FIELDS}
    external = item["test_kind"] == "external"
    debug = item.get("gdb_remote", {}) if simulator == "or1ksim" else dict(status="NOT_APPLICABLE")
    row.update(
        benchmark=item["name"], simulator=simulator, benchmark_status=item["status"],
        differential_status=item.get("differential", {}).get("status", "NOT_RUN"),
        status=sim.get("status", "NOT_RUN"),
        trace_status=sim.get("trace_status", "NOT_RUN"),
        trace_count_check=sim.get("trace_count_check", "NOT_APPLICABLE" if external else "NOT_RUN"),
        elf_code_section_bytes=item.get("static_region_bytes"),
        gdb_remote_status=debug.get("status", "NOT_RUN"), gdb_error=debug.get("error") or "NONE",
        error=sim.get("error") or item.get("error") or "NONE",
    )
    if external or simulator != "or1ksim":
        row["expected_region_instructions"] = "NOT_APPLICABLE"
        row["trace_count_check"] = "NOT_APPLICABLE"
    return {field: "NOT_AVAILABLE" if value is None or value == "" else value for field, value in row.items()}


def write_reports(report, output, basename="report-or1k-test"):
    csv_path, json_path = (output / f"{basename}.{ext}" for ext in ("csv", "json"))
    items = report["benchmarks"]
    installed = [item for item in items if item["test_kind"] == "installed"]
    report.update(
        summary=dict(Counter(item["status"] for item in items)),
        isa_summary=dict(selected=len(installed), statuses=dict(Counter(item["status"] for item in installed))),
        simulator_summary={name: dict(Counter(item["simulators"][name]["status"]
                                               for item in items if name in item.get("simulators", {})))
                           for name in report["simulators"]},
        differential_summary=dict(Counter(item.get("differential", {}).get("status", "NOT_RUN")
                                          for item in items)),
        csv_columns=list(CSV_FIELDS),
    )
    with tempfile.TemporaryDirectory(prefix=".report-or1k-", dir=output) as stage:
        stage_csv, stage_json = Path(stage) / csv_path.name, Path(stage) / json_path.name
        with stage_csv.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=CSV_FIELDS)
            writer.writeheader()
            writer.writerows(csv_row(item, simulator) for item in items
                             for simulator in report["simulators"])
        stage_json.write_text(json.dumps(report, indent=2, allow_nan=False) + "\n", encoding="utf-8")
        stage_csv.replace(csv_path)
        stage_json.replace(json_path)
    return json_path, csv_path


def arguments(argv=None, suite=None, profiler=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--or1k-root", type=Path, default=os.environ.get("OR1K_ROOT", "/opt/or1k"))
    for name in ("gcc", "gdb", "sim", "sail"):
        parser.add_argument(f"--{name}-prefix", type=Path, default=os.environ.get(f"{name.upper()}_PREFIX"))
    parser.add_argument("--or1ksim", type=Path, help="Override the Or1ksim executable")
    parser.add_argument("--sail", type=Path, help="Override the Sail OpenRISC executable")
    parser.add_argument("--sail-config", type=Path, help="JSON platform configuration for Sail")
    parser.add_argument("--sail-arg", action="append", default=[], help="Pass an extra option to Sail")
    parser.add_argument("--skip-sail", action="store_true", help="Run only Or1ksim")
    parser.add_argument("--skip-or1ksim", action="store_true", help="Run only Sail")
    parser.add_argument("--sim-config", type=Path, help="Override the installed sim.cfg")
    parser.add_argument("--tests-dir", type=Path, help="Override the installed ISA test directory")
    parser.add_argument("--trace-reference", type=Path, metavar="FILE",
                        help="Use this JSON reference instead of the bundled installed-test counts")
    parser.add_argument("--output-dir", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--repeats", type=int, default=3, help="Timed runs without instruction tracing")
    parser.add_argument("--warmups", type=int, default=1)
    parser.add_argument("--timeout", type=float, default=60, help="Seconds per invocation")
    parser.add_argument("--test-pattern", action="append", default=[], help="Select by filename or relative glob")
    parser.add_argument("--all-tests", action="store_true", help="Override selection patterns")
    parser.add_argument("--list-tests", action="store_true", help="List installed tests without simulations")
    parser.add_argument("--skip-tests", action="store_true", help="Skip installed tests")
    parser.add_argument("--skip-generated", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--elf", action="append", type=Path, default=[], help="Run an additional OpenRISC ELF32")
    debug = parser.add_mutually_exclusive_group()
    debug.add_argument("--gdb-remote", action="store_true", help="Capture optional Or1ksim TCP RSP snapshots (default)")
    debug.add_argument("--require-gdb-remote", action="store_true", help="Require GDB snapshots for passing runs")
    debug.add_argument("--skip-gdb-remote", dest="gdb_remote", action="store_false", help="Disable GDB snapshots")
    parser.set_defaults(gdb_remote=True)
    parser.add_argument("--gdb-protocol-trace", action="store_true", help="Log GDB RSP packets")
    parser.add_argument("--self-test", action="store_true", help="Run offline parser checks")
    if suite:
        parser.add_argument("--write-trace-reference", type=Path, metavar="FILE",
                            help="Record passing installed-test trace counts to a new file")
    if profiler:
        profiler.add_arguments(parser)
    args = parser.parse_args(argv)
    if args.repeats < 1 or args.warmups < 0 or not math.isfinite(args.timeout) or args.timeout <= 0:
        parser.error("Use positive repeats and timeout, and nonnegative warmups")
    if args.list_tests and args.skip_tests:
        parser.error("--list-tests conflicts with --skip-tests")
    if args.gdb_protocol_trace and not args.gdb_remote:
        parser.error("--gdb-protocol-trace conflicts with --skip-gdb-remote")
    if args.skip_sail and args.skip_or1ksim and not (args.list_tests or args.self_test):
        parser.error("Select at least one simulator")
    if args.skip_sail and (args.sail_config or args.sail_arg):
        parser.error("Sail configuration options require Sail")
    if args.skip_or1ksim and (args.require_gdb_remote or args.gdb_protocol_trace
                             or getattr(args, "write_trace_reference", None)):
        parser.error("The requested trace or GDB operation requires Or1ksim")
    return args, parser


def self_test():
    good = guest_outcome(["report(0x8000000d);\n", "exit(0x00000000)\n", " diff : cycles 12, insn #8\n"])
    bad = guest_outcome(["report(0xbaaaaaad)\n", "exit(-1163220307)\n"])
    if good != dict(guest_exit=0, guest_reports=[0x8000000D], model_cycles=12, model_instructions=8):
        raise RuntimeError("Successful guest output parser failed")
    if bad["guest_exit"] == 0 or bad["guest_reports"] != [FAIL_REPORT]:
        raise RuntimeError("Failed guest output parser failed")
    with tempfile.TemporaryDirectory() as folder:
        log = Path(folder) / "trace.log"
        log.write_text("S 00000100: 15000000 l.nop\nU 00000104: 9c200001 l.addi\n"
                       "S 00000100: 15000000 l.nop\nS 00000108: 15000000 l.nop\n", encoding="utf-8")
        metrics = trace_metrics(log, 0x100)
        if metrics["region_trace_records"] != 4 or metrics["dynamic_instruction_bytes"] != 16:
            raise RuntimeError("ELF trace parser failed")
    print("OpenRISC self-test: PASS")
    return 0


def main(argv=None, suite=None, profiler=None):
    args, parser = arguments(argv, suite, profiler)
    if args.self_test:
        return self_test()

    root = args.or1k_root.expanduser().resolve()
    test_home = root / "tests/share/or1k-tests"
    if suite:
        prefix = Path(os.environ.get("PREFIX", root / "tests")).expanduser().resolve()
        test_home = args.tests_dir.expanduser().resolve().parent if args.tests_dir else prefix / "share" / suite.dirname
    tests_dir = (args.tests_dir or test_home / "isa").expanduser().resolve()
    config = (args.sim_config or test_home / "sim.cfg").expanduser().resolve()
    manifest_path = test_home / "manifest.json"
    output = args.output_dir.expanduser().resolve()
    selected, ignored, unmatched = [], [], []
    if not args.skip_tests:
        if not tests_dir.is_dir():
            parser.error(f"Installed test directory not found: {tests_dir}")
        if suite:
            try:
                suite.load(manifest_path)
                suite.check_inventory(tests_dir)
            except (OSError, KeyError, TypeError, ValueError) as error:
                parser.error(f"Extension suite inventory: {error}")
        selected, ignored, unmatched = discover_tests(tests_dir, [] if args.all_tests else args.test_pattern)
        if unmatched:
            parser.error("Unmatched test patterns: " + ", ".join(unmatched))
        if not selected:
            parser.error(f"No installed tests selected in {tests_dir}")
    if args.list_tests:
        failed = 0
        for path in selected:
            try:
                elf_info(path)
                print(f"READY\t{path}")
            except (OSError, ValueError) as error:
                failed += 1
                print(f"ERROR\t{path}\t{error}")
        print(f"Selected: {len(selected)} | Ready: {len(selected) - failed} | Ignored: {len(ignored)}")
        return int(failed != 0)

    gcc = (args.gcc_prefix or root / "gcc").expanduser().resolve()
    gdb = (args.gdb_prefix or root / "gdb").expanduser().resolve()
    simulator = (args.sim_prefix or root / "sim").expanduser().resolve()
    paths = {"gcc": gcc / "bin" / f"{TARGET}-gcc"}
    paths.update({name: gdb / "bin" / f"{TARGET}-{name}" for name in ("gdb", "nm", "objdump")})
    paths["or1ksim"] = (args.or1ksim or simulator / "bin" / f"{TARGET}-sim").expanduser().resolve()
    tools = {name: path if path.is_file() and os.access(path, os.X_OK) else None for name, path in paths.items()}
    sail_prefix = (args.sail_prefix or root / "sail").expanduser().resolve()
    paths["sail"] = (args.sail or sail_prefix / "bin/sail_or1k_sim").expanduser().resolve()
    tools["sail"] = paths["sail"] if paths["sail"].is_file() and os.access(paths["sail"], os.X_OK) else None
    enabled = [name for name in SIMULATORS if not getattr(args, "skip_" + name)]
    required = list(enabled)
    if args.require_gdb_remote:
        required.extend(("gdb", "objdump"))
    for name in required:
        if not tools[name]:
            parser.error(f"Executable not found: {paths[name]}")
    if "or1ksim" in required and not config.is_file():
        parser.error(f"Or1ksim configuration not found: {config}")

    sail_config = args.sail_config.expanduser().resolve() if args.sail_config else None
    if sail_config and not sail_config.is_file():
        parser.error(f"Sail configuration not found: {sail_config}")

    config_sha256 = sha256(config) if "or1ksim" in required else None
    reference_path = args.trace_reference if "or1ksim" in required else None
    if reference_path is None and "or1ksim" in required:
        bundled = (test_home / "trace-reference.json" if suite else
                   Path(__file__).resolve().with_name("report-or1k-reference.json"))
        if bundled.is_file():
            reference_path = bundled
    references = {}
    if reference_path is not None:
        reference_path = reference_path.expanduser().resolve()
        try:
            reference = load_trace_reference(reference_path)
        except (OSError, ValueError) as error:
            parser.error(f"Cannot load trace reference {reference_path}: {error}")
        if reference["sim_config_sha256"] == config_sha256:
            references = reference["tests"]
        elif selected:
            print(f"Warning: trace reference {reference_path} is for a different simulator configuration",
                  file=sys.stderr)

    extra = [path.expanduser().resolve() for path in args.elf]
    plan = [(path.name, "installed", path) for path in selected]
    plan.extend((path.name, "external", path) for path in extra)
    if not plan:
        parser.error("No workloads selected")
    duplicates = [name for name, count in Counter(name for name, _, _ in plan).items() if count > 1]
    if duplicates:
        parser.error("Duplicate workload names: " + ", ".join(duplicates))
    if profiler:
        profiler.configure(parser, args, plan, config_sha256)
    output.mkdir(parents=True, exist_ok=True)
    logs = Path(tempfile.mkdtemp(prefix="report-or1k-run-", dir=output))
    report = dict(
        schema_version=3, simulators=enabled,
        created_utc=dt.datetime.now(dt.timezone.utc).isoformat(),
        category="isa_test", target=TARGET, artifacts=str(logs),
        host=dict(platform=platform.platform(), python=platform.python_version(), cpu_count=os.cpu_count()),
        config=dict(root=str(root), tests_dir=str(tests_dir), sim_config=str(config),
                    sim_config_sha256=config_sha256,
                    sail_config=str(sail_config) if sail_config else None,
                    sail_config_sha256=None,
                    trace_reference=str(reference_path) if reference_path else None,
                    repeats=args.repeats, warmups=args.warmups, timeout_seconds=args.timeout),
        isa_inventory=dict(selected=list(map(str, selected)), ignored=ignored),
        tools={}, benchmarks=[], comparisons=[],
        notes=[
            "Host timings include untraced simulator startup and termination. If no repeat passed, "
            "the statistics use repeats that reported guest exit and ended normally.",
            "SHORT_RUN marks a host median below 0.1 s.",
            "Or1ksim model cycles and instructions cover reset to guest exit.",
            "Installed ISA tests count one execution as an operation and use the reset-to-exit model "
            "instruction count, including the test harness, even for a guest that reports failure.",
            "Trace events count four encoded bytes each. Sail traces supervisor fetches and includes the exit l.nop; "
            "Or1ksim can omit that event. Trace counts are backend-specific.",
            "Differential results compare guest exit and ordered report values from the same ELF.",
            "Static bytes measure the sum of ELF code section sizes.",
            "GDB snapshots are enabled by default and reported independently of simulation status. "
            "GDB snapshots and traced runs are excluded from host timings.",
            "Installed ISA trace counts are regression baselines from a passing Or1ksim run. "
            "References require a matching simulator configuration hash and either a matching full ELF "
            "hash or a matching loadable image fingerprint.",
            "CSV markers: NOT_AVAILABLE means a value could not be obtained, NOT_APPLICABLE means it is undefined "
            "for the workload, NO_REFERENCE means a complete trace has no matching baseline, "
            "NOT_RUN means a check or execution did not run, and NONE means no error was recorded.",
        ],
    )
    if suite and selected:
        report["extension_suite"] = dict(family=suite.family, manifest=str(manifest_path),
            profiles=suite.manifest["profiles"], catalogue_entries=len(suite.instructions), xlen=32)
    for name, path in tools.items():
        version_flag = "-v" if name == "or1ksim" else "--help" if name == "sail" else "--version"
        skipped = name in SIMULATORS and name not in report["simulators"]
        report["tools"][name] = dict(
            status="SKIPPED" if skipped else "FOUND" if path else "MISSING", path=str(paths[name]),
            probe=run([path, version_flag], logs / f"{name}-version.log", min(args.timeout, 10))
            if path and not skipped else None,
        )

    commands = {}
    if "or1ksim" in report["simulators"]:
        commands["or1ksim"] = [tools["or1ksim"], "-f", config]
    args.sail_trace = False
    if "sail" in report["simulators"]:
        commands["sail"] = [tools["sail"], *args.sail_arg]
        if sail_config:
            snapshot = logs / "sail-config.json"
            shutil.copyfile(sail_config, snapshot)
            report["config"]["sail_config_sha256"] = sha256(snapshot)
            commands["sail"] += ["--config", snapshot]
            validation = run([*commands["sail"], "--validate-config"],
                             logs / "sail-config-validation.log", args.timeout)
            if validation["status"] != "PASS":
                parser.error(f"Sail configuration validation failed: {validation['log']}")
        help_probe = report["tools"]["sail"]["probe"]
        if help_probe["status"] == "PASS":
            help_text = Path(help_probe["log"]).read_text(encoding="utf-8", errors="replace")
            args.sail_trace = re.search(r"(?:^|[\s\[])--trace(?:[\s\]]|$)", help_text) is not None
    for i, (name, kind, path) in enumerate(plan, 1):
        folder = logs / f"{i:04d}-{re.sub(r'[^A-Za-z0-9_.-]', '_', name)[:80]}"
        item = dict(name=name, test_kind=kind, category="isa_test", xlen=32, elf=str(path))
        if suite and kind == "installed":
            try:
                item["fixture"] = suite.verify(path, tools["objdump"], args.timeout)
            except (OSError, KeyError, TypeError, ValueError, subprocess.SubprocessError) as error:
                item["fixture"] = dict(suite.instructions[name], encoding_check="FAIL")
                item.update(status="ERROR", error=str(error))
        if item.get("status") != "ERROR":
            workload(item, references.get(name) if kind == "installed" else None,
                     tools, commands, folder, args, profiler)
        report["benchmarks"].append(item)
        print(f"[{item['status']}] {name}", flush=True)
    without_reference = sum(
        item.get("simulators", {}).get("or1ksim", {}).get("trace_count_check") == "NO_REFERENCE"
        for item in report["benchmarks"]
    )
    if without_reference:
        print(f"Warning: {without_reference} completed trace(s) have no matching reference; see the CSV",
              file=sys.stderr)
    basename = suite.basename if suite else "report-or1k-test"
    paths = profiler.write(report, output, args) if profiler else write_reports(report, output, basename)
    for path in paths:
        print(path)
    print(f"Logs: {logs}")
    if suite and args.write_trace_reference:
        try:
            suite.write_reference(report, args.write_trace_reference.expanduser())
        except (OSError, ValueError) as error:
            parser.error(f"Cannot write trace reference: {error}")
    return int(any(item["status"] != "PASS" for item in report["benchmarks"]))


if __name__ == "__main__":
    try:
        sys.exit(main())
    except OSError as error:
        print(f"report-or1k-tests: {error}", file=sys.stderr)
        sys.exit(2)
