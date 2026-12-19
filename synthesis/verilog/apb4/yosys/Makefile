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

SV2V ?= sv2v
export PATH := $(PATH):$(HOME)/.local/bin

SOURCES = ../../../../rtl/verilog/code/pkg/peripheral/apb4/peripheral_apb4_pkg.sv \
          ../../../../rtl/verilog/code/core/main/peripheral_arbiter_rr.sv \
          ../../../../rtl/verilog/code/core/main/peripheral_noc_buffer.sv \
          ../../../../rtl/verilog/code/core/main/peripheral_noc_mux.sv \
          ../../../../rtl/verilog/code/core/main/peripheral_noc_vchannel_mux.sv \
          ../../../../rtl/verilog/code/core/router/peripheral_noc_router_lookup_slice.sv \
          ../../../../rtl/verilog/code/core/router/peripheral_noc_router_lookup.sv \
          ../../../../rtl/verilog/code/core/router/peripheral_noc_router_input.sv \
          ../../../../rtl/verilog/code/core/router/peripheral_noc_router_output.sv \
          ../../../../rtl/verilog/code/core/router/peripheral_noc_router.sv \
          ../../../../rtl/verilog/code/core/topology/peripheral_noc_mesh2d.sv \
          ../../../../rtl/verilog/code/core/topology/peripheral_noc_mesh3d.sv \
          ../../../../rtl/verilog/code/core/topology/peripheral_noc_mesh4d.sv \
          ../../../../rtl/verilog/code/peripheral/apb4/peripheral_noc_apb4.sv

.PHONY: all synthesize clean

all: synthesize

synthesize:
	$(SV2V) -DSYNTHESIS --top=peripheral_noc_apb4 $(SOURCES) > system.v
	yosys -s system.ys

clean:
	rm -f system.v system.edif abc.history
