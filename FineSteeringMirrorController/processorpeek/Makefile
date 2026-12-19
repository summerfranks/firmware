#
#           University of Arizona
#           Steward Observatory
#           UASAL - UA Space Astrophysics Labratory
#           CAAO - Center for Astronomical Adaptive Optics
#           MagAOX
#

INCLUDE_LOCAL = ./../../include
LIB_LOCAL = $(INCLUDE_LOCAL)

#ARCH = AArch32
MCU = cortex-m3
TARGET = Main
PROJECT_NAME = FineSteeringMirror

CFLAGS += -Wno-address-of-packed-member

ASRCARM = $(INCLUDE_LOCAL)/arm/smartfusion/startup_m2sxxx.S $(INCLUDE_LOCAL)/arm/smartfusion/HardfaultHandler.S $(INCLUDE_LOCAL)/arm/armdelay.S

#~ CSRC = $(INCLUDE_LOCAL)/arm/smartfusion/system_m2sxxx.c $(INCLUDE_LOCAL)/arm/smartfusion/sys_config.c $(INCLUDE_LOCAL)/arm/smartfusion/newlib_stubs.c $(INCLUDE_LOCAL)/arm/smartfusion/HardFaultHandlers.c $(INCLUDE_LOCAL)/arm/smartfusion/DelayLoops.c $(INCLUDE_LOCAL)/uart/Crc32Bzip2.c $(INCLUDE_LOCAL)/arm/BuildParameters.c $(INCLUDE_LOCAL)/format/src/format.c
CSRC = $(INCLUDE_LOCAL)/arm/smartfusion/system_m2sxxx.c $(INCLUDE_LOCAL)/arm/smartfusion/sys_config.c $(INCLUDE_LOCAL)/arm/smartfusion/newlib_stubs.c $(INCLUDE_LOCAL)/arm/smartfusion/DelayLoops.c $(INCLUDE_LOCAL)/uart/Crc32Bzip2.c $(INCLUDE_LOCAL)/arm/BuildParameters.c $(INCLUDE_LOCAL)/format/src/format.c

CPPSRC = Uarts.cpp CmdTableAscii.cpp CmdHandlersAscii.cpp CmdTableBinary.cpp CmdHandlersBinary.cpp MonitorAdc.cpp $(INCLUDE_LOCAL)/cgraph/CGraphFSMHardwareInterface.cpp $(INCLUDE_LOCAL)/uart/CmdSystem.cpp $(INCLUDE_LOCAL)/format/formatf.cpp $(INCLUDE_LOCAL)/eeprom/CircularFifoFlattenedFpga.cpp $(INCLUDE_LOCAL)/uart/BinaryUartFpgaParser.cpp $(INCLUDE_LOCAL)/arm/smartfusion/HardFaultHandlers.cpp
#$(INCLUDE_LOCAL)/dbg/memwatch.cpp $(INCLUDE_LOCAL)/dbg/memwatchcpp.cpp $(INCLUDE_LOCAL)/gprof-helper.cpp 

#~ OPT = s
#~ OPT = 3
RUN_MODE = RELEASE

#Of note: if we can fit release code with debug symbols & no optimization, we can debug memory faults in-situ in all cases...
OPT = 0
#~ RUN_MODE = DEBUG
CFLAGS += -g

FLASH_TOOL = OPENOCD

include $(INCLUDE_LOCAL)/arm/GNUMakefile
