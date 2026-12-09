/* Check acquired results, retirement, and agent fault status. */
#include "or1k-test.h"
#include "tensor-job.h"

	.text
	.global _start
_start:
	check_tensor_config
	load32 r4, good_job
	ly.launch r8, r4
	check_handle
	.global test_insn
test_insn:
	ly.wait	r3, r8
	check32 r3, 1
	check_outputs
	ly.wait	r3, r8
	check32 r3, 3

	load32 r4, fault_job
	ly.launch r8, r4
	check_handle
	ly.wait	r3, r8
	check32 r3, 2
	load32 r4, completion
	l.lwz	r3, 16(r4)
	check32 r3, 2
	l.lwz	r3, 20(r4)
	check32 r3, 0xe00
	finish_test

	tensor_fixtures
