/* Check the base illegal-instruction exception on Or1ksim. */
#include "or1k-test.h"

	.org 0x700
	l.addi	r6, r6, 1
	l.mfspr	r7, r0, OR1K_SPR_SYS_EPCR_BASE
	load32 r12, test_insn
	l.sfne	r7, r12
	OR1K_DELAYED_NOP(l.bf test_fail)
	l.addi	r7, r7, 4
	l.mtspr	r0, r7, OR1K_SPR_SYS_EPCR_BASE
	l.rfe

	.text
	.global _start
_start:
	l.or	r6, r0, r0
	load32 r3, 0x7ff78001
	load32 r4, 0x80f17f8f
	load32 r5, 0x807f01f1
	.global test_insn
test_insn:
	lv.add.b r3, r4, r5
	check32 r6, 1
	check32 r3, 0x7ff78001
	ly.add.b r3, r4, r5
	check32 r3, 0x00708080
	finish_test
