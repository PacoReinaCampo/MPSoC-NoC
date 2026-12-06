set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/apb4/peripheral_apb4_pkg.vhd
ghdl -a --std=08 ../../../../../../../validation/types/application/peripheral/apb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/apb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/apb4/peripheral_testbench.vhd
