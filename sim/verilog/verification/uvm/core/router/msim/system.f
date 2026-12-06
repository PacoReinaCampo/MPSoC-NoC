###################################################################################
##                                            __ _      _     _                  ##
##                                           / _(_)    | |   | |                 ##
##                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |                 ##
##               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |                 ##
##              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |                 ##
##               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|                 ##
##                  | |                                                          ##
##                  |_|                                                          ##
##                                                                               ##
##                                                                               ##
##              Peripheral for MPSoC                                             ##
##              Multi-Processor System on Chip                                   ##
##                                                                               ##
###################################################################################

+define+UVM_NO_DPI
+incdir+../../../../../../../verification/uvm/src
../../../../../../../verification/uvm/src/uvm_pkg.sv
../../../../../../../rtl/verilog/code/core/main/peripheral_arbiter_rr.sv
../../../../../../../rtl/verilog/code/core/main/peripheral_noc_buffer.sv
../../../../../../../rtl/verilog/code/core/main/peripheral_noc_demux.sv
../../../../../../../rtl/verilog/code/core/main/peripheral_noc_mux.sv
../../../../../../../rtl/verilog/code/core/main/peripheral_noc_vchannel_mux.sv
../../../../../../../rtl/verilog/code/core/router/peripheral_noc_router_lookup_slice.sv
../../../../../../../rtl/verilog/code/core/router/peripheral_noc_router_lookup.sv
../../../../../../../rtl/verilog/code/core/router/peripheral_noc_router_input.sv
../../../../../../../rtl/verilog/code/core/router/peripheral_noc_router_output.sv
../../../../../../../rtl/verilog/code/core/router/peripheral_noc_router.sv
../../../../../../../verification/uvm/application/core/router/peripheral_noc_router_dut.sv
../../../../../../../verification/uvm/application/core/router/peripheral_noc_router_design.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_vector_interface.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_router_test_pkg.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_router_test.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_router_testbench.sv
