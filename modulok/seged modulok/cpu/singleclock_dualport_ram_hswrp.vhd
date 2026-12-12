library ieee;
use ieee.std_logic_1164.all;

entity singleclock_dualport_ram_hswrp is
	generic (
		aw:						integer range 2 to 16;
		dw:						integer range 4 to 128;
		init:					integer					:= 0;
		initfile_path:			string					:= "";
		initfile_format:		string					:= "HEX";
		imitated_hs_latency:	integer range 0 to 100
	);
	
	port (
		clk:			in	std_logic;
		rst:			in	std_logic;
		waddr:			in	std_logic_vector (aw-1 downto 0);
		raddr:			in	std_logic_vector (aw-1 downto 0);
		wstrobe:		in	std_logic;
		rstrobe:		in	std_logic;
		rdy2rd:			out	std_logic;
		rdy2wr:			out	std_logic;
		din:			in	std_logic_vector (dw-1 downto 0);
		dout:			out	std_logic_vector (dw-1 downto 0)
	);
end entity singleclock_dualport_ram_hswrp;

architecture rtl of singleclock_dualport_ram_hswrp is

	signal wstrobe_2_mem:	std_logic;
	signal rstrobe_2_mem:	std_logic;

begin

	L_WRITE_ACK_LOGIC:	entity work.hs_acknowledge_logic(rtl)
							generic map (imitated_hs_latency)
							port map (clk, rst, wstrobe, wstrobe_2_mem, rdy2wr);

	---------------------------------------------------------------------------------

	L_READ_ACK_LOGIC:	entity work.hs_acknowledge_logic(rtl)
							generic map (imitated_hs_latency)
							port map (clk, rst, rstrobe, rstrobe_2_mem, rdy2rd);
	
	---------------------------------------------------------------------------------

	L_RAM:	entity work.singleclock_dualport_ram(rtl)
				generic map (aw, dw, init, initfile_path, initfile_format)
				
				port map (
					clk			=> clk,
					waddr		=> waddr,
					raddr		=> raddr,
					wstrobe		=> wstrobe_2_mem,
					rstrobe		=> rstrobe_2_mem,
					din			=> din,
					dout		=> dout
				);

end architecture rtl;