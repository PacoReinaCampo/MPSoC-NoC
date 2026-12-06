set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_arbiter_rr.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_buffer.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_demux.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_mux.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_vchannel_mux.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/core/main/peripheral_noc_main_dut.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/core/main/peripheral_noc_main_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/core/main/peripheral_noc_vector_pkg.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/core/main/peripheral_noc_vector_runner.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/core/main/peripheral_noc_main_testbench.vhd
