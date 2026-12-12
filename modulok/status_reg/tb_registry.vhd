library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.mmio_master_bfm_pkg.all;
use work.memory_map.all;

entity tb_registry is
end entity tb_registry;

architecture bhv of tb_registry is

    constant BASE_ADD : std_logic_vector (15 downto 0) := x"1000";
    constant NUM_PERIF : integer := 10;
    constant REG_BITS : integer := 5;
    constant PRIORITY_CPU : integer := 0;

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';
    signal cpu1_reserved : std_logic_vector(NUM_PERIF-1 downto 0);
    signal cpu1_access_denied : std_logic_vector(NUM_PERIF-1 downto 0) := (others => '0');
    signal cpu2_reserved : std_logic_vector(NUM_PERIF-1 downto 0);
    signal cpu2_access_denied : std_logic_vector(NUM_PERIF-1 downto 0) := b"0000000000";
    signal intr_reserve : std_logic_vector(NUM_PERIF-1 downto 0) := b"0000000000";
    signal read_strobe_from_cpu : std_logic := '0';
    signal write_strobe_from_cpu : std_logic := '0';
    signal ready_2_cpu : std_logic;
    signal address_from_cpu : std_logic_vector (15 downto 0) := (others => '0');
    signal data_from_cpu : std_logic_vector (15 downto 0) := (others => '0');
    signal data_2_cpu : std_logic_vector (15 downto 0);
    signal cpu_id : std_logic := '1';

    file error_log : text open write_mode is "tb_registry_errors.log";

    procedure log_fail(file f : text; msg : string) is
        variable l : line;
    begin
        write(l, msg);
        writeline(f, l);
        flush(f);
    end procedure;

begin

    L_CLOCK: process begin
        wait for 10 ns;
        clk <= not clk;
    end process;

    L_DUV: entity work.registry(rtl)
        generic map (
            BASE_ADD     => BASE_ADD,
            NUM_PERIF    => NUM_PERIF,
            REG_BITS     => REG_BITS,
            PRIORITY_CPU => PRIORITY_CPU
        )
        port map (
            clk                   => clk,
            rst                   => rst,
            cpu1_reserved         => cpu1_reserved,
            cpu1_access_denied    => cpu1_access_denied,
            cpu2_reserved         => cpu2_reserved,
            cpu2_access_denied    => cpu2_access_denied,
            intr_reserve          => intr_reserve,
            read_strobe_from_cpu  => read_strobe_from_cpu,
            write_strobe_from_cpu => write_strobe_from_cpu,
            ready_2_cpu           => ready_2_cpu,
            address_from_cpu      => address_from_cpu,
            data_from_cpu         => data_from_cpu,
            data_2_cpu            => data_2_cpu,
            cpu_id                => cpu_id
        );

    L_TEST_SEQ: process
    begin
        wait;
    end process;

    L_SEQ_TRAFFIC: process
    begin
        cpu2_access_denied <= b"0000000000";
        wait for 40 ns;
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 100 ns;
        wait for (9950 ns - now);
        cpu_id <= '1';
        mmio_master_write_bfm(x"0003", x"0001", clk, address_from_cpu, data_from_cpu, write_strobe_from_cpu, ready_2_cpu);
        if ( cpu1_reserved(3) = '0' ) then report "Check 0 PASSED"; else report "Check #0 FAILED, cpu1_reserved(3) = " & to_string(cpu1_reserved(3)) severity error; log_fail(error_log, "Check #0 FAILED, cpu1_reserved(3) = " & to_string(cpu1_reserved(3)) & ", expected '0' at " & time'image(now)); end if;
        if ( cpu2_reserved(3) = '0' ) then report "Check 1 PASSED"; else report "Check #1 FAILED, cpu2_reserved(3) = " & to_string(cpu2_reserved(3)) severity error; log_fail(error_log, "Check #1 FAILED, cpu2_reserved(3) = " & to_string(cpu2_reserved(3)) & ", expected '0' at " & time'image(now)); end if;
        wait;
    end process;

    L_SEQ_INTR: process
    begin
        intr_reserve <= b"0000000000";
        wait for (9989 ns - now);
        intr_reserve <= b"0000001000";
        wait;
    end process;

end architecture bhv;
