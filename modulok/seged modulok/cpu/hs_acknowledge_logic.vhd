library ieee;
use ieee.std_logic_1164.all;

entity hs_acknowledge_logic is
	generic (
		imitated_hs_latency:	integer range 0 to 100
	);
	
	port (
		clk:				in	std_logic;
		rst:				in	std_logic;
		strobe:				in	std_logic;
		strobe_2_mem:		out	std_logic;
		ack:				out	std_logic
	);
end entity hs_acknowledge_logic;

architecture rtl of hs_acknowledge_logic is

	signal strobe_d:		std_logic;
	signal cnt:				integer range 0 to imitated_hs_latency;
	signal ack_int:			std_logic;
	signal strobe_rising:	std_logic;

begin

	ack <= ack_int when imitated_hs_latency > 0 else '1';
	strobe_2_mem <= strobe_rising when imitated_hs_latency > 0 else strobe;

	L_ACK_LOGIC: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			strobe_d <= '0';
			cnt <= 0;
		elsif ( rising_edge(clk) ) then
			
			strobe_d <= strobe;
			
			if ( strobe_rising = '1' ) then
				cnt <= imitated_hs_latency;
			elsif ( cnt /= 0 ) then
				cnt <= cnt - 1;
			end if;
			
		end if;
	end process;
	strobe_rising <= strobe and not strobe_d;
	ack_int <= '0' when cnt /= 0 else '1';

end architecture rtl;