set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/wb/peripheral_wb_pkg.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/bfm/wb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/wb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/wb/peripheral_testbench.vhd
