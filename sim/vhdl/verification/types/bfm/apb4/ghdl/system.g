set -e
ghdl -a --std=08 ../../../../../../../verification/types/application/bfm/apb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/types/library/bfm/apb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/types/library/bfm/apb4/peripheral_testbench.vhd
