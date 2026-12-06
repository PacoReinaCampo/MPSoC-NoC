set -e
ghdl -a --std=08 ../../../../../../../validation/procedures/application/peripheral/wb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/peripheral/wb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/peripheral/wb/peripheral_testbench.vhd
