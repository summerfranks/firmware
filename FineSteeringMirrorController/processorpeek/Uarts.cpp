//
///           University of Arizona
///           Steward Observatory
///           UASAL - UA Space Astrophysics Labratory
///           CAAO - Center for Astronomical Adaptive Optics
///           MagAOX
//

#include "uart/UartParserTable.hpp"

#include "cgraph/CGraphFSMHardwareInterface.hpp"

#include "format/formatf.h"

#include "eeprom/CircularFifoFlattenedFpga.hpp"
#include "uart/BinaryUartFpgaParser.hpp"

#include "uart/uart_pinout_fpga.hpp"

#include "cgraph/CGraphPacket.hpp"

#include "uart/TerminalUart.hpp"

#include "Uarts.hpp"

#include "CmdTableAscii.hpp"

#include "CmdTableBinary.hpp"

char prompt[] = "\n\nESC-FSM> ";
const char* TerminalUartPrompt()
{
    return(prompt);
}

uart_pinout_fpga FPGAUartPinout0(&(FSM->UartStatusRegister0), &(FSM->UartFifo0), &(FSM->UartFifo0), &(FSM->UartFifo0), '~'); //this one is actually write-only, reads to this address don't do anything...
uart_pinout_fpga FPGAUartPinout1(&(FSM->UartStatusRegister1), &(FSM->UartFifo1), &(FSM->UartFifo0), &(FSM->UartFifo1), '!'); //this one is actually write-only, reads to this address don't do anything...
uart_pinout_fpga FPGAUartPinout2(&(FSM->UartStatusRegister2), &(FSM->UartFifo2), &(FSM->UartFifo2ReadData), &(FSM->UartFifo2), '@');
uart_pinout_fpga FPGAUartPinout3(&(FSM->UartStatusRegister3), &(FSM->UartFifo3), &(FSM->UartFifo3ReadData), &(FSM->UartFifo3), '#');

struct FPGABinaryUartCallbacks : public BinaryUartCallbacks
{
	FPGABinaryUartCallbacks() { }
	virtual ~FPGABinaryUartCallbacks() { }
	
	//Malformed/corrupted packet handler:
	virtual void InvalidPacket(const uint8_t* Buffer, const size_t& BufferLen) override
	{ 
		if ( (nullptr == Buffer) || (BufferLen < 1) ) { formatf("\nFPGAUartCallbacks: NULL(%u) InvalidPacket!\n\n", BufferLen); return; }
	
		size_t len = BufferLen;
		if (len > 32) { len = 32; }
		formatf("\nFPGAUartCallbacks: InvalidPacket! contents: :");
		for(size_t i = 0; i < len; i++) { formatf("%.2X:", Buffer[i]); }
		formatf("\n\n");
	}
	
	//Packet with no matching command handler:
	virtual void UnHandledPacket(const IPacket* Packet, const size_t& PacketLen) override
	{ 
		if ( (nullptr == Packet) || (PacketLen < sizeof(CGraphPacketHeader)) ) { formatf("\nFPGABinaryUartCallbacks: NULL(%u) UnHandledPacket!\n\n", PacketLen); return; }
		
		const CGraphPacketHeader* Header = reinterpret_cast<const CGraphPacketHeader*>(Packet);
		formatf("\nFPGAUartCallbacks: Unhandled packet(%u): ", PacketLen);
		Header->formatf();
		formatf("\n\n");
	}
	
	//In case we need to look at every packet that goes by...
	//~ virtual void EveryPacket(const IPacket& Packet, const size_t& PacketLen) override { }
	
	//We just wanna see if this is happening, not much to do about it
	virtual void BufferOverflow(const uint8_t* Buffer, const size_t& BufferLen) override
	{ 
		//~ formatf("\nFPGABinaryUartCallbacks: BufferOverflow(%zu)!\n", BufferLen);
	}

} BinaryPacketCallbacks;

CGraphPacket FPGAUartProtocol;

CircularFifoFlattenedFpga FifoFlattener0(&(FSM->Uart0RxFifoPeekPeekAddr), (uint8_t*)&(FSM->Uart0RxFifoPeekPeekData), &(FSM->Uart0RxFifoPeekReadAddr), &(FSM->Uart0RxFifoPeekWriteAddr), 4096, &(FSM->Uart0RxFifoPeekMultiPopAddr));
BinaryUartFpgaParser FpgaUartParser0(FifoFlattener0, FPGAUartProtocol, FPGAUartPinout0, &(FSM->Uart0RxFifoPeekBusy), &(FSM->Uart0PacketFound), &(FSM->Uart0HeaderEndPos), &(FSM->Uart0PayloadType), &(FSM->Uart0PayloadLen), BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);
CircularFifoFlattenedFpga FifoFlattener1(&(FSM->Uart1RxFifoPeekPeekAddr), (uint8_t*)&(FSM->Uart1RxFifoPeekPeekData), &(FSM->Uart1RxFifoPeekReadAddr), &(FSM->Uart1RxFifoPeekWriteAddr), 4096, &(FSM->Uart1RxFifoPeekMultiPopAddr));
BinaryUartFpgaParser FpgaUartParser1(FifoFlattener1, FPGAUartProtocol, FPGAUartPinout1, &(FSM->Uart1RxFifoPeekBusy), &(FSM->Uart1PacketFound), &(FSM->Uart1HeaderEndPos), &(FSM->Uart1PayloadType), &(FSM->Uart1PayloadLen), BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);

TerminalUart<16, 4096> DbgUart422_0(FPGAUartPinout0, AsciiCmds, NumAsciiCmds, &TerminalUartPrompt, NoRTS, NoPrefix, false);
TerminalUart<16, 4096> DbgUart422_1(FPGAUartPinout0, AsciiCmds, NumAsciiCmds, &TerminalUartPrompt, NoRTS, NoPrefix, false);

IUartParser* const UartParsers[] =
{
	&FpgaUartParser0,
	&FpgaUartParser1,
	&DbgUart422_0,
	&DbgUart422_1,	
};
const uint8_t NumUartParsers = sizeof(UartParsers) / sizeof(UartParsers[0]);

IBinaryUart* const BinaryUartParsers[] =
{
	&FpgaUartParser0,
	&FpgaUartParser1,
};
const uint8_t NumBinaryUartParsers = sizeof(BinaryUartParsers) / sizeof(BinaryUartParsers[0]);

TerminalUart<16, 4096>* const AsciiUartParsers[] =
{
	&DbgUart422_0,
	&DbgUart422_1,	
};
const uint8_t NumAsciiUartParsers = sizeof(AsciiUartParsers) / sizeof(AsciiUartParsers[0]);

void ProcessAllUarts()
{	
	for (size_t i = 0; i < NumUartParsers; i++)
	{
		if (nullptr != UartParsers[i]) 
		{ 
			UartParsers[i]->Process(); 
		}
	}
}

extern "C"
{	
	//This code is to make "syscalls.c" replace vendor's "newlib_stubs.c" and make printf() and friends connect to a real serial port in our actual hardware! Only useful if we can compile our own code from makefile and replace vendor's "softconsole" version...
	//It is also used in a similar fashion by the "formatf" library
	int stdio_hook_putc(int c) 
	{ 
		FPGAUartPinout2.putcqq(c); 
		FPGAUartPinout3.putcqq(c); 
		return(c);
	}
};
