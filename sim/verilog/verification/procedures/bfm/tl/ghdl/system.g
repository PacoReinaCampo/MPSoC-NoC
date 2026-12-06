set -e
ghdl -a --std=08 ../../../../../../../verification/procedures/application/bfm/tl/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/tl/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/tl/peripheral_testbench.vhd
