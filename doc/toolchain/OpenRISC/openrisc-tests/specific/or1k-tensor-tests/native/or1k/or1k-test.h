/* Common reset and reporting helpers for the OpenRISC extension tests. */
#include <or1k-asm.h>
#include <or1k-sprs.h>

	.macro load32 dest, value
	l.movhi	\dest, hi(\value)
	l.ori	\dest, \dest, lo(\value)
	.endm

	.macro check32 actual, value
	load32 r21, \value
	l.sfne	\actual, r21
	OR1K_DELAYED_NOP(l.bf test_fail)
	.endm

	.macro finish_test
test_ok:
	load32 r3, 0x8000000d
	l.nop	0x2
	l.or	r3, r0, r0
	l.nop	0x1
test_fail:
	load32 r3, 0xbaaaaaad
	l.nop	0x2
	l.ori	r3, r0, 1
	l.nop	0x1
	.endm

	.section .vectors, "ax"
	.org 0x100
	l.ori	r1, r0, OR1K_SPR_SYS_SR_SM_MASK
	l.mtspr	r0, r1, OR1K_SPR_SYS_SR_ADDR
	l.mtspr	r0, r0, OR1K_SPR_TICK_TTMR_ADDR
	load32 r4, _start
	OR1K_DELAYED_NOP(l.jr r4)
