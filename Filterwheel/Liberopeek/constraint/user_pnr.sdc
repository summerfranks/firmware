#Libero SoC uses "/" as the hierarchy separator and pin separators in the *.sdc file
#
# PLACE AND ROUTE + TIMING VERIFICATION ONLY -- do NOT associate this file with Synthesis.
# The flip-flop pins named here (.../Q, .../CLK) only exist in the post-synthesis netlist, so the
# synthesis SDC checker rejects them (SDC0015/SDC0030). Synplify infers these clocks on its own.

#------------------------------------------------------------------------------
# UART bit clocks (fabric flip-flop outputs used as clocks in Main.vhd)
#
# All divide ratios are fixed in the HDL (MasterClk = 102 MHz):
#  - RS422 Rx 0-3: VariableClockDivider2X, terminal_count = 54 -> one cycle every 55 clki edges
#    (1.855 MHz = 16 x 115.9 kbaud).
#  - USB Rx: ClockDivider2X, CLOCK_DIVIDER = 54 -> /54 (16 x 118 kbaud).
#  - GPS Rx: ClockDivider2X, CLOCK_DIVIDER = 663 -> /663 (16 x 9.62 kbaud).
#  - All Tx: ClockDivider2X, CLOCK_DIVIDER = 16 of the matching Rx clock -> /16. Synplify replaces the
#    Tx dividers' div_i register with ClkDiv[3] (same waveform), so that is the clock pin.
# Long-term, converting these to clock enables on MasterClk would let all of these be deleted.
#------------------------------------------------------------------------------
create_generated_clock -name {Uart0Clk} -divide_by 55 -source [ get_pins { Main_0/Uart0BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart0BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart1Clk} -divide_by 55 -source [ get_pins { Main_0/Uart1BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart1BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart2Clk} -divide_by 55 -source [ get_pins { Main_0/Uart2BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart2BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart3Clk} -divide_by 55 -source [ get_pins { Main_0/Uart3BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart3BitClockDiv/clko_i/Q } ]
create_generated_clock -name {UartUsbClk} -divide_by 54 -source [ get_pins { Main_0/UartUsbRxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/UartUsbRxBitClockDiv/div_i/Q } ]
create_generated_clock -name {UartGpsClk} -divide_by 663 -source [ get_pins { Main_0/UartGpsRxBitClockDiv/div_i/CLK } ] [ get_pins { Main_0/UartGpsRxBitClockDiv/div_i/Q } ]

create_generated_clock -name {Uart0TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart0TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart0TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart1TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart1TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart1TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart2TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart2TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart2TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart3TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart3TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart3TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {UartUsbTxClk} -divide_by 16 -source [ get_pins { Main_0/UartUsbTxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/UartUsbTxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {UartGpsTxClk} -divide_by 16 -source [ get_pins { Main_0/UartGpsTxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/UartGpsTxBitClockDiv/ClkDiv[3]/Q } ]
