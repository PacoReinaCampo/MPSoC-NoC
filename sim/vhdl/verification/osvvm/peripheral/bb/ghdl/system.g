set -e
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/OsvvmScriptSettingsPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/OsvvmScriptSettingsPkg_default.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/TextUtilPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/ResolutionPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/NamePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/OsvvmGlobalPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/VendorCovApiPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/TranscriptPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/AlertLogPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/NameStorePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/MessageListPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/SortListPkg_int.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/RandomBasePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/RandomPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/RandomProcedurePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../verification/osvvm/src/CoveragePkg.vhd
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
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/topology/peripheral_noc_mesh2d.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/topology/peripheral_noc_mesh3d.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/core/topology/peripheral_noc_mesh4d.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/bb/peripheral_bb_pkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/peripheral/bb/peripheral_noc_bb.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/application/peripheral/bb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/library/peripheral/bb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/library/peripheral/bb/peripheral_testbench.vhd
