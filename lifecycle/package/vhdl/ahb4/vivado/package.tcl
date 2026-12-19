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

# Package the AHB4 peripheral and its RTL sources.
set script_dir [file dirname [file normalize [info script]]]
set ip_dir [file normalize $script_dir/../ip]
set rtl_dir [file normalize $script_dir/../../../../../rtl]

set sources [list \
  $rtl_dir/vhdl/code/pkg/core/vhdl_pkg.vhd \
  $rtl_dir/vhdl/code/pkg/peripheral/ahb4/peripheral_ahb4_pkg.vhd \
  $rtl_dir/vhdl/code/core/main/peripheral_arbiter_rr.vhd \
  $rtl_dir/vhdl/code/core/main/peripheral_noc_buffer.vhd \
  $rtl_dir/vhdl/code/core/main/peripheral_noc_mux.vhd \
  $rtl_dir/vhdl/code/core/main/peripheral_noc_vchannel_mux.vhd \
  $rtl_dir/vhdl/code/core/router/peripheral_noc_router_lookup_slice.vhd \
  $rtl_dir/vhdl/code/core/router/peripheral_noc_router_lookup.vhd \
  $rtl_dir/vhdl/code/core/router/peripheral_noc_router_input.vhd \
  $rtl_dir/vhdl/code/core/router/peripheral_noc_router_output.vhd \
  $rtl_dir/vhdl/code/core/router/peripheral_noc_router.vhd \
  $rtl_dir/vhdl/code/core/topology/peripheral_noc_mesh2d.vhd \
  $rtl_dir/vhdl/code/core/topology/peripheral_noc_mesh3d.vhd \
  $rtl_dir/vhdl/code/core/topology/peripheral_noc_mesh4d.vhd \
  $rtl_dir/vhdl/code/peripheral/ahb4/peripheral_noc_ahb4.vhd]

file mkdir $ip_dir/src
set top peripheral_noc_ahb4_vhdl

create_project -in_memory -part xc7z020clg484-1
set_property target_language VHDL [current_project]
set_property ip_repo_paths [list $ip_dir/interfaces] [current_project]
update_ip_catalog

foreach source_file $sources {
  file copy -force $source_file $ip_dir/src
  add_files -norecurse $ip_dir/src/[file tail $source_file]
}
add_files -norecurse $ip_dir/src/$top.vhd
set_property file_type {VHDL 2008} [get_files *.vhd]
set_property file_type VHDL [get_files $top.vhd]
set_property top $top [current_fileset]
update_compile_order -fileset sources_1

ipx::package_project -root_dir $ip_dir -vendor queenfield.tech -library peripheral -taxonomy /UserIP -force_update_compile_order -force
set core [ipx::current_core]
set_property name $top $core
set_property display_name {MPSoC NoC AHB4 (VHDL)} $core
set_property description {NoC with AHB4 interfaces} $core

# Replace inferred interfaces with the exact port maps of this configuration.
foreach item [ipx::get_bus_interfaces -of_objects $core] {
  ipx::remove_bus_interface [get_property name $item] $core
}
foreach item [ipx::get_memory_maps -of_objects $core] {
  ipx::remove_memory_map [get_property name $item] $core
}
foreach item [ipx::get_address_spaces -of_objects $core] {
  ipx::remove_address_space [get_property name $item] $core
}

foreach name {s_ahb4} {
  set bus [ipx::add_bus_interface $name $core]
  set_property bus_type_vlnv xilinx.com:interface:ahblite:2.0 $bus
  set_property abstraction_type_vlnv queenfield.tech:interface:ahb4_rtl:1.0 $bus
  set_property interface_mode slave $bus
  foreach {logical physical} {
    SEL             hsel
    HADDR           haddr
    HTRANS          htrans
    HWRITE          hwrite
    HSIZE           hsize
    HBURST          hburst
    HPROT           hprot
    HMASTLOCK       hmastlock
    HWDATA          hwdata
    HREADY_IN       hready
    HRDATA          hrdata
    HREADY_OUT      hreadyout
    HRESP           hresp
  } {
    set_property physical_name ${name}_$physical [ipx::add_port_map $logical $bus]
  }
  set map [ipx::add_memory_map $name $core]
  set_property slave_memory_map_ref $name $bus
  set block [ipx::add_address_block reg0 $map]
  set_property base_address 0 $block
  set_property width 32 $block
  set_property range 4096 $block
}

set reset [ipx::add_bus_interface hresetn $core]
set_property bus_type_vlnv xilinx.com:signal:reset:1.0 $reset
set_property abstraction_type_vlnv xilinx.com:signal:reset_rtl:1.0 $reset
set_property interface_mode slave $reset
set_property physical_name hresetn [ipx::add_port_map RST $reset]
set_property value ACTIVE_LOW [ipx::add_bus_parameter POLARITY $reset]

set clock [ipx::add_bus_interface hclk $core]
set_property bus_type_vlnv xilinx.com:signal:clock:1.0 $clock
set_property abstraction_type_vlnv xilinx.com:signal:clock_rtl:1.0 $clock
set_property interface_mode slave $clock
set_property physical_name hclk [ipx::add_port_map CLK $clock]
set_property value s_ahb4 [ipx::add_bus_parameter ASSOCIATED_BUSIF $clock]
set_property value hresetn [ipx::add_bus_parameter ASSOCIATED_RESET $clock]

# The wrapper and its dependencies use VHDL-2008.
foreach group [ipx::get_file_groups -of_objects $core] {
  foreach file [ipx::get_files -of_objects $group] {
    if {[file tail [get_property name $file]] eq "$top.vhd"} {
      set_property type vhdlSource-2008 $file
    }
  }
}

ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::check_integrity $core
ipx::save_core $core
close_project
