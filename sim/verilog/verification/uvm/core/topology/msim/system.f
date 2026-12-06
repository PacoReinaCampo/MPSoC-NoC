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

###################################################################################
##                                                                               ##
## Copyright (c) 2015-2016 by the author(s)                                      ##
##                                                                               ##
## Permission is hereby granted, free of charge, to any person obtaining a copy  ##
## of this software and associated documentation files (the "Software"), to deal ##
## in the Software without restriction, including without limitation the rights  ##
## to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
## copies of the Software, and to permit persons to whom the Software is         ##
## furnished to do so, subject to the following conditions:                      ##
##                                                                               ##
## The above copyright notice and this permission notice shall be included in    ##
## all copies or substantial portions of the Software.                           ##
##                                                                               ##
## THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
## IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
## FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
## AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
## LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
## OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
## THE SOFTWARE.                                                                 ##
##                                                                               ##
## ============================================================================= ##
## Author(s):                                                                    ##
##   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
##                                                                               ##
###################################################################################

+incdir+../../../../../../../verification/uvm/library/core/topology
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
../../../../../../../rtl/verilog/code/core/topology/peripheral_noc_mesh2d.sv
../../../../../../../rtl/verilog/code/core/topology/peripheral_noc_mesh3d.sv
../../../../../../../rtl/verilog/code/core/topology/peripheral_noc_mesh4d.sv
../../../../../../../verification/uvm/application/core/topology/peripheral_noc_topology_dut.sv
../../../../../../../verification/uvm/library/core/topology/peripheral_noc_topology_transport_transaction.sv
../../../../../../../verification/uvm/library/core/topology/peripheral_noc_topology_transport_generator.sv
../../../../../../../verification/uvm/library/core/topology/peripheral_noc_topology_transport_interface.sv
../../../../../../../verification/uvm/application/core/topology/peripheral_noc_topology_design.sv
../../../../../../../verification/uvm/library/core/topology/peripheral_noc_topology_uvm_interface.sv
../../../../../../../verification/uvm/library/core/topology/peripheral_noc_topology_uvm_test.sv
../../../../../../../verification/uvm/library/core/topology/peripheral_noc_topology_bench.sv
../../../../../../../verification/uvm/application/core/topology/peripheral_noc_topology_testbench.sv
