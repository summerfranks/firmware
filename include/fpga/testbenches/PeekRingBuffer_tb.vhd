--! \brief Testbench for PeekRingBuffer.vhd
--! Exercises basic write/peek/pop interactions, including boundary conditions at empty/full and wrap,
--! overwrite-when-full (drop oldest) and the OVERWRITE_WHEN_FULL => false behaviour (writes into a full buffer ignored).
--! Also checks full-packet parsing: header/footer positions, PayloadType/PayloadLen/payload field latching,
--! and CRC validation (PacketFound only for a packet whose CRC-32/BZIP2 over PayloadType..payload matches).
    
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
library work;
use work.CGraphTypes.all;
use work.tb_utils_pkg.all;

entity PeekRingBuffer_tb is
end PeekRingBuffer_tb;

architecture sim of PeekRingBuffer_tb is

    constant CLK_PERIOD : time    := 10 ns;
    constant DEPTH      : natural := 2 ** PeekRamDepth;

    -- Header / footer byte sequences (in transmit order) from PeekRingBuffer's HeaderFinder / FooterFinder
    constant HDR : std_logic_vector(0 to 31) := x"BEBAAD1B";
    constant FTR : std_logic_vector(0 to 31) := x"EDAD0F0A";

    signal clk                         : std_logic;
    signal rst                         : std_logic;
    signal DataStartAddress            : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal DataEndAddress              : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal PeekAddress                 : std_logic_vector(PeekRamDepth - 1 downto 0) := (others => '0');
    signal PopAddress                  : std_logic_vector(PeekRamDepth - 1 downto 0) := (others => '0');
    signal HeaderFound                 : std_logic;
    signal FooterFound                 : std_logic;
    signal HeaderEndPos                : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal FooterEndPos                : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal PayloadType                 : std_logic_vector(15 downto 0);
    signal PayloadLen                  : std_logic_vector(15 downto 0);
    signal PayloadField0               : std_logic_vector(7 downto 0);
    signal PayloadField1               : std_logic_vector(7 downto 0);
    signal PayloadField2               : std_logic_vector(7 downto 0);
    signal PacketCrc                   : std_logic_vector(31 downto 0);
    signal CalcCrc                     : std_logic_vector(31 downto 0);
    signal PacketFound                 : std_logic;
    signal ByteIn                      : std_logic_vector(7 downto 0) := (others => '0');
    signal ByteOut                     : std_logic_vector(7 downto 0);
    signal WriteReq                    : std_logic;
    signal PopReq                      : std_logic;
    signal Dbg1                        : std_logic;
    signal Dbg2                        : std_logic;
    signal Dbg3                        : std_logic;
    signal Empty                       : std_logic;
    signal Full                        : std_logic;
    signal Count                       : std_logic_vector(PeekRamDepth - 1 downto 0);
    -- second DUT, OVERWRITE_WHEN_FULL => false (same inputs): writes into a full buffer are ignored
    signal DataEndAddressNoOv          : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal DataStartAddressNoOv        : std_logic_vector(PeekRamDepth - 1 downto 0);
    signal FullNoOv                    : std_logic;
    signal CountNoOv                   : std_logic_vector(PeekRamDepth - 1 downto 0);

    signal test_name_display : string(1 to 80);

    procedure write_strobe(
        signal byte_in_out  : out std_logic_vector(7 downto 0);
        signal write_req_out : out std_logic;
        constant data        : std_logic_vector(7 downto 0)
    ) is
    begin
        wait until falling_edge(clk);
        byte_in_out <= data;
        write_req_out <= '1';
        wait until falling_edge(clk);
        write_req_out <= '0';
        wait until falling_edge(clk);
    end procedure;

    procedure pop_to(
        signal pop_addr_out : out std_logic_vector(PeekRamDepth - 1 downto 0);
        signal pop_req_out  : out std_logic;
        constant addr        : natural
    ) is
    begin
        wait until falling_edge(clk);
        pop_addr_out <= std_logic_vector(to_unsigned(addr, PeekRamDepth));
        pop_req_out <= '1';
        wait until falling_edge(clk);
        pop_req_out <= '0';
    end procedure;

    type byte_array is array (natural range <>) of std_logic_vector(7 downto 0);

    -- CRC-32/BZIP2 (poly 04C11DB7, init FFFFFFFF, MSB first, final XOR FFFFFFFF), as CGraphPacket.hpp uses.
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

    -- Header, PayloadType (LE), PayloadLen (LE), payload, CRC (LE), footer: the CGraph packet layout.
    procedure send_packet(
        signal byte_in_out   : out std_logic_vector(7 downto 0);
        signal write_req_out : out std_logic;
        constant ptype       : std_logic_vector(15 downto 0);
        constant payload     : byte_array;
        constant crc_flip    : std_logic_vector(31 downto 0) := x"00000000"  -- non-zero corrupts the CRC
    ) is
        constant PL : natural := payload'length;
        variable crcdata : byte_array(0 to 3 + PL);
        variable crc : std_logic_vector(31 downto 0);
    begin
        crcdata(0) := ptype(7 downto 0);
        crcdata(1) := ptype(15 downto 8);
        crcdata(2) := std_logic_vector(to_unsigned(PL mod 256, 8));
        crcdata(3) := std_logic_vector(to_unsigned(PL / 256, 8));
        for i in 0 to PL - 1 loop crcdata(4 + i) := payload(payload'low + i); end loop;
        crc := crc32_bzip2(crcdata) xor crc_flip;
        for i in 0 to 3 loop write_strobe(byte_in_out, write_req_out, HDR(i * 8 to i * 8 + 7)); end loop;
        for i in crcdata'range loop write_strobe(byte_in_out, write_req_out, crcdata(i)); end loop;
        for i in 0 to 3 loop write_strobe(byte_in_out, write_req_out, crc(i * 8 + 7 downto i * 8)); end loop;
        for i in 0 to 3 loop write_strobe(byte_in_out, write_req_out, FTR(i * 8 to i * 8 + 7)); end loop;
        for i in 1 to 4 loop wait until falling_edge(clk); end loop;  -- let the validator finish
    end procedure;

begin

    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    test_process : process
    begin
        PeekAddress <= (others => '0');
        PopAddress  <= (others => '0');
        ByteIn      <= (others => '0');
        WriteReq    <= '0';
        PopReq      <= '0';

        set_test_name(test_name_display, "Reset defaults");
        reset_dut(clk, rst);
        assert_equal(Empty, '1', "Empty when start and end both 0");
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(0, PeekRamDepth)), "DataStart 0 after reset");
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(0, PeekRamDepth)), "DataEnd 0 after reset");
        assert_equal(HeaderEndPos, std_logic_vector(to_unsigned(0, PeekRamDepth)), "HeaderEndPos 0 after reset");
        assert_equal(FooterEndPos, std_logic_vector(to_unsigned(0, PeekRamDepth)), "FooterEndPos 0 after reset");
        assert_equal(PacketFound, '0', "PacketFound 0 after reset");


        set_test_name(test_name_display, "Write one byte, peek addr 0");
        write_strobe(ByteIn, WriteReq, x"AB");
        assert_equal(Empty, '0', "Not empty after one write");
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(1, PeekRamDepth)), "Write pointer advances to 1");
        PeekAddress <= std_logic_vector(to_unsigned(0, PeekRamDepth));
        wait until falling_edge(clk);  -- Data settles correctly on the falling edge, so we have to wait to assert correctly (tb uses falling edge assertions)
        assert_equal(ByteOut, x"AB", "Peek sees written byte at address 0");


        set_test_name(test_name_display, "Pop advances DataStart, empty at tail");
        write_strobe(ByteIn, WriteReq, x"CD");
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(2, PeekRamDepth)), "End at 2 after second write");
        pop_to(PopAddress, PopReq, 1);
        wait until falling_edge(clk);
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(1, PeekRamDepth)), "Pop to 1 moves start");
        assert_equal(Empty, '0', "Still data between 1 and 2");
        pop_to(PopAddress, PopReq, 2);
        wait until falling_edge(clk);
        assert_equal(Empty, '1', "Empty when start meets end");


        set_test_name(test_name_display, "Write to Full, pop to empty");
        reset_dut(clk, rst);
        for i in 0 to DEPTH - 2 loop -- Only 2047 bytes, not 2048 (intentional?)
            write_strobe(ByteIn, WriteReq, x"00");
        end loop;
        -- wait until falling_edge(clk);
        -- wait until falling_edge(clk);
        assert_equal(Full, '1', "Full when WriteAddress is at depth - 1");
        assert_equal(Empty, '0', "Not empty when WriteAddress wraps at depth");
        assert_equal(Count, std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth)), "Count is DEPTH when WriteAddress wraps at depth");
        pop_to(PopAddress, PopReq, DEPTH - 1);
        wait until falling_edge(clk);
        assert_equal(Empty, '1', "Empty when start meets end");
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth)), "Start is at depth - 1");
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth)), "End is at depth - 1");


        set_test_name(test_name_display, "write to wrap after pop to empty");
        write_strobe(ByteIn, WriteReq, x"00");
        wait until falling_edge(clk);
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(0, PeekRamDepth)), "After writing to wrap, pointer wraps to 1");
        assert_equal(Full, '0', "Not full when WriteAddress wraps after pop to empty");
        assert_equal(Empty, '0', "Not empty when WriteAddress wraps after pop to empty");
        assert_equal(Count, std_logic_vector(to_unsigned(1, PeekRamDepth)), "Count is 1 when WriteAddress wraps at depth");


        set_test_name(test_name_display, "Write into a full buffer overwrites the oldest byte");
        reset_dut(clk, rst);
        for i in 0 to DEPTH - 2 loop -- fill: addresses 0..DEPTH-2
            write_strobe(ByteIn, WriteReq, std_logic_vector(to_unsigned(i mod 256, 8)));
        end loop;
        assert_equal(Full, '1', "Full before the extra write");
        write_strobe(ByteIn, WriteReq, x"AA"); -- one more than fits: lands at DEPTH-1 and drops the byte at address 0
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(0, PeekRamDepth)), "Write pointer wraps to 0");
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(1, PeekRamDepth)), "Start advances past the dropped oldest byte");
        assert_equal(Full, '1', "Still full after overwriting");
        assert_equal(Empty, '0', "Not empty after overwriting");
        assert_equal(Count, std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth)), "Count stays DEPTH - 1 when overwriting");
        PeekAddress <= std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth));
        wait until falling_edge(clk);
        wait until falling_edge(clk);
        assert_equal(ByteOut, x"AA", "The new byte is stored at DEPTH - 1");
        PeekAddress <= std_logic_vector(to_unsigned(1, PeekRamDepth));
        wait until falling_edge(clk);
        wait until falling_edge(clk);
        assert_equal(ByteOut, x"01", "The oldest remaining byte (address 1) is untouched");
        write_strobe(ByteIn, WriteReq, x"BB"); -- keeps going: lands at 0, drops address 1
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(1, PeekRamDepth)), "Second overwrite: write pointer at 1");
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(2, PeekRamDepth)), "Second overwrite: start at 2");
        -- the OVERWRITE_WHEN_FULL => false DUT saw the same writes and ignored both extra ones
        assert_equal(DataEndAddressNoOv, std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth)), "No-overwrite DUT: write pointer stays at DEPTH - 1 when full");
        assert_equal(DataStartAddressNoOv, std_logic_vector(to_unsigned(0, PeekRamDepth)), "No-overwrite DUT: start does not move");
        assert_equal(FullNoOv, '1', "No-overwrite DUT: still full");
        assert_equal(CountNoOv, std_logic_vector(to_unsigned(DEPTH - 1, PeekRamDepth)), "No-overwrite DUT: Count stays DEPTH - 1");


        set_test_name(test_name_display, "Pop and write in the same cycle when full");
        reset_dut(clk, rst);
        for i in 0 to DEPTH - 2 loop
            write_strobe(ByteIn, WriteReq, x"00");
        end loop;
        wait until falling_edge(clk);
        PopAddress <= std_logic_vector(to_unsigned(10, PeekRamDepth));
        PopReq <= '1';
        wait until falling_edge(clk); -- PopAccepted is registered: it is high during the next cycle
        PopReq <= '0';
        ByteIn <= x"CC";
        WriteReq <= '1';             -- write edge in the same cycle as PopAccepted: the pop frees space, no overwrite
        wait until falling_edge(clk);
        WriteReq <= '0';
        wait until falling_edge(clk);
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(10, PeekRamDepth)), "Start goes to the pop address, not pop + 1");
        assert_equal(DataEndAddress, std_logic_vector(to_unsigned(0, PeekRamDepth)), "The write was accepted at DEPTH - 1");
        assert_equal(Count, std_logic_vector(to_unsigned(DEPTH - 10, PeekRamDepth)), "Count after pop + write");


        set_test_name(test_name_display, "Overwriting a found packet's first byte clears PacketFound");
        reset_dut(clk, rst);
        send_packet(ByteIn, WriteReq, x"1234", (x"A1", x"B2", x"C3")); -- addresses 0..18, HeaderEndPos = 3
        assert_equal(PacketFound, '1', "PacketFound before the buffer fills");
        for i in 19 to DEPTH - 2 loop -- fill the rest without overwriting
            write_strobe(ByteIn, WriteReq, x"00");
        end loop;
        assert_equal(Full, '1', "Full after filling behind the packet");
        assert_equal(PacketFound, '1', "PacketFound still set: nothing of the packet was overwritten yet");
        write_strobe(ByteIn, WriteReq, x"00"); -- drops address 0, the packet's first header byte
        wait until falling_edge(clk);
        assert_equal(PacketFound, '0', "PacketFound cleared once the packet's first byte is overwritten");
        assert_equal(DataStartAddress, std_logic_vector(to_unsigned(1, PeekRamDepth)), "Start advanced by one");


        set_test_name(test_name_display, "Valid packet: fields latched, CRC matches");
        reset_dut(clk, rst);
        -- addresses: header 0..3, type 4..5, len 6..7, payload 8..10, CRC 11..14, footer 15..18
        send_packet(ByteIn, WriteReq, x"1234", (x"A1", x"B2", x"C3"));
        assert_equal(HeaderEndPos, std_logic_vector(to_unsigned(3, PeekRamDepth)), "HeaderEndPos is the last header byte (3)");
        assert_equal(FooterEndPos, std_logic_vector(to_unsigned(18, PeekRamDepth)), "FooterEndPos is the last footer byte (18)");
        assert_equal(PayloadType, x"1234", "PayloadType latched (little-endian)");
        assert_equal(PayloadLen, x"0003", "PayloadLen latched (little-endian)");
        assert_equal(PayloadField0, x"A1", "PayloadField0 latched");
        assert_equal(PayloadField1, x"B2", "PayloadField1 latched");
        assert_equal(PayloadField2, x"C3", "PayloadField2 latched");
        assert_equal(CalcCrc, PacketCrc, "calculated CRC equals the received CRC");
        assert_equal(PacketCrc, crc32_bzip2((x"34", x"12", x"03", x"00", x"A1", x"B2", x"C3")), "received CRC is CRC-32/BZIP2 of type..payload");
        assert_equal(PacketFound, '1', "PacketFound for a valid packet");


        set_test_name(test_name_display, "Second valid packet, no reset, empty payload");
        -- addresses: header 19..22, type 23..24, len 25..26, CRC 27..30, footer 31..34
        send_packet(ByteIn, WriteReq, x"BEEF", (0 to -1 => x"00"));
        assert_equal(HeaderEndPos, std_logic_vector(to_unsigned(22, PeekRamDepth)), "HeaderEndPos of second packet (22)");
        assert_equal(FooterEndPos, std_logic_vector(to_unsigned(34, PeekRamDepth)), "FooterEndPos of second packet (34)");
        assert_equal(PayloadType, x"BEEF", "PayloadType of second packet");
        assert_equal(PayloadLen, x"0000", "PayloadLen of second packet");
        assert_equal(CalcCrc, PacketCrc, "second packet: calculated CRC equals the received CRC");
        assert_equal(PacketFound, '1', "PacketFound for the second valid packet");


        set_test_name(test_name_display, "Corrupt CRC: packet rejected");
        reset_dut(clk, rst);
        send_packet(ByteIn, WriteReq, x"0042", (x"01", x"02"), x"00010000");
        assert_equal(PayloadType, x"0042", "PayloadType still latched for a corrupt packet");
        assert_equal(PacketFound, '0', "no PacketFound when the CRC does not match");


        finish;
    end process;

    dut : entity work.PeekRingBuffer
        port map (
            clk                         => clk,
            rst                         => rst,
            DataStartAddress            => DataStartAddress,
            DataEndAddress              => DataEndAddress,
            PeekAddress                 => PeekAddress,
            PopAddress                  => PopAddress,
            HeaderFound                 => HeaderFound,
            FooterFound                 => FooterFound,
            HeaderEndPos                => HeaderEndPos,
            FooterEndPos                => FooterEndPos,
            PayloadType                 => PayloadType,
            PayloadLen                  => PayloadLen,
            PayloadField0               => PayloadField0,
            PayloadField1               => PayloadField1,
            PayloadField2               => PayloadField2,
            PacketCrc                   => PacketCrc,
            CalcCrc                     => CalcCrc,
            PacketFound                 => PacketFound,
            ByteIn                      => ByteIn,
            ByteOut                     => ByteOut,
            WriteReq                    => WriteReq,
            PopReq                      => PopReq,
            Dbg1                        => Dbg1,
            Dbg2                        => Dbg2,
            Dbg3                        => Dbg3,
            Empty                       => Empty,
            Full                        => Full,
            Count                       => Count
        );

    dut_no_overwrite : entity work.PeekRingBuffer
        generic map (
            OVERWRITE_WHEN_FULL => false
        )
        port map (
            clk                         => clk,
            rst                         => rst,
            DataStartAddress            => DataStartAddressNoOv,
            DataEndAddress              => DataEndAddressNoOv,
            ByteIn                      => ByteIn,
            WriteReq                    => WriteReq,
            PeekAddress                 => PeekAddress,
            ByteOut                     => open,
            PopAddress                  => PopAddress,
            PopReq                      => PopReq,
            Full                        => FullNoOv,
            Count                       => CountNoOv
        );

end architecture sim;
