set -e
mkdir -p osvvm
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/OsvvmScriptSettingsPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/OsvvmScriptSettingsPkg_default.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/TextUtilPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/ResolutionPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/NamePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/OsvvmGlobalPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/VendorCovApiPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/TranscriptPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/AlertLogPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/NameStorePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/MessageListPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/SortListPkg_int.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/RandomBasePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/RandomPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/RandomProcedurePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../verification/osvvm/src/CoveragePkg.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../rtl/vhdl/code/pkg/core/vhdl_pkg.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../rtl/vhdl/code/core/main/peripheral_arbiter_rr.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_buffer.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_demux.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_mux.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../rtl/vhdl/code/core/main/peripheral_noc_vchannel_mux.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../verification/osvvm/application/core/main/peripheral_noc_main_dut.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../verification/osvvm/application/core/main/peripheral_noc_main_design.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../verification/osvvm/library/core/main/peripheral_noc_vector_pkg.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../verification/osvvm/library/core/main/peripheral_noc_coverage_pkg.vhd
ghdl -a --std=08 -Posvvm ../../../../../../../verification/osvvm/library/core/main/peripheral_noc_main_testbench.vhd
