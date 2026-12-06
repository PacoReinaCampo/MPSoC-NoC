set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/ahb4/peripheral_ahb4_pkg.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/peripheral/ahb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/ahb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/peripheral/ahb4/peripheral_testbench.vhd
