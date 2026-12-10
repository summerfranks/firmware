--! \brief Testbench for CrcStream.vhd
--! Stream CRC checks over reset, zero stream, and simple text payload cases, plus the en (clock enable) input.
--! The crc output is the running state XOR CRC_FINAL_XOR (the CrcStream default, which makes it CRC-32/BZIP2).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.tb_utils_pkg.all;

entity crc_stream_tb is
end crc_stream_tb;

architecture sim of crc_stream_tb is

    constant CRC32_POLY : std_logic_vector(31 downto 0) := x"04C11DB7";
    constant CRC_INIT_STATE : std_logic_vector(31 downto 0) := x"FFFFFFFF";
    constant CRC_INIT_STATE_ALT : std_logic_vector(31 downto 0) := x"00000000";
    constant CRC_FINAL_XOR : std_logic_vector(31 downto 0) := x"FFFFFFFF"; -- CrcStream default, applied to both DUTs

    signal clk  : std_logic;
    signal rst  : std_logic;
    signal data : std_logic_vector(7 downto 0);
    signal en   : std_logic := '1';
    signal crc  : std_logic_vector(31 downto 0);
    signal crc_alt : std_logic_vector(31 downto 0);
    signal test_name_display : string(1 to 80);

    constant CLK_PERIOD : time := 10 ns;

    function crc_next_byte_ref(
        constant crc_in  : std_logic_vector(31 downto 0);
        constant data_in : std_logic_vector(7 downto 0)
    ) return std_logic_vector is
        variable crc_v : std_logic_vector(31 downto 0);
        variable fb    : std_logic;
    begin
        crc_v := crc_in;
        for i in 7 downto 0 loop
            fb := crc_v(31) xor data_in(i);
            crc_v := crc_v(30 downto 0) & '0';
            if fb = '1' then
                crc_v := crc_v xor CRC32_POLY;
            end if;
        end loop;
        return crc_v;
    end function;

begin
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    test_process : process
        variable running : std_logic_vector(31 downto 0);
        variable running_alt : std_logic_vector(31 downto 0);
    begin
        set_test_name(test_name_display, "Reset + zeros");
        rst  <= '1';
        data <= x"00";
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(CRC_INIT_STATE, x"00") xor CRC_FINAL_XOR, "reset: CRC should be crc_next_byte_ref(CRC_INIT_STATE, 00)");
        assert_equal(crc_alt, crc_next_byte_ref(CRC_INIT_STATE_ALT, x"00") xor CRC_FINAL_XOR, "reset alt: CRC should be crc_next_byte_ref(CRC_INIT_STATE_ALT, 00)");
        rst <= '0';
        
        set_test_name(test_name_display, "Zero Stream");
        running := CRC_INIT_STATE;
        running_alt := CRC_INIT_STATE_ALT;
        for i in 0 to 2 loop
            running := crc_next_byte_ref(running, x"00");
            running_alt := crc_next_byte_ref(running_alt, x"00");
            assert_equal(crc, running xor CRC_FINAL_XOR, "zero stream: after clk " & integer'image(i));
            assert_equal(crc_alt, running_alt xor CRC_FINAL_XOR, "zero stream alt: after clk " & integer'image(i));
            wait until falling_edge(clk);
        end loop;

        set_test_name(test_name_display, "HI!");
        rst  <= '1';
        data <= x"48";
        wait until falling_edge(clk);
        rst <= '0';
        assert_equal(crc, crc_next_byte_ref(CRC_INIT_STATE, x"48") xor CRC_FINAL_XOR, "reset with H on bus");
        assert_equal(crc_alt, crc_next_byte_ref(CRC_INIT_STATE_ALT, x"48") xor CRC_FINAL_XOR, "reset with H on bus alt");
        wait until rising_edge(clk);
        running := crc_next_byte_ref(CRC_INIT_STATE, x"48");
        running_alt := crc_next_byte_ref(CRC_INIT_STATE_ALT, x"48");
        data <= x"49";
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(running, x"49") xor CRC_FINAL_XOR, "after H absorbed, I on bus");
        assert_equal(crc_alt, crc_next_byte_ref(running_alt, x"49") xor CRC_FINAL_XOR, "after H absorbed, I on bus alt");

        wait until rising_edge(clk);
        running := crc_next_byte_ref(running, x"49");
        running_alt := crc_next_byte_ref(running_alt, x"49");
        data <= x"21";
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(running, x"21") xor CRC_FINAL_XOR, "after HI absorbed, ! on bus");
        assert_equal(crc_alt, crc_next_byte_ref(running_alt, x"21") xor CRC_FINAL_XOR, "after HI absorbed, ! on bus alt");


        set_test_name(test_name_display, "HI! via reset_dut");
        data <= x"48";
        wait until falling_edge(clk);
        reset_dut(clk, rst);
        -- rst=0, CrcIn=FFFFFFFF; do not advance clk with wrong data before checks. annoying rst interaction with clk
        wait until rising_edge(clk);
        running := crc_next_byte_ref(CRC_INIT_STATE, x"48");
        running_alt := crc_next_byte_ref(CRC_INIT_STATE_ALT, x"48");
        data <= x"49";
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(running, x"49") xor CRC_FINAL_XOR, "reset_dut: after H, I on bus");
        assert_equal(crc_alt, crc_next_byte_ref(running_alt, x"49") xor CRC_FINAL_XOR, "reset_dut alt: after H, I on bus");

        wait until rising_edge(clk);
        running := crc_next_byte_ref(running, x"49");
        running_alt := crc_next_byte_ref(running_alt, x"49");
        data <= x"21";
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(running, x"21") xor CRC_FINAL_XOR, "reset_dut: after HI, ! on bus");
        assert_equal(crc_alt, crc_next_byte_ref(running_alt, x"21") xor CRC_FINAL_XOR, "reset_dut alt: after HI, ! on bus");


        set_test_name(test_name_display, "en low holds the CRC state");
        wait until rising_edge(clk);  -- absorbs !
        running := crc_next_byte_ref(running, x"21");
        running_alt := crc_next_byte_ref(running_alt, x"21");
        en <= '0';
        data <= x"55";
        for i in 1 to 3 loop
            wait until rising_edge(clk);  -- three edges with en low: nothing absorbed
        end loop;
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(running, x"55") xor CRC_FINAL_XOR, "en low: state held, U on bus");
        assert_equal(crc_alt, crc_next_byte_ref(running_alt, x"55") xor CRC_FINAL_XOR, "en low alt: state held, U on bus");
        en <= '1';
        wait until rising_edge(clk);  -- absorbs U exactly once
        running := crc_next_byte_ref(running, x"55");
        running_alt := crc_next_byte_ref(running_alt, x"55");
        data <= x"00";
        wait until falling_edge(clk);
        assert_equal(crc, crc_next_byte_ref(running, x"00") xor CRC_FINAL_XOR, "en high again: U absorbed once");
        assert_equal(crc_alt, crc_next_byte_ref(running_alt, x"00") xor CRC_FINAL_XOR, "en high again alt: U absorbed once");

        finish;
    end process;

    dut : entity work.CrcStream
        generic map (
            CRC_INIT_STATE => CRC_INIT_STATE
        )
        port map (
            clk  => clk,
            rst  => rst,
            en   => en,
            data => data,
            crc  => crc
        );

    dut_alt : entity work.CrcStream
        generic map (
            CRC_INIT_STATE => CRC_INIT_STATE_ALT
        )
        port map (
            clk  => clk,
            rst  => rst,
            en   => en,
            data => data,
            crc  => crc_alt
        );

end architecture sim;
