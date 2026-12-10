# Microsemi Corp.
# Date: 2026-Dec-10 14:38:24
# This file was generated based on the following SDC source files:
#   /home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/component/work/FineSteeringMirror_sb/CCC_0/FineSteeringMirror_sb_CCC_0_FCCC.sdc
#   /home/summer/microchip/Libero_SoC_v2023.2/Libero/data/aPA4M/cores/constraints/coreresetp.sdc
#   /home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/component/work/FineSteeringMirror_sb/FABOSC_0/FineSteeringMirror_sb_FABOSC_0_OSC.sdc
#   /home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/component/work/FineSteeringMirror_sb_MSS/FineSteeringMirror_sb_MSS.sdc
#   /home/summer/microchip/Libero_SoC_v2023.2/Libero/data/aPA4M/cores/constraints/sysreset.sdc
# *** Any modifications to this file will be lost if derived constraints is re-run. ***
#

create_clock -ignore_errors -name {FineSteeringMirror_sb_0/FABOSC_0/I_RCOSC_25_50MHZ/CLKOUT} -period 20 [ get_pins { FineSteeringMirror_sb_0/FABOSC_0/I_RCOSC_25_50MHZ/CLKOUT } ]
create_clock -ignore_errors -name {FineSteeringMirror_sb_0/FABOSC_0/I_XTLOSC/CLKOUT} -period 117.647 [ get_pins { FineSteeringMirror_sb_0/FABOSC_0/I_XTLOSC/CLKOUT } ]
create_generated_clock -name {FineSteeringMirror_sb_0/CCC_0/GL0} -multiply_by 12 -source [ get_pins { FineSteeringMirror_sb_0/CCC_0/CCC_INST/XTLOSC } ] -phase 0 [ get_pins { FineSteeringMirror_sb_0/CCC_0/CCC_INST/GL0 } ]
set_false_path -ignore_errors -through [ get_nets { FineSteeringMirror_sb_0/CORERESETP_0/ddr_settled FineSteeringMirror_sb_0/CORERESETP_0/count_ddr_enable FineSteeringMirror_sb_0/CORERESETP_0/release_sdif*_core FineSteeringMirror_sb_0/CORERESETP_0/count_sdif*_enable } ]
set_false_path -ignore_errors -from [ get_cells { FineSteeringMirror_sb_0/CORERESETP_0/MSS_HPMS_READY_int } ] -to [ get_cells { FineSteeringMirror_sb_0/CORERESETP_0/sm0_areset_n_rcosc FineSteeringMirror_sb_0/CORERESETP_0/sm0_areset_n_rcosc_q1 } ]
set_false_path -ignore_errors -from [ get_cells { FineSteeringMirror_sb_0/CORERESETP_0/MSS_HPMS_READY_int FineSteeringMirror_sb_0/CORERESETP_0/SDIF*_PERST_N_re } ] -to [ get_cells { FineSteeringMirror_sb_0/CORERESETP_0/sdif*_areset_n_rcosc* } ]
set_false_path -ignore_errors -through [ get_nets { FineSteeringMirror_sb_0/CORERESETP_0/CONFIG1_DONE FineSteeringMirror_sb_0/CORERESETP_0/CONFIG2_DONE FineSteeringMirror_sb_0/CORERESETP_0/SDIF*_PERST_N FineSteeringMirror_sb_0/CORERESETP_0/SDIF*_PSEL FineSteeringMirror_sb_0/CORERESETP_0/SDIF*_PWRITE FineSteeringMirror_sb_0/CORERESETP_0/SDIF*_PRDATA[*] FineSteeringMirror_sb_0/CORERESETP_0/SOFT_EXT_RESET_OUT FineSteeringMirror_sb_0/CORERESETP_0/SOFT_RESET_F2M FineSteeringMirror_sb_0/CORERESETP_0/SOFT_M3_RESET FineSteeringMirror_sb_0/CORERESETP_0/SOFT_MDDR_DDR_AXI_S_CORE_RESET FineSteeringMirror_sb_0/CORERESETP_0/SOFT_FDDR_CORE_RESET FineSteeringMirror_sb_0/CORERESETP_0/SOFT_SDIF*_PHY_RESET FineSteeringMirror_sb_0/CORERESETP_0/SOFT_SDIF*_CORE_RESET FineSteeringMirror_sb_0/CORERESETP_0/SOFT_SDIF0_0_CORE_RESET FineSteeringMirror_sb_0/CORERESETP_0/SOFT_SDIF0_1_CORE_RESET } ]
set_false_path -ignore_errors -through [ get_pins { FineSteeringMirror_sb_0/FineSteeringMirror_sb_MSS_0/MSS_ADLIB_INST/CONFIG_PRESET_N } ]
set_false_path -ignore_errors -through [ get_pins { FineSteeringMirror_sb_0/SYSRESET_POR/POWER_ON_RESET_N } ]
