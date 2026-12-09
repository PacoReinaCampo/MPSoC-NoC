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
	ly.perm.n r3, r4, r5
	check32 r3, 0xff88f888
	load32 r4, 0xfedcba98
	load32 r5, 0x32107654
	ly.perm.n r3, r4, r5
	check32 r3, 0xba98fedc
	load32 r5, 0x54761032
	ly.perm.n r3, r4, r5
	check32 r3, 0xdcfe98ba
	load32 r5, 0x67452301
	ly.perm.n r3, r4, r5
	check32 r3, 0xefcdab89
	finish_test
