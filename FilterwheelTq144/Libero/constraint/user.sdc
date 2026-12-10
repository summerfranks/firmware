#Libero SoC uses "/" as the hierarchy separator and pin separators in the *.sdc file
#
# Used by Synthesis, Place and Route, and Timing Verification. Only top-level ports are named
# here, so every stage can resolve them.
#
# The PLL/oscillator clocks (CLK0_PAD -> FCCC_C0_0 GL0 = 102 MHz) and the CoreResetP false paths come
# from Filterwheel_derived_constraints.sdc (re-run Derive Constraints after any CCC change).
# The UART bit clocks are fabric flip-flop outputs and live in user_pnr.sdc (P&R + Timing only).
#
# Changed from the old version of this file:
#  - The UART generated clocks moved to user_pnr.sdc (their pins only exist after synthesis), with
#    their divide ratios corrected and the USB/GPS UART clocks added.
#  - set_clock_to_output -clock { MasterClk } replaced by set_max_delay below. MasterClk only exists
#    because Filterwheel_derived_constraints.sdc was hand-edited to rename GL0; re-running Derive
#    Constraints would rename it back to FCCC_C0_0/FCCC_C0_0/GL0 and break those lines.

#------------------------------------------------------------------------------
# UART pins
#
# UART inputs go into IBufP3 synchronisers and UART outputs have no timing relationship to anything
# inside the FPGA.
#------------------------------------------------------------------------------
set_false_path -from [ get_ports { Rxd0 Rxd1 Rxd2 Rxd3 TxdUsb RxdGps } ]
set_false_path -to [ get_ports { Txd0 Txd1 Txd2 Txd3 RxdUsb TxdGps } ]

#------------------------------------------------------------------------------
# Other asynchronous inputs
#
# PPS (IBufP2), and the monitor ADC's MISO / nDRDY (IBufP3), go through synchronisers.
# The fault, power-cycle and position-sense inputs are status bits that RegisterSpace samples with a
# single flip-flop when the processor reads them, so they have no meaningful setup/hold
# relationship to the board either. (Adding an IBufP2 on each would remove the remaining
# metastability risk on those reads.)
#------------------------------------------------------------------------------
set_false_path -from [ get_ports { PPS MisoMonAdc0 nDrdyMonAdc0 } ]
set_false_path -from [ get_ports { Fault1V Fault3V Fault5V PowerCycd } ]
set_false_path -from [ get_ports { PosSenseHomeA PosSenseBit0A PosSenseBit1A PosSenseBit2A PosSenseHomeB PosSenseBit0B PosSenseBit1B PosSenseBit2B } ]

#------------------------------------------------------------------------------
# Debug outputs
#
# TP1..TP8 carry debug signals and Ux1SelJmp echoes the synchronised USB Rx line; no timing requirement.
#------------------------------------------------------------------------------
set_false_path -to [ get_ports { TP1 TP2 TP3 TP4 TP5 TP6 TP7 TP8 Ux1SelJmp } ]

#------------------------------------------------------------------------------
# SPI outputs (monitor ADC and XO DAC)
#
# Guard rail carried over from the old set_clock_to_output -max 19 lines: keeps clock-to-out of SCK /
# MOSI / chip-select within 19 ns so they stay aligned with each other. Not a datasheet number.
#------------------------------------------------------------------------------
set_max_delay 19 -to [ get_ports { SckMonAdc0 MosiMonAdc0 nCsMonAdc0 SckXO MosiXO nCsXO } ]
