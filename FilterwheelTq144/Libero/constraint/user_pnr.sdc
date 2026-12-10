#Libero SoC uses "/" as the hierarchy separator and pin separators in the *.sdc file
#
# PLACE AND ROUTE + TIMING VERIFICATION ONLY -- do NOT associate this file with Synthesis.
# The flip-flop pins named here (.../Q, .../CLK) only exist in the post-synthesis netlist, so the
# synthesis SDC checker can reject them (SDC0015/SDC0030). Synplify infers these clocks on its own.

#------------------------------------------------------------------------------
# UART bit clocks (fabric flip-flop outputs used as clocks in Main.vhd)
#
# All divide ratios are fixed in the HDL (MasterClk = 102 MHz):
#  - RS422 Rx 0-3: VariableClockDivider (toggle type), terminal_count = 54 -> toggles every 55 clki
#    edges, period 110 (927 kHz = 16 x 57.95 kbaud). NOTE: that is half the 115.2 kbaud the
#    terminal_count formula was written for; Filterwheel/fpgapeek uses VariableClockDivider2X here,
#    whose period is 55.
#  - USB Rx: ClockDivider, CLOCK_DIVIDER = 54 -> toggles every 27, period 54 (16 x 118 kbaud).
#  - GPS Rx: ClockDivider, CLOCK_DIVIDER = 663 -> toggles every 331, period 662 (16 x 9.63 kbaud).
#  - All Tx: ClockDivider, CLOCK_DIVIDER = 16 of the matching Rx clock -> /16.
# (The old user.sdc declared every one of these as GL0 / 2 and left out USB and GPS.)
# Long-term, converting these to clock enables on MasterClk would let all of these be deleted.
#------------------------------------------------------------------------------
create_generated_clock -name {Uart0Clk} -divide_by 110 -source [ get_pins { Main_0/Uart0BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart0BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart1Clk} -divide_by 110 -source [ get_pins { Main_0/Uart1BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart1BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart2Clk} -divide_by 110 -source [ get_pins { Main_0/Uart2BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart2BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart3Clk} -divide_by 110 -source [ get_pins { Main_0/Uart3BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart3BitClockDiv/clko_i/Q } ]
create_generated_clock -name {UartUsbClk} -divide_by 54 -source [ get_pins { Main_0/UartUsbRxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/UartUsbRxBitClockDiv/div_i/Q } ]
create_generated_clock -name {UartGpsClk} -divide_by 662 -source [ get_pins { Main_0/UartGpsRxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/UartGpsRxBitClockDiv/div_i/Q } ]

create_generated_clock -name {Uart0TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart0TxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/Uart0TxBitClockDiv/div_i/Q } ]
create_generated_clock -name {Uart1TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart1TxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/Uart1TxBitClockDiv/div_i/Q } ]
create_generated_clock -name {Uart2TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart2TxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/Uart2TxBitClockDiv/div_i/Q } ]
create_generated_clock -name {Uart3TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart3TxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/Uart3TxBitClockDiv/div_i/Q } ]
create_generated_clock -name {UartUsbTxClk} -divide_by 16 -source [ get_pins { Main_0/UartUsbTxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/UartUsbTxBitClockDiv/div_i/Q } ]
create_generated_clock -name {UartGpsTxClk} -divide_by 16 -source [ get_pins { Main_0/UartGpsTxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/UartGpsTxBitClockDiv/div_i/Q } ]
