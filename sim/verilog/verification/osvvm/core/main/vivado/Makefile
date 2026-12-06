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
##              MPSoC-SPRAM CPU                                                  ##
##              Simulation Test Makefile                                         ##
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

export OSVVM_SRC ?=
OSVVM_REVISION := 0042ec469302291a2324625874adaa7539ef0f97
OSVVM_PACKAGES := NamePkg SortListPkg_int RandomBasePkg RandomPkg MessagePkg CoveragePkg
PASS_MESSAGE := $(if $(filter topology,$(notdir $(abspath ..))),NoC core PASS,NoC suite PASS)

.PHONY: all build simulate clean

all: simulate

build:
	@set -eu; \
	source_dir="$$OSVVM_SRC"; \
	if [ -z "$$source_dir" ]; then \
		source_dir=$$(mktemp -d); \
		trap 'rm -rf "$$source_dir"' EXIT; \
		curl -fsSL --retry 2 --max-time 60 -o "$$source_dir/source.tar.gz" \
			"https://codeload.github.com/OSVVM/OSVVM/tar.gz/$(OSVVM_REVISION)"; \
		tar -xzf "$$source_dir/source.tar.gz" --strip-components=1 -C "$$source_dir"; \
	fi; \
	set -- $(foreach pkg,$(OSVVM_PACKAGES),"$$source_dir/$(pkg).vhd"); \
	xvhdl --2008 --work osvvm "$$@"
	xelab peripheral_noc_traffic_testbench -prj system.prj -L osvvm -timescale 1ns/1ps

simulate: build
	xsim -R peripheral_noc_traffic_testbench
	grep -Fq "$(PASS_MESSAGE)" xsim.log

clean:
	rm -rf *.dir *.jou *.log *.pb *.vcd *.wdb .Xil
