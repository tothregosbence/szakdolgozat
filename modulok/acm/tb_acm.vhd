library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.mmio_master_bfm_pkg.all;
use work.memory_map.all;

entity tb_acm is
end entity tb_acm;

architecture bhv of tb_acm is

    constant NUM_of_perif_b1 : integer := 1;
    constant NUM_of_perif_b2 : integer := 1;
    constant NUM_of_perif : integer := 2;
    constant CPU_ID : integer := 0;
    constant ADDR_MAP_BUS_1 : address_map_array_t := (0 => (base_addr => x"0000", high_addr => x"7fff"));
    constant ADDR_MAP_BUS_2 : address_map_array_t := (0 => (base_addr => x"8000", high_addr => x"ffff"));

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';
    signal read_strobe : std_logic := '0';
    signal write_strobe : std_logic := '0';
    signal ready_2_cpu : std_logic;
    signal address_from_cpu : std_logic_vector(15 downto 0) := (others => '0');
    signal data_from_cpu : std_logic_vector(15 downto 0) := (others => '0');
    signal data_2_cpu : std_logic_vector(15 downto 0);
    signal registry_cpu_reserved : std_logic_vector(NUM_of_perif-1 downto 0) := "00";
    signal registry_cpu_access_denied : std_logic_vector(NUM_of_perif-1 downto 0);
    signal bus_1_cpu_ready : std_logic := '0';
    signal bus_2_cpu_ready : std_logic := '0';
    signal bus_1_write_strobe : std_logic;
    signal bus_2_write_strobe : std_logic;
    signal bus_1_read_strobe : std_logic;
    signal bus_2_read_strobe : std_logic;
    signal bus_1_address : std_logic_vector(15 downto 0);
    signal bus_2_address : std_logic_vector(15 downto 0);
    signal bus_1_data_from_cpu : std_logic_vector(15 downto 0);
    signal bus_2_data_from_cpu : std_logic_vector(15 downto 0);
    signal bus_1_data_2_cpu : std_logic_vector(15 downto 0) := (others => '0');
    signal bus_2_data_2_cpu : std_logic_vector(15 downto 0) := (others => '0');
    signal slave_bus1_slave_busy : std_logic := '0';
    signal slave_bus1_last_write_addr : std_logic_vector(15 downto 0);
    signal slave_bus1_last_write_data : std_logic_vector(15 downto 0);
    signal slave_bus2_slave_busy : std_logic := '0';
    signal slave_bus2_last_write_addr : std_logic_vector(15 downto 0);
    signal slave_bus2_last_write_data : std_logic_vector(15 downto 0);

    file error_log : text open write_mode is "tb_acm_errors.log";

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

    L_DUV: entity work.acm(rtl)
        generic map (
            NUM_of_perif_b1 => NUM_of_perif_b1,
            NUM_of_perif_b2 => NUM_of_perif_b2,
            NUM_of_perif    => NUM_of_perif,
            CPU_ID          => CPU_ID,
            ADDR_MAP_BUS_1  => ADDR_MAP_BUS_1,
            ADDR_MAP_BUS_2  => ADDR_MAP_BUS_2
        )
        port map (
            clk                        => clk,
            rst                        => rst,
            read_strobe                => read_strobe,
            write_strobe               => write_strobe,
            ready_2_cpu                => ready_2_cpu,
            address_from_cpu           => address_from_cpu,
            data_from_cpu              => data_from_cpu,
            data_2_cpu                 => data_2_cpu,
            registry_cpu_reserved      => registry_cpu_reserved,
            registry_cpu_access_denied => registry_cpu_access_denied,
            bus_1_cpu_ready            => bus_1_cpu_ready,
            bus_2_cpu_ready            => bus_2_cpu_ready,
            bus_1_write_strobe         => bus_1_write_strobe,
            bus_2_write_strobe         => bus_2_write_strobe,
            bus_1_read_strobe          => bus_1_read_strobe,
            bus_2_read_strobe          => bus_2_read_strobe,
            bus_1_address              => bus_1_address,
            bus_2_address              => bus_2_address,
            bus_1_data_from_cpu        => bus_1_data_from_cpu,
            bus_2_data_from_cpu        => bus_2_data_from_cpu,
            bus_1_data_2_cpu           => bus_1_data_2_cpu,
            bus_2_data_2_cpu           => bus_2_data_2_cpu
        );

    L_MOCK_SLAVE_SLAVE_BUS1: process(clk)
    begin
        if rising_edge(clk) then
            if slave_bus1_slave_busy = '0' then
                bus_1_cpu_ready <= '1';
                if bus_1_write_strobe = '1' then
                    slave_bus1_last_write_addr <= bus_1_address;
                    slave_bus1_last_write_data <= bus_1_data_from_cpu;
                    bus_1_cpu_ready <= '0';
                    slave_bus1_slave_busy <= '1';
                elsif bus_1_read_strobe = '1' then
                    bus_1_data_2_cpu <= x"fa30";
                    bus_1_cpu_ready <= '0';
                    slave_bus1_slave_busy <= '1';
                end if;
            else
                if bus_1_write_strobe = '0' and bus_1_read_strobe = '0' then
                    bus_1_cpu_ready <= '1';
                    slave_bus1_slave_busy <= '0';
                end if;
            end if;
        end if;
    end process;

    L_MOCK_SLAVE_SLAVE_BUS2: process(clk)
    begin
        if rising_edge(clk) then
            if slave_bus2_slave_busy = '0' then
                bus_2_cpu_ready <= '1';
                if bus_2_write_strobe = '1' then
                    slave_bus2_last_write_addr <= bus_2_address;
                    slave_bus2_last_write_data <= bus_2_data_from_cpu;
                    bus_2_cpu_ready <= '0';
                    slave_bus2_slave_busy <= '1';
                elsif bus_2_read_strobe = '1' then
                    bus_2_data_2_cpu <= x"fa31";
                    bus_2_cpu_ready <= '0';
                    slave_bus2_slave_busy <= '1';
                end if;
            else
                if bus_2_write_strobe = '0' and bus_2_read_strobe = '0' then
                    bus_2_cpu_ready <= '1';
                    slave_bus2_slave_busy <= '0';
                end if;
            end if;
        end if;
    end process;

    L_TEST_SEQ: process
    begin
        wait;
    end process;

    L_SEQ_TRAFFIC: process
    begin
        registry_cpu_reserved <= "00";
        wait for 40 ns;
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 100 ns;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"0bc3", x"e93d", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"01" ) then report "Check 0 PASSED"; else report "Check #0 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #0 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""01"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"0000" ) then report "Check 1 PASSED"; else report "Check #1 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #1 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"0000" ) then report "Check 2 PASSED"; else report "Check #2 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #2 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        if ( bus_1_address = x"0000" ) then report "Check 3 PASSED"; else report "Check #3 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #3 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""0000"" at " & time'image(now)); end if;
        if ( bus_2_address = x"0000" ) then report "Check 4 PASSED"; else report "Check #4 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #4 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""0000"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 5 PASSED"; else report "Check #5 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #5 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"19d1", x"abce", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_1_address = x"19d1" ) then report "Check 6 PASSED"; else report "Check #6 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #6 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""19d1"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_addr = x"19d1" ) then report "Check 7 PASSED"; else report "Check #7 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) severity error; log_fail(error_log, "Check #7 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) & ", expected x""19d1"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"abce" ) then report "Check 8 PASSED"; else report "Check #8 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #8 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""abce"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_data = x"abce" ) then report "Check 9 PASSED"; else report "Check #9 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) severity error; log_fail(error_log, "Check #9 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) & ", expected x""abce"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 10 PASSED"; else report "Check #10 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #10 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"0559", x"67cf", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"01" ) then report "Check 11 PASSED"; else report "Check #11 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #11 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""01"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"abce" ) then report "Check 12 PASSED"; else report "Check #12 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #12 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""abce"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"0000" ) then report "Check 13 PASSED"; else report "Check #13 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #13 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        if ( bus_1_address = x"19d1" ) then report "Check 14 PASSED"; else report "Check #14 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #14 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""19d1"" at " & time'image(now)); end if;
        if ( bus_2_address = x"0000" ) then report "Check 15 PASSED"; else report "Check #15 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #15 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""0000"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 16 PASSED"; else report "Check #16 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #16 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"526d", x"aae3", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_1_address = x"526d" ) then report "Check 17 PASSED"; else report "Check #17 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #17 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""526d"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_addr = x"526d" ) then report "Check 18 PASSED"; else report "Check #18 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) severity error; log_fail(error_log, "Check #18 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) & ", expected x""526d"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"aae3" ) then report "Check 19 PASSED"; else report "Check #19 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #19 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""aae3"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_data = x"aae3" ) then report "Check 20 PASSED"; else report "Check #20 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) severity error; log_fail(error_log, "Check #20 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) & ", expected x""aae3"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 21 PASSED"; else report "Check #21 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #21 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"ff65", x"d70d", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_2_address = x"ff65" ) then report "Check 22 PASSED"; else report "Check #22 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #22 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_addr = x"ff65" ) then report "Check 23 PASSED"; else report "Check #23 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) severity error; log_fail(error_log, "Check #23 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"d70d" ) then report "Check 24 PASSED"; else report "Check #24 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #24 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_data = x"d70d" ) then report "Check 25 PASSED"; else report "Check #25 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) severity error; log_fail(error_log, "Check #25 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 26 PASSED"; else report "Check #26 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #26 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"0735", x"7d52", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"01" ) then report "Check 27 PASSED"; else report "Check #27 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #27 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""01"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"aae3" ) then report "Check 28 PASSED"; else report "Check #28 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #28 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""aae3"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"d70d" ) then report "Check 29 PASSED"; else report "Check #29 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #29 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( bus_1_address = x"526d" ) then report "Check 30 PASSED"; else report "Check #30 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #30 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""526d"" at " & time'image(now)); end if;
        if ( bus_2_address = x"ff65" ) then report "Check 31 PASSED"; else report "Check #31 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #31 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 32 PASSED"; else report "Check #32 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #32 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"18e8", x"9dff", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"01" ) then report "Check 33 PASSED"; else report "Check #33 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #33 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""01"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"aae3" ) then report "Check 34 PASSED"; else report "Check #34 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #34 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""aae3"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"d70d" ) then report "Check 35 PASSED"; else report "Check #35 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #35 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( bus_1_address = x"526d" ) then report "Check 36 PASSED"; else report "Check #36 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #36 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""526d"" at " & time'image(now)); end if;
        if ( bus_2_address = x"ff65" ) then report "Check 37 PASSED"; else report "Check #37 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #37 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 38 PASSED"; else report "Check #38 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #38 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"23c1", x"748e", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_1_address = x"23c1" ) then report "Check 39 PASSED"; else report "Check #39 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #39 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""23c1"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_addr = x"23c1" ) then report "Check 40 PASSED"; else report "Check #40 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) severity error; log_fail(error_log, "Check #40 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) & ", expected x""23c1"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"748e" ) then report "Check 41 PASSED"; else report "Check #41 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #41 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""748e"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_data = x"748e" ) then report "Check 42 PASSED"; else report "Check #42 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) severity error; log_fail(error_log, "Check #42 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) & ", expected x""748e"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 43 PASSED"; else report "Check #43 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #43 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"a19e", x"da54", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"10" ) then report "Check 44 PASSED"; else report "Check #44 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #44 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"748e" ) then report "Check 45 PASSED"; else report "Check #45 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #45 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""748e"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"d70d" ) then report "Check 46 PASSED"; else report "Check #46 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #46 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( bus_1_address = x"23c1" ) then report "Check 47 PASSED"; else report "Check #47 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #47 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""23c1"" at " & time'image(now)); end if;
        if ( bus_2_address = x"ff65" ) then report "Check 48 PASSED"; else report "Check #48 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #48 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 49 PASSED"; else report "Check #49 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #49 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"1bd5", x"1f25", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"11" ) then report "Check 50 PASSED"; else report "Check #50 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #50 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""11"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"748e" ) then report "Check 51 PASSED"; else report "Check #51 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #51 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""748e"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"d70d" ) then report "Check 52 PASSED"; else report "Check #52 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #52 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( bus_1_address = x"23c1" ) then report "Check 53 PASSED"; else report "Check #53 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #53 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""23c1"" at " & time'image(now)); end if;
        if ( bus_2_address = x"ff65" ) then report "Check 54 PASSED"; else report "Check #54 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #54 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 55 PASSED"; else report "Check #55 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #55 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"78f3", x"242a", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_1_address = x"78f3" ) then report "Check 56 PASSED"; else report "Check #56 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #56 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""78f3"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_addr = x"78f3" ) then report "Check 57 PASSED"; else report "Check #57 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) severity error; log_fail(error_log, "Check #57 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) & ", expected x""78f3"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"242a" ) then report "Check 58 PASSED"; else report "Check #58 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #58 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""242a"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_data = x"242a" ) then report "Check 59 PASSED"; else report "Check #59 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) severity error; log_fail(error_log, "Check #59 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) & ", expected x""242a"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"10" ) then report "Check 60 PASSED"; else report "Check #60 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #60 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"e586", x"98ea", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"10" ) then report "Check 61 PASSED"; else report "Check #61 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #61 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"242a" ) then report "Check 62 PASSED"; else report "Check #62 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #62 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""242a"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"d70d" ) then report "Check 63 PASSED"; else report "Check #63 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #63 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""d70d"" at " & time'image(now)); end if;
        if ( bus_1_address = x"78f3" ) then report "Check 64 PASSED"; else report "Check #64 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #64 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""78f3"" at " & time'image(now)); end if;
        if ( bus_2_address = x"ff65" ) then report "Check 65 PASSED"; else report "Check #65 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #65 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""ff65"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 66 PASSED"; else report "Check #66 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #66 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"d9c9", x"8cda", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_2_address = x"d9c9" ) then report "Check 67 PASSED"; else report "Check #67 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #67 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""d9c9"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_addr = x"d9c9" ) then report "Check 68 PASSED"; else report "Check #68 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) severity error; log_fail(error_log, "Check #68 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) & ", expected x""d9c9"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"8cda" ) then report "Check 69 PASSED"; else report "Check #69 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #69 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""8cda"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_data = x"8cda" ) then report "Check 70 PASSED"; else report "Check #70 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) severity error; log_fail(error_log, "Check #70 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) & ", expected x""8cda"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 71 PASSED"; else report "Check #71 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #71 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"87ce", x"7731", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_2_address = x"87ce" ) then report "Check 72 PASSED"; else report "Check #72 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #72 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""87ce"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_addr = x"87ce" ) then report "Check 73 PASSED"; else report "Check #73 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) severity error; log_fail(error_log, "Check #73 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) & ", expected x""87ce"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"7731" ) then report "Check 74 PASSED"; else report "Check #74 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #74 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""7731"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_data = x"7731" ) then report "Check 75 PASSED"; else report "Check #75 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) severity error; log_fail(error_log, "Check #75 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) & ", expected x""7731"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 76 PASSED"; else report "Check #76 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #76 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"af6c", x"195a", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"10" ) then report "Check 77 PASSED"; else report "Check #77 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #77 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"242a" ) then report "Check 78 PASSED"; else report "Check #78 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #78 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""242a"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"7731" ) then report "Check 79 PASSED"; else report "Check #79 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #79 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""7731"" at " & time'image(now)); end if;
        if ( bus_1_address = x"78f3" ) then report "Check 80 PASSED"; else report "Check #80 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #80 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""78f3"" at " & time'image(now)); end if;
        if ( bus_2_address = x"87ce" ) then report "Check 81 PASSED"; else report "Check #81 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #81 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""87ce"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 82 PASSED"; else report "Check #82 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #82 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"3346", x"f0da", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_1_address = x"3346" ) then report "Check 83 PASSED"; else report "Check #83 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #83 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""3346"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_addr = x"3346" ) then report "Check 84 PASSED"; else report "Check #84 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) severity error; log_fail(error_log, "Check #84 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) & ", expected x""3346"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"f0da" ) then report "Check 85 PASSED"; else report "Check #85 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #85 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""f0da"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_data = x"f0da" ) then report "Check 86 PASSED"; else report "Check #86 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) severity error; log_fail(error_log, "Check #86 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) & ", expected x""f0da"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"10" ) then report "Check 87 PASSED"; else report "Check #87 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #87 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"e61c", x"fd95", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_2_address = x"e61c" ) then report "Check 88 PASSED"; else report "Check #88 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #88 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""e61c"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_addr = x"e61c" ) then report "Check 89 PASSED"; else report "Check #89 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) severity error; log_fail(error_log, "Check #89 FAILED, slave_bus2_last_write_addr = " & to_string(slave_bus2_last_write_addr) & ", expected x""e61c"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"fd95" ) then report "Check 90 PASSED"; else report "Check #90 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #90 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""fd95"" at " & time'image(now)); end if;
        if ( slave_bus2_last_write_data = x"fd95" ) then report "Check 91 PASSED"; else report "Check #91 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) severity error; log_fail(error_log, "Check #91 FAILED, slave_bus2_last_write_data = " & to_string(slave_bus2_last_write_data) & ", expected x""fd95"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 92 PASSED"; else report "Check #92 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #92 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "11";
        wait for 20 ns;
        mmio_master_write_bfm(x"47a1", x"6ac8", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( bus_1_address = x"47a1" ) then report "Check 93 PASSED"; else report "Check #93 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #93 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""47a1"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_addr = x"47a1" ) then report "Check 94 PASSED"; else report "Check #94 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) severity error; log_fail(error_log, "Check #94 FAILED, slave_bus1_last_write_addr = " & to_string(slave_bus1_last_write_addr) & ", expected x""47a1"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"6ac8" ) then report "Check 95 PASSED"; else report "Check #95 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #95 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""6ac8"" at " & time'image(now)); end if;
        if ( slave_bus1_last_write_data = x"6ac8" ) then report "Check 96 PASSED"; else report "Check #96 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) severity error; log_fail(error_log, "Check #96 FAILED, slave_bus1_last_write_data = " & to_string(slave_bus1_last_write_data) & ", expected x""6ac8"" at " & time'image(now)); end if;
        if ( registry_cpu_access_denied = b"00" ) then report "Check 97 PASSED"; else report "Check #97 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #97 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""00"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"b071", x"c4fb", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"10" ) then report "Check 98 PASSED"; else report "Check #98 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #98 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"6ac8" ) then report "Check 99 PASSED"; else report "Check #99 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #99 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""6ac8"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"fd95" ) then report "Check 100 PASSED"; else report "Check #100 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #100 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""fd95"" at " & time'image(now)); end if;
        if ( bus_1_address = x"47a1" ) then report "Check 101 PASSED"; else report "Check #101 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #101 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""47a1"" at " & time'image(now)); end if;
        if ( bus_2_address = x"e61c" ) then report "Check 102 PASSED"; else report "Check #102 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #102 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""e61c"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 103 PASSED"; else report "Check #103 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #103 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        registry_cpu_reserved <= "00";
        wait for 20 ns;
        mmio_master_write_bfm(x"f496", x"a63b", clk, address_from_cpu, data_from_cpu, write_strobe, ready_2_cpu);
        if ( registry_cpu_access_denied = b"10" ) then report "Check 104 PASSED"; else report "Check #104 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) severity error; log_fail(error_log, "Check #104 FAILED, registry_cpu_access_denied = " & to_string(registry_cpu_access_denied) & ", expected b""10"" at " & time'image(now)); end if;
        if ( bus_1_data_from_cpu = x"6ac8" ) then report "Check 105 PASSED"; else report "Check #105 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) severity error; log_fail(error_log, "Check #105 FAILED, bus_1_data_from_cpu = " & to_string(bus_1_data_from_cpu) & ", expected x""6ac8"" at " & time'image(now)); end if;
        if ( bus_2_data_from_cpu = x"fd95" ) then report "Check 106 PASSED"; else report "Check #106 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) severity error; log_fail(error_log, "Check #106 FAILED, bus_2_data_from_cpu = " & to_string(bus_2_data_from_cpu) & ", expected x""fd95"" at " & time'image(now)); end if;
        if ( bus_1_address = x"47a1" ) then report "Check 107 PASSED"; else report "Check #107 FAILED, bus_1_address = " & to_string(bus_1_address) severity error; log_fail(error_log, "Check #107 FAILED, bus_1_address = " & to_string(bus_1_address) & ", expected x""47a1"" at " & time'image(now)); end if;
        if ( bus_2_address = x"e61c" ) then report "Check 108 PASSED"; else report "Check #108 FAILED, bus_2_address = " & to_string(bus_2_address) severity error; log_fail(error_log, "Check #108 FAILED, bus_2_address = " & to_string(bus_2_address) & ", expected x""e61c"" at " & time'image(now)); end if;
        if ( data_2_cpu = x"0000" ) then report "Check 109 PASSED"; else report "Check #109 FAILED, data_2_cpu = " & to_string(data_2_cpu) severity error; log_fail(error_log, "Check #109 FAILED, data_2_cpu = " & to_string(data_2_cpu) & ", expected x""0000"" at " & time'image(now)); end if;
        wait;
    end process;

end architecture bhv;
