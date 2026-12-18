-- PeekRamReader_tb: PeekRamReader driving a real PeekRingBuffer (OVERWRITE_WHEN_FULL => true, the default)
-- through its PeekAddress / ByteOut port, the way PacketDecoder wires it.
--
-- Checks that reads return the right bytes, little-endian, when:
--   1. the read is entirely inside the buffer;
--   2. the 4 bytes straddle the end of the ring (2047 -> 0), after the buffer has overwritten its oldest bytes;
--   3. a packet arrives while the buffer is full (so it overwrites older data) and itself straddles the end of
--      the ring; the reader starts at HeaderEndPos + 5 (first payload byte), as Filterwheel's PacketDecoder does,
--      and again 2 bytes later so the 4-byte read itself crosses the wrap.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
library work;
use work.CGraphTypes.all;
use work.tb_utils_pkg.all;

entity PeekRamReader_tb is
end PeekRamReader_tb;

architecture sim of PeekRamReader_tb is

    constant CLK_PERIOD : time    := 10 ns;
    constant DEPTH      : natural := 2 ** PeekRamDepth;

    constant HDR : std_logic_vector(0 to 31) := x"BEBAAD1B";
    constant FTR : std_logic_vector(0 to 31) := x"EDAD0F0A";

    type byte_array is array (natural range <>) of std_logic_vector(7 downto 0);

    signal clk, rst        : std_logic := '0';
    signal ByteIn          : std_logic_vector(7 downto 0) := (others => '0');
    signal WriteReq        : std_logic := '0';
    signal PopReq          : std_logic := '0';
    signal PopAddress      : std_logic_vector(PeekRamDepth - 1 downto 0) := (others => '0');
    signal PeekAddress     : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal ByteOut         : std_logic_vector(7 downto 0);
    signal DataStartAddress, DataEndAddress, HeaderEndPos, Count : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal PacketFound, Full : std_logic;

    signal StartAddress    : std_logic_vector(PeekRamDepth - 1 downto 0) := (others => '0');
    signal Start           : std_logic := '0';
    signal Done            : std_logic;
    signal DataOut         : std_logic_vector(31 downto 0);

    function addr(n : natural) return std_logic_vector is
    begin
        return std_logic_vector(to_unsigned(n mod DEPTH, PeekRamDepth));
    end function;

    function crc32_bzip2(constant bytes : byte_array) return std_logic_vector is
        variable c  : std_logic_vector(31 downto 0) := x"FFFFFFFF";
        variable fb : std_logic;
    begin
        for b in bytes'range loop
            for i in 7 downto 0 loop
                fb := c(31) xor bytes(b)(i);
                c := c(30 downto 0) & '0';
                if fb = '1' then c := c xor x"04C11DB7"; end if;
            end loop;
        end loop;
        return c xor x"FFFFFFFF";
    end function;

begin

    clk <= not clk after CLK_PERIOD / 2;

    ring : entity work.PeekRingBuffer
        port map (
            clk => clk, rst => rst,
            DataStartAddress => DataStartAddress, DataEndAddress => DataEndAddress,
            ByteIn => ByteIn, WriteReq => WriteReq,
            PeekAddress => PeekAddress, ByteOut => ByteOut,
            PopAddress => PopAddress, PopReq => PopReq,
            HeaderFound => open, FooterFound => open, HeaderEndPos => HeaderEndPos, FooterEndPos => open,
            PayloadType => open, PayloadLen => open,
            PayloadField0 => open, PayloadField1 => open, PayloadField2 => open, PayloadField3 => open,
            PayloadField4 => open, PayloadField5 => open, PayloadField6 => open, PayloadField7 => open,
            PayloadField8 => open, PayloadField9 => open, PayloadField10 => open, PayloadField11 => open,
            PayloadField12 => open, PayloadField13 => open, PayloadField14 => open, PayloadField15 => open,
            PacketCrc => open, CalcCrc => open, PacketFound => PacketFound,
            Dbg1 => open, Dbg2 => open, Dbg3 => open,
            Empty => open, Full => Full, Count => Count
        );

    reader : entity work.PeekRamReader
        generic map (NumBytes => 4)
        port map (
            clk => clk, rst => rst,
            PeekRamAddress => PeekAddress, PeekRamByte => ByteOut,
            StartAddress => StartAddress, Start => Start,
            Done => Done, DataOut => DataOut
        );

    test_process : process

        procedure write_byte(constant data : std_logic_vector(7 downto 0)) is
        begin
            wait until falling_edge(clk);
            ByteIn <= data;
            WriteReq <= '1';
            wait until falling_edge(clk);
            WriteReq <= '0';
            wait until falling_edge(clk);
        end procedure;

        procedure fill(constant n : natural; constant first : natural) is
        begin
            for i in 0 to n - 1 loop
                write_byte(std_logic_vector(to_unsigned((first + i) mod 256, 8)));
            end loop;
        end procedure;

        procedure send_packet(constant ptype : std_logic_vector(15 downto 0); constant payload : byte_array) is
            constant PL : natural := payload'length;
            variable crcdata : byte_array(0 to 3 + PL);
            variable crc : std_logic_vector(31 downto 0);
        begin
            crcdata(0) := ptype(7 downto 0);
            crcdata(1) := ptype(15 downto 8);
            crcdata(2) := std_logic_vector(to_unsigned(PL mod 256, 8));
            crcdata(3) := std_logic_vector(to_unsigned(PL / 256, 8));
            for i in 0 to PL - 1 loop crcdata(4 + i) := payload(payload'low + i); end loop;
            crc := crc32_bzip2(crcdata);
            for i in 0 to 3 loop write_byte(HDR(i * 8 to i * 8 + 7)); end loop;
            for i in crcdata'range loop write_byte(crcdata(i)); end loop;
            for i in 0 to 3 loop write_byte(crc(i * 8 + 7 downto i * 8)); end loop;
            for i in 0 to 3 loop write_byte(FTR(i * 8 to i * 8 + 7)); end loop;
            for i in 1 to 4 loop wait until falling_edge(clk); end loop;
        end procedure;

        -- Rising edge on Start, wait for Done, check DataOut.
        procedure read_u32(constant a : std_logic_vector(PeekRamDepth - 1 downto 0);
                           constant expected : std_logic_vector(31 downto 0); constant msg : string) is
            variable n : natural := 0;
        begin
            wait until falling_edge(clk);
            StartAddress <= a;
            Start <= '1';
            wait until falling_edge(clk);
            wait until falling_edge(clk);
            assert_equal(Done, '0', msg & ": Done drops after Start");
            while (Done = '0') and (n < 50) loop
                wait until falling_edge(clk);
                n := n + 1;
            end loop;
            assert_equal(Done, '1', msg & ": Done returns");
            wait until falling_edge(clk);
            assert_equal(DataOut, expected, msg);
            Start <= '0';
            wait until falling_edge(clk);
        end procedure;

        constant PAYLOAD : byte_array(0 to 15) := (
            x"11", x"12", x"13", x"14", x"15", x"16", x"17", x"18",
            x"19", x"1A", x"1B", x"1C", x"1D", x"1E", x"1F", x"20");
        variable hep : natural;

    begin
        rst <= '1';
        for i in 1 to 4 loop wait until falling_edge(clk); end loop;
        rst <= '0';
        wait until falling_edge(clk);

        -- 1. Plain read inside the buffer
        fill(64, 0);                                     -- byte i at address i holds i
        read_u32(addr(10), x"0D0C0B0A", "Read at 10 returns bytes 10..13 little-endian");
        read_u32(addr(0),  x"03020100", "Read at 0 returns bytes 0..3");

        -- 2. Fill until full, then overwrite past the end of the ring: addresses 2047, 0, 1 get AA, BB, CC
        fill(DEPTH - 1 - 64, 64);                        -- addresses 64 .. DEPTH-2
        assert_equal(Full, '1', "Buffer full before overwrite");
        write_byte(x"AA");                               -- address DEPTH-1
        write_byte(x"BB");                               -- address 0 (overwrites oldest)
        write_byte(x"CC");                               -- address 1
        assert_equal(DataEndAddress, addr(2), "End wrapped to 2");
        assert_equal(DataStartAddress, addr(3), "Start advanced to 3 by the overwrites");
        read_u32(addr(DEPTH - 2), x"CCBBAA" & std_logic_vector(to_unsigned((DEPTH - 2) mod 256, 8)),
                 "Read at DEPTH-2 straddles the wrap: FE, AA, BB, CC");
        read_u32(addr(DEPTH - 1), x"02" & x"CCBBAA",
                 "Read at DEPTH-1 straddles the wrap: AA, BB, CC, then the stale RAM byte at 2");

        -- 3. Packet arriving into a full buffer, straddling the end of the ring
        rst <= '1';
        wait until falling_edge(clk);
        rst <= '0';
        wait until falling_edge(clk);
        fill(DEPTH - 1, 0);                              -- full
        fill(DEPTH - 12, 7);                             -- overwrite so End = DEPTH-12 + DEPTH-1 = DEPTH-13 (mod DEPTH)
        assert_equal(Full, '1', "Still full while overwriting");
        assert_equal(DataEndAddress, addr(DEPTH - 13), "End at DEPTH-13 before the packet");
        send_packet(x"0102", PAYLOAD);                   -- header at DEPTH-13..DEPTH-10, payload at DEPTH-5 .. DEPTH+10
        assert_equal(PacketFound, '1', "Wrapped packet in full buffer is found");
        assert_equal(HeaderEndPos, addr(DEPTH - 10), "HeaderEndPos at DEPTH-10");
        hep := to_integer(unsigned(HeaderEndPos));
        read_u32(addr(hep + 5),  x"14131211", "Payload bytes 0..3 via HeaderEndPos + 5 (before the wrap)");
        read_u32(addr(hep + 7),  x"16151413", "Payload bytes 2..5 (addresses DEPTH-3 .. 0, across the wrap)");
        read_u32(addr(hep + 9),  x"18171615", "Payload bytes 4..7 (after the wrap)");
        read_u32(addr(hep + 17), x"201F1E1D", "Payload bytes 12..15");

        report "PeekRamReader_tb: done";
        finish;
    end process;

end sim;
