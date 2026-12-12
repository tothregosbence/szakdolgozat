library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_sys_top is
end entity tb_sys_top;
    
architecture bhv of tb_sys_top is
    signal clk: std_logic := '0';
    signal rst: std_logic := '1';
    signal frimware_update_ok_cpu1: std_logic;
    signal firmware_update_failed_cpu1: std_logic;
    signal firmware_rx_cpu1: std_logic := '0';
    signal frimware_update_ok_cpu2: std_logic;
    signal firmware_update_failed_cpu2: std_logic;
    signal firmware_rx_cpu2: std_logic  := '0';
    signal rx : std_logic;
    signal tx : std_logic;
begin
L_SYS: entity work.system_top(rtl)
    port map(
        clk_50Mhz                   => clk,
        rst_n_raw                   => rst,
        frimware_update_ok_cpu1     => frimware_update_ok_cpu1, 
        firmware_update_failed_cpu1 => firmware_update_failed_cpu1,
        firmware_rx_cpu1            => firmware_rx_cpu1,
        frimware_update_ok_cpu2     => frimware_update_ok_cpu2,
        firmware_update_failed_cpu2 => firmware_update_failed_cpu2,
        firmware_rx_cpu2            => firmware_rx_cpu2,
        rx => rx,
        tx => tx
    
    
        );

L_CLOCK: process begin
    wait for 10 ns;
        clk <= not clk;
    end process;

    L_TEST_SEQ: process begin
        wait for 20 ns;
        rst <= '0';
        wait for 300 ns;
        rst <= '1';
        wait;
    end process;
end architecture bhv;

 
