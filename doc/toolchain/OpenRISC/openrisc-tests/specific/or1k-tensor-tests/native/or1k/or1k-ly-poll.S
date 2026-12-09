/* Check the pending and invalid statuses without retiring a pending job. */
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
	ly.poll	r3, r8
	check32 r3, 0
	ly.wait	r3, r8
	check32 r3, 1
	ly.poll	r3, r8
	check32 r3, 3
	finish_test

	tensor_fixtures
