#pragma once

#include <cstddef>

#include "format/formatf.h"

#include "IArray.hpp"

class CircularFifoFlattened : public IArray
{
public:
    //~ CircularFifoFlattened(volatile uint8_t const* data, volatile uint32_t const* readoffset, volatile uint32_t const* writeoffset, const size_t len, volatile uint32_t const* popregister) 
	CircularFifoFlattened(volatile uint8_t* const data, volatile uint32_t* const readoffset, volatile uint32_t* const writeoffset, const size_t len, volatile uint32_t* const popregister) 
		: 
			Data(data), 
			ReadOffset(readoffset),
			WriteOffset(writeoffset),
			Len(len),
			PopRegister(popregister)
		{}
		
    virtual ~CircularFifoFlattened() {}

	bool Empty() const
	{
		if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) ) { return(false); }
		return(ReadOffset==WriteOffset);
	}
	
    bool Full() const
	{
		if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) ) { return(false); }
		return(WriteOffset==(ReadOffset - 1));
	}
	
	//Accepts an offset from 0 to depth and returns the byte at that point in the buffer
	uint8_t operator[](const long offset) const override
	{
		if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) ) { return(0); }

		size_t w,r;
		w = *WriteOffset;
		if ( (w > Len) || (w < 0) ) { w = 0; }
		r = *ReadOffset;
		if ( (r > Len) || (r < 0) ) { r = 0; }
		
		long d = w - r;
		if (d < 0) { d += Len; }
		if (d > (long)Len) { d = Len; }
		
		if (offset >= (size_t)d) { return(0); }
		
		//Ok, enough error checking, let's do something useful...
		size_t pos = r + offset;
		if (pos >= Len) { pos -= Len; }		
		return(Data[pos]);
	}
	
	//Accepts an offset from 0 to depth and returns the byte at that point in the buffer
	uint8_t peek(const long offset) const override
	{
		if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) ) { return(0); }

		size_t w,r;
		w = *WriteOffset;
		if ( (w > Len) || (w < 0) ) { w = 0; }
		r = *ReadOffset;
		if ( (r > Len) || (r < 0) ) { r = 0; }
		
		long d = w - r;
		if (d < 0) { d += Len; }
		if (d > (long)Len) { d = Len; }
		
		if (offset >= (size_t)d) { return(0); }
		
		//Ok, enough error checking, let's do something useful...
		size_t pos = r + offset;
		if (pos >= Len) { pos -= Len; }		
		return(Data[pos]);
	}
	
	uint16_t asU16(const size_t offset) const override
	{
		uint16_t val = 0;
		val = peek(offset) | (peek(offset + 1) << 8);
		return(val);
	}
	
	uint32_t asU32(const size_t offset) const override
	{
		uint32_t val = 0;
		val = peek(offset) | (peek(offset + 1) << 8) | (peek(offset + 2) << 16) | (peek(offset + 3) << 24);
		return(val);		
	}

	size_t Depth() const override;// { return(Len); }
	size_t MaxDepth() const override { return(Len); }
	size_t ReadPos() const override {  if (nullptr == ReadOffset) { return(0); } return(*ReadOffset); }
	size_t WritePos() const override {  if (nullptr == WriteOffset) { return(0); } return(*WriteOffset); }
	size_t CopyToFlatBuffer(const size_t StartOffset, size_t& NumToCopy, uint8_t* const Buffer, const size_t BufferMaxLen) const override;
	//~ {
		//~ if ( (nullptr == WriteOffset) || (nullptr == ReadOffset) ) { return(0); }

		//~ size_t w,r;
		//~ w = *WriteOffset;
		//~ if ( (w > Len) || (w < 0) ) { w = 0; }
		//~ r = *ReadOffset;
		//~ if ( (r > Len) || (r < 0) ) { r = 0; }
		
		//~ long d = w - r;
		//~ if (d > (long)Len) { d = Len; }
		//~ if (d < 0) 
		//~ { 
			//~ NumToCopy = (0 - d);
			//~ size_t l = Len - r;
			//~ for (size_t i = 0; i < l; i++) { Buffer[i] = Data[r + i]; }
			//~ for (size_t i = 0; i < w; i++) { Buffer[i + l] = Data[i]; }
		//~ }
		//~ else
		//~ {
			//~ NumToCopy = d;
			//~ for (size_t i = 0; i < d; i++) { Buffer[i] = Data[r + i]; }
		//~ }
		//~ return(NumToCopy);		
	//~ }
	void PopMany(const size_t LastReadAddrToPop) override;// { if (nullptr == PopRegister) { return; } *PopRegister = LastReadAddrToPop; }
	void formatf() const override
	{
		::formatf("CircularFifoFlattened: Data(0x%.8F), ReadOffset(0x%.8F), WriteOffset(0x%.8F), Len(%u)\n", Data, ReadOffset, WriteOffset, Len);
	}

    volatile uint8_t* const Data;
	volatile uint32_t* const ReadOffset;
	volatile uint32_t* const WriteOffset;
	const size_t Len;
	volatile uint32_t* const PopRegister;

private:
};

//EOF