set -e
ghdl -a --std=08 ../../../../../../../validation/procedures/application/bfm/tl/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/bfm/tl/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/bfm/tl/peripheral_testbench.vhd
