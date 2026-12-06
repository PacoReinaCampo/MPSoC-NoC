set -e
ghdl -a --std=08 ../../../../../../../verification/types/application/peripheral/bb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/types/library/peripheral/bb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/types/library/peripheral/bb/peripheral_testbench.vhd
