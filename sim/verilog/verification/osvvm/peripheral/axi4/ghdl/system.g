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
ghdl -a --std=08 ../../../../../../../rtl/vhdl/code/pkg/peripheral/axi4/peripheral_axi4_pkg.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/application/peripheral/axi4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/library/peripheral/axi4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/library/peripheral/axi4/peripheral_testbench.vhd
