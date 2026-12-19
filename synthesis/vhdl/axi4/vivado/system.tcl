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
##              MPSoC-NoC CPU                                                    ##
##              Synthesis Test Makefile                                          ##
##                                                                               ##
###################################################################################

###################################################################################
##                                                                               ##
## Copyright (c) 2018-2019 by the author(s)                                      ##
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
##   Francisco Javier Reina Campo <pacoreinacampo@queenfield.tech>               ##
##                                                                               ##
###################################################################################

set sources [list \
  ../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd \
  ../../../../rtl/vhdl/code/pkg/peripheral/axi4/peripheral_axi4_pkg.vhd \
  ../../../../rtl/vhdl/code/core/main/peripheral_arbiter_rr.vhd \
  ../../../../rtl/vhdl/code/core/main/peripheral_noc_buffer.vhd \
  ../../../../rtl/vhdl/code/core/main/peripheral_noc_mux.vhd \
  ../../../../rtl/vhdl/code/core/main/peripheral_noc_vchannel_mux.vhd \
  ../../../../rtl/vhdl/code/core/router/peripheral_noc_router_lookup_slice.vhd \
  ../../../../rtl/vhdl/code/core/router/peripheral_noc_router_lookup.vhd \
  ../../../../rtl/vhdl/code/core/router/peripheral_noc_router_input.vhd \
  ../../../../rtl/vhdl/code/core/router/peripheral_noc_router_output.vhd \
  ../../../../rtl/vhdl/code/core/router/peripheral_noc_router.vhd \
  ../../../../rtl/vhdl/code/core/topology/peripheral_noc_mesh2d.vhd \
  ../../../../rtl/vhdl/code/core/topology/peripheral_noc_mesh3d.vhd \
  ../../../../rtl/vhdl/code/core/topology/peripheral_noc_mesh4d.vhd \
  ../../../../rtl/vhdl/code/peripheral/axi4/peripheral_noc_axi4.vhd]

read_vhdl -vhdl2008 $sources
read_vhdl -vhdl2008 ../ip/src/peripheral_noc_axi4_vhdl.vhd
read_xdc system.xdc

synth_design -part xc7z020clg484-1 -mode out_of_context -top peripheral_noc_axi4_vhdl

opt_design
place_design
route_design

report_utilization -file utilization.rpt
report_timing_summary -file timing.rpt

write_edif -force system.edif
write_checkpoint -force system.dcp

close_project
source package.tcl
