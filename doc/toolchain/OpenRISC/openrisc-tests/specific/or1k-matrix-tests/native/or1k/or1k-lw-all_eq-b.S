/* Check ORWDX32 packed results against the native matrix fixture. */
#include "or1k-test.h"

	.text
	.global _start
_start:
	l.mfspr	r3, r0, 0xc000
	check32 r3, 0x103
	load32 r4, 0x80f17f8f
	load32 r5, 0x807f01f1
	load32 r3, 0x7ff78001
	.global test_insn
test_insn:
	lw.all_eq.b r3, r4, r5
	check32 r3, 0x00000000
	load32 r4, 0x11223344
	load32 r5, 0x11223344
	load32 r3, 0
	lw.all_eq.b r3, r4, r5
	check32 r3, 0xffffffff
	finish_test
