set -e
ghdl -a --std=08 ../../../../../../../verification/procedures/application/bfm/bb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/bb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/bfm/bb/peripheral_testbench.vhd
