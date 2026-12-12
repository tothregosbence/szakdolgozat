library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.mmio_master_bfm_pkg.all;
use work.memory_map.all;

entity tb_mmio_sys_controller_top is
end entity tb_mmio_sys_controller_top;

architecture bhv of tb_mmio_sys_controller_top is

    constant REG_BASE_ADD : std_logic_vector (15 downto 0) := x"0000";
    constant SLAVE_PERIF : integer := 8;
    constant SLAVE_PERIF_B1 : integer := 4;
    constant SLAVE_PERIF_B2 : integer := 4;
    constant ADDR_MAP_BUS_1 : address_map_array_t := (0 => (base_addr => x"000C", high_addr => x"0fff"), 1 => (base_addr => x"1000", high_addr => x"2fff"), 2 => (base_addr => x"3000", high_addr => x"5fff"), 3 => (base_addr => x"6000", high_addr => x"7fff"));
    constant ADDR_MAP_BUS_2 : address_map_array_t := (0 => (base_addr => x"8000", high_addr => x"9fff"), 1 => (base_addr => x"a000", high_addr => x"bfff"), 2 => (base_addr => x"c000", high_addr => x"dfff"), 3 => (base_addr => x"e000", high_addr => x"ffff"));
    constant ACM1_CPUID : integer := 0;
    constant ACM2_CPUID : integer := 1;
    constant REG_BITS : integer := 5;
    constant PRIORITY_CPU : integer := 0;
    constant NUM_INTR_PERIF : integer range 1 to 16 := 8;
    constant ADDR_MASK_VECTOR1 : integer range 0 to 65535 := 8;
    constant ADDR_SOURCE_INDEX1 : integer range 0 to 65535 := 9;
    constant ADDR_PRIO_TYPE1 : integer range 0 to 65535 := 10;
    constant ADDR_SOURCE_ACK1 : integer range 0 to 65535 := 11;
    constant ADDR_MASK_VECTOR2 : integer range 0 to 65535 := 8;
    constant ADDR_SOURCE_INDEX2 : integer range 0 to 65535 := 9;
    constant ADDR_PRIO_TYPE2 : integer range 0 to 65535 := 10;
    constant ADDR_SOURCE_ACK2 : integer range 0 to 65535 := 11;

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';
    signal read_strobe_cpu1 : std_logic := '0';
    signal write_strobe_cpu1 : std_logic := '0';
    signal address_from_cpu_cpu1 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_from_cpu_cpu1 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_2_cpu_cpu1 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu1 : std_logic;
    signal read_strobe_cpu2 : std_logic := '0';
    signal write_strobe_cpu2 : std_logic := '0';
    signal address_from_cpu_cpu2 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_from_cpu_cpu2 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_2_cpu_cpu2 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu2 : std_logic;
    signal read_strobe_bus1 : std_logic;
    signal write_strobe_bus1 : std_logic;
    signal address_bus1 : std_logic_vector (15 downto 0);
    signal data_from_cpu_bus1 : std_logic_vector (15 downto 0);
    signal data_2_cpu_bus1 : std_logic_vector(15 downto 0) := (others => '0');
    signal ready_2_cpu_bus1 : std_logic := '0';
    signal cpu_id_bus1 : std_logic;
    signal read_strobe_bus2 : std_logic;
    signal write_strobe_bus2 : std_logic;
    signal address_bus2 : std_logic_vector (15 downto 0);
    signal data_from_cpu_bus2 : std_logic_vector (15 downto 0);
    signal data_2_cpu_bus2 : std_logic_vector(15 downto 0) := (others => '0');
    signal ready_2_cpu_bus2 : std_logic := '0';
    signal cpu_id_bus2 : std_logic;
    signal intr_signals : std_logic_vector(SLAVE_PERIF-1 downto 0) := (others => '0');
    signal intr_acks : std_logic_vector(SLAVE_PERIF-1 downto 0);
    signal intr_ack_cpu1 : std_logic := '1';
    signal intr_signal_cpu1 : std_logic;
    signal intr_ack_cpu2 : std_logic := '0';
    signal intr_signal_cpu2 : std_logic;
    signal intr_src_clks : std_logic_vector(SLAVE_PERIF-1 downto 0) := (others => '0');
    signal intr_src_rsts : std_logic_vector(SLAVE_PERIF-1 downto 0) := (others => '0');
    signal slave1_slave_busy : std_logic := '0';
    signal slave1_last_write_addr : std_logic_vector (15 downto 0);
    signal slave1_last_write_data : std_logic_vector (15 downto 0);
    signal slave2_slave_busy : std_logic := '0';
    signal slave2_last_write_addr : std_logic_vector (15 downto 0);
    signal slave2_last_write_data : std_logic_vector (15 downto 0);

    file error_log : text open write_mode is "tb_mmio_sys_controller_top_errors.log";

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

    L_DUV: entity work.mmio_sys_controller_top(rtl)
        generic map (
            REG_BASE_ADD       => REG_BASE_ADD,
            SLAVE_PERIF        => SLAVE_PERIF,
            SLAVE_PERIF_B1     => SLAVE_PERIF_B1,
            SLAVE_PERIF_B2     => SLAVE_PERIF_B2,
            ADDR_MAP_BUS_1     => ADDR_MAP_BUS_1,
            ADDR_MAP_BUS_2     => ADDR_MAP_BUS_2,
            ACM1_CPUID         => ACM1_CPUID,
            ACM2_CPUID         => ACM2_CPUID,
            REG_BITS           => REG_BITS,
            PRIORITY_CPU       => PRIORITY_CPU,
            NUM_INTR_PERIF     => NUM_INTR_PERIF,
            ADDR_MASK_VECTOR1  => ADDR_MASK_VECTOR1,
            ADDR_SOURCE_INDEX1 => ADDR_SOURCE_INDEX1,
            ADDR_PRIO_TYPE1    => ADDR_PRIO_TYPE1,
            ADDR_SOURCE_ACK1   => ADDR_SOURCE_ACK1,
            ADDR_MASK_VECTOR2  => ADDR_MASK_VECTOR2,
            ADDR_SOURCE_INDEX2 => ADDR_SOURCE_INDEX2,
            ADDR_PRIO_TYPE2    => ADDR_PRIO_TYPE2,
            ADDR_SOURCE_ACK2   => ADDR_SOURCE_ACK2
        )
        port map (
            clk                   => clk,
            rst                   => rst,
            read_strobe_cpu1      => read_strobe_cpu1,
            write_strobe_cpu1     => write_strobe_cpu1,
            address_from_cpu_cpu1 => address_from_cpu_cpu1,
            data_from_cpu_cpu1    => data_from_cpu_cpu1,
            data_2_cpu_cpu1       => data_2_cpu_cpu1,
            ready_2_cpu_cpu1      => ready_2_cpu_cpu1,
            read_strobe_cpu2      => read_strobe_cpu2,
            write_strobe_cpu2     => write_strobe_cpu2,
            address_from_cpu_cpu2 => address_from_cpu_cpu2,
            data_from_cpu_cpu2    => data_from_cpu_cpu2,
            data_2_cpu_cpu2       => data_2_cpu_cpu2,
            ready_2_cpu_cpu2      => ready_2_cpu_cpu2,
            read_strobe_bus1      => read_strobe_bus1,
            write_strobe_bus1     => write_strobe_bus1,
            address_bus1          => address_bus1,
            data_from_cpu_bus1    => data_from_cpu_bus1,
            data_2_cpu_bus1       => data_2_cpu_bus1,
            ready_2_cpu_bus1      => ready_2_cpu_bus1,
            cpu_id_bus1           => cpu_id_bus1,
            read_strobe_bus2      => read_strobe_bus2,
            write_strobe_bus2     => write_strobe_bus2,
            address_bus2          => address_bus2,
            data_from_cpu_bus2    => data_from_cpu_bus2,
            data_2_cpu_bus2       => data_2_cpu_bus2,
            ready_2_cpu_bus2      => ready_2_cpu_bus2,
            cpu_id_bus2           => cpu_id_bus2,
            intr_signals          => intr_signals,
            intr_acks             => intr_acks,
            intr_ack_cpu1         => intr_ack_cpu1,
            intr_signal_cpu1      => intr_signal_cpu1,
            intr_ack_cpu2         => intr_ack_cpu2,
            intr_signal_cpu2      => intr_signal_cpu2,
            intr_src_clks         => intr_src_clks,
            intr_src_rsts         => intr_src_rsts
        );

    L_MOCK_SLAVE_SLAVE1: process(clk)
    begin
        if rising_edge(clk) then
            if slave1_slave_busy = '0' then
                ready_2_cpu_bus1 <= '1';
                if write_strobe_bus1 = '1' then
                    slave1_last_write_addr <= address_bus1;
                    slave1_last_write_data <= data_from_cpu_bus1;
                    ready_2_cpu_bus1 <= '0';
                    slave1_slave_busy <= '1';
                elsif read_strobe_bus1 = '1' then
                    data_2_cpu_bus1 <= x"fa30";
                    ready_2_cpu_bus1 <= '0';
                    slave1_slave_busy <= '1';
                end if;
            else
                if write_strobe_bus1 = '0' and read_strobe_bus1 = '0' then
                    ready_2_cpu_bus1 <= '1';
                    slave1_slave_busy <= '0';
                end if;
            end if;
        end if;
    end process;

    L_MOCK_SLAVE_SLAVE2: process(clk)
    begin
        if rising_edge(clk) then
            if slave2_slave_busy = '0' then
                ready_2_cpu_bus2 <= '1';
                if write_strobe_bus2 = '1' then
                    slave2_last_write_addr <= address_bus2;
                    slave2_last_write_data <= data_from_cpu_bus2;
                    ready_2_cpu_bus2 <= '0';
                    slave2_slave_busy <= '1';
                elsif read_strobe_bus2 = '1' then
                    data_2_cpu_bus2 <= x"fa10";
                    ready_2_cpu_bus2 <= '0';
                    slave2_slave_busy <= '1';
                end if;
            else
                if write_strobe_bus2 = '0' and read_strobe_bus2 = '0' then
                    ready_2_cpu_bus2 <= '1';
                    slave2_slave_busy <= '0';
                end if;
            end if;
        end if;
    end process;

    L_TEST_SEQ: process
    begin
        wait;
    end process;

    L_SEQ_CPU1: process
        variable read_cpu1 : std_logic_vector(15 downto 0);
    begin
        wait for 40 ns;
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 100 ns;
        intr_ack_cpu1 <= '1';
        wait for 1000 ns;
        mmio_master_write_bfm(x"0008", x"ffff", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"0000", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_read_bfm(x"0000", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"0001" ) then report "Check 0 PASSED"; else report "Check #0 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #0 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""0001"" at " & time'image(now)); end if;
        mmio_master_read_bfm(x"0aff", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"fa30" ) then report "Check 1 PASSED"; else report "Check #1 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #1 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""fa30"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"00ff", x"1234", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        if ( slave1_last_write_addr = x"00ff" ) then report "Check 2 PASSED"; else report "Check #2 FAILED, slave1_last_write_addr = " & to_string(slave1_last_write_addr) severity error; log_fail(error_log, "Check #2 FAILED, slave1_last_write_addr = " & to_string(slave1_last_write_addr) & ", expected x""00ff"" at " & time'image(now)); end if;
        if ( slave1_last_write_data = x"1234" ) then report "Check 3 PASSED"; else report "Check #3 FAILED, slave1_last_write_data = " & to_string(slave1_last_write_data) severity error; log_fail(error_log, "Check #3 FAILED, slave1_last_write_data = " & to_string(slave1_last_write_data) & ", expected x""1234"" at " & time'image(now)); end if;
        wait for 1000 ns;
        mmio_master_write_bfm(x"0000", x"0002", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_read_bfm(x"0000", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"0008" ) then report "Check 4 PASSED"; else report "Check #4 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #4 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""0008"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"7111", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_read_bfm(x"0003", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"0006" ) then report "Check 5 PASSED"; else report "Check #5 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #5 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""0006"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"0001", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_read_bfm(x"0001", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"0001" ) then report "Check 6 PASSED"; else report "Check #6 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #6 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""0001"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"0003", x"0002", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_read_bfm(x"0000", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"0008" ) then report "Check 7 PASSED"; else report "Check #7 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #7 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""0008"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"0003", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"0002", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"1111", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"0001", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"0030", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"7fff", x"0001", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"0002", x"0002", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        mmio_master_write_bfm(x"0001", x"0002", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        wait for (20000 ns - now);
        intr_signals(0) <= '1';
        wait for 500 ns;
        if ( intr_acks(0) = '0' ) then report "Check 8 PASSED"; else report "Check #8 FAILED, intr_acks(0) = " & to_string(intr_acks(0)) severity error; log_fail(error_log, "Check #8 FAILED, intr_acks(0) = " & to_string(intr_acks(0)) & ", expected '0' at " & time'image(now)); end if;
        intr_ack_cpu1 <= '0';
        intr_signals(0) <= '0';
        wait for 300 ns;
        intr_ack_cpu1 <= '1';
        mmio_master_read_bfm(x"0000", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"001D" ) then report "Check 9 PASSED"; else report "Check #9 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #9 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""001D"" at " & time'image(now)); end if;
        mmio_master_read_bfm(x"0009", read_cpu1, clk, address_from_cpu_cpu1, data_2_cpu_cpu1, read_strobe_cpu1, ready_2_cpu_cpu1);
        if ( read_cpu1 = x"0000" ) then report "Check 10 PASSED"; else report "Check #10 FAILED, read_cpu1 = " & to_string(read_cpu1) severity error; log_fail(error_log, "Check #10 FAILED, read_cpu1 = " & to_string(read_cpu1) & ", expected x""0000"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"000B", x"0000", clk, address_from_cpu_cpu1, data_from_cpu_cpu1, write_strobe_cpu1, ready_2_cpu_cpu1);
        wait;
    end process;

    L_SEQ_CPU2: process
        variable read_cpu2 : std_logic_vector(15 downto 0);
    begin
        wait for 1000 ns;
        mmio_master_write_bfm(x"0008", x"ffff", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        wait for 300 ns;
        mmio_master_write_bfm(x"0007", x"0001", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_read_bfm(x"0007", read_cpu2, clk, address_from_cpu_cpu2, data_2_cpu_cpu2, read_strobe_cpu2, ready_2_cpu_cpu2);
        if ( read_cpu2 = x"0002" ) then report "Check 11 PASSED"; else report "Check #11 FAILED, read_cpu2 = " & to_string(read_cpu2) severity error; log_fail(error_log, "Check #11 FAILED, read_cpu2 = " & to_string(read_cpu2) & ", expected x""0002"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"0000", x"0001", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_read_bfm(x"0000", read_cpu2, clk, address_from_cpu_cpu2, data_2_cpu_cpu2, read_strobe_cpu2, ready_2_cpu_cpu2);
        if ( read_cpu2 = x"0001" ) then report "Check 12 PASSED"; else report "Check #12 FAILED, read_cpu2 = " & to_string(read_cpu2) severity error; log_fail(error_log, "Check #12 FAILED, read_cpu2 = " & to_string(read_cpu2) & ", expected x""0001"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"00ff", x"0010", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        wait for 100 ns;
        mmio_master_read_bfm(x"0000", read_cpu2, clk, address_from_cpu_cpu2, data_2_cpu_cpu2, read_strobe_cpu2, ready_2_cpu_cpu2);
        if ( read_cpu2 = x"0009" ) then report "Check 13 PASSED"; else report "Check #13 FAILED, read_cpu2 = " & to_string(read_cpu2) severity error; log_fail(error_log, "Check #13 FAILED, read_cpu2 = " & to_string(read_cpu2) & ", expected x""0009"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"0003", x"0001", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_read_bfm(x"0003", read_cpu2, clk, address_from_cpu_cpu2, data_2_cpu_cpu2, read_strobe_cpu2, ready_2_cpu_cpu2);
        if ( read_cpu2 = x"0002" ) then report "Check 14 PASSED"; else report "Check #14 FAILED, read_cpu2 = " & to_string(read_cpu2) severity error; log_fail(error_log, "Check #14 FAILED, read_cpu2 = " & to_string(read_cpu2) & ", expected x""0002"" at " & time'image(now)); end if;
        mmio_master_write_bfm(x"7111", x"7111", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        if ( slave1_last_write_data = x"7111" ) then report "Check 15 PASSED"; else report "Check #15 FAILED, slave1_last_write_data = " & to_string(slave1_last_write_data) severity error; log_fail(error_log, "Check #15 FAILED, slave1_last_write_data = " & to_string(slave1_last_write_data) & ", expected x""7111"" at " & time'image(now)); end if;
        wait for 1000 ns;
        mmio_master_write_bfm(x"0001", x"0001", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_write_bfm(x"0001", x"0002", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_write_bfm(x"0005", x"0001", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_write_bfm(x"b000", x"ff34", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        if ( slave2_last_write_data = x"ff34" ) then report "Check 16 PASSED"; else report "Check #16 FAILED, slave2_last_write_data = " & to_string(slave2_last_write_data) severity error; log_fail(error_log, "Check #16 FAILED, slave2_last_write_data = " & to_string(slave2_last_write_data) & ", expected x""ff34"" at " & time'image(now)); end if;
        mmio_master_read_bfm(x"b000", read_cpu2, clk, address_from_cpu_cpu2, data_2_cpu_cpu2, read_strobe_cpu2, ready_2_cpu_cpu2);
        if ( read_cpu2 = x"fa10" ) then report "Check 17 PASSED"; else report "Check #17 FAILED, read_cpu2 = " & to_string(read_cpu2) severity error; log_fail(error_log, "Check #17 FAILED, read_cpu2 = " & to_string(read_cpu2) & ", expected x""fa10"" at " & time'image(now)); end if;
        wait for (19990 ns - now);
        mmio_master_write_bfm(x"0000", x"0001", clk, address_from_cpu_cpu2, data_from_cpu_cpu2, write_strobe_cpu2, ready_2_cpu_cpu2);
        mmio_master_read_bfm(x"0000", read_cpu2, clk, address_from_cpu_cpu2, data_2_cpu_cpu2, read_strobe_cpu2, ready_2_cpu_cpu2);
        if ( read_cpu2 = x"001D" ) then report "Check 18 PASSED"; else report "Check #18 FAILED, read_cpu2 = " & to_string(read_cpu2) severity error; log_fail(error_log, "Check #18 FAILED, read_cpu2 = " & to_string(read_cpu2) & ", expected x""001D"" at " & time'image(now)); end if;
        wait;
    end process;

end architecture bhv;
