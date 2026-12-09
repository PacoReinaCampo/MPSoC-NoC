# See LICENSE for license details.

#ifndef EXTENSION_TEST_H
#define EXTENSION_TEST_H

#if defined(TEST_MACHINE_MODE)
#define RVTEST_VECTOR \
  .macro init; \
  RVTEST_VECTOR_ENABLE; \
  RVTEST_ENABLE_MACHINE; \
  .endm
#elif __riscv_xlen == 64
#define RVTEST_VECTOR RVTEST_RV64UV
#else
#define RVTEST_VECTOR RVTEST_RV32UV
#endif

  .macro CHECK_BYTES actual, expected, size
.Lcheck\@:
    lbu t0, 0(\actual)
    lbu t1, 0(\expected)
    bne t0, t1, fail
    addi \actual, \actual, 1
    addi \expected, \expected, 1
    addi \size, \size, -1
    bnez \size, .Lcheck\@
  .endm

#endif
