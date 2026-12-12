library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity crc_chunk_feed_wrp is
	generic (
		code_size:					integer range 4 to 32;
		generator_polynomial:		std_logic_vector (31 downto 0);
		chunk_size:					integer range 1 to 32
	);
	
	port (
		clk:					in	std_logic;
		rst:					in	std_logic;
		request:				in	std_logic;
		ready:					out	std_logic;
		chunk_in:				in	std_logic_vector (chunk_size-1 downto 0);
		reset_lfsr:				in	std_logic;
		last_chunk:				in	std_logic;
		checksum:				out	std_logic_vector (code_size-1 downto 0)
	);
end entity crc_chunk_feed_wrp;

architecture rtl of crc_chunk_feed_wrp is

	signal request_df0:				std_logic;
	signal request_rising:			std_logic;
	signal bit_counter:				integer range 0 to chunk_size-1+code_size+1;
	signal ena_lfsr:				std_logic;
	signal crc_serial_in:			std_logic;

begin

	L_REQUEST_RISING_EDGE_DETECTOR: process ( clk, rst ) begin
		if ( rst = '1' ) then
			request_df0 <= '0';
			ready <= '1';
		elsif ( rising_edge(clk) ) then
			request_df0 <= request;
			
			if ( request_rising = '1' ) then
				ready <= '0';
			elsif ( bit_counter = 0 ) then
				ready <= '1';
			end if;
			
		end if;
	end process;
	
	-- step 1
	-- request_rising <= request and not request_df0;
	-- step 3
	request_rising <= request and not request_df0 and not reset_lfsr;
	
	----------------------------------------------------------------------------------------------
	
	L_BIT_COUNTER: process ( clk, rst ) begin
		if ( rst = '1' ) then
			bit_counter <= 0;
		elsif ( rising_edge(clk) ) then
			
			if ( request_rising = '1' ) then
			
				-- step 1
				-- bit_counter <= chunk_size-1;
				
				-- step 2
				if ( last_chunk = '0' ) then
					bit_counter <= chunk_size-1;
				else
					bit_counter <= chunk_size+code_size;		-- A ...+code_size+1 kifejezés plusz code_size db iterációt
				end if;											-- eredményez. Ez annak felel meg, hogy az üzenetet
																-- képviselő polinom végére befűzünk egy olyan polinomot,
			elsif ( bit_counter > 0 ) then						-- aminek a fokszáma a generátor-polinom fokszámánál eggyel kisebb.
				bit_counter <= bit_counter - 1;					-- Így már tudjuk, hogy az üzenet végén hol érjük el azt a pontot,
			end if;												-- ahol a maradékként kapott polinom már nem osztható a
																-- generátor-polinommal.
		end if;
	end process;
	
	----------------------------------------------------------------------------------------------
	
	ena_lfsr <= not ready;
	
	-- step 1
	-- crc_serial_in <=	chunk_in(bit_counter);
						
	-- step 2
	crc_serial_in <=	chunk_in(bit_counter) when last_chunk = '0' else
						chunk_in(bit_counter-(code_size+1)) when bit_counter > code_size else
						'0';

	L_CRC:	entity work.crc(rtl)
				generic map (
					code_size				=> code_size,
					generator_polynomial	=> generator_polynomial
				)
				
				port map (
					clk				=> clk,
					rst				=> rst,
					
					-- step 1
					-- ena_lfsr		=> ena_lfsr,
					
					-- step 3
					ena_lfsr		=> ena_lfsr or reset_lfsr,
					
					-- step 1
					-- reset_lfsr		=> '0',
					
					-- step 3
					reset_lfsr		=> request and reset_lfsr,
					
					serial_in		=> crc_serial_in,
					checksum		=> checksum
				);

end architecture rtl;