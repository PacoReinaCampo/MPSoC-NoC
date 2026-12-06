set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/bb/peripheral_bb_pkg.vhd
ghdl -a --std=08 ../../../../../../../validation/types/application/peripheral/bb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/bb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/bb/peripheral_testbench.vhd
