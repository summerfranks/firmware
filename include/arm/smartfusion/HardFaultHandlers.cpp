//
///           University of Arizona
///           Steward Observatory
///           UASAL - UA Space Astrophysics Labratory
///           CAAO - Center for Astronomical Adaptive Optics
///           MagAOX
//

#include <stdint.h>
#include "format/formatf.h"
#include "uart/UartParserTable.hpp"
#include "cgraph/CGraphPacket.hpp"

#include "arm/smartfusion/CortexMFaults.hpp"

void ProcessAllUarts();

#ifdef __cplusplus
extern "C" {
#endif

	// NOTE: If you are using CMSIS, the registers can also be
	// accessed through CoreDebug->DHCSR & CoreDebug_DHCSR_C_DEBUGEN_Msk
	#define HALT_IF_DEBUGGING()                              \
	  do {                                                   \
		if ((*(volatile uint32_t *)0xE000EDF0) & (1 << 0)) { \
		  __asm("bkpt 1");                                   \
		}                                                    \
	} while (0)
  	
	void hard_fault_handler_c(ContextStateFrame* CSFrm)
	{		
		//~ struct ContextStateFrame
		//~ {
			//~ // a C struct to represent the register stacking upon a fault:

			//~ uint32_t r0;
			//~ uint32_t r1;
			//~ uint32_t r2;
			//~ uint32_t r3;
			//~ uint32_t r12;
			//~ uint32_t lr;
			//~ uint32_t pc_return_addr;
			//~ uint32_t xpsr;
			
			//~ void formatf() const { ::formatf("ContextStateFrame: r0=0x%.8lX, r1=0x%.8lX, r2=0x%.8lX, r3=0x%.8lX, r12=0x%.8lX, lr=0x%.8lX, pc_return_addr=0x%.8lX, xpsr=0x%.8lX", (unsigned long)r0, (unsigned long)r1, (unsigned long)r2, (unsigned long)r3, (unsigned long)r12, (unsigned long)lr, (unsigned long)pc_return_addr, (unsigned long)xpsr); }
			
		//~ } __attribute__((__packed__));

		//~ formatf ("\n\n\n!HardFault!\n");

		// If and only if a debugger is attached, execute a breakpoint
		// instruction so we can take a look at what triggered the fault
		HALT_IF_DEBUGGING();
		// Now when a fault occurs and a debugger is attached, we will automatically hit a breakpoint and be able to look at the register state! Re-examining our illegal_instruction_execution example we have:
		//	0x00000244 in my_fault_handler_c (frame=0x200005d8 <ucHeap+1136>) at ./cortex-m-fault-debug/startup.c:94
		//	94	  HALT_IF_DEBUGGING();
		//	(gdb) p/a *frame
		//	$18 = {
		//	  r0 = 0x0 <g_pfnVectors>,
		//	  r1 = 0x200003c4 <ucHeap+604>,
		//	  r2 = 0x10000000,
		//	  r3 = 0xe0000000,
		//	  r12 = 0x200001b8 <ucHeap+80>,
		//	  lr = 0x61 <illegal_instruction_execution+16>,
		//	  return_address = 0xe0000000,
		//	  xpsr = 0x80000000
		//	}

		CSFrm->formatf();
		formatf ("\n");
		//~ UFSR->formatf();
		//~ formatf ("\n");
		//~ BFSR->formatf();
		//~ formatf ("\n");
		//~ MMFSR->formatf();
		//~ formatf ("\n");
		BFAR->formatf();
		formatf ("\n");
		MMFAR->formatf();
		formatf ("\n");
		HFSR->formatf();
		formatf ("\n");
		CFSR->formatf();
		formatf ("\n");
		
		//~ struct CGraphHardFaultPayload
		//~ {
			//~ uint32_t R0;
			//~ uint32_t R1;
			//~ uint32_t R2;
			//~ uint32_t R3;
			//~ uint32_t R12;
			//~ uint32_t LR;
			//~ uint32_t PC;
			//~ uint32_t PSR;
			//~ uint32_t BFAR;
			//~ uint32_t CFSR;
			//~ uint32_t HFSR;
			//~ uint32_t DFSR;
			//~ uint32_t AFSR;

			//~ void formatf() const
			//~ {
				//~ ::printf("CGraphHardFaultPayload: R0: 0x%lX, R1: %lu, R2: %lu, R3: %lu, R12: %lu, LR: %lu, PC: %lu, PSR: %lu, BFAR: %lu, CFSR: %lu, HFSR: %lu, DFSR: %lu, AFSR: %lu", (unsigned long) R0,	(unsigned long) R1,	(unsigned long) R2,	(unsigned long) R3,	(unsigned long) R12,	(unsigned long) LR,	(unsigned long) PC,	(unsigned long) PSR,	(unsigned long) BFAR,	(unsigned long) CFSR,	(unsigned long) HFSR,	(unsigned long) DFSR,	(unsigned long) AFSR);
			//~ }
		//~ };

		CGraphHardFaultPayload Fault;
		Fault.R0 = CSFrm->r0;
		Fault.R1 = CSFrm->r1;
		Fault.R2 = CSFrm->r2;
		Fault.R3 = CSFrm->r3;
		Fault.R12 = CSFrm->r12;
		Fault.LR = CSFrm->lr;
		Fault.PC = CSFrm->pc_return_addr;
		Fault.PSR = CSFrm->xpsr;
		Fault.BFAR = BFAR->all;
		Fault.CFSR = CFSR->all;
		Fault.HFSR = HFSR->all;
		//~ Fault.DFSR = DFSR->all; //not declared...
		//~ Fault.AFSR = AFSR->all; //not declared...

		//We're gonna wanna figure out how to send this out all uarts...should be a binary crash packet of some sort on the binary uarts...
		for (size_t i = 0; i < NumBinaryUartParsers; i++)
		{
			//void TxBinaryPacket(const uint16_t PayloadType, const uint32_t SerialNumber, const void* PayloadData, const size_t PayloadLen) const
			if (NULL != BinaryUartParsers[i]) { BinaryUartParsers[i]->TxBinaryPacket(CGraphPayloadTypeHardFault, 0, &Fault, sizeof(CGraphHardFaultPayload)); }
		}

		//~ //while (1); //we really don't wanna lock up in flight!
		//~ //while(1) { ProcessAllUarts(); }
		//~ for (size_t i = 0; i < 4096; i++) { ProcessAllUarts(); }		
		
		// Flight: just attempt to reboot and recover...
		// see: https://developer.arm.com/documentation/dui0552/a/Cihehdge for the proper way to reboot
		void (*boot)() = 0;
		boot();
		
		//Ok, don't do this (yet)!: it's the correct way to reboot, but somehow it doesn't clear the fault so it goes into an infinite loop of calling this function:
		//~ ApplicationInterruptResetControlRegister Reboot(ApplicationInterruptResetControlRegisterVectKey, 1);
		//~ *AIRCR = Reboot;
	}
	
	void bus_fault_handler_c (unsigned int * hardfault_args)
	{
		unsigned int stacked_lr;
		unsigned int stacked_pc;
		
		formatf ("\n\n\n!BusFault!\n");
		
		stacked_pc = ((unsigned long) hardfault_args[6]);
		stacked_lr = ((unsigned long) hardfault_args[5]);

		formatf ("PC [R15] = %x\n", stacked_pc);
		formatf ("LR [R14] = %x\n", stacked_lr);
		
		for (size_t i = 0; i < 4096; i++) { ProcessAllUarts(); }		
		
		//Flight: just attempt to reboot and recover...
		void (*boot)() = 0;
		boot();
	}
	
	void usage_fault_handler_c (unsigned int * hardfault_args)
	{
		unsigned int stacked_lr;
		unsigned int stacked_pc;
		
		formatf ("\n\n\n!UsageFault!\n");
		
		stacked_pc = ((unsigned long) hardfault_args[6]);
		stacked_lr = ((unsigned long) hardfault_args[5]);

		formatf ("PC [R15] = %x\n", stacked_pc);
		formatf ("LR [R14] = %x\n", stacked_lr);
		
		for (size_t i = 0; i < 4096; i++) { ProcessAllUarts(); }		
		
		//Flight: just attempt to reboot and recover...
		void (*boot)() = 0;
		boot();
	}
		
	void memmang_fault_handler_c (unsigned int * hardfault_args)
	{
		unsigned int stacked_lr;
		unsigned int stacked_pc;
		
		formatf ("\n\n\n!MemMangFault!\n");
		
		stacked_pc = ((unsigned long) hardfault_args[6]);
		stacked_lr = ((unsigned long) hardfault_args[5]);

		formatf ("PC [R15] = %x\n", stacked_pc);
		formatf ("LR [R14] = %x\n", stacked_lr);
		
		for (size_t i = 0; i < 4096; i++) { ProcessAllUarts(); }		
		
		//Flight: just attempt to reboot and recover...
		void (*boot)() = 0;
		boot();
	}
	

#ifdef __cplusplus
}
#endif

//EOF
