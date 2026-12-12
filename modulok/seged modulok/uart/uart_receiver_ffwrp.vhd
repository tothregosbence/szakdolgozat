library ieee;
use ieee.std_logic_1164.all;
---------------------------------------------------------------------------------------------------
-- UART receiver with FIFO-based clock synchronizer wrapper
--
-- Source: Digitalis rendszerek modellezese es szintezise. Gyakorlati RTL-tervezes,
--         4.3.1. UART: 4-45. abra (receiver + FIFO), 4-46. abra (error flags).
--
-- The uart_receiver (clk_core, new_data_ack tied high) pushes every received frame into a
-- dualclock_fifo_hswrp, the user pops them on clk_fifo. The AND gate in front of the push input
-- drops the frame if the FIFO is full or not ready, or the frame has a parity error.
-- The two error events are stored in perror_flag / lframe_flag (clk_core), and reach the
-- parity_error / lost_frame outputs through double-flops on clk_admin. clear_error_flags is
-- synchronized to clk_core with a double-flop as well.
-- The book does not list the generics of the wrapper; they are the generics of the
-- instantiated uart_receiver and dualclock_fifo_hswrp.
---------------------------------------------------------------------------------------------------
entity uart_receiver_ffwrp is
	generic (
		bit_delay_counter_max:	integer;
		frame_size:				integer;
		parity:					integer;						-- 0: no parity; 1: even; 2: odd
		fifo_aw:				integer range 2 to 16;			-- FIFO depth = 2**fifo_aw
		imitated_hs_latency:	integer range 0 to 100
	);

	port (
		clk_core:			in	std_logic;
		rst_core:			in	std_logic;
		clk_fifo:			in	std_logic;
		rst_fifo:			in	std_logic;
		clk_admin:			in	std_logic;
		rst_admin:			in	std_logic;

		-- UART interface
		rx:					in	std_logic;

		-- FIFO pop interface (clk_fifo)
		fifo_empty:			out	std_logic;
		pop_fifo:			in	std_logic;
		fifo_rdy2pop:		out	std_logic;
		data_from_fifo:		out	std_logic_vector (frame_size-1 downto 0);

		-- Error flags (clk_admin)
		parity_error:		out	std_logic;
		lost_frame:			out	std_logic;
		clear_error_flags:	in	std_logic
	);
end entity uart_receiver_ffwrp;
---------------------------------------------------------------------------------------------------
architecture rtl of uart_receiver_ffwrp is

	-- SystemVerilog UART core (uart_receiver.sv)
	component uart_receiver is
		generic (
			bit_delay_counter_max:	integer;
			frame_size:				integer;
			parity:					integer
		);

		port (
			clk:					in	std_logic;
			rst:					in	std_logic;
			rx:						in	std_logic;
			new_data_received:		out	std_logic;
			new_data_ack:			in	std_logic;
			data_from_transmitter:	out	std_logic_vector (frame_size-1 downto 0);
			parity_error:			out	std_logic
		);
	end component;

	signal uart_new_data_rec:		std_logic;
	signal uart_perror:				std_logic;
	signal uart_data:				std_logic_vector (frame_size-1 downto 0);

	signal ff_full:					std_logic;
	signal ff_rdy2push:				std_logic;
	signal ff_push:					std_logic;

	signal uart_perror_df0:			std_logic;
	signal perror_rising:			std_logic;
	signal lframe_event:			std_logic;
	signal perror_flag:				std_logic;
	signal lframe_flag:				std_logic;
	signal clear_error_flags_df0:	std_logic;
	signal clear_error_flags_df1:	std_logic;
	signal perror_flag_df0:			std_logic;
	signal lframe_flag_df0:			std_logic;

begin

	L_RECEIVER:	uart_receiver
					generic map (
						bit_delay_counter_max	=> bit_delay_counter_max,
						frame_size				=> frame_size,
						parity					=> parity
					)

					port map (
						clk						=> clk_core,
						rst						=> rst_core,
						rx						=> rx,
						new_data_received		=> uart_new_data_rec,
						new_data_ack			=> '1',
						data_from_transmitter	=> uart_data,
						parity_error			=> uart_perror
					);

	--------------------------------------------------------
	-- 4-45. abra: the AND gate protects the push interface of the FIFO
	--------------------------------------------------------

	ff_push <= uart_new_data_rec and ff_rdy2push and not ff_full and not uart_perror;

	L_FIFO:	entity work.dualclock_fifo_hswrp(rtl)
				generic map (
					aw						=> fifo_aw,
					dw						=> frame_size,
					imitated_hs_latency		=> imitated_hs_latency
				)

				port map (
					wclk			=> clk_core,
					wrst			=> rst_core,
					push			=> ff_push,
					rdy2push		=> ff_rdy2push,
					full			=> ff_full,
					din				=> uart_data,
					free_space_wclk	=> open,
					rclk			=> clk_fifo,
					rrst			=> rst_fifo,
					pop				=> pop_fifo,
					rdy2pop			=> fifo_rdy2pop,
					empty			=> fifo_empty,
					dout			=> data_from_fifo,
					free_space_rclk	=> open
				);

	--------------------------------------------------------
	-- 4-46. abra: error flags
	--------------------------------------------------------

	L_ERROR_FLAGS: process ( clk_core, rst_core ) begin
		if ( rst_core = '1' ) then
			uart_perror_df0 <= '0';
			perror_flag <= '0';
			lframe_flag <= '0';
			clear_error_flags_df0 <= '0';
			clear_error_flags_df1 <= '0';
		elsif ( rising_edge(clk_core) ) then

			uart_perror_df0 <= uart_perror;

			if ( clear_error_flags_df1 = '1' ) then
				perror_flag <= '0';
			elsif ( perror_rising = '1' ) then
				perror_flag <= '1';
			end if;

			if ( clear_error_flags_df1 = '1' ) then
				lframe_flag <= '0';
			elsif ( lframe_event = '1' ) then
				lframe_flag <= '1';
			end if;

			clear_error_flags_df0 <= clear_error_flags;
			clear_error_flags_df1 <= clear_error_flags_df0;

		end if;
	end process;

	perror_rising <= uart_perror and not uart_perror_df0;
	lframe_event <= uart_new_data_rec and ((not ff_rdy2push) or ff_full);		-- G2, G1

	L_ERROR_FLAGS_SYNC: process ( clk_admin, rst_admin ) begin
		if ( rst_admin = '1' ) then
			perror_flag_df0 <= '0';
			parity_error <= '0';
			lframe_flag_df0 <= '0';
			lost_frame <= '0';
		elsif ( rising_edge(clk_admin) ) then
			perror_flag_df0 <= perror_flag;
			parity_error <= perror_flag_df0;
			lframe_flag_df0 <= lframe_flag;
			lost_frame <= lframe_flag_df0;
		end if;
	end process;

end architecture rtl;
---------------------------------------------------------------------------------------------------
