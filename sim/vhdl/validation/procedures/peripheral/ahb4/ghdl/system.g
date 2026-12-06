set -e
ghdl -a --std=08 ../../../../../../../validation/procedures/application/peripheral/ahb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/peripheral/ahb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/procedures/library/peripheral/ahb4/peripheral_testbench.vhd
