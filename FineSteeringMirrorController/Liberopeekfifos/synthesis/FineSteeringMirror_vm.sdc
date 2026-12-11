# Written by Synplify Pro version map202209actsp2, Build 145R. Synopsys Run ID: sid1797023515 
# Top Level Design Parameters 

# Clocks 
create_clock -period 117.647 -waveform {0.000 58.824} -name {FineSteeringMirror_sb_0/FABOSC_0/I_XTLOSC/CLKOUT} [get_pins {FineSteeringMirror_sb_0/FABOSC_0/I_XTLOSC/CLKOUT}] 
create_clock -period 20.000 -waveform {0.000 10.000} -name {FineSteeringMirror_sb_0/FABOSC_0/I_RCOSC_25_50MHZ/CLKOUT} [get_pins {FineSteeringMirror_sb_0/FABOSC_0/I_RCOSC_25_50MHZ/CLKOUT}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {ClockDivider2XPorts_work_main_architecture_main_0layer1_0|ClkDiv_inferred_clock[3]} [get_pins {Main_0/Uart3TxBitClockDiv/ClkDiv[3]/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_0|clko_i_inferred_clock} [get_pins {Main_0/Uart3BitClockDiv/clko_i/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {ClockDivider2XPorts_work_main_architecture_main_0layer1_1|ClkDiv_inferred_clock[3]} [get_pins {Main_0/Uart2TxBitClockDiv/ClkDiv[3]/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_1|clko_i_inferred_clock} [get_pins {Main_0/Uart2BitClockDiv/clko_i/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {ClockDivider2XPorts_work_main_architecture_main_0layer1_2|ClkDiv_inferred_clock[3]} [get_pins {Main_0/Uart1TxBitClockDiv/ClkDiv[3]/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_2|clko_i_inferred_clock} [get_pins {Main_0/Uart1BitClockDiv/clko_i/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {ClockDivider2XPorts_work_main_architecture_main_0layer1_3|ClkDiv_inferred_clock[3]} [get_pins {Main_0/Uart0TxBitClockDiv/ClkDiv[3]/Q}] 
create_clock -period 10.000 -waveform {0.000 5.000} -name {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_3|clko_i_inferred_clock} [get_pins {Main_0/Uart0BitClockDiv/clko_i/Q}] 

# Virtual Clocks 

# Generated Clocks 
create_generated_clock -name {FineSteeringMirror_sb_0/CCC_0/GL0} -multiply_by {12} -source [get_pins {FineSteeringMirror_sb_0/CCC_0/CCC_INST/XTLOSC}]  [get_pins {FineSteeringMirror_sb_0/CCC_0/CCC_INST/GL0}] 

# Paths Between Clocks 

# Multicycle Constraints 

# Point-to-point Delay Constraints 
set_max_delay 20.000 -to [get_ports {MosiMonAdcs MosiMaxDacA MosiMaxDacB MosiMaxDacC MosiMaxDacD MosiTiDacA MosiTiDacB MosiTiDacC MosiTiDacD MosiXO}] 
set_max_delay 20.000 -to [get_ports {SckAdcs SckMonAdcs SckXO SckMaxDacs SckTiDacs}] 
set_max_delay 20.000 -to [get_ports {TrigAdcs TrigMonAdcs nCsAdcs nCsMonAdcs nCsXO nCsMaxDacs nCsTiDacs nLoadMaxDacs}] 

# False Path Constraints 
set_false_path -from [get_ports {Fault1V Fault2VA Fault2VD Fault43V Fault5V FaultHV FaultNegV}] 
set_false_path -from [get_ports {MisoAdcA MisoAdcB MisoAdcC}] 
set_false_path -from [get_ports {MisoMonAdc0 MisoMonAdc1 nDrdyMonAdc0 nDrdyMonAdc1}] 
set_false_path -from [get_ports {PPS}] 
set_false_path -from [get_ports {PowerCycd nHVFaultA nHVFaultB nHVFaultC nHVFaultD}] 
set_false_path -from [get_ports {Rx0 Rx1 Rx2 Rx3}] 
set_false_path -from [get_ports {nDrdyAdcA nDrdyAdcB nDrdyAdcC}] 
set_false_path -to [get_ports {ChopAdcs ChopRef}] 
set_false_path -to [get_ports {GlobalFaultInhibit HVEn1 HVEn2 PowerEnMax PowerEnTi PowernEn PowernEnHV nFaultsClr nPowerCycClr}] 
set_false_path -to [get_ports {TP1 TP2 TP3 TP4 TP5 TP6 TP7 TP8}] 
set_false_path -to [get_ports {Tx0 Tx1 Tx2 Tx3 Ux1SelJmp}] 

# Output Load Constraints 

# Driving Cell Constraints 

# Input Delay Constraints 

# Output Delay Constraints 

# Wire Loads 

# Other Constraints 

# syn_hier Attributes 

# set_case Attributes 

# Clock Delay Constraints 
set_clock_groups -asynchronous -group [get_clocks {ClockDivider2XPorts_work_main_architecture_main_0layer1_0|ClkDiv_inferred_clock[3]}]
set_clock_groups -asynchronous -group [get_clocks {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_0|clko_i_inferred_clock}]
set_clock_groups -asynchronous -group [get_clocks {ClockDivider2XPorts_work_main_architecture_main_0layer1_1|ClkDiv_inferred_clock[3]}]
set_clock_groups -asynchronous -group [get_clocks {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_1|clko_i_inferred_clock}]
set_clock_groups -asynchronous -group [get_clocks {ClockDivider2XPorts_work_main_architecture_main_0layer1_2|ClkDiv_inferred_clock[3]}]
set_clock_groups -asynchronous -group [get_clocks {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_2|clko_i_inferred_clock}]
set_clock_groups -asynchronous -group [get_clocks {ClockDivider2XPorts_work_main_architecture_main_0layer1_3|ClkDiv_inferred_clock[3]}]
set_clock_groups -asynchronous -group [get_clocks {VariableClockDivider2XPorts_work_main_architecture_main_0layer1_3|clko_i_inferred_clock}]

# syn_mode Attributes 

# Cells 

# Port DRC Rules 

# Input Transition Constraints 

# Unused constraints (intentionally commented out) 
# set_false_path -through [get_nets { FineSteeringMirror_sb_0.CORERESETP_0.ddr_settled FineSteeringMirror_sb_0.CORERESETP_0.count_ddr_enable FineSteeringMirror_sb_0.CORERESETP_0.release_sdif*_core FineSteeringMirror_sb_0.CORERESETP_0.count_sdif*_enable }]
# set_false_path -from [get_cells { FineSteeringMirror_sb_0.CORERESETP_0.MSS_HPMS_READY_int }] -to [get_cells { FineSteeringMirror_sb_0.CORERESETP_0.sm0_areset_n_rcosc FineSteeringMirror_sb_0.CORERESETP_0.sm0_areset_n_rcosc_q1 }]
# set_false_path -from [get_cells { FineSteeringMirror_sb_0.CORERESETP_0.MSS_HPMS_READY_int FineSteeringMirror_sb_0.CORERESETP_0.SDIF*_PERST_N_re }] -to [get_cells { FineSteeringMirror_sb_0.CORERESETP_0.sdif*_areset_n_rcosc* }]
# set_false_path -through [get_nets { FineSteeringMirror_sb_0.CORERESETP_0.CONFIG1_DONE FineSteeringMirror_sb_0.CORERESETP_0.CONFIG2_DONE FineSteeringMirror_sb_0.CORERESETP_0.SDIF*_PERST_N FineSteeringMirror_sb_0.CORERESETP_0.SDIF*_PSEL FineSteeringMirror_sb_0.CORERESETP_0.SDIF*_PWRITE FineSteeringMirror_sb_0.CORERESETP_0.SDIF*_PRDATA[*] FineSteeringMirror_sb_0.CORERESETP_0.SOFT_EXT_RESET_OUT FineSteeringMirror_sb_0.CORERESETP_0.SOFT_RESET_F2M FineSteeringMirror_sb_0.CORERESETP_0.SOFT_M3_RESET FineSteeringMirror_sb_0.CORERESETP_0.SOFT_MDDR_DDR_AXI_S_CORE_RESET FineSteeringMirror_sb_0.CORERESETP_0.SOFT_FDDR_CORE_RESET FineSteeringMirror_sb_0.CORERESETP_0.SOFT_SDIF*_PHY_RESET FineSteeringMirror_sb_0.CORERESETP_0.SOFT_SDIF*_CORE_RESET FineSteeringMirror_sb_0.CORERESETP_0.SOFT_SDIF0_0_CORE_RESET FineSteeringMirror_sb_0.CORERESETP_0.SOFT_SDIF0_1_CORE_RESET }]
# set_false_path -through [get_pins { FineSteeringMirror_sb_0.FineSteeringMirror_sb_MSS_0.MSS_ADLIB_INST.CONFIG_PRESET_N }]
# set_false_path -through [get_pins { FineSteeringMirror_sb_0.SYSRESET_POR.POWER_ON_RESET_N }]


# Non-forward-annotatable constraints (intentionally commented out) 

# Block Path constraints 

