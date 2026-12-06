set -e
ghdl -a --std=08 ../../../../../../../validation/procedures/application/peripheral/tl/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/peripheral/tl/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/peripheral/tl/peripheral_testbench.vhd
