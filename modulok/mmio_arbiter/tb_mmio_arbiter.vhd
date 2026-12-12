library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.mmio_master_bfm_pkg.all;
use work.memory_map.all;

entity tb_mmio_arbiter is
end entity tb_mmio_arbiter;

architecture bhv of tb_mmio_arbiter is

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';
    signal read_strobe_from_master_0 : std_logic := '0';
    signal write_strobe_from_master_0 : std_logic := '0';
    signal ready_2_master_0 : std_logic;
    signal address_from_master_0 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_from_master_0 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_2_master_0 : std_logic_vector (15 downto 0);
    signal read_strobe_from_master_1 : std_logic := '0';
    signal write_strobe_from_master_1 : std_logic := '0';
    signal ready_2_master_1 : std_logic;
    signal address_from_master_1 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_from_master_1 : std_logic_vector (15 downto 0) := (others => '0');
    signal data_2_master_1 : std_logic_vector (15 downto 0);
    signal read_strobe_2_slave : std_logic;
    signal write_strobe_2_slave : std_logic;
    signal ready_from_slave : std_logic := '0';
    signal address_2_slave : std_logic_vector (15 downto 0);
    signal data_2_slave : std_logic_vector (15 downto 0);
    signal data_from_slave : std_logic_vector (15 downto 0) := (others => '0');
    signal cpu_id : std_logic;
    signal invalid_state_error : std_logic;
    signal recover_fsm_n : std_logic := '0';
    signal slave_slave_busy : std_logic := '0';
    signal slave_last_write_addr : std_logic_vector (15 downto 0);
    signal slave_last_write_data : std_logic_vector (15 downto 0);

    file error_log : text open write_mode is "tb_mmio_arbiter_errors.log";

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

    L_DUV: entity work.mmio_arbiter(rtl)
        port map (
            clk                        => clk,
            rst                        => rst,
            read_strobe_from_master_0  => read_strobe_from_master_0,
            write_strobe_from_master_0 => write_strobe_from_master_0,
            ready_2_master_0           => ready_2_master_0,
            address_from_master_0      => address_from_master_0,
            data_from_master_0         => data_from_master_0,
            data_2_master_0            => data_2_master_0,
            read_strobe_from_master_1  => read_strobe_from_master_1,
            write_strobe_from_master_1 => write_strobe_from_master_1,
            ready_2_master_1           => ready_2_master_1,
            address_from_master_1      => address_from_master_1,
            data_from_master_1         => data_from_master_1,
            data_2_master_1            => data_2_master_1,
            read_strobe_2_slave        => read_strobe_2_slave,
            write_strobe_2_slave       => write_strobe_2_slave,
            ready_from_slave           => ready_from_slave,
            address_2_slave            => address_2_slave,
            data_2_slave               => data_2_slave,
            data_from_slave            => data_from_slave,
            cpu_id                     => cpu_id,
            invalid_state_error        => invalid_state_error,
            recover_fsm_n              => recover_fsm_n
        );

    L_MOCK_SLAVE_SLAVE: process(clk)
    begin
        if rising_edge(clk) then
            if slave_slave_busy = '0' then
                ready_from_slave <= '1';
                if write_strobe_2_slave = '1' then
                    slave_last_write_addr <= address_2_slave;
                    slave_last_write_data <= data_2_slave;
                    ready_from_slave <= '0';
                    slave_slave_busy <= '1';
                elsif read_strobe_2_slave = '1' then
                    data_from_slave <= x"fa30";
                    ready_from_slave <= '0';
                    slave_slave_busy <= '1';
                end if;
            else
                if write_strobe_2_slave = '0' and read_strobe_2_slave = '0' then
                    ready_from_slave <= '1';
                    slave_slave_busy <= '0';
                end if;
            end if;
        end if;
    end process;

    L_TEST_SEQ: process
    begin
        wait;
    end process;

    L_SEQ_CPU1: process
    begin
        wait for 40 ns;
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 100 ns;
        wait for (300 ns - now);
        mmio_master_write_bfm(x"a000", x"0000", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        if ( cpu_id = '0' ) then report "Check 0 PASSED"; else report "Check #0 FAILED, cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #0 FAILED, cpu_id = " & to_string(cpu_id) & ", expected '0' at " & time'image(now)); end if;
        wait for (1000 ns - now);
        mmio_master_write_bfm(x"a001", x"0001", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (2000 ns - now);
        mmio_master_write_bfm(x"a002", x"0002", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (3000 ns - now);
        mmio_master_write_bfm(x"a003", x"0003", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (4000 ns - now);
        mmio_master_write_bfm(x"a004", x"0004", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (5000 ns - now);
        mmio_master_write_bfm(x"a005", x"0005", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (6000 ns - now);
        mmio_master_write_bfm(x"a006", x"0006", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (7000 ns - now);
        mmio_master_write_bfm(x"a007", x"0007", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (8000 ns - now);
        mmio_master_write_bfm(x"a008", x"0008", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (9000 ns - now);
        mmio_master_write_bfm(x"a009", x"0009", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait for (10000 ns - now);
        mmio_master_write_bfm(x"a00a", x"000a", clk, address_from_master_0, data_from_master_0, write_strobe_from_master_0, ready_2_master_0);
        wait;
    end process;

    L_SEQ_CPU2: process
    begin
        wait for 200 ns;
        wait for (1000 ns - now);
        mmio_master_write_bfm(x"b001", x"0001", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (2000 ns - now);
        mmio_master_write_bfm(x"b002", x"0002", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (3000 ns - now);
        mmio_master_write_bfm(x"b003", x"0003", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (4000 ns - now);
        mmio_master_write_bfm(x"b004", x"0004", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (5000 ns - now);
        mmio_master_write_bfm(x"b005", x"0005", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (6000 ns - now);
        mmio_master_write_bfm(x"b006", x"0006", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (7000 ns - now);
        mmio_master_write_bfm(x"b007", x"0007", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (8000 ns - now);
        mmio_master_write_bfm(x"b008", x"0008", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (9000 ns - now);
        mmio_master_write_bfm(x"b009", x"0009", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait for (10000 ns - now);
        mmio_master_write_bfm(x"b00a", x"000a", clk, address_from_master_1, data_from_master_1, write_strobe_from_master_1, ready_2_master_1);
        wait;
    end process;

    L_SEQ_MON: process
    begin
        wait for (1100 ns - now);
        if ( cpu_id = '1' ) then report "Check 1 PASSED (kor 1: verseny, RR szerint M1 nyer)"; else report "Check #1 FAILED (kor 1: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #1 FAILED (kor 1: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (2100 ns - now);
        if ( cpu_id = '1' ) then report "Check 2 PASSED (kor 2: verseny, RR szerint M1 nyer)"; else report "Check #2 FAILED (kor 2: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #2 FAILED (kor 2: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (3100 ns - now);
        if ( cpu_id = '1' ) then report "Check 3 PASSED (kor 3: verseny, RR szerint M1 nyer)"; else report "Check #3 FAILED (kor 3: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #3 FAILED (kor 3: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (4100 ns - now);
        if ( cpu_id = '1' ) then report "Check 4 PASSED (kor 4: verseny, RR szerint M1 nyer)"; else report "Check #4 FAILED (kor 4: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #4 FAILED (kor 4: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (5100 ns - now);
        if ( cpu_id = '1' ) then report "Check 5 PASSED (kor 5: verseny, RR szerint M1 nyer)"; else report "Check #5 FAILED (kor 5: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #5 FAILED (kor 5: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (6100 ns - now);
        if ( cpu_id = '1' ) then report "Check 6 PASSED (kor 6: verseny, RR szerint M1 nyer)"; else report "Check #6 FAILED (kor 6: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #6 FAILED (kor 6: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (7100 ns - now);
        if ( cpu_id = '1' ) then report "Check 7 PASSED (kor 7: verseny, RR szerint M1 nyer)"; else report "Check #7 FAILED (kor 7: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #7 FAILED (kor 7: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (8100 ns - now);
        if ( cpu_id = '1' ) then report "Check 8 PASSED (kor 8: verseny, RR szerint M1 nyer)"; else report "Check #8 FAILED (kor 8: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #8 FAILED (kor 8: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (9100 ns - now);
        if ( cpu_id = '1' ) then report "Check 9 PASSED (kor 9: verseny, RR szerint M1 nyer)"; else report "Check #9 FAILED (kor 9: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #9 FAILED (kor 9: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait for (10100 ns - now);
        if ( cpu_id = '1' ) then report "Check 10 PASSED (kor 10: verseny, RR szerint M1 nyer)"; else report "Check #10 FAILED (kor 10: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) severity error; log_fail(error_log, "Check #10 FAILED (kor 10: verseny, RR szerint M1 nyer), cpu_id = " & to_string(cpu_id) & ", expected '1' at " & time'image(now)); end if;
        wait;
    end process;

end architecture bhv;
