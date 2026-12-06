set -e
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_arbiter_rr.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_buffer.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_demux.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_mux.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_vchannel_mux.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/router/peripheral_noc_router_lookup_slice.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/router/peripheral_noc_router_lookup.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/router/peripheral_noc_router_input.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/router/peripheral_noc_router_output.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/router/peripheral_noc_router.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/core/router/peripheral_noc_router_dut.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/application/core/router/peripheral_noc_router_design.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/core/router/peripheral_noc_vector_pkg.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/core/router/peripheral_noc_vector_runner.vhd
ghdl -a --std=08 ../../../../../../../verification/procedures/library/core/router/peripheral_noc_router_testbench.vhd
