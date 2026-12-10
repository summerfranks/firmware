set_component FineSteeringMirror_sb_FABOSC_0_OSC
# Microsemi Corp.
# Date: 2026-Dec-09 11:21:46
#

create_clock -ignore_errors -period 20 [ get_pins { I_RCOSC_25_50MHZ/CLKOUT } ]
create_clock -ignore_errors -period 117.647 [ get_pins { I_XTLOSC/CLKOUT } ]
