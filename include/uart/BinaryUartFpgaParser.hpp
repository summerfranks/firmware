/** \file
 * \brief UART interface for binary packet communication
 *
 * \ingroup uart
 **/

#pragma once

#include <stdio.h>
#include <stdarg.h>
#include <stdint.h>

#include "fixedqueue.hpp"
//~ #include <queue> //Using std::queue calls malloc and screws everything up....

#include "IBlockDevice.hpp"

#include "format/formatf.h"

#include "uart/CmdSystem.hpp"

#include "uart/IProtocol.hpp"
#include "uart/IPacket.hpp"
//~ #include "uart/IUartParser.hpp"

#include "IArray.hpp"

#include "IBinaryUart.h"
#include "BinaryUart.h"

/**
 * @struct BinaryUartFpgaParser
 *
 * BinaryUartFpgaParser manages a UART interface for binary packet communication.
 * It provides buffering for received bytes, detects packet boundaries, and processes
 * commands within received packets.
 *
 **/
struct BinaryUartFpgaParser : IBinaryUart
{
    //~ IUart& Pinout;										///< UART interface for data input.
    IArray& Data;
	IPacket& Packet;									///< Packet structure for defining headers, footers, etc.
	IBlockDevice& Pinout;
	volatile uint32_t* const FifoPeekBusy;
	volatile uint32_t* const PacketFound;
	volatile uint32_t* const HeaderEndPos;
	volatile uint32_t* const PayloadType;
	volatile uint32_t* const PayloadLen;
    const BinaryCmd* Cmds;								///< Array of commands
    size_t NumCmds;
    BinaryUartCallbacks& Callbacks;
    bool debug;
    uint64_t SerialNum;								///< Serial number for validating received packets.
	size_t LastHeaderEndPos;
 	static const uint64_t InvalidSerialNumber = 0xFFFFFFFFFFFFFFFFULL;
	static const size_t TxBufferLenBytes = 2048;		///< Largest packet we build; matches the FPGA ring size
	static const size_t MaxPacketLen = 2048;			///< No received packet can exceed the FPGA ring size (2^PeekRamDepth)
	//~ uint8_t TxBuffer[TxBufferLenBytes];

    /**
     * @brief Constructs a BinaryUartFpgaParser object and initializes with given parameters.
     *
     * @param pinout    UART interface to use for receiving data.
     * @param packet    Packet structure defining header, footer, and payload format.
     * @param cmds      Array of available commands.
     * @param numcmds   Number of commands in the cmds array.
     * @param callbacks Callback functions for handling packet events.
     * @param verbose   Enable or disable verbose debug mode.
     * @param serialnum Optional initial serial number, defaulting to InvalidSerialNumber.
     */
	BinaryUartFpgaParser(IArray& data, IPacket& packet, class IBlockDevice& pinout, volatile uint32_t* const fifopeekbusy, volatile uint32_t* const packetfound, volatile uint32_t* const headerendpos, volatile uint32_t* const payloadtype, volatile uint32_t* const payloadlen, const BinaryCmd* cmds, const size_t numcmds, struct BinaryUartCallbacks& callbacks, const bool verbose = true, const uint64_t serialnum = InvalidSerialNumber)
        :
        //~ Pinout(pinout),
        Data(data),
		Packet(packet),
		Pinout(pinout),
		FifoPeekBusy(fifopeekbusy),
		PacketFound(packetfound),
		HeaderEndPos(headerendpos),
		PayloadType(payloadtype),
		PayloadLen(payloadlen),
        Cmds(cmds),
        NumCmds(numcmds),
        Callbacks(callbacks),
        //~ debug(false),
        debug(true),
        //~ Argument(argument),
        SerialNum(serialnum),
		LastHeaderEndPos((size_t)-1)//,
    {

    }

    void Debug(bool dbg)
    {
        debug = dbg;
		Packet.Debug(dbg);
    }

	bool Debug() { return(debug); }

    /**
     * @brief Processes incoming data and checks for new packets.
     *
     * Reads a new character if available, adds it to the Rx buffer, and checks
     * for packet boundaries (start and end).
     *
     * @return bool Returns true if data was processed, false if no new data.
     */
    bool Process()// override
    {
		Packet.Debug(true);

		// Validate packet
		if ( (*PacketFound) && (*HeaderEndPos != LastHeaderEndPos) )
		{
			// Snapshot the packet registers once: the FPGA moves them to the next packet as soon as its header arrives,
			// which can happen while a (slow) command handler below is still running.
			const size_t RingBufferLength = Data.MaxDepth();								// FPGA ring size (2^PeekRamDepth)
			const size_t HeaderEndAddress = *HeaderEndPos;								// FPGA address of the last start-token byte
			const size_t PayloadLength = *PayloadLen;
			const uint32_t PayloadTypeValue = *PayloadType;
			const size_t PacketStartAddress = (HeaderEndAddress - 3) % RingBufferLength;			// FPGA address of the first start-token byte
			const size_t PayloadStartAddress = (HeaderEndAddress + 5) % RingBufferLength;					// skip PayloadType (2) + PayloadLen (2)
			const size_t PacketEndAddress = (PacketStartAddress + Packet.HeaderLen() + PayloadLength + Packet.FooterLen()) % RingBufferLength; // first byte after the footer
			
			LastHeaderEndPos = HeaderEndAddress;
			
			if (debug)
			{
				::formatf("\n\nBinaryUartFpgaParser: PacketFound(0x%.4lX)!\n", (unsigned long)PayloadTypeValue);
			}

			// Confirm that the serial number matches or is a broadcast
			//~ if ( (SerialNum == InvalidSerialNumber) || (Packet.IsBroadcastSerialNum(Data, (*HeaderEndPos - 3), PacketEndPos)) || (SerialNum == Packet.SerialNum(Data, (*HeaderEndPos - 3), PacketEndPos)) )
			{
				// Just look at each command, and exectute it if the input line matches.
				bool CmdFound = false;

				// Search for a matching command in the packet
				// Inefficient to go through whole list of commands
				// Idea: last nibble or byte (depending on number of commands) corresponds to position of command
				// and can be used as index to Cmds[i].Response(...)
				// This only happens once for each full packet, so might not be much time savings
				for (size_t i = 0; i < NumCmds; i++)
				{
					// Check if command in buffer matches the defined command name
					if (PayloadTypeValue == Cmds[i].Name)
					{
						//strip the part of the line with the arguments to this command (chars following command) for compatibility with the  parsing code, the "params" officially start with the s/n
						
						//**warning, if packet wraps the end of the ring buffer, and the cmd handler dereferences it, this is gonna overrun the buffer and crash**
						//(but we're supposed to just be passing the address of the data in the buffer back to the fpga to copy it to the d/a's, not playing with the data)
						//~ int warning_fix_copy_to_safe_buffer = 37;
						//~ const char* Params = (char*)(&(Data[(*HeaderEndPos - 3) + HeaderLen]));
						const size_t TwiceMaxPacketLen = MaxPacketLen; // (name kept; one packet always fits)
						uint8_t Params[TwiceMaxPacketLen];
						size_t Len = PayloadLength;
						Data.CopyToFlatBuffer(PayloadStartAddress, Len, Params, TwiceMaxPacketLen); // absolute FPGA ring address
						
						// Execute the command's response function
						// We already figured out the payload length, so we don't need to call Packet.PayloadLen
						// to get it again.  Comment out and use simpler Cmds[i].Respons(...) below
						Cmds[i].Response(Cmds[i].Name, (char*)Params, PayloadLength, (void*)this);
						CmdFound = true;
						//~ Processed = true;
					}
				}

				// If no command was found, trigger the unhandled packet callback
				if (!CmdFound)
				{
					//~ if (debug) { ::formatf("\n\nBinaryUartFpgaParser: Unmatched command 0x%.8lX!\n", PacketHeader->PayloadTypeToken); }
					if (debug)
					{
						::formatf("\n\nBinaryUartFpgaParser: Unmatched command 0x%.8lX! NumCmds: %lu\n", (unsigned long)PayloadTypeValue, (unsigned long)NumCmds);
					}

					const size_t TwiceMaxPacketLen = MaxPacketLen; // (name kept; one packet always fits)
					uint8_t Pkt[TwiceMaxPacketLen];					
					size_t PktLen = Packet.HeaderLen() + PayloadLength + Packet.FooterLen();
					Data.CopyToFlatBuffer(PacketStartAddress, PktLen, Pkt, TwiceMaxPacketLen); // absolute FPGA ring address									
					Callbacks.UnHandledPacket((IPacket*)(Pkt), PktLen);
				}
				else
				{
					if (debug)
					{
						//~ ::formatf("\n\nBinaryUartFpgaParser: Got Packet! \n");
						//~ PacketHeader->formatf();
						//~ ::formatf(" <");
						//~ for (size_t k = (*HeaderEndPos - 3); k < PacketEndPos; k++)
						//~ {
						//~ ::formatf(":%0.2X", Data.Data[k]);
						//~ }
						//~ ::formatf(">\n\n\n");
					}
				}
			}
			//~ else
				//~ // If serial number does not match, packet is unhandled
			//~ {
				//~ if (debug)
				//~ {
					//~ ::formatf("\n\nBinaryUartFpgaParser: Packet received, but SerialNumber comparison failed (expected: 0x%.8lX; got: 0x%.8lX).\n\r", SerialNum, Packet.SerialNum(Data.Data.asU32(), (*HeaderEndPos - 3), PacketEndPos));
				//~ }

				//~ Callbacks.UnHandledPacket((IPacket*)(&(const uint8_t*)(Data.Data)[(*HeaderEndPos - 3)]), PacketEndPos - (*HeaderEndPos - 3));
			//~ }

			//This is hugely wasteful in the real-time case...
			//~ // Notify that every packet is processed, even if unmatched
			//~ const size_t TwiceMaxPacketLen = 16384;
			//~ uint8_t PacketBuf[TwiceMaxPacketLen];					
			//~ size_t PktLen =  PacketEndPos - (*HeaderEndPos - 3);
			//~ Data.CopyToFlatBuffer((*HeaderEndPos - 3), PktLen, PacketBuf, TwiceMaxPacketLen);									
			//~ Callbacks.EveryPacket((IPacket*)(PacketBuf), PacketEndPos - (*HeaderEndPos - 3));
			
			// Release the packet (and anything before it) so the FPGA ring buffer never fills up. The FPGA sets its
			// start address to the value written, so pop to the first byte after the footer.
			Data.PopMany(PacketEndAddress);
		}
			
		return(true); //We just want to know if there's chars in the buffer to put threads to sleep or not...
	}

	/**
	 * @brief Transmit a binary packet over UART.
	 *
	 * Constructs a binary packet using the specified payload type, serial number,
	 * and payload data, and transmits it byte-by-byte over UART.
	 *
	 * @param PayloadType The type identifier for the packet. This distinguishes different commands in the packet.
	 * @param SerialNumber The unique serial number for this packet.
	 * @param PayloadData A pointer to the data to be transmitted as the packet payload.
	 * @param PayloadLen The length of the payload data in bytes.
	 */
	virtual void TxBinaryPacket(const uint16_t TxPayloadType, const uint32_t SerialNumber, const void* PayloadData, const size_t PayloadLength) const
	{
		uint8_t TxBuffer[TxBufferLenBytes]; ///< Temporary buffer to hold the constructed packet
		size_t PktLen = Packet.MakePacket(TxBuffer, TxBufferLenBytes, PayloadData, TxPayloadType, PayloadLength); ///< Build packet
		if ( (0 == PktLen) && (debug)) { ::formatf("\n\nBinaryUartFpgaParser::TxBinaryPacket() Makepacket returned zero!"); }
		
		// Transmit each byte of the packet through the UART pinout
		for (size_t i = 0; i < PktLen; i++)
		{
			const size_t maxtxto = 100;
			size_t j = 0;
			for(j = 0; j < maxtxto; j++) { if (!(*FifoPeekBusy)) { break; } } 
			if ( (j >= maxtxto) && (debug)) { ::formatf("\n\nBinaryUartFpgaParser::TxBinaryPacket() timeout!"); }
			Pinout.putcqq(TxBuffer[i]);
		}
		//~ if (!(*FifoPeekBusy))
		//~ {
			//~ Pinout.puts(TxBuffer, PktLen);
		//~ }

		// Debug output: log the packet type, length, and contents in hex format
		if (debug)
		{
			::formatf("\n\nBinaryUartFpgaParser: Sending packet(0x%.4X, %u, %u): ", TxPayloadType, PayloadLength, PktLen);
			for(size_t i = 0; i < PktLen; i++)
			{
				printf("%.2X:", TxBuffer[i]);
			}
			printf("\n\n");
		}
	}

	void formatf() const
	{
		Data.formatf();
		::formatf("\n\nBinaryUartFpgaParser(%u, %u): ", Data.WritePos(), (*HeaderEndPos - 3));
		for(size_t i = 0; i < Data.WritePos(); i++)
		{
			::formatf("(%u)%02X, ", i, Data[i]);
		}
		::formatf("\n\n");
	}
};
