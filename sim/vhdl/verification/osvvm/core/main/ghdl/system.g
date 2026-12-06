set -e
mkdir -p osvvm
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/OsvvmScriptSettingsPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/OsvvmScriptSettingsPkg_default.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/TextUtilPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/ResolutionPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/NamePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/OsvvmGlobalPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/VendorCovApiPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/TranscriptPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/AlertLogPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/NameStorePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/MessageListPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/SortListPkg_int.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/RandomBasePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/RandomPkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/RandomProcedurePkg.vhd
ghdl -a --std=08 --work=osvvm --workdir=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/CoveragePkg.vhd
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
