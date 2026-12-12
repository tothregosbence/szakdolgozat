library ieee;
use ieee.std_logic_1164.all;

entity reset_synchronizer is
	port (
		clk:			in	std_logic;
		rst_raw:		in	std_logic;
		rst_sync:		out	std_logic
	);
end entity reset_synchronizer;

architecture rtl of reset_synchronizer is

	signal rst_df0:	std_logic;

begin

	process ( clk, rst_raw ) begin
		if ( rst_raw = '1' ) then
			rst_df0 <= '1';
			rst_sync <= '1';
		elsif ( rising_edge(clk) ) then
			rst_df0 <= '0';
			rst_sync <= rst_df0;
		end if;
	end process;

end architecture rtl;