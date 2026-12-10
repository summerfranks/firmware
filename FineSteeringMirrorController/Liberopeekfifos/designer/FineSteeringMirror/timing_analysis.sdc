# Microsemi Corp.
# Date: 2026-Dec-10 15:33:46
# This file was generated based on the following SDC source files:
#   /home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/FineSteeringMirror_derived_constraints.sdc
#   /home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/user.sdc
#   /home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/user_pnr.sdc
#

create_clock -name {FineSteeringMirror_sb_0/FABOSC_0/I_XTLOSC/CLKOUT} -period 117.647 [ get_pins { FineSteeringMirror_sb_0/FABOSC_0/I_XTLOSC/CLKOUT } ]
create_generated_clock -name {FineSteeringMirror_sb_0/CCC_0/GL0} -multiply_by 12 -source [ get_pins { FineSteeringMirror_sb_0/CCC_0/CCC_INST/INST_CCC_IP/XTLOSC } ] -phase 0 [ get_pins { FineSteeringMirror_sb_0/CCC_0/CCC_INST/INST_CCC_IP/GL0 } ]
create_generated_clock -name {Uart0Clk} -divide_by 2 -source [ get_pins { Main_0/Uart0BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart0BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart1Clk} -divide_by 2 -source [ get_pins { Main_0/Uart1BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart1BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart2Clk} -divide_by 2 -source [ get_pins { Main_0/Uart2BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart2BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart3Clk} -divide_by 2 -source [ get_pins { Main_0/Uart3BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart3BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart0TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart0TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart0TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart1TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart1TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart1TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart2TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart2TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart2TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart3TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart3TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart3TxBitClockDiv/ClkDiv[3]/Q } ]
set_false_path -through [ get_pins { FineSteeringMirror_sb_0/FineSteeringMirror_sb_MSS_0/MSS_ADLIB_INST/INST_MSS_010_IP/CONFIG_PRESET_N } ]
set_false_path -from [ get_ports { MisoAdcA MisoAdcB MisoAdcC } ]
set_false_path -from [ get_ports { nDrdyAdcA nDrdyAdcB nDrdyAdcC } ]
set_false_path -from [ get_ports { MisoMonAdc0 MisoMonAdc1 nDrdyMonAdc0 nDrdyMonAdc1 } ]
set_false_path -from [ get_ports { Rx0 Rx1 Rx2 Rx3 } ]
set_false_path -from [ get_ports { PPS } ]
set_false_path -from [ get_ports { Fault1V Fault2VA Fault2VD Fault43V Fault5V FaultHV FaultNegV } ]
set_false_path -from [ get_ports { nHVFaultA nHVFaultB nHVFaultC nHVFaultD PowerCycd } ]
set_false_path -to [ get_ports { TP1 TP2 TP3 TP4 TP5 TP6 TP7 TP8 } ]
set_false_path -to [ get_ports { PowerEnMax PowerEnTi PowernEn PowernEnHV HVEn1 HVEn2 GlobalFaultInhibit nFaultsClr nPowerCycClr } ]
set_false_path -to [ get_ports { ChopAdcs ChopRef } ]
set_false_path -to [ get_ports { Tx0 Tx1 Tx2 Tx3 Ux1SelJmp } ]
set_false_path -from [ get_cells { Main_0/BootupReset/shot_i Main_0/BootupReset/shot_i_rep Main_0/RegisterSpace/Uart*FifoReset } ] -to [ get_clocks { Uart*Clk } ]
set_false_path -from [ get_clocks { FineSteeringMirror_sb_0/CCC_0/GL0 } ] -to [ get_clocks { Uart0TxClk Uart1TxClk Uart2TxClk Uart3TxClk } ]
set_max_delay 20 -to [ get_ports { SckAdcs SckMonAdcs SckXO SckMaxDacs SckTiDacs } ]
set_max_delay 20 -to [ get_ports { MosiMaxDacA MosiMaxDacB MosiMaxDacC MosiMaxDacD MosiTiDacA MosiTiDacB MosiTiDacC MosiTiDacD MosiMonAdcs MosiXO } ]
set_max_delay 20 -to [ get_ports { nCsAdcs nCsMonAdcs nCsXO nCsMaxDacs nCsTiDacs nLoadMaxDacs TrigAdcs TrigMonAdcs } ]
