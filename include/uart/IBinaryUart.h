/** \file
 * \brief UART interface for binary packet communication
 *
 * \ingroup uart
 **/

#pragma once

#include "IUartParser.hpp"

/**
 * @struct IBinaryUart
 *
 * BinaryUart manages a UART interface for binary packet communication.
 * It provides buffering for received bytes, detects packet boundaries, and processes
 * commands within received packets.
 *
 **/
struct IBinaryUart : IUartParser
{
	virtual void TxBinaryPacket(const uint16_t PayloadType, const uint32_t SerialNumber, const void* PayloadData, const size_t PayloadLength) const = 0;
};

