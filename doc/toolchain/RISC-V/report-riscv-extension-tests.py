#!/usr/bin/env python3
"""GreenCard suite configuration for the shared RISC-V ISA report."""
import argparse
import fnmatch
import json
import os
import re
import runpy
import subprocess
from pathlib import Path

FAMILIES = {'vector': 'v', 'matrix': 'w', 'tensor': 'y'}
SUITES = {'v': {'uv', 'uzvk'}, 'w': {'uxw', 'uxwk'}, 'y': {'uxy', 'uxyk'}}
SECTION = re.compile(
    r'^\s*\d+\s+(\.text(?:\.init)?)\s+([0-9a-f]+)\s+([0-9a-f]+)\s+'
    r'[0-9a-f]+\s+([0-9a-f]+)\s+'
)
SYMBOL = re.compile(
    r'^([0-9a-f]+)\s+.*\s(\.text(?:\.init)?)\s+[0-9a-f]+\s+(test_insn_\d+)$'
)


def catalogue_isa(xlen, family, instructions):
    base = f'rv{xlen}gcv' if family == 'v' else f'rv{xlen}gc_x{family}_x{family}k'
    extensions = {'zfh', 'zvfh', 'zvl256b', 'zicntr'}
    extensions.update('zv' + ext[5:] for test in instructions.values()
                      for variant in test['variants'] for ext in variant['extensions']
                      if ext.startswith(f'rv_z{family}'))
    return base + '_' + '_'.join(sorted(extensions))


def inspect_elf(binary, xlen, objdump, variants, timeout):
    data = binary.read_bytes()
    elf_class = 2 if xlen == 64 else 1
    if data[:7] != b'\x7fELF' + bytes((elf_class, 1, 1)) or data[16:20] != b'\x02\x00\xf3\x00':
        raise ValueError('Expected a little-endian RISC-V executable of the requested XLEN')
    table = subprocess.run([str(objdump), '-h', '-t', str(binary)], check=True,
                           capture_output=True, text=True, timeout=timeout).stdout

    sections = {}
    symbols = {}
    for line in table.splitlines():
        section = SECTION.match(line)
        if section:
            name, size, address, offset = section.groups()
            sections[name] = tuple(int(value, 16) for value in (size, address, offset))
        symbol = SYMBOL.fullmatch(line)
        if symbol:
            address, name, label = symbol.groups()
            symbols[label] = (name, int(address, 16))

    if len(symbols) != len(variants):
        raise ValueError(f'Found {len(symbols)} instruction labels, expected {len(variants)}')
    checked = []
    for index, variant in enumerate(variants):
        label = f'test_insn_{index}'
        section, address = symbols[label]
        length, begin, offset = sections[section]
        delta = address - begin
        size = variant['size']
        match, mask, word = (int(variant[key], 16) for key in ('match', 'mask', 'word'))
        start = offset + delta
        if (size not in (4, 6) or delta < 0 or delta + size > length or start + size > len(data)
                or word & mask != match or int.from_bytes(data[start:start + size], 'little') != word):
            raise ValueError(f'ELF opcode differs from the manifest at {label}')
        checked.append(dict(variant, address=hex(address)))
    if not binary.with_name(binary.name + '.dump').stat().st_size:
        raise ValueError('Empty disassembly')
    return checked


class ExtensionSuite:
    def __init__(self, family):
        self.family = family
        self.key = FAMILIES[family]
        self.basename = f'report-riscv-{family}-tests'
        self.instructions = {}
        self.metadata = None

    def add_arguments(self, parser):
        parser.add_argument('--xlen', type=int, choices=(32, 64), default=os.environ.get('XLEN', '64'))
        parser.add_argument('--objdump', type=Path, help='Override the opcode verification executable')
        parser.add_argument('--isa', dest='spike_isa', default=argparse.SUPPRESS,
                            help='Alias for --spike-isa')
        parser.add_argument('--test', action='append', default=[], metavar='PATTERN',
                            help='Restrict by catalogue mnemonic glob. Repeatable.')
        parser.add_argument('--jobs', type=int, default=os.environ.get('JOBS', '1'),
                            help='Number of independent tests to measure concurrently')
        parser.add_argument('--build-only', action='store_true', help='Validate ELF files without simulations')
        parser.set_defaults(output_dir=Path.cwd(), timeout=os.environ.get('TEST_TIMEOUT', 60))

    def configure(self, parser, args):
        if args.jobs < 1:
            parser.error('--jobs must be positive')
        if args.tests_dir is None:
            prefix = Path(os.environ.get('PREFIX', Path(args.riscv_root) / 'tests'))
            args.tests_dir = prefix / 'share' / f'riscv-{self.family}-tests' / 'isa'
        if args.spike is None and os.environ.get('SIM_PREFIX'):
            args.spike = Path(os.environ['SIM_PREFIX']) / 'bin' / 'spike'
        if args.sail is None and os.environ.get('SAIL_PREFIX'):
            args.sail = Path(os.environ['SAIL_PREFIX']) / 'bin' / 'sail_riscv_sim'
        if args.build_only and args.require_gdb_remote:
            parser.error('--build-only conflicts with --require-gdb-remote')
        if args.build_only:
            args.skip_spike = args.skip_sail = True
        if args.xlen == 32 and (args.elf or args.benchmarks):
            parser.error('Additional ELF files and application benchmarks require RV64')

    def inventory(self, directory, args):
        path = directory / f'manifest-rv{args.xlen}.json'
        manifest = json.loads(path.read_text(encoding='utf-8'))
        instructions = manifest['instructions']
        if (manifest['schema_version'] != 1 or manifest['family'] != self.key or not instructions
                or any(not re.fullmatch(r'[a-z][a-z0-9_]*', name)
                       or item['suite'] not in SUITES[self.key] or not item['variants']
                       for name, item in instructions.items())):
            raise ValueError(f'Invalid or mismatched test manifest: {path}')
        self.instructions = instructions
        self.metadata = dict(family=self.family, xlen=args.xlen, manifest=str(path),
                             catalogue_rows=manifest['rows'], catalogue_instructions=len(instructions))
        self.by_binary = {
            f'rv{args.xlen}{item["suite"]}-p-{name}': (name, item)
            for name, item in instructions.items()
        }
        patterns = [] if args.all_tests else args.test + args.test_pattern
        selected = []
        matched = set()
        for binary, (name, item) in sorted(self.by_binary.items()):
            filters = {pattern for pattern in ([] if args.all_tests else args.test)
                       if fnmatch.fnmatchcase(name, pattern)}
            binary_filters = {pattern for pattern in ([] if args.all_tests else args.test_pattern)
                              if fnmatch.fnmatchcase(binary, pattern)}
            if patterns and not (filters or binary_filters):
                continue
            matched.update(filters | binary_filters)
            selected.append(dict(path=binary, xlen=args.xlen, status='READY', error=None))
        return dict(directory=str(directory), patterns=patterns, selected=selected,
                    ignored=[], unmatched_patterns=sorted(set(patterns) - matched),
                    error=None if selected else 'No matching installed ISA test')

    def verify(self, elf, item, objdump, args):
        name, fixture = self.by_binary[elf.name]
        variants = fixture['variants']
        coverage = 'semantic' if all(variant['coverage'] == 'semantic' for variant in variants) else 'smoke'
        item['fixture'] = dict(mnemonic=name, coverage=coverage, variants=variants)
        try:
            if not objdump:
                raise ValueError('objdump is unavailable')
            item['fixture']['variants'] = inspect_elf(elf, args.xlen, objdump, variants, args.timeout)
            item['fixture']['encoding_check'] = 'PASS'
        except (OSError, KeyError, TypeError, ValueError, subprocess.SubprocessError) as error:
            item['fixture']['encoding_check'] = 'FAIL'
            item.update(status='ERROR', error=str(error))
            return False
        if args.build_only:
            item.update(status='PASS')
            return False
        if args.xlen == 32 and re.fullmatch(r'[vwy][ls][ou]x(?:seg[2-8])?ei64_[vwy]', name):
            item.update(status='SKIPPED', error='64-bit memory indices require RV64 in this profile')
            return False
        return True

    def spike_profile(self, args):
        return catalogue_isa(args.xlen, self.key, self.instructions), 'msu'

    def profile_elf(self, elf):
        if self.key == 'v':
            return elf
        # One mnemonic can have both algebra and crypto encodings. Use the
        # crypto profile for the complete W or Y case so both can execute.
        return elf.with_name(f'rv64ux{self.key}k-{elf.name.partition("-")[2]}')


def main(family):
    implementation = Path(__file__).with_name('report-riscv-tests.py')
    return runpy.run_path(str(implementation))['main'](suite=ExtensionSuite(family))
