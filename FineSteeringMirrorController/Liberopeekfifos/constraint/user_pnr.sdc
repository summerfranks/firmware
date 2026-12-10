#Libero SoC uses "/" as the hierarchy separator and pin separators in the *.sdc file
#
# PLACE AND ROUTE + TIMING VERIFICATION ONLY -- do NOT associate this file with Synthesis.
# The flip-flop pins named here (…/Q, …/CLK) only exist in the post-synthesis netlist, so the
# synthesis SDC checker rejects them (SDC0015/SDC0030) and the flow aborts. Synplify infers
# these clocks on its own during synthesis.

#------------------------------------------------------------------------------
# Fabric-generated (ripple) clocks
#
# These are flip-flop outputs used as clocks in Main.vhd. Without these
# constraints SmartTime lists them with period N/A and checks nothing inside them.
# Each is constrained at its FASTEST possible rate so analysis is worst-case.
# Long-term, converting these to clock enables on MasterClk would let these be deleted.
#------------------------------------------------------------------------------

# UART Rx oversample clocks: VariableClockDivider2X, one clko cycle every (terminal_count + 1) clki
# edges. terminal_count (UartNClkDivider) is a register, so constrain the fastest useful case,
# terminal_count = 1 -> clki / 2 (terminal_count = 0 stops the clock).
create_generated_clock -name {Uart0Clk} -divide_by 2 -source [ get_pins { Main_0/Uart0BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart0BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart1Clk} -divide_by 2 -source [ get_pins { Main_0/Uart1BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart1BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart2Clk} -divide_by 2 -source [ get_pins { Main_0/Uart2BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart2BitClockDiv/clko_i/Q } ]
create_generated_clock -name {Uart3Clk} -divide_by 2 -source [ get_pins { Main_0/Uart3BitClockDiv/clko_i/CLK } ] [ get_pins { Main_0/Uart3BitClockDiv/clko_i/Q } ]

# UART Tx bit clocks: ClockDivider2X with CLOCK_DIVIDER => 16 = /16. Synplify drops the div_i register
# and uses counter bit ClkDiv[3] as the clock (same waveform), so that is the pin named here.
# (div_i no longer exists; naming it made Verify Timing abort with SDC0015/SDC0030.)
create_generated_clock -name {Uart0TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart0TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart0TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart1TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart1TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart1TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart2TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart2TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart2TxBitClockDiv/ClkDiv[3]/Q } ]
create_generated_clock -name {Uart3TxClk} -divide_by 16 -source [ get_pins { Main_0/Uart3TxBitClockDiv/ClkDiv[3]/CLK } ] [ get_pins { Main_0/Uart3TxBitClockDiv/ClkDiv[3]/Q } ]

#------------------------------------------------------------------------------
# Reset release into the ripple-clocked domains
#
# These resets sit on global nets, so P&R min-delay repair cannot fix their removal checks against
# the (late-arriving) ripple clocks. Releasing them a cycle apart is harmless: UartTx/UartRxRaw reset
# state equals their idle state, and divider counters only shift phase.
# (The TX/RX CRCs no longer have their own clocks: PacketGenerator and PeekRingBuffer now clock their
# CrcStream from MasterClk with an enable, so CrcClk/PeekWrClk and CrcRst are gone from this file.)
# shot_i_rep is Synplify's fanout replica of shot_i. Reset release within GL0 stays checked.
# Uart*Clk also matches Uart*TxClk.
#------------------------------------------------------------------------------
set_false_path -from [ get_cells { Main_0/BootupReset/shot_i Main_0/BootupReset/shot_i_rep Main_0/RegisterSpace/Uart*FifoReset } ] -to [ get_clocks { Uart*Clk } ]

#------------------------------------------------------------------------------
# Tx FIFO data into the Tx bit-clock domain
#
# UartTxFifoExtClk's FIFO output (data_o, MasterClk domain) feeds UartTx's Data input directly; UartTx
# samples it in the Tx bit-clock domain. It is quasi-static: the FIFO is read only while the
# synchronised TxInProgress is low, and Go reaches UartTx through the IBufStartTx 2-flop
# synchroniser, so data_o has been stable for at least 2 bit-clock periods (>600 ns) before TxD
# samples it. SmartTime otherwise times it as a synchronous GL0 -> UartNTxClk path and reports
# ~-4 ns hold "violations" (the ripple clock arrives ~4 ns after GL0). StartTx -> IBufStartTx is a
# synchroniser input and is correctly unconstrained by this too.
#------------------------------------------------------------------------------
set_false_path -from [ get_clocks { FineSteeringMirror_sb_0/CCC_0/GL0 } ] -to [ get_clocks { Uart0TxClk Uart1TxClk Uart2TxClk Uart3TxClk } ]
