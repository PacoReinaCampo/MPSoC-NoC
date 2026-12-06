set -e
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/OsvvmScriptSettingsPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/OsvvmScriptSettingsPkg_default.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/TextUtilPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/ResolutionPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/NamePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/OsvvmGlobalPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/VendorCovApiPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/TranscriptPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/AlertLogPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/NameStorePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/MessageListPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/SortListPkg_int.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/RandomBasePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/RandomPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/RandomProcedurePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../validation/osvvm/src/CoveragePkg.vhd
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/wb/peripheral_wb_pkg.vhd
ghdl -a --std=08 ../../../../../../../validation/osvvm/application/peripheral/wb/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../validation/osvvm/library/peripheral/wb/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../validation/osvvm/library/peripheral/wb/peripheral_testbench.vhd
