//
///           University of Arizona
///           Steward Observatory
///           UASAL - UA Space Astrophysics Labratory
///           CAAO - Center for Astronomical Adaptive Optics
///           MagAOX
//

#pragma once

#include "uart/uart_pinout_fpga.hpp"

#include "uart/TerminalUart.hpp"

#include "uart/BinaryUart.hpp"
#include "eeprom/CircularFifoFlattened.hpp"
#include "uart/BinaryUartFpgaParser.hpp"

extern uart_pinout_fpga FPGAUartPinout0;
extern uart_pinout_fpga FPGAUartPinout1;
extern uart_pinout_fpga FPGAUartPinout2;
extern uart_pinout_fpga FPGAUartPinout3;

extern BinaryUartFpgaParser FpgaUartParser0;
extern BinaryUartFpgaParser FpgaUartParser1;

extern TerminalUart<16, 4096> DbgUart422_0;
extern TerminalUart<16, 4096> DbgUart422_1;

void ProcessAllUarts();

