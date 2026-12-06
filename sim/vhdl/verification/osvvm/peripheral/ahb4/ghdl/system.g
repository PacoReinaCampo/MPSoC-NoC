set -e
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/OsvvmScriptSettingsPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/OsvvmScriptSettingsPkg_default.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/TextUtilPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/ResolutionPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/NamePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/OsvvmGlobalPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/VendorCovApiPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/TranscriptPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/AlertLogPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/NameStorePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/MessageListPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/SortListPkg_int.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/RandomBasePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/RandomPkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/RandomProcedurePkg.vhd
ghdl -a --std=08 --work=osvvm ../../../../../../../../../WorkPath/DV/OSVVM/src/main/CoveragePkg.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/application/peripheral/ahb4/peripheral_design.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/library/peripheral/ahb4/peripheral_model.vhd
ghdl -a --std=08 ../../../../../../../verification/osvvm/library/peripheral/ahb4/peripheral_testbench.vhd
