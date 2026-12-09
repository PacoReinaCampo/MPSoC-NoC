#=======================================================================
# Makefile for riscv-tensor-tests/isa
#-----------------------------------------------------------------------

generated := generated
suites := uxy uxyk
makefrags := $(addprefix $(generated)/rv64,$(addsuffix /Makefrag,$(suites)))
abi = $(if $(filter 64,$(XLEN)),lp64d,ilp32d)
RISCV_GCC_OPTS ?= -static -mcmodel=medany -fvisibility=hidden -nostdlib -nostartfiles

ifneq ($(MAKECMDGOALS),clean)
include $(makefrags)
endif

.DELETE_ON_ERROR:

$(makefrags) $(generated)/manifest.json $(generated)/sources.stamp &: $(src_dir)/isa/catalog.json $(src_dir)/isa/generate-tests.py
	$(PYTHON) "$(src_dir)/isa/generate-tests.py" --catalog "$(src_dir)/isa/catalog.json" --output "$(generated)"
	touch "$(generated)/sources.stamp"

isa/.directory:
	mkdir -p isa
	touch $@

harness = $(src_dir)/env/p/riscv_test.h $(src_dir)/env/p/link.ld $(src_dir)/env/encoding.h \
    $(src_dir)/isa/macros/scalar/test_macros.h $(src_dir)/isa/macros/tensor/extension_test.h

define compile_template
$$(rv64$(1)_p_tests:%=isa/%): isa/rv$$(XLEN)$(1)-p-%: $$(generated)/rv64$(1)/%.S $$(generated)/sources.stamp $$(harness) | isa/.directory
	$$(RISCV_GCC) -march=rv$$(XLEN)gc -mabi=$$(abi) $$(RISCV_GCC_OPTS) \
	    -I"$$(src_dir)/env/p" -I"$$(src_dir)/isa/macros/scalar" -I"$$(src_dir)/isa/macros/tensor" \
	    -T"$$(src_dir)/env/p/link.ld" $$< -o $$@
endef

$(foreach suite,$(suites),$(eval $(call compile_template,$(suite))))

$(generated)/%.S: | $(generated)/sources.stamp
	test -f "$@"

tests = $(foreach suite,$(suites),$(addprefix isa/,$(rv64$(suite)_p_tests)))
dumps = $(addsuffix .dump,$(tests))

%.dump: %
	$(RISCV_OBJDUMP) "$<" > "$@"

isa: $(generated)/manifest.json $(dumps)
