library ieee;
use ieee.std_logic_1164.all;

entity crc is
	generic (
		code_size:					integer range 4 to 32;
		generator_polynomial:		std_logic_vector (31 downto 0)
	);
	
	port (
		clk:					in	std_logic;
		rst:					in	std_logic;
		ena_lfsr:				in	std_logic;
		reset_lfsr:				in	std_logic;
		serial_in:				in	std_logic;
		checksum:				out	std_logic_vector (code_size-1 downto 0)
	);
end entity crc;

architecture rtl of crc is

	signal lfsr:			std_logic_vector (code_size downto 0);

begin

	L_MAIN: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			lfsr <= (others => '0');
		elsif ( rising_edge(clk) ) then
			
			if ( ena_lfsr = '1' ) then
				
				if ( reset_lfsr = '1' ) then
					lfsr <= (others => '0');
				else
					
					lfsr(0) <= serial_in;
					
					for i in 1 to code_size loop
						if ( lfsr(code_size) = '1' ) then
							lfsr(i) <= generator_polynomial(i-1) xor lfsr(i-1);
						else
							lfsr(i) <= lfsr(i-1);
						end if;
					end loop;
					
				end if;
				
			end if;
		
		end if;
	end process;
	
	checksum <= lfsr(code_size downto 1);

end architecture rtl;