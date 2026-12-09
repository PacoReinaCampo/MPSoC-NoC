#!/usr/bin/env python3
"""RISC-V ISA performance report for the split /opt/riscv toolchain.

Python 3.8+; standard library only. No target libc, GDB Python, or GDB
internal simulator required. All timing is host/model timing, not hardware.
"""
import argparse
import csv
import datetime as dt
import functools
import fnmatch
import hashlib
import json
import os
import platform
import re
import shutil
import socket
import statistics
import subprocess
import sys
import tempfile
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from unittest.mock import patch

TARGET = 'riscv64-unknown-elf'
SPIKE_ISA_EXTENSIONS = ('ziccid_zfh_zicboz_svnapot_zicntr_zba_zbb_zbkb_zbkx_zbc_'
                        'zbs_zicond_zicclsm_zacas_zabha_zalasr')
# Match the profiles in simulate-riscv-tests.sh and the riscv-tests Makefiles.
SPIKE_SUITE_ISAS = {
    'me': ('e', 'm'), 'uq': ('gqc', 'msu'), 'uv': ('gcv', 'msu'),
    'mxx': ('gc_xx', 'msu'), 'uxn': ('gc_xn', 'mu'), 'uxu': ('gc_xu', 'mu'),
    'uxt': ('gc_xt', 'msu'), 'uxw': ('gc_xw', 'msu'), 'uxy': ('gc_xy', 'msu'),
    'uxwk': ('gc_xwk', 'msu'), 'uxyk': ('gc_xyk', 'msu'),
    'uzabhlrsc': ('gc_zabhlrsc', 'msu'), 'uzibi': ('gc_zibi', 'msu'),
    'uzilx': ('gc_zilx', 'msu'), 'uzbp': ('gcb_zbp', 'msu'),
    'uzknh': ('gc_zknh', 'msu'), 'uzkne': ('gc_zkne', 'msu'),
    'uzvkned': ('gcv_zvkned', 'msu'),
}
# ISA tests with counters use the runtime profiles of the corresponding ISA tests.
COUNTER_ISA_PROFILES = {
    'v': 'rv64uv-p-segment', 'w': 'rv64uxw-p-segment', 'y': 'rv64uxy-p-segment',
    'd': 'rv64ud-p-fadd', 'f': 'rv64uf-p-fadd', 'q': 'rv64uq-p-fadd',
    'b': 'rv64uzbb-p-clz', 'n': 'rv64uxn-p-uret', 'p': 'rv64up-p-padd_b_no_carry',
    't': 'rv64uxt-p-transaction', 'h': 'hypervisor-p-2-stage_translation',
    's': 'rv64si-p-scall', 'u': 'rv64uxu-p-utrapret', 'x': 'rv64mxx-p-mtrapret',
    'vk': 'rv64uzvkned-p-vaesz', 'wk': 'rv64uxwk-p-vaesz',
    'xk': 'rv64uzkne-p-aes64es', 'yk': 'rv64uxyk-p-vaesz',
}
MASK64 = (1 << 64) - 1
SPIKE_COMMIT = re.compile(r'^\s*core\s+(\d+):\s+(\d+)\s+(0x[0-9a-f]+)\s+\((0x[0-9a-f]+)\)(.*)$', re.I)
SAIL_EVENT = re.compile(r'^\s*\[\s*\d+\]\s+\[[A-Z]+\]:\s*(0x[0-9a-f]+)\s+\((0x[0-9a-f]+)\)(.*)$', re.I)
SPIKE_GPR = re.compile(r'\bx\s*(\d+)\s+(0x[0-9a-f]+)', re.I)
SAIL_GPR = re.compile(r'\bx\s*(\d+)\s*<-\s*(0x[0-9a-f]+)', re.I)
ANSI = re.compile(r'\x1b\[[0-9;]*m')
def sha256(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda: f.read(1048576), b''):
            h.update(block)
    return h.hexdigest()


@functools.lru_cache(maxsize=None)
def reference_file_hash(path):
    return sha256(Path(path))


def isa_reference_profile(command):
    """Identify a simulator and its effective arguments independently of log paths."""
    arguments = []
    options = iter(command[1:])
    for option in options:
        name, sep, value = option.partition('=')
        if name in ('--config','--config-override'):
            path = value if sep else next(options, '')
            arguments.extend((name,'sha256:'+reference_file_hash(path)))
        else:
            arguments.append(option)
    profile = dict(simulator_sha256=reference_file_hash(command[0]),arguments=arguments)
    key = hashlib.sha256(json.dumps(profile,sort_keys=True).encode()).hexdigest()
    return key, profile


def load_isa_reference(path, required):
    try:
        reference = json.loads(path.read_text(encoding='utf-8'))
    except FileNotFoundError:
        if required:
            raise
        return {}
    if (not isinstance(reference,dict) or reference.get('schema_version')!=1
            or not isinstance(reference.get('tests'),dict)):
        raise ValueError('Unsupported ISA reference format')
    return reference


def apply_isa_reference(reference, item, sim, result, key):
    entries = reference.get('tests',{})
    complete = (result.get('trace_status')=='PASS' and result.get('scope')=='benchmark_region'
                and result.get('region_trace_records') is not None)
    for label, reason in ((item['name'],'TEST_NOT_IN_REFERENCE'),
                          (item['elf_sha256'],'ELF_SHA256_MISMATCH'),
                          (sim,'SIMULATOR_NOT_IN_REFERENCE')):
        entries = entries.get(label)
        if not isinstance(entries,dict):
            result['isa_reference_status'] = reason if reference else 'MANIFEST_MISSING'
            if complete:
                result['trace_count_check'] = 'NO_REFERENCE'
            return
    expected = entries.get(key)
    if type(expected) is not int or expected<0:
        result['isa_reference_status'] = 'PROFILE_NOT_IN_REFERENCE'
        if complete:
            result['trace_count_check'] = 'NO_REFERENCE'
        return
    result['isa_reference_status'] = 'MATCH'
    result['expected_region_instructions'] = expected
    if complete:
        count = result['region_trace_records']
        result['trace_count_check'] = 'PASS' if count==expected else 'FAIL'
        if count!=expected:
            if not result.get('error'):
                result['error'] = 'Expected %d region trace records, observed %d' % (expected,count)
                result['failure_stage'] = 'TRACE_COUNT'


def make_isa_reference(report):
    profiles, tests = {}, {}
    for test in report['benchmarks']:
        if test['test_kind']!='installed':
            continue
        for sim, result in test.get('simulators',{}).items():
            count = result.get('region_trace_records')
            if (result['status']!='PASS' or result.get('trace_status')!='PASS'
                    or result.get('scope')!='benchmark_region' or result.get('htif_exit_value')!=1
                    or result.get('trace_count_check')=='FAIL' or result.get('counter_check')=='FAIL'
                    or count is None or 'isa_reference_profile' not in result):
                continue
            key = result['isa_reference_profile']
            profiles[key] = report['isa_reference_profiles'][key]
            tests.setdefault(test['name'],{}).setdefault(test['elf_sha256'],{}).setdefault(sim,{})[key] = count
    return dict(schema_version=1, source_created_utc=report['created_utc'], profiles=profiles, tests=tests)


def run(cmd, log, timeout, stdin=None):
    """Store commands and logs, with bounded process execution."""
    cmd = [str(x) for x in cmd]
    log = Path(log)
    log.parent.mkdir(parents=True, exist_ok=True)
    out = log.with_suffix(log.suffix + '.stdout')
    err = log.with_suffix(log.suffix + '.stderr')
    start = time.perf_counter()
    status, rc, error = 'PASS', None, None
    with out.open('wb') as fo, err.open('wb') as fe:
        try:
            p = subprocess.run(cmd, stdout=fo, stderr=fe, input=stdin,
                               timeout=timeout, check=False)
            rc = p.returncode
            if rc != 0:
                status = 'FAIL'
                error = 'Process exited with status %s' % rc
        except subprocess.TimeoutExpired:
            status, error = 'TIMEOUT', 'Process exceeded timeout'
        except OSError as e:
            status, error = 'ERROR', str(e)
    return dict(command=cmd, status=status, returncode=rc,
                host_seconds=time.perf_counter()-start, error=error,
                stdout=str(out), stderr=str(err))


def read_text(path):
    return Path(path).read_text(encoding='utf-8', errors='replace')


def probe(path, name):
    if path.is_file() and os.access(str(path), os.X_OK):
        return str(path.resolve())
    return shutil.which(name)


def number(value):
    return int(value, 0) if isinstance(value, str) else int(value)


def length_bytes(word):
    if word & 3 != 3:
        return 2
    if word & 31 != 31:
        return 4
    if word & 63 == 31:
        return 6
    if word & 127 == 63:
        return 8
    n = (word >> 12) & 7
    return 10 + 2*n if n != 7 else None


class Decoder:
    def __init__(self, path, xlen=64):
        self.entries = []
        if path is None:
            return
        for name, d in json.loads(read_text(path)).items():
            try:
                m, v = number(d['mask']), number(d['match'])
                bits = len(d['encoding'])
                # Some database versions pad compressed encodings to 32 bits.
                if bits == 32 and length_bytes(v) == 2 and m & 3 == 3:
                    bits = 16
                    m &= 0xffff
                    v &= 0xffff
                ext = d.get('extension', [])
                if isinstance(ext, str):
                    ext = [ext]
                other_xlen = 32 if xlen == 64 else 64
                if ext and all(re.search(r'(?:^|/)rv%d' % other_xlen, e) for e in ext):
                    continue
                if bits < 16 or bits % 16 or v & ~m:
                    continue
                self.entries.append((name, m, v, bits // 8, tuple(ext)))
            except (KeyError, TypeError, ValueError):
                continue

    @functools.lru_cache(maxsize=65536)
    def decode(self, word, hint=None):
        size = length_bytes(word)
        if size is None or word >= (1 << (size*8)):
            return ('UNKNOWN', [], [], None)
        matches = [(n, e) for n, m, v, b, e in self.entries
                   if b == size and word & m == v]
        names = sorted({n for n, _ in matches})
        # Prefer a matching mnemonic from the actual simulator/disassembly.
        # Do not arbitrarily resolve aliases or overlapping draft encodings.
        normalized = hint.replace('.', '_').lower() if hint else None
        if normalized in names:
            name = normalized
        elif len(names) == 1:
            name = names[0]
        else:
            name = hint or ('AMBIGUOUS' if names else 'UNKNOWN')
        ext = sorted({x for n, e in matches if n == name for x in e})
        return name, names, ext, size


def read_symbols(text):
    result = {}
    for line in text.splitlines():
        fields = line.split()
        if len(fields) == 3 and re.fullmatch(r'[0-9a-fA-F]+', fields[0]):
            result[fields[2]] = int(fields[0], 16)
    return result


def read_disassembly(text):
    result = {}
    for line in text.splitlines():
        m = re.match(r'^\s*([0-9a-f]+):\s+([0-9a-f]+)\s+([\w.]+)', line, re.I)
        if m:
            result[int(m[1], 16)] = (int(m[2], 16), m[3])
    return result


def executable_section_bytes(text):
    sizes = re.findall(r'^[ \t]*\d+[ \t]+\S+[ \t]+([0-9a-f]+)[^\n]*\n'
                       r'[ \t]+[^\n]*\bCODE\b', text, re.I | re.M)
    return sum(int(size,16) for size in sizes) if sizes else None


def trace_events(paths, simulator):
    """Yield one instruction with its explicit GPR writes and HTIF stores."""
    for path in paths:
        pending = None
        with Path(path).open(encoding='utf-8', errors='replace') as f:
            for raw in f:
                line = ANSI.sub('', raw).rstrip()
                if simulator == 'spike':
                    m = SPIKE_COMMIT.match(line)
                    if not m or int(m[1]) != 0:
                        continue
                    stores = [(int(a,16), int(v,16)) for a,v in re.findall(
                        r'\bmem\s+(0x[0-9a-f]+)\s+(0x[0-9a-f]+)', m[5], re.I)]
                    yield (int(m[3],16), int(m[4],16),
                           {int(r):int(v,16) for r,v in SPIKE_GPR.findall(m[5]) if int(r)}, stores)
                else:
                    m = SAIL_EVENT.match(line)
                    if m:
                        if pending is not None:
                            yield pending
                        pending = (int(m[1],16), int(m[2],16), {}, [])
                    elif pending is not None:
                        pending[2].update({int(r):int(v,16) for r,v in SAIL_GPR.findall(line) if int(r)})
                        pending[3].extend((int(a,16),int(v,16)) for a,v in re.findall(
                            r'mem\[W,\s*(0x[0-9a-f]+)\]\s*<-\s*(0x[0-9a-f]+)', line, re.I))
        if pending is not None:
            yield pending


def counter_symbols(symbols):
    """Find the operation count and four samples defined by the test macros."""
    suffix = '_operations'
    if not all(label in symbols for label in ('benchmark_begin','benchmark_end')):
        return {}
    for name, count in symbols.items():
        if not name.endswith(suffix) or count<=0:
            continue
        prefix = name[:-len(suffix)]
        labels = {key:prefix+'_'+key for key in ('instret_begin','cycle_begin','instret_end','cycle_end')}
        if all(label in symbols for label in labels.values()):
            return dict(operations=count, **{key:symbols[label] for key,label in labels.items()})
    return {}


def benchmark_bounds(symbols):
    begin = symbols.get('benchmark_begin')
    ends = {addr for name,addr in symbols.items()
            if begin is not None and
            (name=='benchmark_end' or
             (addr>=begin and name.startswith('benchmark_end_') and name[len('benchmark_end_'):].isdigit()))}
    return begin, ends


COUNTER_CSRS = {
    0x320:'mcountinhibit', 0x321:'mcyclecfg', 0x322:'minstretcfg',
    0x721:'mcyclecfgh', 0x722:'minstretcfgh',
    0xb00:'mcycle', 0xb02:'minstret', 0xb80:'mcycleh', 0xb82:'minstreth',
}


def counter_csr_write(word):
    if word & 0x7f != 0x73:
        return None
    funct3 = (word>>12)&7
    rs1 = (word>>15)&31
    if funct3 in (1,5) or (funct3 in (2,3,6,7) and rs1):
        return COUNTER_CSRS.get((word>>20)&0xfff)
    return None


def trace_metrics(paths, simulator, decoder, symbols, disassembly):
    """Keep raw counts; isolate the benchmark or the ELF/HTIF execution window."""
    begin, ends = benchmark_bounds(symbols)
    counters = counter_symbols(symbols)
    region_started = False
    region_end = None
    entry = symbols.get('entry_point', symbols.get('_start'))
    tohost = symbols.get('tohost')
    started = entry is None
    stopped = False
    counter, encodings = Counter(), {}
    counter_writes = set()
    total = selected = byte_count = unresolved = long_instructions = unsupported_length = 0
    pre_entry = post_exit = gpr_writes = 0
    digest, gpr_digest = hashlib.sha256(), hashlib.sha256()
    values, state, snapshot = {}, {0:0}, None
    samples = [('report_instret', symbols.get('report_instret'), 8),
               ('report_cycles', symbols.get('report_cycles'), 9)]
    if counters:
        samples = [(key, counters[key], reg) for key, reg in
                   [('instret_begin', 26), ('cycle_begin', 27), ('instret_end', 24), ('cycle_end', 25)]]
    exit_value = termination_pc = None
    for pc, word, writes, stores in trace_events(paths, simulator):
        total += 1
        if stopped:
            post_exit += 1
            continue
        if not started:
            if pc != entry:
                pre_entry += 1
                continue
            started = True
        if pc == symbols.get('benchmark_done') and snapshot is None:
            snapshot = dict(state)
        state.update(writes)
        for sym, addr, reg in samples:
            if pc == addr and reg in writes:
                values[sym] = writes[reg]
        # Only a nonzero odd HTIF exit command terminates the normalized trace.
        # Console/device requests and zero stores do not mark termination.
        if tohost is not None:
            for addr, value in stores:
                if addr == tohost and value & 1 and value >> 48 == 0:
                    stopped = True
                    exit_value = value
                    termination_pc = pc
                    break
        if ends:
            # Trap handlers can be outside the address range of the region.
            if pc == begin:
                region_started = True
            if region_started and region_end is None and pc in ends:
                region_end = pc
            if not region_started or region_end is not None or stopped:
                continue
        selected += 1
        csr = counter_csr_write(word)
        if csr is not None:
            counter_writes.add(csr)
        hint = disassembly.get(pc)
        hint = hint[1] if hint and hint[0] == word else None
        name, matches, ext, size = decoder.decode(word, hint)
        if not matches or name not in matches:
            unresolved += 1
        if size not in (2,4,6,8):
            unsupported_length += 1
        else:
            byte_count += size
            if size > 4:
                long_instructions += 1
        digest.update(('%x:%x\n' % (pc, word)).encode())
        gpr_digest.update(('%x:%x:%s\n' % (pc, word, sorted(writes.items()))).encode())
        gpr_writes += len(writes)
        counter[name] += 1
        key = (word, name)
        if key not in encodings:
            encodings[key] = dict(word=hex(word), mnemonic=name, candidates=matches,
                                  extensions=ext, length_bytes=size, count=0)
        encodings[key]['count'] += 1
    region_ended = region_end is not None
    scope = ('benchmark_region' if region_ended else
             'partial_benchmark_region' if ends else
             'elf_entry_to_htif_exit' if entry is not None and started and stopped else
             'partial_execution_window' if entry is not None or stopped else 'whole_trace_hart0')
    instret, cycles = values.get('report_instret'), values.get('report_cycles')
    if counters and len(values)==4:
        instret = (values['instret_end']-values['instret_begin'])&MASK64
        cycles = (values['cycle_end']-values['cycle_begin'])&MASK64
    return dict(scope=scope, region_end_pc=region_end, counter_csr_writes=sorted(counter_writes),
                trace_kind='commit_records' if simulator == 'spike' else 'instruction_events',
                total_trace_records=total if total else None,
                pre_entry_records=pre_entry, post_exit_records=post_exit,
                outside_region_records=total-selected if total else None,
                htif_exit_value=exit_value, htif_exit_observed=stopped, htif_exit_pc=termination_pc,
                region_trace_records=selected if selected or region_ended else None,
                dynamic_instruction_bytes=byte_count if (selected or region_ended) and not unsupported_length else None,
                trace_sequence_sha256=digest.hexdigest() if selected else None,
                gpr_effects_sha256=gpr_digest.hexdigest() if selected and gpr_writes else None,
                gpr_write_count=gpr_writes if selected else None,
                benchmark_snapshot={str(k):v for k,v in snapshot.items()} if snapshot is not None else None,
                unknown_or_unresolved_records=unresolved if selected or region_ended else None,
                long_instruction_records=long_instructions if selected or region_ended else None,
                unsupported_length_records=unsupported_length if selected or region_ended else None,
                histogram=dict(counter), encodings=list(encodings.values()),
                raw_minstret_delta=instret, raw_mcycle_delta=cycles)


def evaluate_benchmark(item, require_gdb=False):
    """Debug infrastructure is independent of functional/differential checks."""
    sims = item['simulators']
    a, b = sims['spike'], sims['sail']
    item['trace_sequence_status'] = 'NOT_COMPARED'
    item['gpr_effects_status'] = 'NOT_COMPARED'
    item['differential_status'] = 'NOT_COMPARED'
    if a['status'] == b['status'] == 'PASS':
        if item.get('instrumented'):
            item['differential_status'] = 'HTIF_RESULT_AGREEMENT'
            if a.get('result_bytes') and b.get('result_bytes'):
                item['differential_status'] = ('RESULT_BYTES_AGREEMENT' if a['result_bytes']==b['result_bytes']
                                               else 'FAIL')
            if a.get('trace_sequence_sha256') and b.get('trace_sequence_sha256'):
                item['trace_sequence_status'] = ('MATCH' if a['trace_sequence_sha256']==b['trace_sequence_sha256']
                                                 else 'DIFFERENT')
            if a.get('gpr_effects_sha256') and b.get('gpr_effects_sha256'):
                item['gpr_effects_status'] = ('MATCH' if a['gpr_effects_sha256']==b['gpr_effects_sha256']
                                             else 'DIFFERENT')
        else:
            item['differential_status'] = 'EXIT_STATUS_AGREEMENT_ONLY'
    failures = any(d['status'] not in ('PASS','SKIPPED') or any(d.get(k)=='FAIL' for k in ('trace_count_check','counter_check','result_check')) for d in sims.values())
    incomplete = any(d['status']=='PASS' and (d.get('trace_status')!='PASS'
                     or (item.get('instrumented') and d.get('counter_region_retired') is None))
                     for d in sims.values())
    debug = item.get('gdb_remote',{}).get('status','SKIPPED')
    item['debug_status'] = debug
    gdb_required = require_gdb and (item.get('instrumented') or item.get('test_kind')=='installed')
    item['status'] = ('FAIL' if failures or item['differential_status']=='FAIL' or (gdb_required and debug!='PASS')
                      else 'INCOMPLETE' if incomplete
                      else 'PASS' if any(d['status']=='PASS' for d in sims.values()) else 'SKIPPED')


def elf64_riscv(path):
    try:
        with path.open('rb') as f:
            b = f.read(20)
        return len(b)==20 and b[:6]==b'\x7fELF\x02\x01' and int.from_bytes(b[18:20], 'little')==243 and int.from_bytes(b[16:18], 'little')==2
    except OSError:
        return False



def discover_isa_tests(directory, patterns=()):
    """Enumerate installed tests by content, not permissions or suite names.

    The installer copies executable tests with mode 0644 alongside .dump files.
    Include malformed files with conventional test names for explicit reporting.
    """
    directory = Path(directory)
    inventory = dict(directory=str(directory), patterns=list(patterns),
                     selected=[], ignored=[], unmatched_patterns=[], error=None)
    if not directory.is_dir():
        inventory['error'] = 'ISA test directory does not exist or is not a directory'
        return inventory
    matched_patterns = set()
    try:
        for path in sorted(directory.rglob('*')):
            if not path.is_file() and not path.is_symlink():
                continue
            relative = path.relative_to(directory).as_posix()
            if path.name.endswith(('.dump', '.log', '.trace', '.stdout', '.stderr', '.json', '.csv', '.md', '.txt', '.S', '.s', '.c', '.h')):
                inventory['ignored'].append(relative)
                continue
            applicable = [pattern for pattern in patterns
                          if fnmatch.fnmatchcase(relative, pattern) or fnmatch.fnmatchcase(path.name, pattern)]
            if patterns and not applicable:
                continue
            named_test = bool(re.match(r'^rv[0-9]+[^/]*-[^-]+-.+', path.name))
            try:
                with path.open('rb') as f:
                    header = f.read(64)
            except OSError as exc:
                if named_test or applicable:
                    entry = dict(path=relative, xlen=None, status='ERROR', error=str(exc))
                else:
                    inventory['ignored'].append(relative)
                    continue
            else:
                if header[:4] != b'\x7fELF' and not named_test:
                    inventory['ignored'].append(relative)
                    continue
                xlen = {1:32, 2:64}.get(header[4]) if len(header)>4 else None
                if len(header)<20 or header[:4]!=b'\x7fELF' or xlen is None:
                    entry = dict(path=relative, xlen=xlen, status='ERROR', error='Invalid or truncated ELF header')
                elif header[5]!=1 or int.from_bytes(header[18:20],'little')!=243 or int.from_bytes(header[16:18],'little')!=2:
                    entry = dict(path=relative, xlen=xlen, status='UNSUPPORTED', error='Not a little-endian RISC-V ET_EXEC ELF')
                elif len(header)<(64 if xlen==64 else 52):
                    entry = dict(path=relative, xlen=xlen, status='ERROR', error='Truncated ELF header')
                elif xlen!=64:
                    entry = dict(path=relative, xlen=xlen, status='UNSUPPORTED', error='RV32 ELF requires an RV32 analysis configuration; this report is RV64')
                else:
                    entry = dict(path=relative, xlen=xlen, status='READY', error=None)
            inventory['selected'].append(entry)
            matched_patterns.update(applicable)
    except OSError as exc:
        inventory['error'] = 'ISA discovery failed: '+str(exc)
    inventory['unmatched_patterns'] = sorted(set(patterns)-matched_patterns)
    if not inventory['selected'] and not inventory['error']:
        inventory['error'] = 'No matching installed ISA tests'
    return inventory


def gdb_packet_options(gdb, folder, timeout):
    """Disable qExecAndArgs only when this GDB exposes its packet switch."""
    for name in ('fetch-exec-and-args-packet', 'fetch-exec-and-args'):
        setting = 'set remote '+name+' off'
        r = run([gdb,'-nx','-nh','-batch','-ex',setting,'-ex','show remote '+name],
                folder/('gdb-probe-'+name),min(timeout,10))
        text = read_text(r['stdout']) + read_text(r['stderr'])
        if r['status']=='PASS' and re.search(r'qExecAndArgs[^\n]*"off"',text):
            return [setting]
    return []


def gdb_snapshot(gdb, sail_base, elf, folder, stop_pc, timeout, packet_options=(),
                 protocol_trace=False, *, instrumented=False, diagnostic=False):
    for attempt in range(3):
        result = gdb_snapshot_attempt(
            gdb,sail_base,elf,folder,stop_pc,timeout,packet_options,protocol_trace,
            instrumented,diagnostic,attempt)
        if not result.get('port_in_use'):
            break
    return result


def gdb_snapshot_attempt(gdb, sail_base, elf, folder, stop_pc, timeout, packet_options,
                         protocol_trace, instrumented, diagnostic, attempt):
    mode = 'failure_diagnostic' if diagnostic else 'counter_snapshot' if instrumented else 'region_end'
    suffix = ('-retry-%d' % attempt) if attempt else ''
    try:
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', 0))
            port = sock.getsockname()[1]
    except OSError as e:
        return dict(status='ERROR', connection_status='ERROR', snapshot_status='NOT_CAPTURED',
                    mode=mode, expected_pc=stop_pc, error='Could not allocate a local GDB port: '+str(e))
    server_cmd = sail_base + (['--trace-gdbserver'] if protocol_trace else []) + ['--gdb-server-port', str(port), str(elf)]
    server_log = folder/('gdb-server'+suffix+'.log')
    commands = ['set pagination off','set confirm off','set tcp auto-retry on','set tcp connect-timeout 10']
    commands += list(packet_options)
    if protocol_trace:
        commands += ['set debug remote 1']
    commands += ['target remote 127.0.0.1:%d'%port,
                 'echo RDIA_CONNECTED\\n']
    if stop_pc is not None:
        commands += ['break *0x%x'%stop_pc]
        # The server can also report stops in the physical test harness.
        commands += ['while $pc != 0x%x'%stop_pc, 'continue', 'end']
    else:
        # A timed-out run may have no exit address and may never stop on continue.
        commands += ['set $rdia_steps = 0', 'set $rdia_previous_pc = -1',
                     'while $rdia_steps < 128 && $pc != $rdia_previous_pc',
                     'set $rdia_previous_pc = $pc', 'stepi', 'set $rdia_steps = $rdia_steps + 1', 'end',
                     'printf "RDIA_steps=0x%llx\\n", (unsigned long long)$rdia_steps']
    counters = ['s8','s9','s10','s11'] if instrumented else []
    registers = ['pc'] + counters
    if not counters:
        registers += ['gp','a0','a7']
    for reg in registers:
        commands += ['printf "RDIA_%s=0x%%llx\\n", (unsigned long long)$%s'%(reg,reg)]
    commands += ['echo RDIA_SNAPSHOT_COMPLETE\\n','disconnect']
    # A command file stops on the first GDB error, unlike a chain of -ex commands.
    script = folder/('gdb-remote'+suffix+'.gdb')
    script.write_text('\n'.join(commands)+'\n')
    command = [gdb,'-nx','-nh','-batch',str(elf),'-x',str(script)]
    with server_log.open('wb') as f:
        try:
            p = subprocess.Popen(server_cmd, stdout=f, stderr=subprocess.STDOUT)
        except OSError as e:
            return dict(status='ERROR', error=str(e), command=server_cmd, connection_status='ERROR',
                        snapshot_status='NOT_CAPTURED', mode=mode, expected_pc=stop_pc)
        try:
            result = run(command, folder/('gdb-remote'+suffix), timeout)
        finally:
            if p.poll() is None:
                p.terminate()
                try:
                    p.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    p.kill(); p.wait()
    stdout, stderr, server = read_text(result['stdout']), read_text(result['stderr']), read_text(server_log)
    values = {r:int(v,16) for r,v in re.findall(r'RDIA_(\w+)=(0x[0-9a-f]+)',stdout,re.I)}
    diagnostic_steps = values.pop('steps',None)
    connected = 'RDIA_CONNECTED' in stdout
    complete = 'RDIA_SNAPSHOT_COMPLETE' in stdout
    valid = (complete and (stop_pc is None or values.get('pc')==stop_pc) and
             set(registers)<=values.keys())
    result.update(server_command=server_cmd, server_log=str(server_log), registers=values,
                  mode=mode, expected_pc=stop_pc, diagnostic_steps=diagnostic_steps,
                  port_in_use=not connected and 'address already in use' in server.lower(),
                  connection_status='PASS' if connected else 'FAIL',
                  snapshot_status='PASS' if valid else 'FAIL' if complete else 'NOT_CAPTURED',
                  packet_options=list(packet_options))
    if not valid or result['status']!='PASS':
        if result['status']=='PASS':
            result['status']='FAIL'
        diagnostic = [line.strip() for line in (server+'\n'+stderr).splitlines()
                      if re.search(r'not recognized|error|failed|closed|cannot|unsupported|timeout|not being run|no registers',line,re.I)]
        result['error'] = '; '.join(dict.fromkeys(diagnostic))[-2000:] or result['error'] or 'Missing or incorrect architectural snapshot'
    elif mode=='failure_diagnostic':
        result['status'] = 'DIAGNOSTIC'
    return result


def inspect_elf(elf, folder, tools, timeout):
    result = {}
    symbols, disassembly = {}, {}
    if tools['nm']:
        result['nm'] = run([tools['nm'],'-n',elf],folder/'nm',timeout)
        if result['nm']['status']=='PASS':
            symbols = read_symbols(read_text(result['nm']['stdout']))
    if tools['objdump']:
        result['objdump'] = run([tools['objdump'],'-h','-d','-M','no-aliases,numeric',elf],folder/'objdump',timeout)
        if result['objdump']['status']=='PASS':
            text = read_text(result['objdump']['stdout'])
            disassembly = read_disassembly(text)
            result['executable_section_bytes'] = executable_section_bytes(text)
    with elf.open('rb') as f:
        header = f.read(32)
    if len(header)==32:
        entry_end = 28 if header[4] == 1 else 32
        symbols['entry_point'] = int.from_bytes(header[24:entry_end],'little')
    if tools['gdb']:
        cmds = [tools['gdb'],'-nx','-nh','-batch',elf,'-ex','info files']
        begin, ends = benchmark_bounds(symbols)
        if len(ends)==1 and next(iter(ends))>begin:
            cmds += ['-ex','disassemble /r 0x%x,0x%x'%(begin,next(iter(ends)))]
        result['gdb_static'] = run(cmds,folder/'gdb-static',timeout)
    return symbols, disassembly, result


def spike_counter_samples(command, elf, begin, end, folder, timeout):
    script = folder/'spike-counters.cmd'
    script.write_text(('until pc 0 %x\npc 0\nreg 0 minstret\nreg 0 mcycle\n' % begin)+
                      ('until pc 0 %x\npc 0\nreg 0 minstret\nreg 0 mcycle\n' % end)+'q\n',
                      encoding='utf-8')
    run_result = run(command+['-d','--debug-cmd='+str(script),elf],folder/'spike-counters',timeout)
    values = [int(value,16) for value in re.findall(r'^0x([0-9a-f]+)$',
              read_text(run_result['stderr']),re.M | re.I)]
    if run_result['status']=='PASS' and len(values)==6 and values[0]==begin and values[3]==end:
        return (values[1], values[2]), (values[4], values[5]), run_result
    return None, None, run_result


def sail_counter_samples(paths, begin, end):
    first = None
    for path in paths:
        with Path(path).open(encoding='utf-8',errors='replace') as stream:
            for line in stream:
                match = re.fullmatch(r'Counters (0x[0-9a-f]+) (0x[0-9a-f]+) (0x[0-9a-f]+)',line.strip(),re.I)
                if not match:
                    continue
                pc, instret, cycle = (int(value,16) for value in match.groups())
                if first is None and pc==begin:
                    first = instret, cycle
                if first is not None and pc==end:
                    return first, (instret,cycle)
    return None, None


def retired_counter_usable(result):
    return not {'minstret','minstreth','minstretcfg','minstretcfgh','mcountinhibit'}.intersection(
        result.get('counter_csr_writes',()))


def add_region_counters(result, start, end):
    if start is None or end is None:
        return
    instret = (end[0]-start[0])&MASK64
    cycle = (end[1]-start[1])&MASK64
    result.update(raw_minstret_delta=instret,raw_mcycle_delta=cycle)
    if retired_counter_usable(result):
        result['counter_region_retired'] = instret


def last_sail_trap(paths, decoder, disassembly):
    """Recover the last complete machine-trap record emitted by Sail."""
    csr_write = re.compile(r'^\s*CSR (mcause|mepc|mtval) \(0x[0-9a-f]+\) <- (0x[0-9a-f]+)\s*$', re.I)
    last = {}
    for path in paths:
        pending = {}
        with open(path, encoding='utf-8', errors='replace') as trace:
            for line in trace:
                match = csr_write.match(ANSI.sub('', line))
                if not match:
                    continue
                csr, value = match[1].lower(), int(match[2],16)
                if csr=='mcause':
                    pending = {csr:value}
                elif pending:
                    pending[csr] = value
                    if len(pending)==3:
                        last, pending = pending, {}
    if not last:
        return None
    pc, cause, value = last['mepc'], last['mcause'], last['mtval']
    last['cause'] = 'ILLEGAL_INSTRUCTION' if cause==2 else 'mcause=0x%x' % cause
    if cause==2:
        hint = disassembly.get(pc)
        word = value or (hint[0] if hint else None)
        if word is not None:
            mnemonic, _, _, _ = decoder.decode(word, hint[1] if hint and hint[0]==word else None)
            last.update(opcode=word, mnemonic=mnemonic)
    return last


def execute_sim(sim, base, elf, folder, args, decoder, symbols, disassembly,
                require_htif=False, sail_counter_trace=False, timed_runner=run, sail_trace_flags=()):
    if not base:
        return dict(status='SKIPPED', trace_status='NOT_RUN', reason='Simulator unavailable or disabled',
                    successful_repeats=0)
    warmups = []
    for i in range(args.warmups):
        w = run(base+[str(elf)],folder/(sim+'-warmup-%02d'%i),args.timeout)
        warmups.append(w)
        if w['status']!='PASS':
            break
    timed = []
    warmup_failed = warmups and warmups[-1]['status']!='PASS'
    if not warmup_failed:
        for i in range(args.repeats):
            r = timed_runner(base+[str(elf)],folder/(sim+'-time-%02d'%i),args.timeout)
            timed.append(r)
            if r['status']!='PASS':
                break
    failed = next((r for r in warmups + timed if r['status']!='PASS'),None)
    status = failed['status'] if failed else 'PASS'
    times = [r['host_seconds'] for r in timed if r['status']=='PASS']
    result = dict(status=status, runs=timed, warmups=warmups, successful_repeats=len(times),
                  returncode=failed['returncode'] if failed else 0,
                  host_stddev_seconds=statistics.stdev(times) if len(times)>1 else None,
                  timing_quality='SHORT_RUN' if times and statistics.median(times)<0.1 else 'OK' if times else 'UNAVAILABLE',
                  host_median_seconds=statistics.median(times) if status=='PASS' else None,
                  host_min_seconds=min(times) if status=='PASS' else None,
                  host_max_seconds=max(times) if status=='PASS' else None)
    if failed:
        prefix = 'Warm-up failed: ' if warmup_failed else ''
        result['error'] = prefix+(failed['error'] or failed['status'])
        result['failure_stage'] = 'WARMUP' if warmup_failed else 'TIMED_RUN'
    if status not in ('PASS','FAIL'):
        result['trace_status'] = 'NOT_RUN'
        return result
    flags = ['-l','--log-commits'] if sim=='spike' else ['--trace-instr','--trace-reg','--trace-mem']
    if sim=='sail':
        flags.extend(sail_trace_flags)
    begin, ends = benchmark_bounds(symbols)
    inline_counters = counter_symbols(symbols)
    sample_counters = require_htif and ends and not inline_counters
    if sample_counters and sim=='sail' and sail_counter_trace:
        flags += ['--trace-counter-pc=0x%x' % pc for pc in sorted({begin}|ends)]
        flags.append('--')
    signature_start = symbols.get('begin_signature')
    signature_end = symbols.get('end_signature')
    output_start = symbols.get('result')
    output_end = symbols.get('result_end')
    signature = None
    if (counter_symbols(symbols) and
            all(v is not None for v in (signature_start, signature_end, output_start, output_end)) and
            signature_start <= output_start < output_end <= signature_end and
            (signature_end-signature_start)%4==0):
        signature = folder/(sim+'-result.signature')
        flags += (['+signature='+str(signature),'+signature-granularity=4'] if sim=='spike'
                  else ['--test-signature',str(signature),'--signature-granularity','4'])
    tr = run(base+flags+[str(elf)],folder/(sim+'-trace'),args.timeout)
    result['trace_run'] = tr
    if tr['status'] not in ('PASS','FAIL'):
        result['trace_status']=tr['status']
        if not failed:
            result['error']='Trace execution failed: '+(tr['error'] or tr['status'])
            result['failure_stage']='TRACE'
        return result
    # Spike's commit logs go to stderr. Sail's output may go to either stream.
    paths = [tr['stderr']] if sim=='spike' else [tr['stdout'],tr['stderr']]
    metrics = trace_metrics(paths,sim,decoder,symbols,disassembly)
    if metrics['total_trace_records'] is not None:
        result.update(metrics)
    result['trace_status'] = ('FAIL' if tr['status']=='FAIL' else
                              'INCOMPLETE' if metrics['scope']=='partial_benchmark_region' else
                              'PASS' if metrics['region_trace_records'] is not None else 'UNPARSED')
    if result['trace_status']=='INCOMPLETE':
        result.update(failure_stage='TRACE',error='Trace did not reach both benchmark boundaries')
    if require_htif and 'tohost' in symbols:
        if metrics['htif_exit_observed']:
            result['result_check']='PASS' if metrics['htif_exit_value']==1 else 'FAIL'
            if result['result_check']=='FAIL':
                result.update(status='FAIL', failure_stage='GUEST_EXIT',
                              error='HTIF test exit value: %s' % metrics['htif_exit_value'])
                if sim=='sail':
                    trap = last_sail_trap(paths,decoder,disassembly)
                    if trap:
                        result['last_machine_trap'] = trap
        elif result['trace_status']=='PASS':
            result.update(trace_status='INCOMPLETE', failure_stage='TRACE',
                          error='Trace ended before observing an HTIF test exit')
    if tr['status']=='FAIL' and 'error' not in result:
        result['error']='Trace execution failed: '+(tr['error'] or tr['status'])
        result['failure_stage']='TRACE'
    if signature and tr['status']=='PASS':
        try:
            words = read_text(signature).splitlines()
            if len(words)*4 != signature_end-signature_start or any(not re.fullmatch('[0-9a-fA-F]{8}',word) for word in words):
                raise ValueError('Unexpected HTIF signature format or size')
            memory = b''.join(bytes.fromhex(word)[::-1] for word in words)
            result['result_bytes'] = memory[output_start-signature_start:output_end-signature_start].hex()
            result['signature_path'] = str(signature)
        except (OSError,ValueError) as e:
            result['signature_error'] = str(e)
    # Simulator throughput includes boot/termination and is based on the full trace.
    if metrics['total_trace_records'] and result['host_median_seconds']:
        result['host_trace_records_per_second']=metrics['total_trace_records']/result['host_median_seconds']
    if metrics['region_trace_records'] and result['host_median_seconds']:
        result['host_region_records_per_second']=metrics['region_trace_records']/result['host_median_seconds']
    if sample_counters and result['status']=='PASS' and result['trace_status']=='PASS' and metrics['scope']=='benchmark_region':
        end = metrics['region_end_pc']
        if sim=='spike':
            start, stop, sample_run = spike_counter_samples(base,elf,begin,end,folder,args.timeout)
            result['counter_sample_run'] = sample_run
            add_region_counters(result,start,stop)
        elif sail_counter_trace:
            add_region_counters(result,*sail_counter_samples(paths,begin,end))
    if (inline_counters and metrics['raw_minstret_delta'] is not None
            and metrics['scope']=='benchmark_region' and retired_counter_usable(result)):
        # The first minstret read retires after sampling; the second does not.
        result['counter_region_retired']=((metrics['raw_minstret_delta']-1)&MASK64)
    return result


def safe_name(name):
    return re.sub(r'[^a-zA-Z0-9_.-]', '_', name)


def counter_extension(name):
    name = Path(name).name
    if name.endswith('_counters'):
        name = name[:-len('_counters')]
    if name=='rv64mxt-p-transaction':
        return 't'
    for extension, profile in COUNTER_ISA_PROFILES.items():
        if name==profile:
            return extension
    return None


def is_rvo_test(name):
    return re.fullmatch(r'rv(?:32|64)(?:ui-p-add-o|mo-p-mo)', name) is not None


def isa_test_extension(name):
    name = Path(name).name
    if is_rvo_test(name):
        return 'o'
    if name.startswith('hypervisor-'):
        suffix = re.match(r'hypervisor-(\w+)-[pv]-', name)
        return 'h_'+suffix[1] if suffix else 'h'
    suite = re.match(r'rv(?:32|64)[msu]([a-z][a-z0-9_]*)-[pv]-', name)
    if suite:
        return {'xx':'x','xn':'n','xt':'t','xu':'u','xw':'w','xwk':'wk',
                'xy':'y','xyk':'yk','i':'s' if name.startswith(('rv32s','rv64s')) else 'i'}.get(suite[1],suite[1])
    return None


def spike_profile(category, elf):
    if category == 'application':
        return 'rv64gcv', 'msu'
    if category != 'isa_test':
        return 'rv64gc', 'msu'
    name = elf.name
    if is_rvo_test(name):
        return name[:4]+'gc_rvo', 'msu'
    special = {
        'rv64up-p-padd_b_no_carry': 'gcp',
        'rv64uzabhlrsc-p-lrsc_disabled': 'gc_zabha',
    }
    if name in special:
        return 'rv64'+special[name], 'msu'
    if not name.startswith(('rv64', 'hypervisor-')):
        return 'rv64gc', 'msu'
    suite = name.partition('-')[0][4:]
    if suite in SPIKE_SUITE_ISAS:
        isa, priv = SPIKE_SUITE_ISAS[suite]
        return 'rv64'+isa, priv
    isa = ('rv64gcph' if suite == 'up' else 'rv64gch')+'_'+SPIKE_ISA_EXTENSIONS
    if name.startswith('hypervisor-svadu-'):
        isa += '_svadu'
    return isa, 'msu'


def sail_isa_overrides(config, suite=None):
    # Sail's configuration permits comments. Preserve quoted strings while removing them.
    text = re.sub(r'("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/',
                  lambda match: match[1] if match[1] is not None else ' ', config, flags=re.S)
    extensions = json.loads(text)['extensions']
    enabled = {'supported': True}
    # P accesses vxsat in user mode even with vector state off when V is absent.
    packed = {name: {'supported': False} for name, cfg in extensions.items()
              if name.startswith('Zv') and isinstance(cfg, dict) and cfg.get('supported')}
    packed.update(P=enabled, V={'support_level': 'Disabled'})
    profiles = {
        'rv64up': {'extensions': packed},
        'counters-t': {'extensions': {'T': enabled}},
        'counters-u': {'extensions': {'RvU': enabled}},
        'rv64uxn': {'extensions': {'N': enabled}},
        'rv64uzabhlrsc-p-lrsc': {'extensions': {'Zabhlrsc': enabled}},
        'rv64mxx': {'extensions': {'RvX': enabled}},
    }
    for xlen in (32, 64):
        for case in ('ui-p-add-o', 'mo-p-mo'):
            profiles[f'rv{xlen}{case}'] = {'extensions': {'RvO': enabled}}
    for bank, crypto in (('W', 'Xwk'), ('Y', 'Xyk')):
        for suffix, names in (('', (bank,)), ('k', (bank, crypto))):
            profiles['rv64ux'+bank.lower()+suffix] = {
                'algebra': {'memory_bank': 'AlgebraMemory_'+bank},
                'extensions': dict.fromkeys(names, enabled),
            }
    if suite and suite.key in ('w','y'):
        carryless = 'Z'+suite.key+'bc'
        if carryless in extensions:
            profiles['rv64ux'+suite.key+'k']['extensions'][carryless] = enabled
    return {name: profile for name, profile in profiles.items()
            if profile['extensions'].keys() <= extensions.keys()}


def arguments(argv=None, suite=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--riscv-root', default=os.environ.get('RISCV_ROOT','/opt/riscv'), type=Path,
                   help='RISC-V installation root (default: RISCV_ROOT or /opt/riscv)')
    p.add_argument('--gcc-prefix', type=Path, default=os.environ.get('GCC_PREFIX'))
    p.add_argument('--gdb-prefix', type=Path, default=os.environ.get('GDB_PREFIX'))
    p.add_argument('--spike', type=Path, help='Override Spike executable')
    p.add_argument('--sail', type=Path, help='Override Sail executable')
    p.add_argument('--opcodes', type=Path, help='Override instr_dict.json')
    p.add_argument('--tests-dir', type=Path, help='Override installed ISA directory')
    p.add_argument('--sail-config', type=Path)
    p.add_argument('--isa-reference', type=Path,
                   help='ISA trace reference (default: report-riscv-reference.json next to this script if present)')
    p.add_argument('--write-isa-reference', type=Path,
                   help='Save complete, successful ISA trace counts to a new reference file')
    p.add_argument('--spike-isa', help='Override automatic Spike ISA selection; customize with matching Sail config')
    p.add_argument('--sail-arg', action='append', default=[], help='Extra Sail option, e.g. --sail-arg=--flag')
    p.add_argument('--spike-arg', action='append', default=[])
    p.add_argument('--output-dir', type=Path, default=Path(__file__).resolve().parent,
                   help='Directory for the ISA reports and logs (default: script directory)')
    p.add_argument('--repeats', type=int, default=3)
    p.add_argument('--warmups', type=int, default=1, help='Untimed simulator warm-up runs')
    p.add_argument('--timeout', type=float, default=60)
    p.add_argument('--test-pattern', action='append', default=[], help='Restrict ISA tests by filename or relative path glob; repeatable (default: all)')
    p.add_argument('--all-tests', action='store_true', help='All installed ISA tests (default; overrides --test-pattern)')
    p.add_argument('--list-tests', action='store_true', help='List selected ISA tests without running simulations')
    p.add_argument('--benchmarks', action='store_true', help='Run optional installed riscv-tests application benchmarks')
    p.add_argument('--elf', type=Path, action='append', default=[], help='Additional RV64 bare-metal ET_EXEC ELF; repeatable')
    p.add_argument('--compare', nargs=2, action='append', default=[], metavar=('BASELINE','CANDIDATE'), help='Compare named workloads (must implement the same work); repeatable')
    p.add_argument('--skip-generated', action='store_true', help=argparse.SUPPRESS)
    p.add_argument('--skip-tests', action='store_true')
    p.add_argument('--skip-sail', action='store_true')
    p.add_argument('--skip-spike', action='store_true')
    p.add_argument('--skip-gdb-remote', action='store_true')
    p.add_argument('--require-gdb-remote', action='store_true', help='Require a successful remote debugger snapshot for installed ISA tests')
    p.add_argument('--gdb-protocol-trace', action='store_true', help='Log GDB and supported Sail RSP packets')
    p.add_argument('--self-test', action='store_true', help='Run offline parser and report tests only')
    if suite:
        suite.add_arguments(p)
    a = p.parse_args(argv)
    if suite:
        suite.configure(p, a)
    if a.repeats<1 or a.warmups<0 or not 0<a.timeout<86400:
        p.error('Use repeats >=1, warmups >=0, timeout >0 and <86400')
    if a.require_gdb_remote and (a.skip_gdb_remote or a.skip_sail):
        p.error('--require-gdb-remote conflicts with disabled GDB or Sail')
    if a.list_tests and a.skip_tests:
        p.error('--list-tests conflicts with --skip-tests')
    if a.skip_sail and a.skip_spike and not (a.list_tests or (suite and a.build_only)):
        p.error('At least one simulator must be enabled')
    return a


def self_test():
    assert [length_bytes(w) for w in (0,0x33,0x1f,0x3f,0x7f,0x607f,0x707f)] == [2,4,6,8,10,22,None]
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        op=root/'opcodes.json'
        op.write_text(json.dumps({'mul':dict(match='0x02000033',mask='0xfe00707f',encoding='0'*32,extension=['rv_m']), 'c_addi':dict(match='0x1',mask='0xe003',encoding='0'*16,extension=['rv_c'])}))
        d=Decoder(op)
        assert d.decode(0x02b50633)[0]=='mul'
        assert d.decode(0x0001)[0]=='c_addi'
        assert d.decode(0xffffffff)[3] is None
        assert read_symbols('0000000080000000 T benchmark_begin\n')['benchmark_begin']==0x80000000
        sy={'benchmark_begin':0x80000000,'benchmark_end':0x80000004,'report_instret':0x80000008,'report_cycles':0x8000000c}
        sp=root/'sp'; sa=root/'sa'
        sp.write_text('core 0: 0x80000000 (0x02b50633) mul a2,a0,a1\ncore 0: 3 0x80000000 (0x02b50633) x12 0x2a\ncore 0: 3 0x80000004 (0x00000013)\ncore 0: 3 0x80000008 (0x41218433) x 8 0x2\ncore 0: 3 0x8000000c (0x415b04b3) x9 0x4\n')
        sa.write_text('[1] [M]: 0x80000000 (0x02b50633) mul x12,x10,x11\nx12 <- 0x2a\n[2] [M]: 0x80000004 (0x00000013) nop\n[3] [M]: 0x80000008 (0x41218433) sub x8,x3,x18\nx8 <- 0x2\n[4] [M]: 0x8000000c (0x415b04b3) sub\nx9 <- 0x4\n')
        a=trace_metrics([sp],'spike',d,sy,{})
        b=trace_metrics([sa],'sail',d,sy,{})
        assert a['region_trace_records']==b['region_trace_records']==1
        assert a['dynamic_instruction_bytes']==b['dynamic_instruction_bytes']==4
        assert a['trace_sequence_sha256']==b['trace_sequence_sha256']
        assert a['raw_minstret_delta']==b['raw_minstret_delta']==2
        assert a['raw_mcycle_delta']==b['raw_mcycle_delta']==4
        assert a['gpr_effects_sha256']==b['gpr_effects_sha256']
        sy.update(_start=0x80000000,benchmark_done=0x80000004,tohost=0x80001000)
        sp.write_text('core 0: 3 0x1000 (0x00000297) x5 0x1000\n'
                      'core 0: 3 0x80000000 (0x02b50633) x12 0x2a\n'
                      'core 0: 3 0x80000004 (0x00533023) mem 0x80001000 0x1\n'
                      'core 0: 3 0x80000008 (0x0000006f)\n')
        sa.write_text('[1] [M]: 0x80000000 (0x02b50633) mul\nx12 <- 0x2a\n'
                      '[2] [M]: 0x80000004 (0x00533023) sd\nmem[W,0x80001000] <- 0x1\n')
        a=trace_metrics([sp],'spike',d,sy,{})
        b=trace_metrics([sa],'sail',d,sy,{})
        assert (a['pre_entry_records'],a['post_exit_records'],a['total_trace_records'])==(1,1,4)
        assert a['htif_exit_value']==b['htif_exit_value']==1
        assert a['benchmark_snapshot']['12']==b['benchmark_snapshot']['12']==42
        for sim in (a,b):
            sim.update(status='PASS',trace_status='PASS',counter_region_retired=1,result_bytes='2a')
        item=dict(test_kind='installed',instrumented=True,simulators={'spike':a,'sail':b},
                  gdb_remote={'status':'FAIL'})
        evaluate_benchmark(item)
        assert item['status']=='PASS' and item['differential_status']=='RESULT_BYTES_AGREEMENT'
        assert item['debug_status']=='FAIL'
        evaluate_benchmark(item,True)
        assert item['status']=='FAIL' and item['differential_status']=='RESULT_BYTES_AGREEMENT'
        b['result_bytes']='2b'
        evaluate_benchmark(item)
        assert item['differential_status']==item['status']=='FAIL'
        sy.pop('benchmark_begin'); sy.pop('benchmark_end')
        a=trace_metrics([sp],'spike',d,sy,{})
        b=trace_metrics([sa],'sail',d,sy,{})
        assert a['scope']==b['scope']=='elf_entry_to_htif_exit'
        assert a['region_trace_records']==b['region_trace_records']==2
        isa=root/'isa'; isa.mkdir(); (isa/'nested').mkdir()
        def fake_elf(path, xlen):
            header=bytearray(64 if xlen==64 else 52)
            header[:6]=b'\x7fELF'+bytes([2 if xlen==64 else 1,1])
            header[16:18]=(2).to_bytes(2,'little')
            header[18:20]=(243).to_bytes(2,'little')
            path.write_bytes(header); path.chmod(0o644)
        for name in ('rv64ui-p-add','rv64ui-v-add','rv64uxw-p-segment','rv64uxy-p-segment','rv64uv-p-segment','nested/custom-test.elf'):
            fake_elf(isa/name,64)
        fake_elf(isa/'rv32ui-p-add',32)
        (isa/'rv64ui-p-add.dump').write_text('disassembly')
        (isa/'rv64ui-p-broken').write_text('invalid')
        inv=discover_isa_tests(isa)
        assert len(inv['selected'])==8 and len(inv['ignored'])==1
        assert Counter(e['status'] for e in inv['selected'])=={'READY':6,'UNSUPPORTED':1,'ERROR':1}
        assert len(discover_isa_tests(isa,['rv64ux*-p-*'])['selected'])==2
        assert discover_isa_tests(isa,['nonexistent'])['unmatched_patterns']==['nonexistent']
        assert discover_isa_tests(root/'missing')['error']
        assert spike_profile('isa_test', isa/'rv64uxw-p-segment')==('rv64gc_xw','msu')
        assert spike_profile('isa_test', isa/'rv64uxn-p-uret')==('rv64gc_xn','mu')
        assert spike_profile('isa_test', isa/'rv64up-p-padd_b_no_carry')==('rv64gcp','msu')
        assert spike_profile('isa_test', isa/'rv64uzabhlrsc-p-lrsc_disabled')==('rv64gc_zabha','msu')
        assert spike_profile('external', isa/'benchmark.elf')==('rv64gc','msu')
        assert counter_extension('rv64uzkne-p-aes64es')=='xk'
        assert counter_extension('hypervisor-p-2-stage_translation')=='h'
        assert counter_extension('rv64mxt-p-transaction_counters')=='t'
        assert counter_extension('rv64uv-p-segment_counters')=='v'
        fake_elf(isa/'rv64uv-p-segment_counters',64)
        assert len(discover_isa_tests(isa)['selected'])==len(inv['selected'])+1
        assert [entry['path'] for entry in discover_isa_tests(isa,('*_counters',))['selected']]==['rv64uv-p-segment_counters']
        assert spike_profile('isa_test', Path(COUNTER_ISA_PROFILES['xk']))==('rv64gc_zkne','msu')
        assert isa_test_extension('rv64ui-p-add')=='i'
        assert isa_test_extension('hypervisor-svadu-p-translation')=='h_svadu'
        assert executable_section_bytes('  0 .text 00000020 abc\n   CONTENTS, ALLOC, CODE\n'
                                        '  1 .data 00000100 bcd\n   CONTENTS, ALLOC, DATA\n')==32
        profiles = sail_isa_overrides('// Default\n{"extensions":{"P":{},"V":{},'
                                      '"Zvabd":{"supported":true},"W":{}}}')
        assert profiles['rv64up']['extensions']['Zvabd']=={'supported':False}
        assert profiles['rv64uxw']['algebra']['memory_bank']=='AlgebraMemory_W'
        with patch.object(socket, 'socket', side_effect=PermissionError('blocked')):
            snapshot = gdb_snapshot(None, None, None, root, 0, None, 1)
        assert snapshot['status']=='ERROR' and snapshot['snapshot_status']=='NOT_CAPTURED'
        with patch(__name__+'.gdb_snapshot_attempt', side_effect=[
                dict(status='FAIL',port_in_use=True),dict(status='PASS')]) as attempt:
            snapshot = gdb_snapshot(None, None, None, root, 0, None, 1)
        assert snapshot['status']=='PASS' and attempt.call_count==2
        t=run([sys.executable,'-c','print(42)'],root/'command',5)
        assert t['status']=='PASS' and read_text(t['stdout']).strip()=='42'
        sp.write_text('core 0: 3 0x80000000 (0x0000a693a41f)\n')
        long_trace = trace_metrics([sp],'spike',d,{},{})
        assert (long_trace['dynamic_instruction_bytes'],long_trace['long_instruction_records'])==(6,1)
        sy = dict(test_operations=1, test_cycle_begin=0x100, test_instret_begin=0x104,
                  benchmark_begin=0x108, benchmark_end=0x10c, test_instret_end=0x10c,
                  test_cycle_end=0x110)
        sp.write_text('core 0: 3 0x100 (0x00000013) x27 0x10\n'
                      'core 0: 3 0x104 (0x00000013) x26 0x20\n'
                      'core 0: 3 0x108 (0x00000013)\n'
                      'core 0: 3 0x200 (0x00000013)\n'
                      'core 0: 3 0x10c (0x00000013) x24 0x23\n'
                      'core 0: 3 0x110 (0x00000013) x25 0x18\n')
        measured = trace_metrics([sp],'spike',d,sy,{})
        assert (measured['region_trace_records'],measured['raw_minstret_delta'],measured['raw_mcycle_delta'])==(2,3,8)
        sy = dict(benchmark_begin=0x108, benchmark_end_0=0x10c, benchmark_end_1=0x114)
        measured = trace_metrics([sp],'spike',d,sy,{})
        assert (measured['scope'],measured['region_trace_records'])==('benchmark_region',2)
        sy.pop('benchmark_end_0')
        sp.write_text(read_text(sp)+'core 0: 3 0x100 (0x00000013)\n')
        sy['benchmark_end'] = 0x100
        measured = trace_metrics([sp],'spike',d,sy,{})
        assert (measured['scope'],measured['region_trace_records'])==('benchmark_region',4)
        sy.pop('benchmark_end')
        measured = trace_metrics([sp],'spike',d,sy,{})
        assert (measured['scope'],measured['region_trace_records'])==('partial_benchmark_region',5)
        sy['benchmark_end_0'] = sy['benchmark_begin']
        measured = trace_metrics([sp],'spike',d,sy,{})
        assert (measured['scope'],measured['region_trace_records'])==('benchmark_region',0)
        ref_config = root/'config.json'
        ref_config.write_text('{}')
        key, profile = isa_reference_profile([sys.executable,'--config',str(ref_config)])
        same_config = root/'same-config.json'
        same_config.write_text('{}')
        assert isa_reference_profile([sys.executable,'--config='+str(same_config)])==(key,profile)
        reference = dict(tests={'simple':{'elf-a':{'spike':{key:0}}}})
        case = dict(trace_status='PASS',scope='benchmark_region',region_trace_records=0)
        apply_isa_reference(reference,dict(name='simple',elf_sha256='elf-a'),'spike',case,key)
        assert case['expected_region_instructions']==0 and case['trace_count_check']=='PASS'
        case['region_trace_records'] = 1
        apply_isa_reference(reference,dict(name='simple',elf_sha256='elf-a'),'spike',case,key)
        assert case['trace_count_check']=='FAIL'
        case = dict(trace_status='INCOMPLETE',scope='partial_benchmark_region',region_trace_records=1)
        apply_isa_reference(reference,dict(name='simple',elf_sha256='elf-a'),'spike',case,key)
        assert case['expected_region_instructions']==0 and 'trace_count_check' not in case
        case = dict(trace_status='PASS',scope='benchmark_region',region_trace_records=0)
        apply_isa_reference(reference,dict(name='simple',elf_sha256='elf-b'),'spike',case,key)
        assert case['trace_count_check']=='NO_REFERENCE' and case['isa_reference_status']=='ELF_SHA256_MISMATCH'
        sa.write_text('Counters 0x104 0xa 0x20\nCounters 0x108 0xc 0x21\n')
        measured = {}
        add_region_counters(measured,*sail_counter_samples([sa],0x104,0x108))
        assert measured==dict(raw_minstret_delta=2,raw_mcycle_delta=1,counter_region_retired=2)
        measured = {}
        add_region_counters(measured,*sail_counter_samples([sa],0x104,0x110))
        assert measured=={}
        add_region_counters(measured,(MASK64,17),(0,21))
        assert measured==dict(raw_minstret_delta=1,raw_mcycle_delta=4,counter_region_retired=1)
        assert counter_csr_write(0xb0201073)=='minstret'
        assert counter_csr_write(0xb0202073) is None
        measured = dict(counter_csr_writes=['minstret'])
        add_region_counters(measured,(82,17),(7,21))
        assert measured['raw_minstret_delta']==(7-82)&MASK64
        assert 'counter_region_retired' not in measured
        sample = dict(isa_inventory=inv, comparisons=[], benchmarks=[
            dict(name='counter-test',category='isa_test',test_kind='installed',instrumented=True,status='PASS',operations=0,
                 simulators={'spike':dict(status='PASS',returncode=0,htif_exit_observed=False)}),
            dict(name='rv64ui-p-add',category='isa_test',test_kind='installed',status='PASS'),
        ])
        json_path, csv_path = write_reports(sample, root/'reports')
        data = json.loads(read_text(json_path))
        reader = csv.DictReader(read_text(csv_path).splitlines())
        first, second = reader
        assert reader.fieldnames==data['csv_columns']
        assert all(first.values()) and all(second.values())
        assert first['operations']=='0'
        assert first['instructions_per_operation']==second['operations']=='NOT_APPLICABLE'
        assert first['gdb_remote_status']=='NOT_APPLICABLE'
        assert first['error']==second['error']=='NONE'
        assert data['benchmarks'][0]['simulators']['spike']['returncode']==0
        assert data['benchmarks'][0]['simulators']['spike']['htif_exit_observed'] is False
        assert len(data['benchmarks'])==2
        assert data['csv_columns']==list(CSV_FIELDS)
    print('SELF-TEST PASS: decoder, trace normalization, GPR effects, independent GDB status, counters, test discovery, ISA report, command runner')
    return 0


CSV_FIELDS = (
    'benchmark','extension','simulator','benchmark_status','status','result_check','htif_exit_value',
    'trace_status','scope','trace_kind','region_trace_records','expected_region_instructions',
    'trace_count_check','counter_region_retired','counter_check','static_region_bytes',
    'dynamic_instruction_bytes','unresolved_instruction_records','long_instruction_records',
    'unsupported_length_records','operations','instructions_per_operation','host_median_seconds',
    'timing_quality','differential_status','gdb_remote_status','gdb_error','failure_stage',
    'last_trap_pc','last_trap_instruction','last_trap_cause','error',
)


def csv_row(test, simulator, result):
    row = {field:result.get(field) for field in CSV_FIELDS}
    installed = test.get('test_kind')=='installed'
    instrumented = test.get('instrumented',False)
    debug = test.get('gdb_remote',{}) if simulator=='sail' else {}
    has_sail = simulator=='sail'
    trap = result.get('last_machine_trap',{})
    instruction = '0x%x' % trap['opcode'] if 'opcode' in trap else None
    if instruction and trap.get('mnemonic') not in (None,'unknown','.word'):
        instruction += ' ' + trap['mnemonic']
    row.update(
        benchmark=test['name'], extension=test.get('extension'), simulator=simulator,
        benchmark_status=test.get('status'), status=result.get('status',test.get('status')),
        trace_status=result.get('trace_status','NOT_RUN'),
        result_check=result.get('result_check','NOT_RUN' if installed else 'NOT_APPLICABLE'),
        trace_count_check=result.get('trace_count_check','NOT_RUN' if installed else 'NOT_APPLICABLE'),
        expected_region_instructions=(result.get('expected_region_instructions') if installed
                                      else 'NOT_APPLICABLE'),
        static_region_bytes=test.get('static_region_bytes'),
        unresolved_instruction_records=result.get('unknown_or_unresolved_records'),
        operations=test.get('operations') if instrumented else 'NOT_APPLICABLE',
        instructions_per_operation=(result.get('instructions_per_operation') if instrumented
                                    and test.get('operations') else 'NOT_APPLICABLE'),
        differential_status=test.get('differential_status','NOT_COMPARED'),
        gdb_remote_status=debug.get('status','NOT_RUN') if has_sail else 'NOT_APPLICABLE',
        gdb_error=(debug.get('error') or debug.get('reason') or 'NONE') if has_sail else 'NOT_APPLICABLE',
        failure_stage=result.get('failure_stage') or 'NONE',
        last_trap_pc='0x%x' % trap['mepc'] if trap else None,
        last_trap_instruction=instruction,
        last_trap_cause=trap.get('cause'),
        error=result.get('error') or result.get('reason') or test.get('error') or 'NONE',
    )
    return {field:'NOT_AVAILABLE' if value is None or value=='' else value
            for field,value in row.items()}


def write_report_pair(report, json_path, csv_path):
    with csv_path.open('w',encoding='utf-8',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=CSV_FIELDS)
        writer.writeheader()
        for test in report['benchmarks']:
            sims = test.get('simulators') or {'NOT_RUN':{}}
            writer.writerows(csv_row(test,simulator,result) for simulator,result in sims.items())
    data = dict(report,csv_columns=list(CSV_FIELDS))
    json_path.write_text(json.dumps(data,indent=2,ensure_ascii=False,allow_nan=False)+'\n',encoding='utf-8')


def write_reports(report, out, basename='report-riscv-test'):
    out.mkdir(parents=True,exist_ok=True)
    tests = report['benchmarks']
    selected = [b for b in tests if b.get('test_kind')=='installed']
    summary = dict(
        selected=len(selected), statuses=dict(Counter(b['status'] for b in selected)),
        completed=sum(b['status'] not in ('PENDING','RUNNING') for b in selected),
        discovered=len((report['isa_inventory'] or {}).get('selected',[])),
        simulator_statuses={sim:dict(Counter(b.get('simulators',{}).get(sim,{}).get('status','NOT_RUN')
                                            for b in selected)) for sim in ('spike','sail')})
    data = dict(report, category='isa_test', isa_summary=summary,
                summary=dict(Counter(b['status'] for b in tests)),
                debug_summary=dict(Counter(b.get('debug_status','SKIPPED') for b in tests)))
    json_path, csv_path = out/(basename+'.json'), out/(basename+'.csv')
    write_report_pair(data, json_path, csv_path)
    return json_path, csv_path


def main(argv=None, suite=None, profiler=None):
    args=arguments(argv, suite)
    if args.self_test:
        return self_test()
    root=args.riscv_root.expanduser().resolve(); out=args.output_dir.expanduser().resolve()
    tests=(args.tests_dir or root/'tests/share/riscv-tests/isa').expanduser().resolve()
    try:
        inventory = (suite.inventory(tests, args) if suite else
                     discover_isa_tests(tests, () if args.all_tests else args.test_pattern)) if not args.skip_tests else None
    except (OSError, KeyError, TypeError, ValueError) as e:
        print('ISA discovery: '+str(e), file=sys.stderr)
        return 2
    xlen = args.xlen if suite else 64
    basename = suite.basename if suite else 'report-riscv-test'
    def save_report(report):
        return write_reports(report, out, basename) if profiler is None else ()
    if (inventory is not None and inventory['error'] and args.tests_dir is None
            and (root/'tests/share/or1k-tests/isa').is_dir()):
        inventory['error'] = '%s contains OpenRISC tests. Use a RISC-V installation with --riscv-root (typically /opt/riscv).' % root
    if args.list_tests:
        for entry in inventory['selected']:
            print('%s\t%s%s' % (entry['status'],entry['path'], ('\t'+entry['error']) if entry['error'] else ''))
        print('Selected: %d | Ready: %d | Ignored: %d' % (len(inventory['selected']),sum(e['status']=='READY' for e in inventory['selected']),len(inventory['ignored'])))
        if inventory['error'] or inventory['unmatched_patterns']:
            print(inventory['error'] or 'Unmatched patterns: '+', '.join(inventory['unmatched_patterns']),file=sys.stderr)
            return 2
        return 1 if any(e['status']!='READY' for e in inventory['selected']) else 0
    reference_path = (args.isa_reference or Path(__file__).with_name('report-riscv-reference.json')).expanduser().resolve()
    try:
        reference = load_isa_reference(reference_path,args.isa_reference is not None)
        if args.write_isa_reference and args.write_isa_reference.expanduser().exists():
            raise ValueError('Reference output already exists: %s' % args.write_isa_reference)
    except (OSError,ValueError) as e:
        print('ISA reference: '+str(e),file=sys.stderr)
        return 2
    out.mkdir(parents=True,exist_ok=True)
    logs=Path(tempfile.mkdtemp(prefix='report-riscv-run-',dir=str(out)))
    gcc_prefix=args.gcc_prefix or root/'gcc'; gdb_prefix=args.gdb_prefix or root/'gdb'
    tools={k:probe(prefix/'bin'/name,name) for k,prefix,name in [
        ('gcc',gcc_prefix,TARGET+'-gcc'),('gdb',gdb_prefix,TARGET+'-gdb'),
        ('nm',gdb_prefix,TARGET+'-nm'),('objdump',gdb_prefix,TARGET+'-objdump'),
        ('spike',root/'sim','spike'),('sail',root/'sail','sail_riscv_sim')]}
    if suite and args.objdump is not None:
        tools['objdump'] = probe(args.objdump, str(args.objdump))
    for k in ('spike','sail'):
        override=getattr(args,k)
        if override is not None:
            tools[k]=str(override.expanduser().resolve()) if override.is_file() and os.access(str(override),os.X_OK) else None
    opcodes=(args.opcodes or root/'opcodes/share/riscv-opcodes/instr_dict.json').expanduser().resolve()
    report=dict(schema_version=5, created_utc=dt.datetime.now(dt.timezone.utc).isoformat(),
                host=dict(platform=platform.platform(),python=platform.python_version(),machine=platform.machine(),cpu_count=os.cpu_count()),
                config={k:str(v) if isinstance(v,Path) else [str(x) if isinstance(x,Path) else x for x in v] if isinstance(v,list) else v for k,v in vars(args).items()},
                tools={}, isa_inventory=inventory, artifacts=str(logs),
                isa_reference=dict(path=str(reference_path),sha256=sha256(reference_path)) if reference else None,
                isa_reference_profiles={}, notes=[
                f'All installed ISA ELF tests are selected by default, irrespective of execute permissions. Files outside RV{xlen} or malformed files are reported explicitly.',
                'All times are host process wall-clock times including startup and termination.',
                'Spike commit records and Sail instruction events are different trace types; Sail events are not a retirement counter.',
                'Dynamic instruction bytes are encoded instruction lengths, not physical fetch or cache traffic.',
                'Static bytes measure the address span from the start label to the furthest forward exit. Disjoint trap handlers contribute to dynamic bytes when executed.',
                'The CSV shows operations only for counter-instrumented tests. The JSON retains the operation unit for every measured test.',
                'Ordinary ISA counter samples are taken by the simulator before the start and end PCs. In-guest samples retain their existing instruction-overhead correction.',
                'If a region writes the retired counter or its controls, the raw delta is reported without deriving retired work or instructions per operation.',
                'CSV NOT_APPLICABLE means the test has no such measurement. NOT_AVAILABLE means the value could not be obtained. NONE means no error was recorded.',
                'Model mcycle values include counter read overhead and are not physical latency, CPI or IPC.',
                'Raw counts retain boot/idle records. Normalized counts exclude pre-entry and post-HTIF-exit records where recognized.',
                'ISA expected trace counts are matched by ELF, simulator executable and effective options. NO_REFERENCE means a complete region has no matching baseline. Spike and Sail use separate reference counts.',
                'Installed ISA tests check the result through HTIF. The XK counter test uses scalar Zkne AES in integer registers.',
                'Instrumented extension regions include validation and any traps between the two samples. Their operation count comes from the ELF. T covers a commit and an abort in M-mode, and H covers a guest load and store.',
                'For instrumented extension tests algorithm_instructions reports instructions retired in the measured region. Trace comparisons are diagnostic because the simulators emit different kinds of events.',
                'The remote debugger columns describe the Sail connection. Captured HTIF result ranges are compared byte for byte when the ELF provides result and result_end symbols.',
                'GDB validates the traced region end for ordinary ISA tests and captures counter registers for instrumented workloads. Diagnostic snapshots of failed Sail runs do not certify test success.',
                'GDB snapshots are excluded from timing and independent of the test status unless --require-gdb-remote is selected.',
                'The dynamic byte count includes 48-bit and 64-bit instructions. These long instructions are counted separately from unsupported lengths, which suppress the byte total.' ],
                benchmarks=[],comparisons=[],physical_latency_cycles=None,physical_throughput=None)
    if suite and inventory is not None:
        report['extension_suite'] = suite.metadata
    decoder=Decoder(None)
    try:
        decoder=Decoder(opcodes,xlen)
        if not decoder.entries:
            raise ValueError('No usable opcode entries')
        report['tools']['opcodes']=dict(path=str(opcodes),status='PASS',definitions=len(decoder.entries),sha256=sha256(opcodes))
    except (OSError,ValueError,TypeError) as e:
        report['tools']['opcodes']=dict(path=str(opcodes),status='ERROR',error=str(e))
    report['tools']['tests']=dict(path=str(tests),status='PASS' if tests.is_dir() else 'MISSING')
    for k,path in tools.items():
        if not path:
            report['tools'][k]=dict(status='MISSING',path=None)
            continue
        version=run([path,'--help' if k in ('spike','sail') else '--version'],logs/(k+'-version'),min(args.timeout,15))
        report['tools'][k]=dict(status='FOUND',path=path,probe=version)
    spike_base=[tools['spike'],'-p1'] if tools['spike'] and not args.skip_spike else None
    sail_base=[tools['sail']]+args.sail_arg if tools['sail'] and not args.skip_sail else None
    sail_help=''
    sail_overrides={}
    if sail_base:
        v=report['tools']['sail']['probe']; sail_help=read_text(v['stdout'])+read_text(v['stderr'])
        if args.sail_config:
            if not args.sail_config.is_file():
                report['notes'].append('Requested Sail configuration is missing; Sail disabled.')
                sail_base=None
            else:
                config=logs/'sail-config.json'; shutil.copyfile(args.sail_config,config)
                sail_base += ['--config',str(config)]
                report['sail_config_sha256']=sha256(config)
        elif '--print-default-config' in sail_help and '--validate-config' in sail_help:
            sail_arch = ['--rv32'] if xlen == 32 else []
            r=run([tools['sail'],*sail_arch,'--print-default-config'],logs/'sail-default-config',args.timeout)
            report['sail_config_probe']=r
            if r['status']=='PASS':
                config=logs/'sail-config.json'; shutil.copyfile(r['stdout'],config)
                validation=run(sail_base+['--config',str(config),'--validate-config'],logs/'sail-validate-config',args.timeout)
                report['sail_config_validation']=validation
                if validation['status']=='PASS':
                    sail_base += ['--config',str(config)]
                    report['sail_config_sha256']=sha256(config)
                    if ('--config-override' in sail_help and '--enable-experimental-extensions' in sail_help
                            and not any(arg.split('=',1)[0] in ('--config','--config-override','--rv32')
                                        for arg in args.sail_arg)):
                        try:
                            profiles = sail_isa_overrides(read_text(config),suite)
                        except (ValueError, TypeError, KeyError, AttributeError):
                            report['notes'].append('Automatic Sail ISA overrides could not be generated from the default configuration.')
                        else:
                            for name, profile in profiles.items():
                                path = logs/('sail-profile-'+name+'.json')
                                path.write_text(json.dumps(profile,indent=2)+'\n',encoding='utf-8')
                                sail_overrides[name] = str(path)
                            report['sail_isa_overrides'] = {
                                name: dict(path=path,sha256=sha256(Path(path)))
                                for name,path in sail_overrides.items()}
                else:
                    report['notes'].append('Sail could not validate the saved configuration; built-in default used.')
    packet_options = gdb_packet_options(tools['gdb'],logs,args.timeout) if tools['gdb'] and sail_base and not args.skip_gdb_remote else []
    report['gdb_packet_options'] = packet_options
    jobs=[]
    if inventory is not None:
        if inventory['error']:
            report['benchmarks'].append(dict(name='isa_discovery',category='isa_test',test_kind='discovery',status='ERROR',error=inventory['error']))
        for pattern in inventory['unmatched_patterns']:
            report['benchmarks'].append(dict(name=pattern,category='isa_test',test_kind='discovery',status='ERROR',error='No matching installed ISA test'))
        for entry in inventory['selected']:
            name=entry['path']
            path=tests/name
            if entry['status']=='READY':
                jobs.append(('isa_test','installed',name,path))
            else:
                report['benchmarks'].append(dict(name=name,category='isa_test',test_kind='installed',
                    status=entry['status'],error=entry['error'],elf=str(path),xlen=entry['xlen'],
                    extension=isa_test_extension(name)))
        print('ISA tests discovered: %d | Ready: %d | Not runnable: %d' % (
            len(inventory['selected']),sum(e['status']=='READY' for e in inventory['selected']),
            sum(e['status']!='READY' for e in inventory['selected'])),flush=True)
    if args.benchmarks:
        bdir=tests.parent/'benchmarks'
        found=[p for p in sorted(bdir.glob('*')) if elf64_riscv(p)]
        if not found:
            report['benchmarks'].append(dict(name='installed_benchmarks',category='isa_test',test_kind='application',status='SKIPPED',error='No installed ELF benchmarks; BUILD_BENCHMARKS=1 requires target libc/libm'))
        jobs.extend(('isa_test','application',p.name,p) for p in found)
    jobs.extend(('isa_test','external',p.name,p) for p in args.elf)
    # Register all jobs before execution so interrupted runs retain pending tests.
    pending = [dict(name=name,category=category,test_kind=kind,status='PENDING',
                    elf=str(elf),
                    extension=(counter_extension(name) if name.endswith('_counters') else None)
                              or isa_test_extension(name),
                    xlen=xlen if kind=='installed' else 64) for category,kind,name,elf in jobs]
    report['benchmarks'].extend(pending)
    save_report(report)
    def measure(job):
        idx, (category,kind,name,elf) = job
        folder=logs/('%03d-'%idx+safe_name(name)); folder.mkdir()
        item=dict(pending[idx],status='RUNNING',folder=str(folder))
        profiles={}

        elf=elf.expanduser().resolve()
        if suite and kind=='installed':
            if not suite.verify(elf, item, tools['objdump'], args):
                return idx,item,profiles
        elif not elf64_riscv(elf):
            item.update(status='ERROR',error='Not a little-endian RV64 RISC-V ET_EXEC ELF')
            return idx,item,profiles
        item.update(elf=str(elf),elf_sha256=sha256(elf))
        symbols,disassembly,inspection=inspect_elf(elf,folder,tools,args.timeout)
        item['inspection']=inspection
        begin, ends = benchmark_bounds(symbols)
        forward_ends = [end for end in ends if end>=begin]
        if forward_ends:
            item['static_region_bytes']=max(forward_ends)-begin
        elif not ends and inspection.get('executable_section_bytes') is not None:
            item['static_region_bytes']=inspection['executable_section_bytes']
        counters = counter_symbols(symbols)
        instrumented = bool(counters)
        if instrumented:
            item.update(instrumented=True, operations=counters['operations'], operations_unit='benchmark_operation')
        elif kind=='installed' and ends:
            item.update(operations=1, operations_unit='isa_test_execution')
        profile_elf = elf
        if suite and kind=='installed':
            profile_elf = suite.profile_elf(elf)
        elif kind=='installed' and name.endswith('_counters'):
            profile_elf = Path(COUNTER_ISA_PROFILES.get(item['extension'], name[:-len('_counters')]))
        profile_category = 'isa_test' if kind=='installed' else kind
        spike_command = spike_base
        if spike_command:
            isa, priv = (suite.spike_profile(args) if suite and kind=='installed'
                         else spike_profile(profile_category, profile_elf))
            if instrumented and 'zicntr' not in isa.split('_'):
                isa += '_zicntr'
            spike_command = spike_base + ['--isa='+(args.spike_isa or isa), '--priv='+priv] + args.spike_arg
        sail_command = sail_base
        if (sail_command and kind=='installed' and not args.sail_config
                and '--enable-experimental-extensions' in sail_help
                and '--enable-experimental-extensions' not in sail_command):
            sail_command = sail_command+['--enable-experimental-extensions']
        if sail_command and kind=='installed':
            counter_override = sail_overrides.get('counters-'+(item['extension'] or '')) if instrumented else None
            override = counter_override or sail_overrides.get(profile_elf.name) or sail_overrides.get(profile_elf.name.partition('-')[0])
            if override:
                sail_command = sail_command+['--config-override',override]
        sims={s:execute_sim(s,b,elf,folder,args,decoder,symbols,disassembly,
                            require_htif=kind=='installed' or (profiler is not None and 'tohost' in symbols),
                            sail_counter_trace='--trace-counter-pc' in sail_help,
                            timed_runner=profiler.timed_run if profiler else run,
                            sail_trace_flags=profiler.sail_flags(sail_help) if profiler else ())
              for s,b in [('spike',spike_command),('sail',sail_command)]}
        item['simulators']=sims
        if kind=='installed':
            for sim, command in [('spike',spike_command),('sail',sail_command)]:
                if not command:
                    continue
                try:
                    key, profile = isa_reference_profile(command)
                except OSError as e:
                    sims[sim]['isa_reference_error'] = str(e)
                    continue
                profiles[key] = profile
                sims[sim]['isa_reference_profile'] = key
                apply_isa_reference(reference,item,sim,sims[sim],key)
        sail_result = sims['sail']
        diagnostic = sail_result['status']!='PASS'
        instrumented_snapshot = instrumented and not diagnostic
        stop_pc = (sail_result.get('htif_exit_pc') if diagnostic else
                   symbols.get('benchmark_done') if instrumented_snapshot else sail_result.get('region_end_pc'))
        if args.skip_gdb_remote:
            item['gdb_remote']=dict(status='SKIPPED',reason='Remote GDB disabled by --skip-gdb-remote')
        elif not tools['gdb'] or not sail_command or '--gdb-server-port' not in sail_help:
            item['gdb_remote']=dict(status='SKIPPED',reason='GDB or the Sail remote server is unavailable')
        elif stop_pc is None and not (kind=='installed' and diagnostic):
            item['gdb_remote']=dict(status='SKIPPED',reason='No confirmed instruction boundary for remote GDB')
        else:
            item['gdb_remote']=gdb_snapshot(
                tools['gdb'],sail_command,elf,folder,stop_pc,
                args.timeout,packet_options,args.gdb_protocol_trace and '--trace-gdbserver' in sail_help,
                instrumented=instrumented_snapshot,diagnostic=diagnostic)
            g=item['gdb_remote']
            if g['status']=='PASS' and instrumented_snapshot:
                s=sims['sail']
                registers=g['registers']
                instret=(registers['s8']-registers['s10'])&MASK64
                cycles=(registers['s9']-registers['s11'])&MASK64
                expected=s.get('counter_region_retired')
                s.update(gdb_raw_minstret_delta=instret,gdb_raw_mcycle_delta=cycles,
                         gdb_counter_region_retired=(instret-1)&MASK64)
                g['counter_check']=('NOT_AVAILABLE' if expected is None else
                                    'PASS' if s['gdb_counter_region_retired']==expected else 'FAIL')
                if g['counter_check']=='FAIL':
                    g['status']='FAIL'; g['error']='GDB retired count differs from expected'
        if instrumented:
            for sim,s in sims.items():
                count=s.get('counter_region_retired')
                if count is not None and s['status']=='PASS':
                    s['algorithm_instructions']=count
                    s['instructions_per_operation']=count/item['operations']
                    if sim=='spike' and 'region_trace_records' in s:
                        s['counter_check']='PASS' if count==s['region_trace_records'] else 'FAIL'
                    if sim=='sail' and item['gdb_remote'].get('counter_check') in ('PASS','FAIL'):
                        s['counter_check']=item['gdb_remote']['counter_check']
        if item.get('operations_unit')=='isa_test_execution':
            for sim, result in sims.items():
                if result['status']=='PASS' and result.get('counter_region_retired') is not None:
                    count = result['counter_region_retired']
                    result.update(algorithm_instructions=count,instructions_per_operation=float(count))
        evaluate_benchmark(item,args.require_gdb_remote)
        return idx,item,profiles

    checkpoint = time.monotonic()
    def record(results):
        nonlocal checkpoint
        for idx,item,profiles in results:
            pending[idx].update(item)
            report['isa_reference_profiles'].update(profiles)
            sims = item.get('simulators',{})
            detail = ' | '+', '.join(k+': '+v['status'] for k,v in sims.items()) if sims else ''
            if sims:
                detail += ' | differential: '+item['differential_status']+' | GDB: '+item['debug_status']
            print('[%d/%d] %s | %s%s' % (idx+1,len(jobs),item['name'],item['status'],detail),flush=True)
            if time.monotonic()-checkpoint >= 2:
                save_report(report)
                checkpoint = time.monotonic()

    if suite and args.jobs > 1:
        with ThreadPoolExecutor(max_workers=args.jobs) as executor:
            record(executor.map(measure,enumerate(jobs)))
    else:
        record(map(measure,enumerate(jobs)))
    category = 'isa_test'
    by_name={i['name']:i for i in report['benchmarks']}
    for baseline,candidate in args.compare:
        if baseline not in by_name and candidate not in by_name:
            continue
        for sim in ('spike','sail'):
            ai,bi=by_name.get(baseline,{}),by_name.get(candidate,{})
            a=ai.get('simulators',{}).get(sim,{})
            b=bi.get('simulators',{}).get(sim,{})
            if ai.get('status')!='PASS' or bi.get('status')!='PASS' or a.get('trace_status')!='PASS' or b.get('trace_status')!='PASS' or a.get('scope')!=b.get('scope') or a.get('scope') not in ('benchmark_region','elf_entry_to_htif_exit') or (ai.get('operations') is not None and bi.get('operations') is not None and ai['operations']!=bi['operations']):
                if (baseline,candidate) in [tuple(x) for x in args.compare]:
                    report['comparisons'].append(dict(category=category,simulator=sim,baseline=baseline,candidate=candidate,status='NOT_COMPARED',reason='Successful traces of matching scope required'))
                continue
            corrected = 'algorithm_instructions' in a and 'algorithm_instructions' in b
            field='algorithm_instructions' if corrected else 'region_trace_records'
            na,nb=a.get(field),b.get(field)
            if not na or not nb:
                continue
            ba,bb=a.get('dynamic_instruction_bytes'),b.get('dynamic_instruction_bytes')
            report['comparisons'].append(dict(category=category,simulator=sim,baseline=baseline,candidate=candidate,status='PASS',count_metric=field,baseline_count=na,candidate_count=nb,instruction_reduction_percent=100*(1-nb/na),instruction_count_improvement_factor=na/nb,baseline_dynamic_bytes=ba,candidate_dynamic_bytes=bb,dynamic_byte_reduction_percent=100*(1-bb/ba) if ba and bb is not None else None,hardware_speedup=None, note='External workload equivalence must be established by the user.'))
    paths = profiler.write(report, out, args) if profiler else save_report(report)
    for path in paths:
        print(str(path))
    print('Logs: '+str(logs))
    if args.write_isa_reference:
        recorded = make_isa_reference(report)
        if not recorded['tests']:
            print('ISA reference: no complete, successful ISA traces to save',file=sys.stderr)
            return 2
        try:
            with args.write_isa_reference.expanduser().open('x',encoding='utf-8') as stream:
                json.dump(recorded,stream,indent=2,sort_keys=True,allow_nan=False)
                stream.write('\n')
        except OSError as e:
            print('ISA reference: '+str(e),file=sys.stderr)
            return 2
    if suite and args.build_only:
        return int(not report['benchmarks'] or any(i['status'] != 'PASS' for i in report['benchmarks']))
    if not any(i.get('simulators') for i in report['benchmarks']) or not (spike_base or sail_base):
        return 2
    if not any(i['status']=='PASS' for i in report['benchmarks']):
        return 1
    return 1 if any(i['status'] not in ('PASS','SKIPPED') for i in report['benchmarks']) or (not args.skip_spike and not spike_base) or (not args.skip_sail and not sail_base) or report['tools']['opcodes']['status']!='PASS' else 0


if __name__=='__main__':
    sys.exit(main())
