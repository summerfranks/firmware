set_component FineSteeringMirror_sb_CCC_0_FCCC
# Microsemi Corp.
# Date: 2026-Dec-09 11:21:46
#

create_clock -period 117.647 [ get_pins { CCC_INST/XTLOSC } ]
create_generated_clock -multiply_by 12 -source [ get_pins { CCC_INST/XTLOSC } ] -phase 0 [ get_pins { CCC_INST/GL0 } ]
