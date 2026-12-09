#!/usr/bin/env python3
"""Generate the assembly source and test list from the GreenCard catalogue."""
import argparse
import json
import operator
import re
import struct
from pathlib import Path

SETVL = {'v': 0x7057, 'w': 0x700b, 'y': 0x702b}
PREFIXES = {'v': ('uv', 'uzvk'), 'w': ('uxw', 'uxwk'), 'y': ('uxy', 'uxyk')}
WORD_SIZE = {'8': 0, '16': 5, '32': 6, '64': 7}
SCALAR = 3
LEFT = (0x80000001, 0x12345678, 24, 0xffffffff)
RIGHT = (2, 0x77777777, 3, 1)
MASK32 = 0xffffffff
ALU = {
    'add': operator.add, 'sub': operator.sub, 'rsub': lambda a, b: b - a,
    'and': operator.and_, 'or': operator.or_, 'xor': operator.xor,
    'andn': lambda a, b: a & ~b, 'mul': operator.mul,
    'sll': lambda a, b: a << (b & 31), 'srl': lambda a, b: a >> (b & 31),
    'sra': lambda a, b: signed(a) >> (b & 31),
    'rol': lambda a, b: (a << (b & 31)) | (a >> ((-b) & 31)),
    'ror': lambda a, b: (a >> (b & 31)) | (a << ((-b) & 31)),
    'minu': min, 'maxu': max,
    'min': lambda a, b: min(signed(a), signed(b)),
    'max': lambda a, b: max(signed(a), signed(b)),
}
MEMORY = re.compile(
    r'([ls])(?:(s)|([ou])x)?(?:seg([2-8]))?(?:e|ei)(8|16|32|64)(?:ff)?_[vwy]'
)
CASE_RE = re.compile(r'[a-z][a-z0-9_]*\Z')


def signed(value):
    return (value ^ 0x80000000) - 0x80000000



def trunc_divide(a, b):
    return (-1 if (a < 0) != (b < 0) else 1) * (abs(a) // abs(b))


def reverse_bits(value, width):
    return int(f'{value:0{width}b}'[::-1], 2)


def carryless(a, b):
    result = 0
    for bit in range(64):
        if b & (1 << bit):
            result ^= a << bit
    return result


def signed_remainder(a, b):
    return a - trunc_divide(a, b) * b


UNARY = {
    'brev': lambda a: reverse_bits(a, 32),
    'brev8': lambda a: int.from_bytes(bytes(reverse_bits(b, 8) for b in a.to_bytes(4, 'little')), 'little'),
    'rev8': lambda a: int.from_bytes(a.to_bytes(4, 'little'), 'big'),
    'clz': lambda a: 32 - a.bit_length(),
    'ctz': lambda a: (a & -a).bit_length() - 1 if a else 32,
    'cpop': lambda a: bin(a).count('1'),
}
ALU.update({
    'div': lambda a, b: trunc_divide(signed(a), signed(b)), 'divu': operator.floordiv,
    'rem': lambda a, b: signed_remainder(signed(a), signed(b)), 'remu': operator.mod,
    'abd': lambda a, b: abs(signed(a) - signed(b)), 'abdu': lambda a, b: abs(a - b),
    'mulh': lambda a, b: (signed(a) * signed(b)) >> 32,
    'mulhu': lambda a, b: (a * b) >> 32,
    'mulhsu': lambda a, b: (signed(a) * b) >> 32,
    'sadd': lambda a, b: max(-0x80000000, min(0x7fffffff, signed(a) + signed(b))),
    'saddu': lambda a, b: min(MASK32, a + b),
    'ssub': lambda a, b: max(-0x80000000, min(0x7fffffff, signed(a) - signed(b))),
    'ssubu': lambda a, b: max(0, a - b),
})
FP = {
    'fadd': operator.add, 'fsub': operator.sub, 'frsub': lambda a, b: b - a,
    'fmul': operator.mul, 'fdiv': operator.truediv, 'frdiv': lambda a, b: b / a,
    'fmin': min, 'fmax': max,
}


def floating_words(values):
    return struct.pack('<' + 'f' * len(values), *values)


def directive(word, size):
    return '\n'.join(f'  .2byte {(word >> shift) & 0xffff:#06x}'
                     for shift in range(0, size * 8, 16))


def set_length(family, lanes, sew, alternate=False):
    vtype = ((sew.bit_length() - 4) << 3) | (0x100 if alternate else 0)
    word = SETVL[family] | (vtype << 20) | (11 << 15) | (10 << 7)
    return [f'  li a1, {lanes}', directive(word, 4), '  bne a0, a1, fail']


def transfer(store, width, register, label):
    opcode = 0x27 if store else 0x07
    word = opcode | (register << 7) | (WORD_SIZE[str(width)] << 12) | (10 << 15) | (1 << 25)
    return [f'  la a0, {label}', directive(word, 4)]


def array(label, data):
    return [f'{label}:', *[
        '  .byte ' + ', '.join(f'{value:#04x}' for value in data[index:index + 16])
        for index in range(0, len(data), 16)
    ]]


def words(values, width):
    return b''.join(value.to_bytes(width, 'little') for value in values)


def check(symbol, size, index):
    return [
        f'  la a0, {symbol}', f'  la a1, expected_{index}', f'  li a2, {size}',
        '  CHECK_BYTES a0, a1, a2',
    ]


def vector_setup(family, width, left, right):
    return [*set_length(family, len(left), width),
            *transfer(False, width, 16, 'left'), *transfer(False, width, 24, 'right')]


def catalogue_word(row, family, memory=False):
    bits = row['bits']
    match, mask = (int(row[key], 16) for key in ('match', 'mask'))
    if (len(bits) not in (32, 48) or set(bits) - {'0', '1', '-'}
            or int(bits.replace('-', '0'), 2) != match
            or int(''.join('0' if bit == '-' else '1' for bit in bits), 2) != mask):
        raise ValueError(f'Invalid opcode row: {row}')
    size = len(bits) // 8
    if (size == 4 and (match & 3 != 3 or match & 31 == 31)
            or size == 6 and match & 63 != 31):
        raise ValueError(f'Invalid instruction length: {row}')
    operands = {
        family + 'd': (8, 7), family + 's3': (8, 7),
        family + 's2': (16, 20), family + 's2x8': (16, 20), family + 's1': (24, 15),
        family + 'm': (1, 25), 'rd': (12, 7), 'rs1': (10 if memory else 13, 15),
        'rs2': (11, 20), 'simm5': (SCALAR, 15), 'zimm5': (SCALAR, 15),
        'zimm6lo': (SCALAR, 15),
    }
    word = match
    for field in row['fields']:
        value, shift = operands.get(field, (0, 0))
        word |= (value << shift) & ~mask
    return word, size


def memory_case(family, form, index):
    kind, strided, indexed, segments, eew = form.groups()
    store = kind == 's'
    fields, width = int(segments or 1), int(eew)
    byte_width = width // 8
    stride = (fields + int(bool(strided or indexed))) * byte_width
    lanes = 2
    planar = [[11 * (field + 1), 11 * (field + 1) + 7] for field in range(fields)]
    interleaved = bytearray(lanes * stride)
    for field, values in enumerate(planar):
        for lane, value in enumerate(values):
            offset = lane * stride + field * byte_width
            interleaved[offset:offset + byte_width] = value.to_bytes(byte_width, 'little')

    result = f'result_{index}'
    expected = f'expected_{index}'
    before = set_length(family, lanes, width)
    data = ['  .balign 16']
    if indexed:
        data += array('offsets', words((stride, 0), byte_width))
        before += transfer(False, width, 16, 'offsets')
        planar = [values[::-1] for values in planar]
    if strided:
        before += [f'  li a1, {stride}']

    after = []
    if store:
        for field, values in enumerate(planar):
            label = f'input_{field}'
            data += array(label, words(values, byte_width))
            before += transfer(False, width, 8 + field, label)
        before += [f'  la a0, {result}']
        after += check(result, len(interleaved), index)
        data += [f'{result}:', f'  .zero {len(interleaved)}', *array(expected, interleaved)]
    else:
        data += array('input', interleaved)
        before += ['  la a0, input']
        planar_data = words((value for values in planar for value in values), byte_width)
        for field in range(fields):
            after += transfer(True, width, 8 + field, f'{result}+{field * lanes * byte_width}')
        after += check(result, len(planar_data), index)
        data += [f'{result}:', f'  .zero {len(planar_data)}', *array(expected, planar_data)]
    return before, after, data, 'semantic'



def smoke_setup(family, name, row, memory):
    operation = name[1:] if name[0] in 'vwy' else name
    extensions = {extension[5:] for extension in row['extensions'] if extension.startswith('rv_z')}
    # The low 8-bit formats are inputs narrowed from 32 bits or widened to
    # 16/32 bits. Use their architectural SEW rather than the output width.
    width, alternate, lanes = 32, False, 4
    if operation.startswith(('clmul', 'sext_' + family + 'f8', 'zext_' + family + 'f8')):
        width = 64
    elif operation.startswith(('fext_', 'fncvt_f_f_q', 'fncvt_sat_f_f_q',
                               'fncvtbf16_sat_', 'fqw', 'qwbdot', 'qwdot')):
        width = 8
    elif operation.startswith(('wabda', 'fwbdota', 'fwdota', 'fwmaccbf16', 'fwcvtbf16',
                               'fncvtbf16')):
        width = 16
        alternate = operation.startswith(('fwbdota', 'fwdota'))
    elif operation.startswith('sm3'):
        lanes = 8

    if memory:
        width_hint = re.search(r'(?:ei?|re)(8|16|32|64)', name)
        width = int(width_hint[1]) if width_hint else 8
    before = [*set_length(family, lanes, width, alternate), '  la a0, scratch',
              '  li a3, 0', '  li a1, 0', '  fmv.w.x fa3, zero']

    if any(extension.startswith('t') for extension in extensions):
        if operation.startswith('t') or operation.startswith(('msettk', 'msettm')):
            widen = 3 if operation.startswith(('tmms', 'tmmu')) else 1
            if widen == 3:
                width = 8
            if operation.startswith('tfmm_alt_'):
                widen, width = 2, 16
            vtype = ((width.bit_length() - 4) << 3) | (0x100 if '_alt_' in name else 0)
            configure = 0x84007000 | (SETVL[family] & 0x7f) | (13 << 15) | (11 << 20)
            before = [
                '  li t0, 0x20000000', '  csrs mstatus, t0',
                f'  li a3, {widen}', f'  li a1, {vtype}', directive(configure, 4),
                '  la a0, scratch', '  li a3, 0', '  li a1, 0',
            ]
    return before


def make_case(family, name, row, index):
    memory = len(row['bits']) == 32 and int(row['match'], 16) & 0x7f in (7, 0x27)
    word, size = catalogue_word(row, family, memory)
    operation, _, suffix = name[1:].partition('_')
    if name.endswith(('setmtype', 'setmtypei')):
        word &= ~(31 << 7)
    alu_format = suffix in (family * 2, family + 'i', family + 'x')
    memory_form = MEMORY.fullmatch(name[1:]) if memory else None

    if memory_form:
        return word, size, memory_case(family, memory_form, index)

    result = f'result_{index}'
    width = 32
    if operation in ALU and alu_format:
        right_values = RIGHT if suffix == family * 2 else (SCALAR,) * len(LEFT)
        reference = [ALU[operation](a, b) & MASK32 for a, b in zip(LEFT, right_values)]
        before = vector_setup(family, 32, LEFT, RIGHT) + [f'  li a3, {SCALAR}']
        data = (['  .balign 16', *array('left', words(LEFT, 4)), *array('right', words(RIGHT, 4)),
                 f'{result}:', '  .zero 16', *array(f'expected_{index}', words(reference, 4))])
    elif operation in UNARY and suffix == family:
        before = [*set_length(family, 4, 32), *transfer(False, 32, 16, 'left')]
        reference = [UNARY[operation](value) for value in LEFT]
        data = ['  .balign 16', *array('left', words(LEFT, 4)), f'{result}:', '  .zero 16',
                *array(f'expected_{index}', words(reference, 4))]
    elif operation in ('clmul', 'clmulh') and suffix in (family * 2, family + 'x'):
        left = (0x8000000000000001, 0x8000000000000000)
        right = (3, 5)
        width = 64
        rhs = right if suffix == family * 2 else (SCALAR,) * len(left)
        shift = 64 if operation == 'clmulh' else 0
        reference = [(carryless(a, b) >> shift) & ((1 << 64) - 1) for a, b in zip(left, rhs)]
        before = vector_setup(family, width, left, right) + [f'  li a3, {SCALAR}']
        data = ['  .balign 16', *array('left', words(left, 8)), *array('right', words(right, 8)),
                f'{result}:', '  .zero 16', *array(f'expected_{index}', words(reference, 8))]
    elif operation in FP and suffix in (family * 2, family + 'f'):
        # Dyadic operands give exactly representable single-precision results.
        left, right = (1.0, -2.0, 4.0, -0.5), (2.0, 0.5, -0.25, -4.0)
        rhs = right if suffix == family * 2 else (2.0,) * len(left)
        before = vector_setup(family, 32, left, right) + ['  li a3, 0x40000000', '  fmv.w.x fa3, a3']
        reference = [FP[operation](a, b) for a, b in zip(left, rhs)]
        data = ['  .balign 16', *array('left', floating_words(left)), *array('right', floating_words(right)),
                f'{result}:', '  .zero 16', *array(f'expected_{index}', floating_words(reference))]
    elif operation == 'aesz':
        # Known AES AddRoundKey fixture from riscv-tests.
        left = (0x00112233, 0x44556677, 0x8899aabb, 0xccddeeff)
        right = (0x00010203, 0x04050607, 0x08090a0b, 0x0c0d0e0f)
        reference = (0x00102030, 0x40506070, 0x8090a0b0, 0xc0d0e0f0)
        before = set_length(family, 4, 32) + transfer(False, 32, 16, "left")
        before += transfer(False, 32, 8, 'aes_state')
        data = (['  .balign 16', *array('left', words(right, 4)),
                 *array('aes_state', words(left, 4)), f'{result}:', '  .zero 16',
                 *array(f'expected_{index}', words(reference, 4))])
    else:
        return word, size, (smoke_setup(family, name, row, memory), [], [], 'smoke')

    after = [*transfer(True, width, 8, result), *check(result, 16, index)]
    return word, size, (before, after, data, 'semantic')


def assembly(family, name, rows):
    code, data, variants = [], [], []
    for index, row in enumerate(rows):
        word, size, (before, after, fixture, coverage) = make_case(family, name, row, index)
        # Each variant needs independent data labels and setup.
        rename = re.compile(r'\b(left|right|offsets|input(?:_[0-9]+)?|aes_state)\b')
        scoped = lambda lines: [rename.sub(lambda match: f'{match[0]}_{index}', line) for line in lines]
        code += [f'  li TESTNUM, {2 + index}', *scoped(before),
                 f'  .globl test_insn_{index}', f'test_insn_{index}:',
                 directive(word, size), *scoped(after), '']
        data += scoped(fixture)
        variants.append(dict(row, word=hex(word), size=size, coverage=coverage))

    header = ['# See LICENSE for license details.', '# Generated by isa/generate-tests.py.',
              f'# {name}', '#include "riscv_test.h"', '#include "test_macros.h"',
              '#include "extension_test.h"', '', 'RVTEST_VECTOR', 'RVTEST_CODE_BEGIN', '']
    if any(ext.startswith(f'rv_z{family}t') for row in rows for ext in row['extensions']):
        header.insert(3, '#define TEST_MACHINE_MODE 1')
    footer = ['  TEST_PASSFAIL', '', 'RVTEST_CODE_END', '', '  .data', 'RVTEST_DATA_BEGIN',
              '', '  .balign 64', 'scratch:', '  .zero 4096', '', *data, '',
              'RVTEST_DATA_END', '']
    return '\n'.join(header + code + footer), variants


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--catalog', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    catalogue = json.loads(args.catalog.read_text())
    family = catalogue['family']
    suites = PREFIXES[family]
    manifest = {}
    names = {suite: [] for suite in suites}
    for name, rows in sorted(catalogue['instructions'].items()):
        if not CASE_RE.fullmatch(name) or not rows:
            raise ValueError(f'Invalid instruction: {name}')
        suite = suites[1] if all(row['extensions'][0].startswith(f'rv_z{family}k') for row in rows) else suites[0]
        source, variants = assembly(family, name, rows)
        group = args.output / f'rv64{suite}'
        group.mkdir(parents=True, exist_ok=True)
        (group / f'{name}.S').write_text(source)
        names[suite].append(name)
        manifest[name] = {'suite': suite, 'variants': variants}

    for suite, instructions in names.items():
        name = f'rv64{suite}'
        body = ' \\\n\t'.join(instructions)
        (args.output / name / 'Makefrag').write_text(
            f'{name}_sc_tests = \\\n\t{body}\n\n'
            f'{name}_p_tests = $(addprefix rv$(XLEN){suite}-p-, $({name}_sc_tests))\n'
        )
    result = {key: catalogue[key] for key in ('schema_version', 'family', 'sources', 'rows')}
    result['instructions'] = manifest
    (args.output / 'manifest.json').write_text(json.dumps(result, indent=2) + '\n')


if __name__ == '__main__':
    main()
