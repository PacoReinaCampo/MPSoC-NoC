#!/usr/bin/env python3
"""Configure OpenRISC extension tests for the shared ISA reporting engine."""
import argparse
import json
import re
import runpy
import struct
import subprocess
from pathlib import Path

FAMILIES = {"vector": "v", "matrix": "w", "tensor": "y"}
TEST_NAME = re.compile(r"or1k-l[vwy]-[a-z0-9_-]+")
SYMBOL = re.compile(r"^([a-f0-9]+)\s+.*\s\.text\s+[a-f0-9]+\s+test_insn$", re.M)


def opcode_at_symbol(elf, objdump, timeout):
    data = elf.read_bytes()
    if len(data) < 52 or data[:7] != b"\x7fELF\x01\x02\x01" or data[16:20] != b"\x00\x02\x00\x5c":
        raise ValueError("Expected a big-endian OpenRISC ELF32 executable")
    table = subprocess.run([str(objdump), "-t", str(elf)], capture_output=True, text=True,
                           timeout=timeout, check=True).stdout
    match = SYMBOL.search(table)
    if not match:
        raise ValueError("Cannot find the test_insn symbol in .text")
    address = int(match[1], 16)
    phoff = struct.unpack_from(">I", data, 28)[0]
    size, count = struct.unpack_from(">HH", data, 42)
    if size != 32 or phoff < 52 or phoff + size * count > len(data):
        raise ValueError("Invalid ELF program header table")
    for index in range(count):
        kind, offset, vaddr, _, filesz, _, flags, _ = struct.unpack_from(">8I", data, phoff + index * size)
        if kind == 1 and flags & 1 and vaddr <= address <= vaddr + filesz - 4:
            start = offset + address - vaddr
            if start + 4 <= len(data):
                return address, int.from_bytes(data[start:start + 4], "big")
    raise ValueError("test_insn does not point into executable ELF data")


class ExtensionSuite:
    def __init__(self, family):
        if family not in FAMILIES:
            raise ValueError(f"Unknown extension suite: {family}")
        self.family = family
        self.basename = f"report-or1k-{family}-tests"
        self.dirname = f"or1k-{family}-tests"
        self.instructions = {}
        self.manifest = {}

    def load(self, path):
        manifest = json.loads(path.read_text(encoding="utf-8"))
        instructions = manifest["instructions"]
        if (manifest["schema_version"] != 1 or manifest["family"] != self.family
                or manifest["xlen"] != 32 or not instructions
                or any(not TEST_NAME.fullmatch(name)
                       or not name.startswith("or1k-l" + FAMILIES[self.family] + "-")
                       or name != "or1k-" + item["mnemonic"].replace(".", "-")
                       or int(item["word"], 16) & int(item["mask"], 16) != int(item["match"], 16)
                       for name, item in instructions.items())):
            raise ValueError(f"Invalid extension manifest: {path}")
        self.manifest = manifest
        self.instructions = instructions

    def verify(self, elf, objdump, timeout):
        if not objdump:
            raise ValueError("OpenRISC objdump is unavailable")
        fixture = self.instructions[elf.name]
        address, word = opcode_at_symbol(elf, objdump, timeout)
        if word != int(fixture["word"], 16):
            raise ValueError(f"{elf.name}: expected {fixture['word']} at test_insn, found {word:#010x}")
        return dict(fixture, address=hex(address), encoding_check="PASS")

    def check_inventory(self, directory):
        files = {path.name for path in directory.iterdir() if path.is_file() and not path.name.endswith(".dump")}
        missing = self.instructions.keys() - files
        extra = files - self.instructions.keys()
        if missing or extra:
            errors = []
            if missing:
                errors.append("missing " + ", ".join(sorted(missing)))
            if extra:
                errors.append("unexpected " + ", ".join(sorted(extra)))
            raise ValueError(f"{directory}: " + "; ".join(errors))

    def write_reference(self, report, path):
        tests = {}
        for item in report["benchmarks"]:
            sim = item.get("simulators", {}).get("or1ksim", {})
            count = sim.get("region_trace_records")
            if item["test_kind"] == "installed" and item["status"] == "PASS" and count:
                tests[item["name"]] = dict(elf_sha256=item["elf_sha256"],
                    elf_load_sha256=item["elf_load_sha256"], expected_region_instructions=count)
        if not tests:
            raise ValueError("No successful installed test traces for the reference")
        reference = dict(schema_version=1, scope="elf_entry_to_guest_exit",
                         sim_config_sha256=report["config"]["sim_config_sha256"], tests=tests)
        with path.open("x", encoding="utf-8") as stream:
            json.dump(reference, stream, indent=2, sort_keys=True)
            stream.write("\n")


def main(family):
    implementation = Path(__file__).with_name("report-or1k-tests.py")
    return runpy.run_path(str(implementation))["main"](suite=ExtensionSuite(family))


def verify_build():
    parser = argparse.ArgumentParser(description="Verify staged OpenRISC ELF opcodes and fixture inventory.")
    parser.add_argument("family", choices=sorted(FAMILIES))
    parser.add_argument("stage", type=Path)
    parser.add_argument("objdump", type=Path)
    args = parser.parse_args()
    suite = ExtensionSuite(args.family)
    try:
        suite.load(args.stage / "manifest.json")
        directory = args.stage / "isa"
        suite.check_inventory(directory)
        for name in suite.instructions:
            suite.verify(directory / name, args.objdump, 10)
            if not (directory / (name + ".dump")).stat().st_size:
                raise ValueError(f"Empty disassembly: {name}")
    except (OSError, KeyError, TypeError, ValueError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(f"Verified {len(suite.instructions)} OpenRISC {args.family} ELF opcodes")


if __name__ == "__main__":
    verify_build()
