#Libero SoC uses “/” as the hierarchy separator and pin separators in the *.sdc file
#
# Used by Synthesis, Place and Route, and Timing Verification. Only top-level ports are named
# here, so every stage can resolve them.
#
# PLL/oscillator clocks come from FineSteeringMirror_derived_constraints.sdc (re-run Derive Constraints
# after any CCC change). Fabric-generated clocks live in user_pnr.sdc (P&R + Timing only).

#------------------------------------------------------------------------------
# Asynchronous inputs
#
# Each of these goes straight into a 2- or 3-flop synchroniser (IBufP2/IBufP3 in Main.vhd),
# so there is no meaningful setup/hold relationship to the board.
# (Channel D, MisoAdcD / nDrdyAdcD, is unused since the switch to Ltc2378AccumTrio.)
#------------------------------------------------------------------------------
set_false_path -from [ get_ports { MisoAdcA MisoAdcB MisoAdcC } ]
set_false_path -from [ get_ports { nDrdyAdcA nDrdyAdcB nDrdyAdcC } ]
set_false_path -from [ get_ports { MisoMonAdc0 MisoMonAdc1 nDrdyMonAdc0 nDrdyMonAdc1 } ]
set_false_path -from [ get_ports { Rx0 Rx1 Rx2 Rx3 } ]
set_false_path -from [ get_ports { PPS MosiXO } ]
set_false_path -from [ get_ports { Fault1V Fault2VA Fault2VD Fault43V Fault5V FaultHV FaultNegV } ]
set_false_path -from [ get_ports { nHVFaultA nHVFaultB nHVFaultC nHVFaultD PowerCycd } ]

#------------------------------------------------------------------------------
# Debug test points
#
# TP1..TP8 carry debug signals (including UartTxClk1, a clock) and have no timing requirement.
#------------------------------------------------------------------------------
set_false_path -to [ get_ports { TP1 TP2 TP3 TP4 TP5 TP6 TP7 TP8 } ]

#------------------------------------------------------------------------------
# SPI / serial outputs
#
# Guard rail, not a datasheet-derived number: keeps clock-to-out of SCK / data / chip-select
# within ~2 MasterClk periods so they stay aligned with each other. Worst before the clocking
# change was ~16 ns (DacSelectMaxti_i -> MosiTiDacA). Tighten once the slowest SPI bit period
# is pinned down (the LTC2378 SPI now runs at 102 MHz / 8 = ~12.75 MHz).
#------------------------------------------------------------------------------
set_max_delay 20 -to [ get_ports { SckAdcs SckMonAdcs SckXO SckMaxDacs SckTiDacs } ]
set_max_delay 20 -to [ get_ports { MosiMaxDacA MosiMaxDacB MosiMaxDacC MosiMaxDacD MosiTiDacA MosiTiDacB MosiTiDacC MosiTiDacD MosiMonAdcs MosiXO } ]
set_max_delay 20 -to [ get_ports { nCsAdcs nCsMonAdcs nCsXO nCsMaxDacs nCsTiDacs nLoadMaxDacs TrigAdcs TrigMonAdcs } ]
