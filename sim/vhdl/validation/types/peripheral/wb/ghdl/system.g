set -e
ghdl -a --std=08 ../../../../../../../validation/types/application/peripheral/wb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/wb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/types/library/peripheral/wb/peripheral_testbench.vhd
