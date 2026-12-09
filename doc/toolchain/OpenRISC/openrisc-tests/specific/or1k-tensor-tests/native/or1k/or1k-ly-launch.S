/* Check valid dispatch and rejection of an invalid ORYDX descriptor. */
#include "or1k-test.h"
#include "tensor-job.h"

	.text
	.global _start
_start:
	check_tensor_config
	load32 r4, invalid_job
	ly.launch r8, r4
	check32 r8, 0

	load32 r4, good_job
	load32 r6, 0xfeed
	.global test_insn
test_insn:
	ly.launch r8, r4
	check_handle
	ly.wait	r3, r8
	check32 r3, 1
	check32 r6, 0xfeed
	check_outputs
	finish_test

	tensor_fixtures
