#!/usr/bin/env python3
"""Measure architectural trace metrics and host simulator performance."""
import argparse
import csv
import json
import os
import re
import runpy
import signal
import statistics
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
SIMULATORS = ('spike', 'sail')
FAMILY_PREFIX = {'vector': 'v', 'matrix': 'w', 'tensor': 'y'}
DEFAULT_COMPARISON_OPERATIONS = ('add', 'and', 'or', 'xor', 'sll', 'srl', 'sra')
COMMIT = re.compile(r'^core\s+0:\s+\d+\s+0x([0-9a-f]+)\s+\(0x([0-9a-f]+)\)(.*)$', re.I)
ATTEMPT = re.compile(r'^core\s+0:\s+0x([0-9a-f]+)\s+\(0x[0-9a-f]+\)', re.I)
SPIKE_MEMORY = re.compile(r'\bmem\s+0x([0-9a-f]+)(?:\s+0x([0-9a-f]+))?', re.I)
SPIKE_TRAP = re.compile(r'^core\s+0:\s+exception\s+(\S+)', re.I)
SPIKE_VTYPE = re.compile(r'\bc3105_vtype\s+0x([0-9a-f]+)', re.I)
SPIKE_SEW = re.compile(r'\be(\d+)\s+m')
SAIL_EVENT = re.compile(r'^\s*\[\s*\d+\]\s+\[[A-Z]+\]:\s*(0x[0-9a-f]+)\s+\((0x[0-9a-f]+)\)', re.I)
SAIL_MEMORY = re.compile(r'^mem\[([RW]+),\s*0x([0-9a-f]+)\]\s*(->|<-)\s*0x([0-9a-f]+)\s*$', re.I)
SAIL_WRITE = re.compile(r'^(?:x(?:[1-9]|[12]\d|3[01])|ra|sp|gp|tp|fp|[ats]\d+)\s*<-')
SAIL_CSR = re.compile(r'^CSR \S+ \(0x[0-9a-f]+\) (?:->|<-)', re.I)
GNU_TIME = Path('/usr/bin/time')
FP_SOURCE_SUFFIXES = ('_vf', '_wf', '_yf', '_s_f', '_v_f', '_w_f', '_y_f', '_vfm', '_wfm', '_yfm')
ANSI = re.compile(r'\x1b\[[0-9;]*m')
TRACE_KEYS = ('memory_read_count', 'memory_write_count', 'memory_bytes_read', 'memory_bytes_written',
              'gpr_read_count', 'gpr_write_count', 'csr_access_count', 'branch_count')


def divide(numerator, denominator):
    return numerator / denominator if numerator is not None and denominator else None


def timed_run(command, log, timeout):
    """Measure host CPU time with wait4 and target RSS with a small native launcher."""
    command = list(map(str, command))
    stdout, stderr = log.with_suffix('.stdout'), log.with_suffix('.stderr')
    rss_file = log.with_suffix('.rss')
    wrapped = GNU_TIME.is_file() and os.access(GNU_TIME, os.X_OK)
    invocation = [str(GNU_TIME), '-q', '-f', '%M', '-o', str(rss_file), '--', *command] if wrapped else command
    start = time.perf_counter()
    result = dict(command=command, stdout=str(stdout), stderr=str(stderr),
                  status='ERROR', returncode=None, error=None)
    with stdout.open('wb') as out, stderr.open('wb') as err:
        try:
            child = subprocess.Popen(invocation, stdout=out, stderr=err, start_new_session=True)
        except OSError as error:
            return dict(result, error=str(error), host_seconds=time.perf_counter() - start)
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
    # The Python process's high-water mark may be inherited across fork/exec.
    # GNU time, launched as a small native process, samples its simulator child.
    if wrapped and child.returncode == 0 and rss_file.is_file():
        rss = rss_file.read_text().strip()
        if rss.isdecimal() and int(rss) > 0:
            result['peak_rss_mib'] = int(rss) / 1024
    if expired:
        return dict(result, status='TIMEOUT', error='Process exceeded timeout')
    if child.returncode:
        return dict(result, status='FAIL', error=f'Process exited with status {child.returncode}')
    return dict(result, status='PASS')


def instruction_size(word):
    if word & 3 != 3:
        return 2
    if word & 31 != 31:
        return 4
    if word & 63 == 31:
        return 6
    if word & 127 == 63:
        return 8
    return None


def compressed_sources(word, xlen):
    quad, funct = word & 3, word >> 13
    short = ((word >> 7) & 7) + 8
    full = (word >> 7) & 31
    rs2 = (word >> 2) & 31
    if quad == 0:
        if funct == 0:
            return (2,)
        if funct in (1, 2, 3, 5, 6, 7):
            return (short, ((word >> 2) & 7) + 8) if funct == 6 or funct == 7 and xlen == 64 else (short,)
    if quad == 1:
        if funct in (0, 1):
            return (full,) if funct == 0 or xlen == 64 else ()
        if funct in (2, 5):
            return ()
        if funct == 3:
            return (2,) if full == 2 else ()
        if funct == 4:
            return (short, ((word >> 2) & 7) + 8) if (word >> 10) & 3 == 3 else (short,)
        if funct in (6, 7):
            return (short,)
    if quad == 2:
        if funct == 0:
            return (full,)
        if funct in (1, 2, 3, 5, 6, 7):
            return (2, rs2) if funct == 6 or funct == 7 and xlen == 64 else (2,)
        if funct == 4:
            if rs2 == 0:
                return (full,)
            return (full, rs2) if word & (1 << 12) else (rs2,)
    return None


def gpr_sources(word, xlen, fixture, family):
    rs1, rs2 = (word >> 15) & 31, (word >> 20) & 31
    if fixture is not None:
        registers = {'rs1': rs1, 'rs2': rs2, 'rs3': (word >> 27) & 31}
        fp_source = fixture['mnemonic'].endswith(FP_SOURCE_SUFFIXES)
        return tuple(registers[field] for field in fixture['fields']
                     if field in registers and not (field == 'rs1' and fp_source))
    size = instruction_size(word)
    if size == 2:
        return compressed_sources(word, xlen)
    if size != 4:
        return None
    opcode, funct = word & 127, (word >> 12) & 7
    if opcode in (0x03, 0x07, 0x13, 0x1b, 0x67):
        if opcode == 0x07 and funct in (0, 5, 6, 7) and (word >> 26) & 3 == 2:
            return rs1, rs2
        return (rs1,)
    if opcode in (0x23, 0x33, 0x3b, 0x63):
        return rs1, rs2
    if opcode == 0x2f:
        return (rs1,) if word >> 27 == 2 else (rs1, rs2)
    if opcode == 0x27:
        return (rs1, rs2) if funct in (0, 5, 6, 7) and (word >> 26) & 3 == 2 else (rs1,)
    if opcode in (0x0f, 0x17, 0x37, 0x6f, 0x43, 0x47, 0x4b, 0x4f):
        return ()
    if opcode == 0x53:
        return (rs1,) if word >> 25 in (0x68, 0x69, 0x6a, 0x6b, 0x78, 0x79, 0x7a, 0x7b) else ()
    if opcode == 0x73:
        if funct == 0:
            return (rs1, rs2) if word >> 25 == 0x09 else ()
        return (rs1,) if funct in (1, 2, 3) else ()
    if opcode == 0x57 or (family == 'matrix' and opcode == 0x0b) or (family == 'tensor' and opcode == 0x2b):
        if funct == 7:
            if word >> 30 == 3:
                return ()
            return (rs1, rs2) if word >> 25 == 0x40 else (rs1,)
        return (rs1,) if funct in (4, 6) else ()
    return None


def explicit_csr_accesses(word):
    if instruction_size(word) != 4 or word & 127 != 0x73:
        return 0
    funct, rd, rs1 = (word >> 12) & 7, (word >> 7) & 31, (word >> 15) & 31
    if funct in (1, 5):
        return 1 + int(rd != 0)
    if funct in (2, 3, 6, 7):
        return 1 + int(rs1 != 0)
    return 0


def is_branch(word, xlen):
    size = instruction_size(word)
    if size == 4:
        return word & 127 in (0x63, 0x67, 0x6f)
    if size == 2:
        quad, funct = word & 3, word >> 13
        if quad == 1:
            return funct in (5, 6, 7) or (funct == 1 and xlen == 32)
        return quad == 2 and funct == 4 and (word >> 2) & 31 == 0 and (word >> 7) & 31 != 0
    return False


def spike_read_width(word, sew, xlen, fixture):
    size = instruction_size(word)
    if size == 2:
        if word & 3 in (0, 2):
            return {1: 8, 2: 4, 3: xlen // 8}.get(word >> 13)
        return None
    opcode, funct = word & 127, (word >> 12) & 7
    if opcode == 0x03 and funct <= 6:
        return 1 << (funct & 3)
    if opcode == 0x2f and funct <= 4:
        return 1 << funct
    if opcode == 0x07:
        if fixture:
            tile = re.fullmatch(r'[vwy]tle(8|16|32|64)', fixture.get('mnemonic', ''))
            if tile:
                return int(tile[1]) // 8
        if funct in (1, 2, 3, 4):
            return 1 << funct
        if (word >> 26) & 3 in (1, 3):
            return sew // 8 if sew else None
        return {0: 1, 5: 2, 6: 4, 7: 8}.get(funct)
    return None


def trace_accesses(result, item, symbols, entry, family, exception_trace):
    """Use the same begin/end and HTIF boundary as the shared report."""
    sim = result['simulator']
    begin = symbols.get('benchmark_begin', entry)
    ends = {value for name, value in symbols.items() if name == 'benchmark_end'
            or re.fullmatch(r'benchmark_end_\d+', name)}
    targets = {(int(v['address'], 16), int(v['word'], 16)): dict(v, mnemonic=item['fixture']['mnemonic'])
               for v in item.get('fixture', {}).get('variants', ()) if 'address' in v}
    trace = result.get('trace_run', {})
    files = [trace.get('stderr')] if sim == 'spike' else [trace.get('stdout'), trace.get('stderr')]
    paths = [Path(path) for path in files if path]
    counts = Counter()
    unknown = set()
    active = seen = stop = False
    pc_hint = None
    sew = None
    records = 0
    xlen = item.get('xlen', 64)
    tohost = symbols.get('tohost')

    for path in paths:
        if stop:
            break
        with path.open(errors='replace') as stream:
            for raw in stream:
                line = ANSI.sub('', raw).strip()
                if sim == 'spike':
                    attempted = ATTEMPT.match(line)
                    if attempted:
                        pc_hint = int(attempted[1], 16)
                    trap = SPIKE_TRAP.match(line)
                    if trap and (active or pc_hint == begin) and pc_hint not in ends and 'interrupt' not in trap[1]:
                        counts['exception_count'] += 1
                    event = COMMIT.match(line)
                else:
                    if active and line.startswith('trapping from ') and 'interrupt' not in line.lower():
                        counts['exception_count'] += 1
                    event = SAIL_EVENT.match(line)

                if event:
                    pc, word = int(event[1], 16), int(event[2], 16)
                    if not active and pc != begin:
                        # Spike may establish the SEW during pre-region setup.
                        if sim == 'spike':
                            vtype = SPIKE_VTYPE.search(event[3])
                            if vtype:
                                sew = 8 << ((int(vtype[1], 16) >> 3) & 7)
                        continue
                    if pc in ends:
                        stop = True
                        break
                    active = seen = True
                    fixture = targets.get((pc, word))
                    memory = list(SPIKE_MEMORY.finditer(event[3])) if sim == 'spike' else ()
                    exiting = any(tohost == int(access[1], 16) and access[2] is not None
                                  and int(access[2], 16) & 1 and int(access[2], 16) >> 48 == 0
                                  for access in memory)
                    if exiting and ends:
                        stop = True
                        break
                    records += 1
                    counts['custom_instruction_count'] += int(fixture is not None)
                    sources = gpr_sources(word, xlen, fixture, family)
                    if sources is None:
                        unknown.add('gpr_read_count')
                    else:
                        counts['gpr_read_count'] += sum(register != 0 for register in sources)
                    counts['csr_access_count'] += explicit_csr_accesses(word)
                    counts['branch_count'] += is_branch(word, xlen)
                    if sim == 'spike':
                        counts['gpr_write_count'] += len(re.findall(r'\bx(?:[1-9]\d*)\s+0x', event[3]))
                        vector_width = SPIKE_SEW.search(event[3])
                        read_size = spike_read_width(word, int(vector_width[1]) if vector_width else sew, xlen, fixture)
                        for access in memory:
                            if access[2] is not None:
                                counts['memory_write_count'] += 1
                                counts['memory_bytes_written'] += len(access[2]) // 2
                            else:
                                counts['memory_read_count'] += 1
                                if read_size is None:
                                    unknown.add('memory_bytes_read')
                                else:
                                    counts['memory_bytes_read'] += read_size
                        vtype = SPIKE_VTYPE.search(event[3])
                        if vtype:
                            sew = 8 << ((int(vtype[1], 16) >> 3) & 7)
                    if exiting:
                        stop = True
                        break
                elif sim == 'sail' and active:
                    access = SAIL_MEMORY.match(line)
                    if access:
                        direction = 'read' if access[3] == '->' else 'write'
                        counts[f'memory_{direction}_count'] += 1
                        key = 'memory_bytes_read' if direction == 'read' else 'memory_bytes_written'
                        counts[key] += len(access[4]) // 2
                        if direction == 'write' and int(access[2], 16) == tohost:
                            value = int(access[4], 16)
                            if value & 1 and value >> 48 == 0:
                                stop = True
                                break
                    elif SAIL_WRITE.match(line):
                        counts['gpr_write_count'] += 1
                    elif SAIL_CSR.match(line):
                        counts['model_csr_trace_events'] += 1

    complete = seen and records == result.get('region_trace_records') and result.get('trace_status') == 'PASS'
    measured = {key: counts[key] if complete and key not in unknown else None for key in TRACE_KEYS}
    measured['custom_instruction_count'] = counts['custom_instruction_count'] if complete and targets else None
    measured['exception_count'] = counts['exception_count'] if seen and (complete or stop) and exception_trace else None
    if sim == 'sail' and complete and '--trace-csr' in trace['command']:
        measured['model_csr_trace_events'] = counts['model_csr_trace_events']
    return measured


def functional_result(result):
    if result.get('result_check') in ('PASS', 'FAIL'):
        return result['result_check'] == 'PASS'
    if result.get('status') in ('PASS', 'FAIL', 'TIMEOUT'):
        return result['status'] == 'PASS'
    return None


def differential_result(sims, installed):
    left, right = (sims.get(sim, {}) for sim in SIMULATORS)
    allowed = {'PASS', 'FAIL'}
    if not all(result.get('status') in allowed for result in (left, right)):
        return None
    if installed:
        if not all(result.get('htif_exit_observed') for result in (left, right)):
            return None
        if left['htif_exit_value'] != right['htif_exit_value']:
            return 1
    elif left['status'] != right['status']:
        return 1
    if all(result.get('result_bytes') is not None for result in (left, right)):
        return int(left['result_bytes'] != right['result_bytes'])
    return 0


def compare_rows(rows, pairs):
    by_name = {(row['benchmark'], row['simulator']): row for row in rows}
    comparisons = []
    for baseline, candidate in pairs:
        for simulator in SIMULATORS:
            a, b = (by_name.get((name, simulator), {}) for name in (baseline, candidate))
            metrics = dict.fromkeys(('instruction_count_reduction', 'code_size_reduction', 'simulation_speedup'))
            compatible = (a.get('status') == b.get('status') == 'PASS'
                          and a.get('scope') == b.get('scope') and a.get('scope') in
                          ('benchmark_region', 'elf_entry_to_htif_exit')
                          and a.get('operations') == b.get('operations') and a.get('operations') is not None
                          and a.get('operations_unit') == b.get('operations_unit'))
            if compatible:
                for key, measure in (('instruction_count_reduction', 'retired_instruction_count'),
                                     ('code_size_reduction', 'static_code_size')):
                    ratio = divide(b[measure], a[measure])
                    metrics[key] = 100 * (1 - ratio) if ratio is not None else None
                metrics['simulation_speedup'] = divide(a['wall_clock_time'], b['wall_clock_time'])
            available = any(value is not None for value in metrics.values())
            comparisons.append(dict(baseline=baseline, candidate=candidate, simulator=simulator,
                                    status='PASS' if available else 'NOT_COMPARED',
                                    reason=None if available else 'Requires successful runs of equivalent work and scope',
                                    **metrics))
            if compatible:
                b.setdefault('comparisons', []).append(dict(baseline=baseline, **metrics))
    for row in rows:
        if len(row.get('comparisons', ())) == 1:
            row.update({key: value for key, value in row['comparisons'][0].items() if key != 'baseline'})
    return comparisons


def operation_argument(value):
    name, separator, count = value.rpartition('=')
    if not separator or not name or not re.fullmatch(r'[1-9][0-9]*', count):
        raise argparse.ArgumentTypeError('Expected ELF_NAME=POSITIVE_INTEGER')
    return name, int(count)


class Profiler:
    timed_run = staticmethod(timed_run)

    def __init__(self, family, engine):
        self.family = family
        self.engine = engine

    @staticmethod
    def sail_flags(help_text):
        return tuple(flag for flag in ('--trace-csr', '--trace-exception', '--trace-interrupt')
                     if flag in help_text)

    def rows(self, report, args):
        operations = dict(args.operations)
        rows = []
        for item in report['benchmarks']:
            sims = item.get('simulators', {})
            mismatch = differential_result(sims, item.get('test_kind') == 'installed')
            source = item.get('inspection', {}).get('nm', {})
            symbols = self.engine['read_symbols'](Path(source['stdout']).read_text()) if source.get('status') == 'PASS' else {}
            entry = symbols.get('_start')
            if item.get('elf_sha256') and 'benchmark_begin' not in symbols:
                with Path(item['elf']).open('rb') as binary:
                    header = binary.read(32)
                entry = int.from_bytes(header[24:28 if header[4] == 1 else 32], 'little')
            declared = operations.get(item['name'])
            work = declared if declared is not None else item.get('operations')
            unit = args.operations_unit if declared is not None else item.get('operations_unit')

            for sim in SIMULATORS:
                result = sims.get(sim, {})
                passed = functional_result(result)
                successful = result.get('trace_status') == 'PASS'
                retired = result.get('counter_region_retired') if successful else None
                runs = [run for run in result.get('runs', ()) if run['status'] == 'PASS']
                good = result.get('status') == 'PASS' and passed is True
                wall = result.get('host_median_seconds') if good else None
                cpu = [run['host_cpu_seconds'] for run in runs if 'host_cpu_seconds' in run]
                rss = [run['peak_rss_mib'] for run in runs if 'peak_rss_mib' in run]
                static_size = item.get('inspection', {}).get('executable_section_bytes')
                row = dict.fromkeys(KEYS)
                status = result.get('status', item['status'])
                row.update(benchmark=item['name'], simulator=sim, status=status,
                           error=result.get('error') or result.get('reason') or item.get('error'),
                           timing_quality=result.get('timing_quality'),
                           timed_runs=[{key: run.get(key) for key in
                                        ('status', 'host_seconds', 'host_cpu_seconds', 'peak_rss_mib')}
                                       for run in result.get('runs', ())],
                           scope=result.get('scope'), operations=work, operations_unit=unit,
                           functional_pass_rate=None if passed is None else 100 * int(passed),
                           differential_mismatch_count=mismatch, static_code_size=static_size,
                           retired_instruction_count=retired,
                           retired_count_source='minstret' if retired is not None else None,
                           dynamic_instruction_bytes=result.get('dynamic_instruction_bytes') if successful else None,
                           instructions_per_operation=divide(retired, work) if good else None,
                           operations_per_instruction=divide(work, retired) if good else None,
                           wall_clock_time=wall, host_cpu_time=statistics.median(cpu) if good and cpu else None,
                           peak_resident_set_size=max(rss) if good and rss else None,
                           useful_operations_per_second=divide(work, wall) if good else None,
                           simulation_mips=divide(retired, wall * 1_000_000) if wall is not None else None)
                if result.get('trace_run') and (symbols or entry is not None):
                    exception_trace = sim == 'spike' or '--trace-exception' in result['trace_run']['command']
                    row.update(trace_accesses(dict(result, simulator=sim), item, symbols, entry,
                                              self.family, exception_trace))
                rows.append(row)
        return rows

    def write(self, report, out, args):
        selected = {item['name'] for item in report['benchmarks']}
        unknown = dict(args.operations).keys() - selected
        if unknown:
            raise SystemExit('Unknown --operations workload(s): ' + ', '.join(sorted(unknown)))
        rows = self.rows(report, args)
        prefix = FAMILY_PREFIX[self.family]
        names = {item['name'].split('-p-', 1)[1]: item['name']
                 for item in report['benchmarks'] if item['test_kind'] == 'installed'
                 and '-p-' in item['name']}
        fixture_pairs = [(f'{prefix}{op}_{prefix}x', f'{prefix}{op}_{prefix}i')
                         for op in DEFAULT_COMPARISON_OPERATIONS]
        pairs = [(names[baseline], names[candidate]) for baseline, candidate in fixture_pairs
                 if baseline in names and candidate in names]
        comparisons = compare_rows(rows, args.compare or pairs)
        if not comparisons:
            comparisons = [dict(baseline=None, candidate=None, simulator=simulator,
                                status='NOT_COMPARED', reason='No default comparison pair selected',
                                instruction_count_reduction=None, code_size_reduction=None, simulation_speedup=None)
                           for simulator in SIMULATORS]
        by_simulator = {}
        for sim in SIMULATORS:
            rates = [row['functional_pass_rate'] for row in rows
                     if row['simulator'] == sim and row['functional_pass_rate'] is not None]
            by_simulator[sim] = dict(tests_evaluated=len(rates), tests_passed=rates.count(100),
                                     functional_pass_rate=statistics.mean(rates) if rates else None)
        mismatches = [row['differential_mismatch_count'] for row in rows
                      if row['simulator'] == 'spike' and row['differential_mismatch_count'] is not None]
        result = dict(schema_version=1, family=self.family, xlen=args.xlen, source_trace_directory=report['artifacts'],
                      config=report['config'], metric_definitions=[
                          dict(priority=priority, key=key, parameter=label, unit=unit)
                          for priority, (key, label, unit) in enumerate(METRICS, 1)],
                      summary=dict(simulators=by_simulator, differential_tests_compared=len(mismatches),
                                   differential_mismatch_count=sum(mismatches) if mismatches else None),
                      notes=[
                          'Guest counts use the benchmark region or the complete ELF/HTIF scope. Static code size is the sum of ELF executable sections.',
                          'Custom count is the number of dynamic occurrences at catalogue fixture symbols, including standard vector fixtures.',
                          'GPR reads count decoded nonzero GPR source operands; writes count traced nonzero GPR destinations.',
                          'CSR accesses count explicit CSR reads and writes. Sail model CSR events are also shown separately when available.',
                          'Data-memory counts exclude instruction fetch. Spike read widths are decoded when known; Sail widths are taken from traced values.',
                          'Branches include conditional branches and direct and indirect jumps. Exception counts exclude interrupts.',
                          'Wall and CPU times are medians of untraced successful invocations, including startup and the host measurement launcher. RSS is the maximum simulator RSS across those repeats.',
                          'Simulation MIPS divides region retirements by host wall time. Useful work defaults to the report operation count, normally one ISA test execution.',
                          'Default comparisons use scalar-register and immediate forms of the same fixture. Explicit comparisons require equivalent work and scope on the same simulator.',
                          'Differential mismatches compare HTIF exit values and any available result bytes. The summary counts each distinct test once.',
                          'Null and NOT_AVAILABLE denote an unobserved or unsupported measure. Missing measures are excluded from summary denominators.',
                      ], comparisons=comparisons, tests=rows)
        basename = f'performance-riscv-{self.family}-tests'
        fields = ['benchmark', 'simulator', 'status', 'scope', 'operations', 'operations_unit', *KEYS]
        with tempfile.TemporaryDirectory(prefix=f'.{basename}-', dir=out) as tmp:
            json_file = Path(tmp) / f'{basename}.json'
            csv_file = Path(tmp) / f'{basename}.csv'
            json_file.write_text(json.dumps(result, indent=2, allow_nan=False) + '\n', encoding='utf-8')
            with csv_file.open('w', encoding='utf-8', newline='') as stream:
                writer = csv.DictWriter(stream, fieldnames=fields)
                writer.writeheader()
                for row in rows:
                    writer.writerow({key: 'NOT_AVAILABLE' if row.get(key) is None else row[key] for key in fields})
            compare_file = Path(tmp) / f'{basename}-comparisons.csv'
            with compare_file.open('w', newline='', encoding='utf-8') as stream:
                writer = csv.DictWriter(stream, fieldnames=['baseline', 'candidate', 'simulator', 'status',
                    'reason', 'instruction_count_reduction', 'code_size_reduction', 'simulation_speedup'])
                writer.writeheader()
                writer.writerows({k: 'NOT_AVAILABLE' if v is None else v for k, v in row.items()}
                                 for row in comparisons)
            paths = tuple(out / file.name for file in sorted(Path(tmp).iterdir()))
            for path in paths:
                (Path(tmp) / path.name).replace(path)
        return paths


def main(family):
    directory = Path(__file__).resolve().parent
    engine = runpy.run_path(str(directory / 'report-riscv-tests.py'))
    extension = runpy.run_path(str(directory / 'report-riscv-extension-tests.py'))

    class PerformanceSuite(extension['ExtensionSuite']):
        def add_arguments(self, parser):
            super().add_arguments(parser)
            parser.description = __doc__
            parser.set_defaults(output_dir=directory)
            parser.add_argument('--operations', action='append', default=[], type=operation_argument,
                                metavar='ELF_NAME=COUNT', help='Override the useful work per execution. Repeatable.')
            parser.add_argument('--operations-unit', default='user_operation',
                                help='Unit applied to all explicit --operations counts')

        def configure(self, parser, args):
            super().configure(parser, args)
            if len(dict(args.operations)) != len(args.operations):
                parser.error('Use at most one --operations count per ELF')
            if not args.operations_unit.strip():
                parser.error('--operations-unit must not be empty')

    return engine['main'](suite=PerformanceSuite(family), profiler=Profiler(family, engine))
