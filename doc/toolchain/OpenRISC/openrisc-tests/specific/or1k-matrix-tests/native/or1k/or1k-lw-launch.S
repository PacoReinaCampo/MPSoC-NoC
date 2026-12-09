#include "or1k-test.h"

	.text
	.global _start
_start:
	load32 r4, multi_job
	lw.launch r8, r4
	check32 r8, 0
	load32 r4, job
	.global test_insn
test_insn:
	lw.launch r8, r4
	l.sfeqi r8, 0
	OR1K_DELAYED_NOP(l.bf test_fail)
	lw.wait r3, r8
	check32 r3, 1
	load32 r4, result
	l.lwz r3, 0(r4)
	check32 r3, 42
	finish_test

agent:
	l.ori	r4, r0, 42
	l.sw	0(r3), r4
	OR1K_DELAYED_NOP(l.jr r9)

	.data
	.balign 4
job:
	.long	1, 0, 0, 1, agents
multi_job:
	.long	1, 0, 0, 2, agents
agents:
	.long	agent, result, completion
	.long	agent, result, completion
result:
	.long	0
completion:
	.space	8
