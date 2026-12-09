#!/usr/bin/env python3
"""Measure OpenRISC architectural events and host simulator performance."""
import argparse
import csv
import json
import os
import re
import runpy
import signal
import statistics
import struct
import subprocess
import tempfile
import time
from collections import Counter
from pathlib import Path

METRICS = (
    ('retired_instruction_count', 'Retired Instruction Count', 'instructions'),
    ('custom_instruction_count', 'Custom Instruction Count', 'instructions'),
    ('instructions_per_operation', 'Instructions per Operation', 'instructions/op'),
    ('operations_per_instruction', 'Operations per Instruction', 'ops/instruction'),
    ('static_code_size', 'Static Code Size', 'bytes'),
    ('dynamic_instruction_bytes', 'Dynamic Instruction Bytes', 'bytes'),
    ('instruction_count_reduction', 'Instruction Count Reduction', '%'),
    ('code_size_reduction', 'Code Size Reduction', '%'),
    ('memory_read_count', 'Memory Read Count', 'accesses'),
    ('memory_write_count', 'Memory Write Count', 'accesses'),
    ('memory_bytes_read', 'Memory Bytes Read', 'bytes'),
    ('memory_bytes_written', 'Memory Bytes Written', 'bytes'),
    ('gpr_read_count', 'GPR Read Count', 'accesses'),
    ('gpr_write_count', 'GPR Write Count', 'accesses'),
    ('csr_access_count', 'CSR Access Count', 'accesses'),
    ('branch_count', 'Branch Count', 'instructions'),
    ('exception_count', 'Exception Count', 'events'),
    ('wall_clock_time', 'Wall Clock Time', 's'),
    ('host_cpu_time', 'Host CPU Time', 's'),
    ('simulation_mips', 'Simulation MIPS', 'MIPS'),
    ('useful_operations_per_second', 'Useful Operations per Second', 'ops/s'),
    ('peak_resident_set_size', 'Peak Resident Set Size', 'MiB'),
    ('simulation_speedup', 'Simulation Speedup', 'ratio'),
    ('functional_pass_rate', 'Functional Pass Rate', '%'),
    ('differential_mismatch_count', 'Differential Mismatch Count', 'mismatches'),
)
KEYS = [key for key, _, _ in METRICS]
FAMILY_PREFIX = {"vector": "lv", "matrix": "lw", "tensor": "ly"}
DEFAULT_COMPARISONS = (("add-h", "addu-h"), ("sub-b", "subu-b"), ("sub-h", "subu-h"))
GNU_TIME = Path("/usr/bin/time")
PROFILE_RECORD = struct.Struct("=IB3x")
PROFILE_WIDTH = {8: 1, 16: 2, 32: 4}
MEMORY = ("memory_read_count", "memory_write_count", "memory_bytes_read", "memory_bytes_written")
BRANCH_OPCODES = {0x00, 0x01, 0x03, 0x04, 0x11, 0x12}
SPR_OPCODES = {0x2D, 0x30}
# Synchronous exception vectors. External interrupt and tick vectors are separate.
EXCEPTIONS = {0x200, 0x300, 0x400, 0x600, 0x700, 0x900, 0xA00, 0xB00, 0xC00, 0xD00, 0xE00, 0xF00}
VECTOR_SECTION = re.compile(r"^\s*\d+\s+\.vectors\s+([0-9a-f]+)\s+([0-9a-f]+)\b", re.I | re.M)
GPR_DESTINATION = re.compile(r"\br([1-9]|[12]\d|3[01])\s*=\s*[0-9a-f]+\b", re.I)


def divide(numerator, denominator):
    return numerator / denominator if numerator is not None and denominator else None


def operation_argument(value):
    name, separator, count = value.rpartition("=")
    if not separator or not name or not re.fullmatch(r"[1-9][0-9]*", count):
        raise argparse.ArgumentTypeError("Expected ELF_NAME=POSITIVE_INTEGER")
    return name, int(count)


def timed_run(command, log, timeout):
    """Run one untraced observation, with per-invocation CPU and child RSS."""
    command = list(map(str, command))
    rss_file = log.with_suffix(".rss")
    wrapped = GNU_TIME.is_file() and os.access(GNU_TIME, os.X_OK)
    invocation = [str(GNU_TIME), "-q", "-f", "%M", "-o", str(rss_file), "--", *command] if wrapped else command
    result = dict(command=command, log=str(log), returncode=None)
    with log.open("wb") as stream:
        start = time.perf_counter()
        try:
            child = subprocess.Popen(invocation, cwd=log.parent, stdin=subprocess.DEVNULL,
                                     stdout=stream, stderr=subprocess.STDOUT, start_new_session=True)
        except OSError as error:
            return dict(result, status="ERROR", error=str(error), host_seconds=time.perf_counter() - start)
        deadline = start + timeout
        expired = False
        while True:
            pid, status, usage = os.wait4(child.pid, os.WNOHANG)
            if pid:
                break
            remaining = deadline - time.perf_counter()
            if remaining <= 0:
                expired = True
                try:
                    os.killpg(child.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
                _, status, usage = os.wait4(child.pid, 0)
                break
            time.sleep(min(0.001, remaining))
        child.returncode = os.waitstatus_to_exitcode(status)
    result.update(returncode=child.returncode, host_seconds=time.perf_counter() - start,
                  host_cpu_seconds=usage.ru_utime + usage.ru_stime)
    # wait4's RSS can inherit the Python parent's high-water mark across exec.
    # GNU time measures its own simulator child from a small native process.
    if wrapped and child.returncode == 0 and rss_file.is_file():
        rss = rss_file.read_text().strip()
        if rss.isdecimal() and int(rss) > 0:
            result["peak_rss_mib"] = int(rss) / 1024
    if expired:
        return dict(result, status="TIMEOUT", error=f"Exceeded {timeout:g} s")
    if child.returncode:
        return dict(result, status="FAIL", error=f"Process exit status {child.returncode}")
    return dict(result, status="PASS")


def memory_profile(path, entry):
    """Read the local Or1ksim ABI profile with 32-bit addresses and widths."""
    if not path.is_file() or not path.stat().st_size or path.stat().st_size % PROFILE_RECORD.size:
        return None
    counts = dict.fromkeys(MEMORY, 0)
    fetches = Counter()
    first = None
    with path.open("rb") as stream:
        while block := stream.read(PROFILE_RECORD.size * 8192):
            for addr, kind in PROFILE_RECORD.iter_unpack(block):
                access, width = kind & 7, PROFILE_WIDTH.get(kind & ~7)
                if width is None or access not in (1, 2, 4):
                    return None
                if access == 4:
                    if first is None:
                        first = addr
                    fetches[addr] += 1
                elif access == 1:
                    counts["memory_read_count"] += 1
                    counts["memory_bytes_read"] += width
                else:
                    counts["memory_write_count"] += 1
                    counts["memory_bytes_written"] += width
    # The native profile begins at reset; only combine it with a full reset trace.
    return (counts, fetches) if first == entry else None


def gpr_sources(opcode, word, mnemonic):
    rd, ra, rb = (word >> 21) & 31, (word >> 16) & 31, (word >> 11) & 31
    if opcode in (0x00, 0x01, 0x03, 0x04, 0x05, 0x06, 0x08, 0x09):
        return ()
    if opcode in (0x11, 0x12):
        return (rb,)
    if opcode in (0x13, 0x1B) or 0x21 <= opcode <= 0x2F:
        return (ra,)
    if opcode in (0x30, 0x31, 0x33, 0x35, 0x36, 0x37, 0x39):
        return (ra, rb)
    if opcode == 0x38:
        return (ra,) if word & 15 in (12, 13, 15) else (ra, rb)
    if opcode == 0x3C:
        subopcode = word & 255
        if subopcode in (0x79, 0x7A):
            return (ra,)
        if subopcode in (0x54, 0x5B):
            return (rd, ra, rb)
        return (ra, rb)
    if opcode == 0x3D:
        return (ra,)
    if opcode == 0x32 and mnemonic.startswith(("lf.itof.s", "lf.ftoi.s")):
        return (ra,)
    if opcode == 0x32 and mnemonic.endswith(".s"):
        return ra, rb
    return None


def read_log(inspection):
    return Path(inspection["log"]).read_text(errors="replace") if inspection.get("status") == "PASS" else ""


def trace_events(log, pattern, entry):
    events = []
    begun = False
    with log.open(encoding="utf-8", errors="replace") as stream:
        for line in stream:
            match = pattern.match(line)
            if match:
                pc, word = int(match[1], 16), int(match[2], 16)
                begun = begun or pc == entry
                if begun:
                    events.append((pc, word, match[3] or "", len(GPR_DESTINATION.findall(line[match.end():]))))
    return events


def exception_vector(pc, vector_section):
    if not vector_section:
        return None
    size, begin = (int(value, 16) for value in vector_section.groups())
    slot = pc - begin
    return slot if 0 <= slot < size and slot in EXCEPTIONS else None


def arch_metrics(item, result, pattern):
    if result.get("trace_status") != "PASS":
        return {}
    entry = item["entry"]
    trace = Path(result["trace"]["log"])
    events = trace_events(trace, pattern, entry)
    if not events or len(events) != result.get("region_trace_records"):
        return {}

    disassembly = read_log(item.get("inspection", {}).get("objdump", {}))
    symbols = read_log(item.get("inspection", {}).get("nm", {}))
    vector_section = VECTOR_SECTION.search(disassembly)
    fixture = item.get("fixture", {})
    selector = (int(fixture["mask"], 16), int(fixture["match"], 16)) if fixture else None
    counts = Counter()
    unknown_sources = False
    for index, (pc, word, mnemonic, writes) in enumerate(events):
        opcode = word >> 26
        matches = selector is not None and word & selector[0] == selector[1]
        if matches:
            counts["custom_instruction_count"] += 1
        if index + 1 < len(events):
            next_pc = events[index + 1][0]
            vector = exception_vector(next_pc, vector_section)
            if vector is not None and next_pc != pc + 4:
                counts["supervisor_exceptions"] += 1
                if vector not in (0x400, 0xA00):
                    counts["faulted_supervisor_instructions"] += 1
                    if matches:
                        counts["custom_faults"] += 1
                    # A faulting instruction has no architectural destination.
                    continue

        src = gpr_sources(opcode, word, mnemonic)
        if src is None:
            unknown_sources = True
        else:
            counts["gpr_read_count"] += sum(register != 0 for register in src)
        # Or1ksim's operand trace omits the implicit link-register write.
        counts["gpr_write_count"] += writes or int(opcode in (0x01, 0x12))
        counts["branch_count"] += opcode in BRANCH_OPCODES
        counts["csr_access_count"] += opcode in SPR_OPCODES

    recorded_model_count = result.get("model_instructions")
    # The standard simulator counts fetches, including the successful exit l.nop.
    # A complete supervisor trace can account for the entry, omitted exit and faults.
    full_supervisor = (vector_section is not None and recorded_model_count == len(events) + 1
                       and entry == int(vector_section[2], 16) + 0x100)
    retired = recorded_model_count - counts["faulted_supervisor_instructions"] if full_supervisor else None
    out = dict(retired_instruction_count=retired, model_instruction_count=recorded_model_count,
               retired_count_source="model_fetch_count_adjusted_for_traced_supervisor_faults" if full_supervisor else None,
               custom_instruction_count=counts["custom_instruction_count"] if selector else None,
               custom_retired_instruction_count=counts["custom_instruction_count"] - counts["custom_faults"]
               if selector and full_supervisor else None,
               gpr_read_count=None if unknown_sources else counts["gpr_read_count"],
               gpr_write_count=counts["gpr_write_count"], branch_count=counts["branch_count"],
               csr_access_count=counts["csr_access_count"])
    profile = memory_profile(trace.with_name("performance-memory.mprofile"), entry)
    agent_fault_symbol = re.search(r"^([0-9a-f]+)\s+[tT]\s+agent_fault$", symbols, re.I | re.M)
    if profile is not None:
        memory, fetches = profile
        out.update(memory)
        if agent_fault_symbol:
            agent_traps = fetches[int(agent_fault_symbol[1], 16)]
            out["tensor_agent_trap_fetches"] = agent_traps
        out["memory_scope"] = "reset_to_guest_exit_all_agents"
    if vector_section and (not agent_fault_symbol or profile is not None):
        out["exception_count"] = counts["supervisor_exceptions"] + out.get("tensor_agent_trap_fetches", 0)
        out["exception_scope"] = "supervisor_vectors_and_fixture_agent_trap"
    return out


def reference_outcomes(document):
    """Accept a general ISA report or an earlier performance report."""
    if not isinstance(document, dict):
        raise ValueError("Expected a JSON report object")
    config = document["config"]
    records = {}
    if "benchmarks" in document:
        for item in document["benchmarks"]:
            result = item.get("simulators", {}).get("or1ksim", {})
            records[item["name"]] = dict(elf_sha256=item.get("elf_sha256"),
                elf_load_sha256=item.get("elf_load_sha256"), trace_status=result.get("trace_status"),
                guest_exit=result.get("guest_exit"), guest_reports=result.get("guest_reports"))
    elif "tests" in document:
        records = {item["benchmark"]: item for item in document["tests"] if item["simulator"] == "or1ksim"}
    if not records:
        raise ValueError("No OpenRISC workload results found")
    return config["sim_config_sha256"], records


def differential(item, current, reference):
    baseline = reference.get(item["name"], {})
    same_image = any(item.get(key) and item[key] == baseline.get(key)
                     for key in ("elf_load_sha256", "elf_sha256"))
    if (not same_image or current.get("trace_status") != "PASS" or baseline.get("trace_status") != "PASS"
            or current.get("guest_exit") is None or baseline.get("guest_exit") is None
            or not isinstance(current.get("guest_reports"), list) or not isinstance(baseline.get("guest_reports"), list)):
        return None
    return int(any(current[key] != baseline[key] for key in ("guest_exit", "guest_reports")))


def compare_rows(rows, pairs):
    by_simulator = {}
    for row in rows:
        by_simulator.setdefault(row["simulator"], {})[row["benchmark"]] = row
    comparisons = []
    for simulator, by_name in by_simulator.items():
        for baseline, candidate in pairs:
            a, b = by_name[baseline], by_name[candidate]
            metrics = dict.fromkeys(("instruction_count_reduction", "code_size_reduction", "simulation_speedup"))
            equal_work = (a["status"] == b["status"] == "PASS" and a["scope"] == b["scope"]
                          and a["scope"] is not None and a["operations"] == b["operations"]
                          and a["operations"] is not None and a["operations_unit"] == b["operations_unit"])
            if equal_work:
                for key, measure in (("instruction_count_reduction", "retired_instruction_count"),
                                     ("code_size_reduction", "static_code_size")):
                    ratio = divide(b[measure], a[measure])
                    metrics[key] = 100 * (1 - ratio) if ratio is not None else None
                metrics["simulation_speedup"] = divide(a["wall_clock_time"], b["wall_clock_time"])
            available = any(value is not None for value in metrics.values())
            comparisons.append(dict(baseline=baseline, candidate=candidate, simulator=simulator,
                                    status="PASS" if available else "NOT_COMPARED",
                                    reason=None if available else "Requires successful runs of equivalent work and scope",
                                    **metrics))
            if equal_work:
                b.setdefault("comparisons", []).append(dict(baseline=baseline, **metrics))
    for row in rows:
        if len(row.get("comparisons", ())) == 1:
            row.update({key: value for key, value in row["comparisons"][0].items() if key != "baseline"})
    return comparisons


class Profiler:
    timed_run = staticmethod(timed_run)

    def __init__(self, family, engine):
        self.family = family
        self.engine = engine
        self.reference = {}

    @staticmethod
    def add_arguments(parser):
        parser.description = __doc__
        parser.set_defaults(output_dir=Path(__file__).resolve().parent)
        parser.add_argument("--compare", action="append", nargs=2, default=[], metavar=("BASELINE", "CANDIDATE"),
                            help="Compare equivalent selected ELF names; overrides the default fixture pairs")
        parser.add_argument("--operations", action="append", default=[], type=operation_argument,
                            metavar="ELF_NAME=COUNT", help="Set useful operations per run; repeatable")
        parser.add_argument("--operations-unit", default="user_operation", help="Unit for explicit operation counts")
        parser.add_argument("--differential-reference", type=Path, metavar="JSON",
                            help="Compare guest exit and reports against a separate OpenRISC run")

    def configure(self, parser, args, plan, config_hash):
        names = {name for name, _, _ in plan}
        operation_names = dict(args.operations).keys()
        if len(operation_names) != len(args.operations) or not args.operations_unit.strip():
            parser.error("Use a nonempty operations unit and one --operations count per ELF")
        requested = operation_names | {name for pair in args.compare for name in pair}
        if requested - names:
            parser.error("Workload not selected: " + ", ".join(sorted(requested - names)))
        if args.differential_reference:
            path = args.differential_reference.expanduser().resolve()
            try:
                baseline_config, self.reference = reference_outcomes(json.loads(path.read_text(encoding="utf-8")))
                if baseline_config != config_hash:
                    raise ValueError("Simulator configuration fingerprint differs")
            except (OSError, ValueError, KeyError, TypeError, AttributeError) as error:
                parser.error(f"Cannot use differential reference {path}: {error}")

    @staticmethod
    def trace_base(base, folder):
        simulator, _, config = base
        traced_config = folder / "performance-sim.cfg"
        text = Path(config).read_text(encoding="utf-8")
        setting = 'mprof_file = "performance-memory.mprofile"'
        text = re.sub(r"(?m)^[ \t]*mprof_(?:file|fn)[ \t]*=.*$", "  " + setting, text)
        traced_config.write_text(f"section sim\n  {setting}\nend\n\n" + text, encoding="utf-8")
        return [simulator, "-f", traced_config, "--enable-mprofile"]

    def rows(self, report, args):
        operations = dict(args.operations)
        rows = []
        for item in report["benchmarks"]:
            for simulator in report["simulators"]:
                result = item.get("simulators", {}).get(simulator, {})
                work = operations.get(item["name"], item.get("operations"))
                unit = args.operations_unit if item["name"] in operations else item.get("operations_unit")
                row = dict.fromkeys(KEYS)
                if simulator == "or1ksim":
                    row.update(arch_metrics(item, result, self.engine["TRACE"]))
                guest_pass = None
                if result.get("guest_exit") is not None:
                    guest_pass = result["guest_exit"] == 0 and self.engine["FAIL_REPORT"] not in result.get("guest_reports", ())
                elif result.get("status") in ("FAIL", "TIMEOUT"):
                    guest_pass = False
                passed = result.get("status") == "PASS" and guest_pass is True
                retired = row["retired_instruction_count"]
                wall = result.get("host_median_seconds") if passed else None
                runs = result.get("repeats", ())
                cpu = [run["host_cpu_seconds"] for run in runs if run["status"] == "PASS" and "host_cpu_seconds" in run]
                rss = [run["peak_rss_mib"] for run in runs if run["status"] == "PASS" and "peak_rss_mib" in run]
                row.update(benchmark=item["name"], simulator=simulator, status=result.get("status", "NOT_RUN"),
                           scope=result.get("scope"), operations=work, operations_unit=unit,
                           coverage=item.get("fixture", {}).get("coverage"),
                           elf_sha256=item.get("elf_sha256"), elf_load_sha256=item.get("elf_load_sha256"),
                           guest_exit=result.get("guest_exit"), guest_reports=result.get("guest_reports"),
                           trace_status=result.get("trace_status"), error=result.get("error") or item.get("error"),
                           timing_quality=result.get("timing_quality"),
                           timed_runs=[{key: run.get(key) for key in ("status", "host_seconds",
                                        "host_cpu_seconds", "peak_rss_mib")} for run in runs],
                           static_code_size=item.get("static_region_bytes"),
                           dynamic_instruction_bytes=result.get("dynamic_instruction_bytes"),
                           instructions_per_operation=divide(retired, work) if passed else None,
                           operations_per_instruction=divide(work, retired) if passed else None,
                           wall_clock_time=wall, host_cpu_time=statistics.median(cpu) if passed and cpu else None,
                           peak_resident_set_size=max(rss) if passed and rss else None,
                           simulation_mips=divide(retired, wall * 1_000_000) if wall is not None else None,
                           useful_operations_per_second=divide(work, wall) if passed else None,
                           functional_pass_rate=None if guest_pass is None else 100 * int(guest_pass),
                           differential_mismatch_count=(differential(item, result, self.reference)
                               if simulator == "or1ksim" else item.get("differential", {}).get("mismatch_count")))
                rows.append(row)
        return rows

    def write(self, report, out, args):
        rows = self.rows(report, args)
        prefix = f"or1k-{FAMILY_PREFIX[self.family]}-"
        selected = {item["name"] for item in report["benchmarks"] if item["test_kind"] == "installed"}
        pairs = [(prefix + baseline, prefix + candidate) for baseline, candidate in DEFAULT_COMPARISONS
                 if {prefix + baseline, prefix + candidate} <= selected]
        comparisons = compare_rows(rows, args.compare or pairs)
        if not comparisons:
            comparisons = [dict(baseline=None, candidate=None, simulator=simulator,
                                status="NOT_COMPARED", reason="No default comparison pair selected")
                           for simulator in report["simulators"]]
        summaries = {}
        for simulator in report["simulators"]:
            rates = [row["functional_pass_rate"] for row in rows
                     if row["simulator"] == simulator and row["functional_pass_rate"] is not None]
            summaries[simulator] = dict(tests_evaluated=len(rates), tests_passed=rates.count(100),
                                       functional_pass_rate=statistics.mean(rates) if rates else None)
        paired = [item["differential"]["mismatch_count"] for item in report["benchmarks"]
                  if item.get("differential", {}).get("mismatch_count") is not None]
        mismatches = [row["differential_mismatch_count"] for row in rows
                      if row["simulator"] == "or1ksim" and row["differential_mismatch_count"] is not None]
        config = dict(report["config"],
                      differential_reference=str(args.differential_reference.expanduser().resolve())
                      if args.differential_reference else None)
        result = dict(schema_version=2, family=self.family, xlen=32, source_trace_directory=report["artifacts"],
                      config=config, metric_definitions=[
                          dict(priority=i, key=key, parameter=label, unit=unit)
                          for i, (key, label, unit) in enumerate(METRICS, 1)],
                      summary=dict(simulators=summaries,
                          paired_tests_compared=len(paired),
                          paired_mismatch_count=sum(paired) if paired else None,
                          differential_tests_compared=len(paired) if paired else len(mismatches),
                          differential_mismatch_count=sum(paired) if paired else
                          sum(mismatches) if mismatches else None),
                      notes=[
                          "Retired count is the supervisor model fetch count, corrected for observed synchronous faults when the full trace reconciles. The exit l.nop retires and is included in the model count.",
                          "Dynamic instruction bytes use supervisor trace records. The terminating l.nop can be absent from that trace.",
                          "Custom count includes dynamic attempts matching the validated fixture opcode and mask. Custom retirements are shown separately.",
                          "The native Or1ksim memory profiler supplies data accesses and byte widths for the supervisor and tensor agents; instruction fetches are excluded.",
                          "GPR, explicit SPR accesses (CSR metric), and branch counts cover the supervisor. GPR reads count decoded nonzero source operands; GPR writes use traced destinations and the implicit link register.",
                          "Exception events are supervisor vector entries plus the fetched agent trap in the tensor fixture. Timer and external interrupts are excluded.",
                          "Host wall and CPU medians and maximum RSS come from successful untraced runs. Timings include startup and the measurement launcher.",
                          "Work defaults to one installed test execution. Default comparisons use matching signed and unsigned wrapping arithmetic fixtures. Explicit comparisons require equivalent work and scope.",
                          "Functional pass rate uses guest success; a failed or timed-out invocation with no guest exit counts as a failure. Infrastructure errors are excluded.",
                          "Differential counts compare completed guest exit values and ordered reports for the same ELF image and simulator configuration. Trace-count regression references are separate.",
                          "Sail timings and guest outcome are measured directly. Its fetch trace does not provide retired instructions or the native Or1ksim hardware-event metrics.",
                          "The Sail differential column compares the paired Or1ksim run. The Or1ksim column compares the optional archived reference.",
                          "Null and NOT_AVAILABLE denote an unobserved or unsupported metric.",
                      ], comparisons=comparisons, tests=rows)
        basename = f"performance-or1k-{self.family}-tests"
        fields = ["benchmark", "simulator", "status", "scope", "operations", "operations_unit", *KEYS]
        compare_fields = ["baseline", "candidate", "simulator", "status", "reason",
                          "instruction_count_reduction", "code_size_reduction", "simulation_speedup"]
        with tempfile.TemporaryDirectory(prefix=f".{basename}-", dir=out) as tmp:
            staging = Path(tmp)
            (staging / f"{basename}.json").write_text(json.dumps(result, indent=2, allow_nan=False) + "\n",
                                                      encoding="utf-8")
            for suffix, columns, records in (("", fields, rows), ("-comparisons", compare_fields, comparisons)):
                with (staging / f"{basename}{suffix}.csv").open("w", encoding="utf-8", newline="") as stream:
                    writer = csv.DictWriter(stream, fieldnames=columns)
                    writer.writeheader()
                    writer.writerows({key: "NOT_AVAILABLE" if row.get(key) is None else row[key]
                                      for key in columns} for row in records)
            paths = tuple(out / file.name for file in sorted(staging.iterdir()))
            for path in paths:
                (staging / path.name).replace(path)
        return paths


def main(family):
    directory = Path(__file__).resolve().parent
    engine = runpy.run_path(str(directory / "report-or1k-tests.py"))
    extension = runpy.run_path(str(directory / "report-or1k-extension-tests.py"))
    return engine["main"](suite=extension["ExtensionSuite"](family), profiler=Profiler(family, engine))
