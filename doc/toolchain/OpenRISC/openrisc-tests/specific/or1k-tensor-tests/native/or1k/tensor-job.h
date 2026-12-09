/* Shared jobs and status checks for the ORYDX32 instruction tests. */

	.macro check_tensor_config
	l.mfspr	r3, r0, 0xc001
	check32 r3, 1
	l.mfspr	r3, r0, 0xc002
	l.sfltui r3, 2
	OR1K_DELAYED_NOP(l.bf test_fail)
	.endm

	.macro check_handle
	l.sfeqi	r8, 0
	OR1K_DELAYED_NOP(l.bf test_fail)
	.endm

	.macro check_outputs
	load32 r4, data
	l.lwz	r3, 8(r4)
	check32 r3, 30
	l.lwz	r3, 20(r4)
	check32 r3, 70
	load32 r4, completion
	l.lwz	r3, 0(r4)
	check32 r3, 1
	l.lwz	r3, 4(r4)
	check32 r3, 0
	l.lwz	r3, 8(r4)
	check32 r3, 1
	l.lwz	r3, 12(r4)
	check32 r3, 0
	.endm

	.macro tensor_fixtures
agent_add:
	l.lwz	r4, 0(r3)
	l.lwz	r5, 4(r3)
	l.add	r6, r6, r4
	l.add	r6, r6, r5
	l.sw	8(r3), r6
	OR1K_DELAYED_NOP(l.jr r9)
agent_fault:
	l.trap	0

	.data
	.balign 4
good_job:
	.long	1, 1, buffer, 2, agents
invalid_job:
	.long	2, 0, 0, 0, 0
fault_job:
	.long	1, 0, 0, 1, fault_agent
buffer:
	.long	data, 4, 2, shape
shape:
	.long	2, 12, 3, 4
agents:
	.long	agent_add, data, completion
	.long	agent_add, data + 12, completion + 8
fault_agent:
	.long	agent_fault, 0, completion + 16
data:
	.long	10, 20, 0, 30, 40, 0
completion:
	.space	24
	.endm
