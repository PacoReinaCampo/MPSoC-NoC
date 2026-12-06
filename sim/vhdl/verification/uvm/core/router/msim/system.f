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
##              Peripheral for MPSoC                                             ##
##              Multi-Processor System on Chip                                   ##
##                                                                               ##
###################################################################################

+define+UVM_NO_DPI
+incdir+../../../../../../../verification/uvm/src
../../../../../../../verification/uvm/src/uvm_pkg.sv
../../../../../../../verification/uvm/application/core/router/peripheral_noc_router_design.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_vector_interface.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_router_test_pkg.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_router_test.sv
../../../../../../../verification/uvm/library/core/router/peripheral_noc_router_testbench.sv
