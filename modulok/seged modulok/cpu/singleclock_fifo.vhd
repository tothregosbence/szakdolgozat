library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.storage_pkg.all;
---------------------------------------------------------------------------------------------------
entity singleclock_fifo is
	generic (
		aw:					integer range 3 to 16	:= 8;
		dw:					integer range 4 to 128	:= 8;
		init:				integer					:= 0;
		initfile_path:		string					:= "C:/TMP/init.dat";
		initfile_format:	string					:= "HEX"
	);
	
	port (
		clk:		in	std_logic;
		rst:		in	std_logic;
		empty:		buffer	std_logic;
		pop:		in	std_logic;
		dout:		out	std_logic_vector (dw-1 downto 0);
		full:		buffer	std_logic;
		push:		in	std_logic;
		din:		in	std_logic_vector (dw-1 downto 0);
		free_space:	out	std_logic_vector (aw downto 0)
	);
end entity singleclock_fifo;
---------------------------------------------------------------------------------------------------
architecture rtl of singleclock_fifo is

  signal content: memory_content_t (0 to 2**aw-1)(dw-1 downto 0) := mem_init(init, initfile_path, initfile_format, aw, dw);

begin

	process ( clk, rst )
		variable read_pointer:	unsigned (aw-1 downto 0);
		variable write_pointer:	unsigned (aw-1 downto 0);
		variable v_free_space:	integer range 0 to 2**aw;
	begin

		if ( rst = '1' ) then
			read_pointer := (others => '0');
			write_pointer := (others => '0');
			empty <= '1';
			full <= '0';
			dout <= (others => '0');
			free_space <= std_logic_vector(to_unsigned(2**aw, aw+1));
			v_free_space := 2**aw;
		elsif ( rising_edge(clk) ) then
		  
			if ( push = '1' and full /= '1' ) then
				content(to_integer(write_pointer)) <= din;
				write_pointer := write_pointer + 1;
				v_free_space := v_free_space - 1;
				if ( write_pointer = read_pointer ) then
					full <= '1';
				else full <= '0';
				end if;
				empty <= '0';
			end if;
		  
			if ( pop = '1' and empty /= '1' ) then
				dout <= content(to_integer(read_pointer));
				read_pointer := read_pointer + 1;
				v_free_space := v_free_space + 1;
				if ( write_pointer = read_pointer ) then
					empty <= '1';
				else empty <= '0';
				end if;
				full <= '0';
			end if;
			
			free_space <= std_logic_vector(to_unsigned(v_free_space, aw+1));
		  
		end if;

	end process;
  
end architecture rtl;
---------------------------------------------------------------------------------------------------