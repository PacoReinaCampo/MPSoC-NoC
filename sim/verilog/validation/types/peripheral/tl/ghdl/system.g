set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/tl/peripheral_tl_pkg.vhd
ghdl -a --std=08 ../../../../../../../validation/types/application/peripheral/tl/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/tl/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/tl/peripheral_testbench.vhd
