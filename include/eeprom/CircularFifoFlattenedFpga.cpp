#include "CircularFifoFlattenedFpga.hpp"

#include "format/formatf.h"

size_t CircularFifoFlattenedFpga::Depth() const
{
	if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) ) { return(0); }
	
	size_t w,r;
	w = *WriteOffset;
	if ( (w > Len) || (w < 0) ) { w = 0; }
	r = *ReadOffset;
	if ( (r > Len) || (r < 0) ) { r = 0; }
	long d = w - r;
	if (d < 0) { d += Len; }
	return((size_t)d);
}

void CircularFifoFlattenedFpga::PopMany(const size_t LastReadAddrToPop)
{
	if (nullptr == PopRegister) { return; }
	//~ size_t popmany = LastReadAddrToPop;
	//~ if (popmany >= len) { popmany = len;}
	::formatf("\n\nCircularFifoFlattenedFpga: PopMany(%u) @ 0x%p.\n\r", LastReadAddrToPop, PopRegister);
	*PopRegister = LastReadAddrToPop;
}

//StartOffset is an absolute FPGA ring address (the same addresses the FPGA reports: HeaderEndPos, ReadAddr, WriteAddr...,
//and the same addressing operator[] and peek() use), *not* an offset from the read position.
//Copies at most the bytes that are actually in the buffer between StartOffset and the write position; if StartOffset is not
//inside the live data (already popped, or not written yet), nothing is copied. On return NumToCopy is the number copied.
size_t CircularFifoFlattenedFpga::CopyToFlatBuffer(const size_t StartOffset, size_t& NumToCopy, uint8_t* const Buffer, const size_t BufferMaxLen) const
{
	if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) || (nullptr == DataOffset) || (nullptr == Data) || (nullptr == Buffer) || (0 == Len) ) { NumToCopy = 0; return(0); }

	size_t w,r;
	w = *WriteOffset;
	if (w >= Len) { w = 0; }
	r = *ReadOffset;
	if (r >= Len) { r = 0; }

	const size_t start = StartOffset % Len;
	const size_t depth = (w + Len - r) % Len;				//bytes in the buffer
	const size_t startfromread = (start + Len - r) % Len;	//where start sits inside the live data
	if (startfromread >= depth) { NumToCopy = 0; return(0); } //start is not inside the live data
	
	const size_t available = depth - startfromread;		//bytes from start up to the write position
	if (NumToCopy > available) { NumToCopy = available; }
	if (NumToCopy > BufferMaxLen) { NumToCopy = BufferMaxLen; }

	size_t i = 0;
	for (i = 0; i < NumToCopy; i++)
	{
		//!The data is not a C/C++ array! It is two addresses in the Fpga registers, one for the address of the data and one for the actual data
		*DataOffset = (start + i) % Len;
		Buffer[i] = *Data;
	}
	return(i);
}

//EOF