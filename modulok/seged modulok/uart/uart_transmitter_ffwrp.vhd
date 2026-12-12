library ieee;
use ieee.std_logic_1164.all;
---------------------------------------------------------------------------------------------------
-- UART transmitter with FIFO-based clock synchronizer wrapper
--
-- Source: Digitalis rendszerek modellezese es szintezise. Gyakorlati RTL-tervezes,
--         4.3.1. UART: 4-42. abra (glue logic), 4-43. abra (waveform),
--         4-44. abra (extension for the zero-latency FIFO).
--
-- The user pushes bytes into a dualclock_fifo_hswrp (write side: clk_fifo). The glue logic
-- (clk_core) pops them one by one and passes them to the uart_transmitter:
--   G1:              uart_ready and not ff_empty
--   transaction_on:  set by G1, cleared by uart_ready_rising (M1/M2, the clear wins)
--   ff_pop:          rising edge of transaction_on
--   TRANSM.request:  rising edge of ff_rdy2pop, or ff_pop_df0 and ff_rdy2pop (4-44. abra)
-- The book does not list the generics of the wrapper; they are the generics of the
-- instantiated uart_transmitter and dualclock_fifo_hswrp.
---------------------------------------------------------------------------------------------------
entity uart_transmitter_ffwrp is
	generic (
		bit_delay_counter_max:	integer;
		frame_size:				integer;
		parity:					integer;						-- 0: no parity; 1: even; 2: odd
		fifo_aw:				integer range 2 to 16;			-- FIFO depth = 2**fifo_aw
		imitated_hs_latency:	integer range 0 to 100
	);

	port (
		clk_core:		in	std_logic;
		rst_core:		in	std_logic;
		clk_fifo:		in	std_logic;
		rst_fifo:		in	std_logic;

		-- FIFO push interface (clk_fifo)
		data_2_fifo:	in	std_logic_vector (frame_size-1 downto 0);
		push_fifo:		in	std_logic;
		fifo_full:		out	std_logic;
		fifo_rdy2push:	out	std_logic;

		-- UART interface
		tx:				out	std_logic
	);
end entity uart_transmitter_ffwrp;
---------------------------------------------------------------------------------------------------
architecture rtl of uart_transmitter_ffwrp is

	-- SystemVerilog UART core (uart_transmitter.sv)
	component uart_transmitter is
		generic (
			bit_delay_counter_max:	integer;
			frame_size:				integer;
			parity:					integer
		);

		port (
			clk:			in	std_logic;
			rst:			in	std_logic;
			request:		in	std_logic;
			ready:			out	std_logic;
			data_2_send:	in	std_logic_vector (frame_size-1 downto 0);
			tx:				out	std_logic
		);
	end component;

	signal ff_empty:			std_logic;
	signal ff_pop:				std_logic;
	signal ff_rdy2pop:			std_logic;
	signal ff_dout:				std_logic_vector (frame_size-1 downto 0);

	signal uart_ready:			std_logic;
	signal uart_ready_df0:		std_logic;
	signal uart_ready_rising:	std_logic;
	signal uart_request:		std_logic;

	signal transaction_on:		std_logic;
	signal transaction_on_df0:	std_logic;
	signal ff_rdy2pop_df0:		std_logic;
	signal ff_rdy2pop_rising:	std_logic;
	signal ff_pop_df0:			std_logic;

begin

	L_FIFO:	entity work.dualclock_fifo_hswrp(rtl)
				generic map (
					aw						=> fifo_aw,
					dw						=> frame_size,
					imitated_hs_latency		=> imitated_hs_latency
				)

				port map (
					wclk			=> clk_fifo,
					wrst			=> rst_fifo,
					push			=> push_fifo,
					rdy2push		=> fifo_rdy2push,
					full			=> fifo_full,
					din				=> data_2_fifo,
					free_space_wclk	=> open,
					rclk			=> clk_core,
					rrst			=> rst_core,
					pop				=> ff_pop,
					rdy2pop			=> ff_rdy2pop,
					empty			=> ff_empty,
					dout			=> ff_dout,
					free_space_rclk	=> open
				);

	--------------------------------------------------------
	-- 4-42. abra: glue logic between the FIFO and the transmitter
	--------------------------------------------------------

	L_GLUE_LOGIC: process ( clk_core, rst_core ) begin
		if ( rst_core = '1' ) then
			uart_ready_df0 <= '1';										-- ap
			transaction_on <= '0';										-- ar
			transaction_on_df0 <= '0';									-- ar
			ff_rdy2pop_df0 <= '1';										-- ap
		elsif ( rising_edge(clk_core) ) then

			uart_ready_df0 <= uart_ready;

			if ( uart_ready_rising = '1' ) then							-- M1
				transaction_on <= '0';
			elsif ( uart_ready = '1' and ff_empty = '0' ) then			-- M2, G1
				transaction_on <= '1';
			end if;

			transaction_on_df0 <= transaction_on;
			ff_rdy2pop_df0 <= ff_rdy2pop;

		end if;
	end process;

	uart_ready_rising <= uart_ready and not uart_ready_df0;
	ff_pop <= transaction_on and not transaction_on_df0;
	ff_rdy2pop_rising <= ff_rdy2pop and not ff_rdy2pop_df0;				-- G2

	--------------------------------------------------------
	-- 4-44. abra: extension for the zero-latency FIFO
	--------------------------------------------------------

	L_GLUE_LOGIC_EXTENSION: process ( clk_core, rst_core ) begin
		if ( rst_core = '1' ) then ff_pop_df0 <= '0';
		elsif ( rising_edge(clk_core) ) then ff_pop_df0 <= ff_pop;
		end if;
	end process;

	uart_request <= ff_rdy2pop_rising or (ff_pop_df0 and ff_rdy2pop);

	--------------------------------------------------------

	L_TRANSMITTER:	uart_transmitter
						generic map (
							bit_delay_counter_max	=> bit_delay_counter_max,
							frame_size				=> frame_size,
							parity					=> parity
						)

						port map (
							clk				=> clk_core,
							rst				=> rst_core,
							request			=> uart_request,
							ready			=> uart_ready,
							data_2_send		=> ff_dout,
							tx				=> tx
						);

end architecture rtl;
---------------------------------------------------------------------------------------------------
