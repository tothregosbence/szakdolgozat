library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.storage_pkg.all;

entity singleclock_tripleport_ram is
	generic (
		aw:					integer range 2 to 16	:= 2;
		dw:					integer range 2 to 128	:= 8;
		init:				integer					:= 0;
		initfile_path:		string					:= "C:/TMP/init.dat";
		initfile_format:	string					:= "HEX"
	);
	
	port (
		clk:			in	std_logic;
		waddr:			in	std_logic_vector (aw-1 downto 0);
		raddr_a:		in	std_logic_vector (aw-1 downto 0);
		raddr_b:		in	std_logic_vector (aw-1 downto 0);
		wstrobe:		in	std_logic;
		rstrobe_a:		in	std_logic;
		rstrobe_b:		in	std_logic;
		din:			in	std_logic_vector (dw-1 downto 0);
		dout_a:			out	std_logic_vector (dw-1 downto 0);
		dout_b:			out	std_logic_vector (dw-1 downto 0)
	);
end entity singleclock_tripleport_ram;

architecture rtl of singleclock_tripleport_ram is

	signal content: memory_content_t (0 to 2**aw-1)(dw-1 downto 0) := mem_init(init, initfile_path, initfile_format, aw, dw);

begin

	L_RAM: process ( clk )
	begin
		if ( rising_edge(clk) ) then
			if ( rstrobe_a = '1' ) then dout_a <= content(to_integer(unsigned(raddr_a))); end if;
			if ( rstrobe_b = '1' ) then dout_b <= content(to_integer(unsigned(raddr_b))); end if;
			if ( wstrobe = '1' ) then content(to_integer(unsigned(waddr))) <= din; end if;
		end if;
	end process;

end architecture rtl;