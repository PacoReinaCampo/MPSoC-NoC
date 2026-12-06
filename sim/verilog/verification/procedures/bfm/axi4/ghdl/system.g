set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/axi4/peripheral_axi4_pkg.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/bfm/axi4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/axi4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/axi4/peripheral_testbench.vhd
