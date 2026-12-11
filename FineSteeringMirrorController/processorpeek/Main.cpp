//
///           University of Arizona
///           Steward Observatory
///           UASAL - UA Space Astrophysics Labratory
///           CAAO - Center for Astronomical Adaptive Optics
///           MagAOX
//

#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include <sys/types.h>
#include <algorithm>
#include <math.h>

#include "Delay.h"

#include "arm/BuildParameters.h"

#include "cgraph/CGraphPacket.hpp"

#include "cgraph/CGraphFSMHardwareInterface.hpp"
extern CGraphFSMHardwareInterface* volatile FSM;

#include "format/formatf.h"

#include "CmdTableAscii.hpp"

#include "CmdTableBinary.hpp"

bool BISTModeEnabled = false;
//~ bool BISTModeEnabled = true;
const int MaxLoops = 1024;

#include "uart/BinaryUart.hpp"

#include "eeprom/CircularFifoFlattenedFpga.hpp"
#include "uart/BinaryUartRingBuffer.hpp"

#include "uart/uart_pinout_fpga.hpp"

struct FPGABinaryUartCallbacks : public BinaryUartCallbacks
{
	FPGABinaryUartCallbacks() { }
	virtual ~FPGABinaryUartCallbacks() { }
	
	//Malformed/corrupted packet handler:
	virtual void InvalidPacket(const uint8_t* Buffer, const size_t& BufferLen)
	{ 
		if ( (NULL == Buffer) || (BufferLen < 1) ) { formatf("\nFPGAUartCallbacks: NULL(%u) InvalidPacket!\n\n", BufferLen); return; }
	
		size_t len = BufferLen;
		if (len > 32) { len = 32; }
		formatf("\nFPGAUartCallbacks: InvalidPacket! contents: :");
		for(size_t i = 0; i < len; i++) { formatf("%.2X:", Buffer[i]); }
		formatf("\n\n");
	}
	
	//Packet with no matching command handler:
	virtual void UnHandledPacket(const IPacket* Packet, const size_t& PacketLen)
	{ 
		if ( (NULL == Packet) || (PacketLen < sizeof(CGraphPacketHeader)) ) { formatf("\nFPGABinaryUartCallbacks: NULL(%u) UnHandledPacket!\n\n", PacketLen); return; }
		
		const CGraphPacketHeader* Header = reinterpret_cast<const CGraphPacketHeader*>(Packet);
		formatf("\nFPGAUartCallbacks: Unhandled packet(%u): ", PacketLen);
		Header->formatf();
		formatf("\n\n");
	}
	
	//In case we need to look at every packet that goes by...
	//~ virtual void EveryPacket(const IPacket& Packet, const size_t& PacketLen) { }
	
	//We just wanna see if this is happening, not much to do about it
	virtual void BufferOverflow(const uint8_t* Buffer, const size_t& BufferLen) 
	{ 
		//~ formatf("\nFPGABinaryUartCallbacks: BufferOverflow(%zu)!\n", BufferLen);
	}

} BinaryPacketCallbacks;

CGraphPacket FPGAUartProtocol;
uart_pinout_fpga FPGAUartPinout0(&(FSM->UartStatusRegister0), &(FSM->UartFifo0), &(FSM->UartFifo0ReadData), &(FSM->UartFifo0), '~');
uart_pinout_fpga FPGAUartPinout1(&(FSM->UartStatusRegister1), &(FSM->UartFifo1), &(FSM->UartFifo1ReadData), &(FSM->UartFifo1), '!');
uart_pinout_fpga FPGAUartPinout2(&(FSM->UartStatusRegister2), &(FSM->UartFifo2), &(FSM->UartFifo2ReadData), &(FSM->UartFifo2), '@');
uart_pinout_fpga FPGAUartPinout3(&(FSM->UartStatusRegister3), &(FSM->UartFifo3), &(FSM->UartFifo3ReadData), &(FSM->UartFifo3), '#');
//~ uart_pinout_fpga FPGAUartPinoutUsb(&(FSM->UartStatusRegisterLab), &(FSM->UartFifoLab), &(FSM->UartFifoLabReadData), &(FSM->UartFifoLab), '$');

//~ BinaryUart(struct IUart& pinout, struct IPacket& packet, const Cmd* cmds, const size_t numcmds, struct BinaryUartCallbacks& callbacks, const bool verbose = true, const uint64_t serialnum = InvalidSerialNumber);
BinaryUart FpgaUartParser3(FPGAUartPinout3, FPGAUartProtocol, BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);
BinaryUart FpgaUartParser2(FPGAUartPinout2, FPGAUartProtocol, BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);
//~ BinaryUart FpgaUartParser1(FPGAUartPinout1, FPGAUartProtocol, BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);
//~ (ascii instead) BinaryUart FpgaUartParser0(FPGAUartPinout1, FPGAUartProtocol, BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);
//~ (ascii instead) BinaryUart FpgaUartParserUsb(FPGAUartPinoutUsb, FPGAUartProtocol, BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);

FpgaRingBufferCrcer FpgaCrc0(&(FSM->Uart0CrcStartAddr), &(FSM->Uart0CrcEndAddr), &(FSM->Uart0CrcCurrentAddr), &(FSM->Uart0Crc));
CircularFifoFlattenedFpga FifoFlattener(&(FSM->Uart0RxFifoPeekPeekAddr), (uint8_t*)&(FSM->Uart0RxFifoPeekPeekData), &(FSM->Uart0RxFifoPeekReadAddr), &(FSM->Uart0RxFifoPeekWriteAddr), 1024, &(FSM->Uart0RxFifoPeekMultiPopAddr));
BinaryUartRingBuffer FpgaUartParser0(FifoFlattener, FpgaCrc0, FPGAUartProtocol, FPGAUartPinout0, BinaryCmds, NumBinaryCmds, BinaryPacketCallbacks, false);

#include "uart/TerminalUart.hpp"
char prompt[] = "\n\nESC-FSM> ";
const char* TerminalUartPrompt()
{
    return(prompt);
}
//Handle incoming ascii cmds & binary packets from the usb
//~ TerminalUart<16, 4096> DbgUartUsb(FPGAUartPinoutUsb, AsciiCmds, NumAsciiCmds, &TerminalUartPrompt, NoRTS, NoPrefix, false);
//~ TerminalUart<16, 4096> DbgUart485_0(FPGAUartPinout0, AsciiCmds, NumAsciiCmds, &TerminalUartPrompt, NoRTS, NoPrefix, false);
TerminalUart<16, 4096> DbgUart485_0(FPGAUartPinout1, AsciiCmds, NumAsciiCmds, &TerminalUartPrompt, NoRTS, NoPrefix, false);

#include "MonitorAdc.hpp"
extern CGraphFSMMonitorAdc MonitorAdc;

//Enable this if malloc problems occur (!!we shouldn't be using malloc, but c-libraries sometimes link it in!!)
//~ class MTracer
//~ {
//~ public:

//~ MTracer()
//~ {
//~ putenv("MALLOC_TRACE=/home/root/FSMTrace.txt");
//~ mtrace(); /* Starts the recording of memory allocations and releases */
//~ }
//~ } mtracer;

extern "C"
{	
	unsigned long long fclk_for_delay_loops = 102000000;

	//This code is to make "syscalls.c" replace vendor's "newlib_stubs.c" and make printf() and friends connect to a real serial port in our actual hardware! Only useful if we can compile our own code from makefile and replace vendor's "softconsole" version...
	int stdio_hook_putc(int c) 
	{ 
		//~ FPGAUartPinout0.putcqq(c); 
		FPGAUartPinout1.putcqq(c); 
		//~ FPGAUartPinoutUsb.putcqq(c);
		return(c);
	}

    void wooinit(void) __attribute__((constructor));

	//Does the current clib need this?
    void AtExit()
    {
        //~ mwTerm();
    }

	//Does the current clib need this?
    void mwOutFunc(int c)
    {
        putchar(c);
    }
};

bool Process()
{
    bool Bored = true;
	
	MonitorAdc.Process();
	
	//Enable this if we need to debug ascii and binary on the same uart (note: madness ensues!)
	//~ {
		//~ if (FPGAUartPinoutUsb.dataready())
		//~ {
			//~ Bored = false;
			
			//~ char c = FPGAUartPinoutUsb.getcqq();
			
			//~ UsbUartAscii.remoteputcqq(c);
			//~ UsbUartBinary.remoteputcqq(c);
		//~ }
		//~ if (UsbUartAscii.remotedataready()) { FPGAUartPinoutUsb.putcqq(UsbUartAscii.remotegetcqq()); }
		//~ if (UsbUartBinary.remotedataready()) { FPGAUartPinoutUsb.putcqq(UsbUartBinary.remotegetcqq()); }
	//~ }
	
    if (FpgaUartParser3.Process()) { Bored = false; }    
	if (FpgaUartParser2.Process()) { Bored = false; }    
	//~ if (FpgaUartParser1.Process()) { Bored = false; }    
	if (FpgaUartParser0.Process()) { Bored = false; }    
	//~ if (FpgaUartParserUsb.Process()) { Bored = false; }    
	//~ if (DbgUartUsb.Process()) { Bored = false; }    
    if (DbgUart485_0.Process()) { Bored = false; }
	
    return(Bored);
}

void ProcessAllUarts()
{
	FpgaUartParser3.Process();
	FpgaUartParser2.Process();
	//~ FpgaUartParser1.Process();
	FpgaUartParser0.Process();
	//~ FpgaUartParserUsb.Process();
	//~ DbgUartUsb.Process();
	DbgUart485_0.Process();
}

int main(int argc, char *argv[])
{	
	int loop = 0;
	unsigned long daca = 0;
	unsigned long dacb = 0;
	unsigned long dacc = 0;
	const double radius = 1.0;
	
    //Tell C lib (stdio.h) not to buffer output, so we can ditch all the fflush(stdout) calls...
    //~ setvbuf(stdout, NULL, _IONBF, 0);

    //~ if (argc > 2)

	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('\n');
	FPGAUartPinout1.putcqq('H');
	FPGAUartPinout1.putcqq('e');
	FPGAUartPinout1.putcqq('l');
	FPGAUartPinout1.putcqq('l');
	FPGAUartPinout1.putcqq('o');
	FPGAUartPinout1.putcqq(' ');
	FPGAUartPinout1.putcqq('E');
    FPGAUartPinout1.putcqq('S');
    FPGAUartPinout1.putcqq('C');
    FPGAUartPinout1.putcqq('-');
    FPGAUartPinout1.putcqq('F');
    FPGAUartPinout1.putcqq('S');
	FPGAUartPinout1.putcqq('M');
	FPGAUartPinout1.putcqq('\n');

	formatf("\n\nESC-FSM: v%s.b%s; Offset of ControlRegister: 0x%.2lX, expected: 0x%.2lX.", GITVERSION, BUILDNUM, (unsigned long)offsetof(CGraphFSMHardwareInterface, ControlRegister), 32UL);
	
	ShowBuildParameters();

	//~ formatf("\nOffset of UartFifoUsb: 0x%.2lX, expected: 0x%.2lX.", (unsigned long)offsetof(CGraphFSMHardwareInterface, UartFifoLab), 164UL);
	//~ formatf("\nOffset of UartFifoUsbReadData: 0x%.2lX, expected: 0x%.2lX.", (unsigned long)offsetof(CGraphFSMHardwareInterface, UartFifoLabReadData), 172UL);

	FpgaUartParser0.Init();
	//~ FpgaUartParser1.Init();
	FpgaUartParser2.Init();
	FpgaUartParser3.Init();

	//~ DbgUartUsb.Init();
	DbgUart485_0.Init();

    //~ DbgUartUsb.SetEcho(false);
    DbgUart485_0.SetEcho(false);
	
	//~ DbgUart485_0.Debug(true);
	
	//~ MonitorAdc.SetMonitor(true);
	MonitorAdc.SetMonitor(false);
	MonitorAdc.Init();
	
	//~ uint8_t i = 0;
    while(true)
    {
		loop++;
		if (loop >= MaxLoops) { loop = 0; }
		
		Process();
		
		if (BISTModeEnabled)
		{
			//How are we testing Circuit Breakers & Faults?
			
			//How are we testing the A/B output drivers and D/A's?
			
			//Show current A/D values:
			{
				//Prepare for atomic read of samples (do as an 8-bit pointer so the processor doesn't crash !#@$%#!):
				*((uint8_t*)&(FSM->LatchAdcs)) = loop | 1;
				AdcAccumulator A, B, C, D;
				A.Samples = FSM->AdcAAccumulator;
				A.SetHiWord(FSM->AdcAAccumulatorHiandNumAccums);
				B.Samples = FSM->AdcBAccumulator;
				B.SetHiWord(FSM->AdcBAccumulatorHiandNumAccums);
				C.Samples = FSM->AdcCAccumulator;	
				C.SetHiWord(FSM->AdcCAccumulatorHiandNumAccums);
				
				double Av, Bv, Cv;
				Av = (4.096 * (double)A.Samples) / (8388608.0 * (double)A.NumAccums);
				Bv = (4.096 * (double)B.Samples) / (8388608.0 * (double)B.NumAccums);
				Cv = (4.096 * (double)C.Samples) / (8388608.0 * (double)C.NumAccums);
				formatf("\n\nBIST: ADCs: current values: Num: %5d, 0x%016llx, 0x%016llx, 0x%016llx, %+1.6lf, %+1.6lf, %+1.6lf\n", A.NumAccums, A.Samples, B.Samples, C.Samples, Av, Bv, Cv);
				A.formatf();
				B.formatf();
				C.formatf();
			}
			
			//Update the D/A's every so often
			if (0 == loop % 4)
			{
				FSM->DacASetpoint = daca;
				FSM->DacBSetpoint = dacb;
				FSM->DacCSetpoint = dacc;

				//~ unsigned long rba = FSM->DacASetpoint;
				//~ unsigned long rbb = FSM->DacBSetpoint;
				//~ unsigned long rbc = FSM->DacCSetpoint;
				
				double ang = (double)(loop % 60) * 6.0;
				double rada = (ang / 360.0) * 6.28;
				double radb = ((ang + 120) / 360.0) * 6.28;
				double radc = ((ang + 240) / 360.0) * 6.28;
				double carta = ((sin(rada) + 1.0) / 2.0) * radius;
				double cartb = ((sin(radb) + 1.0) / 2.0) * radius;
				double cartc = ((sin(radc) + 1.0) / 2.0) * radius;
				daca = (unsigned long)(carta * 0x0000FFFFUL);
				dacb = (unsigned long)(cartb * 0x0000FFFFUL);
				dacc = (unsigned long)(cartc * 0x0000FFFFUL);
				
				formatf("\n\nBIST: DACs: %lu, %lu, %lu", daca, dacb, dacc);
			}
			
			//Telmetry - this tests the power supplies voltage & current
			{
				formatf("\n\nBIST: Telemetery: ");
				
				size_t j = loop % 36;
				switch(j)
				{
					case 0: { formatf("IHV: %3.6lf V\n", MonitorAdc.GetIHV()); }
					case 1: { formatf("INV: %3.6lf V\n", MonitorAdc.GetINV()); }
					case 2: { formatf("I6V: %3.6lf V\n", MonitorAdc.GetI6V()); }
					case 3: { formatf("I3VD: %3.6lf V\n", MonitorAdc.GetI3VD()); }
					case 4: { formatf("I2VD: %3.6lf V\n", MonitorAdc.GetI2VD()); }
					case 5: { formatf("I1V: %3.6lf V\n", MonitorAdc.GetI1V()); }
					case 6: { formatf("StrainBP: %3.6lf V\n", MonitorAdc.GetStrainBP()); }
					case 7: { formatf("StrainBM: %3.6lf V\n", MonitorAdc.GetStrainBM()); }
					case 8: { formatf("StrainB: %3.6lf V\n", MonitorAdc.GetStrainB()); }
					case 9: { formatf("StrainDP: %3.6lf V\n", MonitorAdc.GetStrainDP()); }
					case 10: { formatf("StrainDM: %3.6lf V\n", MonitorAdc.GetStrainDM()); }
					case 11: { formatf("StrainD: %3.6lf V\n", MonitorAdc.GetStrainD()); }
					case 12: { formatf("StrainCM: %3.6lf V\n", MonitorAdc.GetStrainCM()); }
					case 13: { formatf("StrainCP: %3.6lf V\n", MonitorAdc.GetStrainCP()); }
					case 14: { formatf("StrainC: %3.6lf V\n", MonitorAdc.GetStrainC()); }
					case 15: { formatf("StrainAM: %3.6lf V\n", MonitorAdc.GetStrainAM()); }
					case 16: { formatf("StrainAP: %3.6lf V\n", MonitorAdc.GetStrainAP()); }
					case 17: { formatf("StrainA: %3.6lf V\n", MonitorAdc.GetStrainA()); }
					case 18: { formatf("P5VD: %3.6lf V\n", MonitorAdc.GetP5VD()); }
					case 19: { formatf("I2VA: %3.6lf V\n", MonitorAdc.GetI2VA()); }
					case 20: { formatf("Temp: %3.6lf V\n", MonitorAdc.GetTemp()); }
					case 21: { formatf("P3V3D: %3.6lf V\n", MonitorAdc.GetP3V3D()); }
					case 22: { formatf("P28V: %3.6lf V\n", MonitorAdc.GetP28V()); }
					case 23: { formatf("P2V2: %3.6lf V\n", MonitorAdc.GetP2V2()); }
					case 24: { formatf("P2V5D: %3.6lf V\n", MonitorAdc.GetP2V5D()); }
					case 25: { formatf("P1V2: %3.6lf V\n", MonitorAdc.GetP1V2()); }
					case 26: { formatf("P2V5A: %3.6lf V\n", MonitorAdc.GetP2V5A()); }
					case 27: { formatf("P4V3: %3.6lf V\n", MonitorAdc.GetP4V3()); }
					case 28: { formatf("I3VA: %3.6lf V\n", MonitorAdc.GetI3VA()); }
					case 29: { formatf("P3V3A: %3.6lf V\n", MonitorAdc.GetP3V3A()); }
					case 30: { formatf("P6V: %3.6lf V\n", MonitorAdc.GetP6V()); }
					case 31: { formatf("P5VA: %3.6lf V\n", MonitorAdc.GetP5VA()); }
					case 32: { formatf("LuxRads: %3.6lf V\n", MonitorAdc.GetLuxRads()); }
					case 33: { formatf("N18V: %3.6lf V\n", MonitorAdc.GetN18V()); }
					case 34: { formatf("N20V: %3.6lf V\n", MonitorAdc.GetN20V()); }
					case 35: { formatf("P125V: %3.6lf V\n", MonitorAdc.GetP125V()); }
					default : { }
				}
			}
		}
    }

    return(0);
}

//EOF
