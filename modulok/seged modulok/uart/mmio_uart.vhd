library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
---------------------------------------------------------------------------------------------------
-- MMIO UART peripheral
--
-- Source: Digitalis rendszerek modellezese es szintezise. Gyakorlati RTL-tervezes,
--         2.8.1. UART-vezerlo: 2-100. abra (structure), 2-10. tablazat (address map),
--         2-101. / 2-102. abra (MMIO adapter FSM), 2-76. abra (interrupt request logic).
--
-- As in the book, the FIFO-based CDC wrappers of the UART cores are instantiated
-- (uart_receiver_ffwrp: 4-45. / 4-46. abra, uart_transmitter_ffwrp: 4-42. / 4-44. abra),
-- and every clock and reset input of the wrappers is driven by clk / rst.
-- The generics of the wrappers are generics of the peripheral as well. The book does not
-- give them names: the FIFO sizes are rxfifo_aw / txfifo_aw, the latency of the handshake
-- logic of both FIFOs is imitated_hs_latency.
--
-- Address map (2-10. tablazat):
--   address_rxtx_data          RW  write: data_from_cpu(frame_size-1 downto 0) is pushed into the TX FIFO
--                                  read : one entry is popped from the RX FIFO
--   address_status             R   [0] parity error
--                                  [1] lost frame (a frame arrived while the RX FIFO could not store it)
--                                  [2] RX FIFO empty
--                                  [3] TX FIFO full
--   address_clear_error_flags  W   any write clears status [0] and [1]
--
-- As in the book, the FIFO flags are not checked on rxtx_data accesses; the program has to read
-- address_status first.
--
-- Interrupt (2-100. abra): a request is generated on the rising edge of
-- (parity_error or lost_frame or not rxfifo_empty), that is when a frame is written into the
-- empty RX FIFO or the receiver reports an error. intr_rqst is held until the rising edge of
-- intr_ack (2-76. abra). With generate_intr = 0 the interrupt logic is optimized away.
---------------------------------------------------------------------------------------------------
entity mmio_uart is
	generic (
		bit_delay_counter_max:			integer range 20 to 100000;			-- clk cycles per bit - 1 (434: 115200 baud @ 50 MHz)
		frame_size:						integer range 5 to 16		:= 8;
		parity:							integer range 0 to 2		:= 0;	-- 0: no parity; 1: even; 2: odd
		rxfifo_aw:						integer range 2 to 16		:= 4;	-- RX FIFO depth = 2**rxfifo_aw
		txfifo_aw:						integer range 2 to 16		:= 4;	-- TX FIFO depth = 2**txfifo_aw
		imitated_hs_latency:			integer range 0 to 100		:= 1;	-- handshake latency of the FIFOs
		generate_intr:					integer range 0 to 1		:= 1;
		address_rxtx_data:				integer range 0 to 65535;			-- RW
		address_status:					integer range 0 to 65535;			-- R
		address_clear_error_flags:		integer range 0 to 65535			-- W
	);

	port (
		clk:							in	std_logic;
		rst:							in	std_logic;

		-- UART interface
		rx:								in	std_logic;
		tx:								out	std_logic;

		-- INTR master interface
		intr_rqst:						out	std_logic;
		intr_ack:						in	std_logic;

		-- MMIO slave interface
		read_strobe_from_cpu:			in	std_logic;
		write_strobe_from_cpu:			in	std_logic;
		ready_2_cpu:					out	std_logic;
		address_from_cpu:				in	std_logic_vector (15 downto 0);
		data_from_cpu:					in	std_logic_vector (15 downto 0);
		data_2_cpu:						out	std_logic_vector (15 downto 0)
	);
end entity mmio_uart;
---------------------------------------------------------------------------------------------------
architecture rtl of mmio_uart is

	-- Metastable filter resources
	signal write_strobe_from_cpu_df0:		std_logic;
	signal write_strobe_from_cpu_df1:		std_logic;
	signal read_strobe_from_cpu_df0:		std_logic;
	signal read_strobe_from_cpu_df1:		std_logic;

	-- MMIO adapter FSM
	type state_t is (
		idle,
		push_txfifo_1,
		pop_rxfifo_1, pop_rxfifo_2, pop_rxfifo_3,
		wait_for_deassert_strobes
	);
	signal state: state_t;

	signal cs:								std_logic;
	signal s_data_2_cpu:					std_logic_vector (15 downto 0);
	signal s_ready_2_cpu:					std_logic;

	-- RECEIVER [uart_receiver_ffwrp]
	signal rxfifo_empty:					std_logic;
	signal lost_frame:						std_logic;
	signal parity_error:					std_logic;
	signal clear_rec_error_flags:			std_logic;
	signal pop_rxfifo:						std_logic;
	signal rxfifo_rdy2pop:					std_logic;
	signal data_from_rxfifo:				std_logic_vector (frame_size-1 downto 0);

	-- TRANSMITTER [uart_transmitter_ffwrp]
	signal txfifo_full:						std_logic;
	signal push_txfifo:						std_logic;
	signal txfifo_rdy2push:					std_logic;
	signal data_2_txfifo:					std_logic_vector (frame_size-1 downto 0);

	-- Interrupt request logic
	signal intr_event:						std_logic;
	signal intr_event_df0:					std_logic;
	signal intr_pulse:						std_logic;
	signal intr_ack_df0:					std_logic;
	signal intr_ack_rising:					std_logic;

begin

	L_MMIO_SYNCHRONIZATION: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			write_strobe_from_cpu_df0 <= '0';
			write_strobe_from_cpu_df1 <= '0';
			read_strobe_from_cpu_df0 <= '0';
			read_strobe_from_cpu_df1 <= '0';
		elsif ( rising_edge(clk) ) then
			write_strobe_from_cpu_df0 <= write_strobe_from_cpu;
			write_strobe_from_cpu_df1 <= write_strobe_from_cpu_df0;
			read_strobe_from_cpu_df0 <= read_strobe_from_cpu;
			read_strobe_from_cpu_df1 <= read_strobe_from_cpu_df0;
		end if;
	end process;

	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------

	L_LOCAL_ADDRESS_DECODER: block
	begin
		cs <= '1' when (unsigned(address_from_cpu) = address_rxtx_data or
						unsigned(address_from_cpu) = address_status or
						unsigned(address_from_cpu) = address_clear_error_flags) else '0';
		ready_2_cpu <= s_ready_2_cpu when cs = '1' else '0';
		data_2_cpu <= s_data_2_cpu when cs = '1' else (others => '0');
	end block;

	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------

	-- 2-101. and 2-102. abra
	L_MMIO_ADAPTER_FSM: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			state <= idle;
			s_ready_2_cpu <= '0';
			s_data_2_cpu <= (others => '0');
			push_txfifo <= '0';
			data_2_txfifo <= (others => '0');
			pop_rxfifo <= '0';
			clear_rec_error_flags <= '0';
		elsif ( rising_edge(clk) ) then
			case state is
				when idle	=>	s_ready_2_cpu <= '1';

								-- Handle MMIO write requests...
								if ( write_strobe_from_cpu_df1 = '1' and cs = '1' ) then
									s_ready_2_cpu <= '0';

									if ( unsigned(address_from_cpu) = address_rxtx_data ) then state <= push_txfifo_1;
									elsif ( unsigned(address_from_cpu) = address_clear_error_flags ) then
										clear_rec_error_flags <= '1'; state <= wait_for_deassert_strobes;
									else state <= wait_for_deassert_strobes;
									end if;

								end if;

								-- Handle MMIO read requests...
								if ( read_strobe_from_cpu_df1 = '1' and cs = '1' ) then
									s_ready_2_cpu <= '0';

									if ( unsigned(address_from_cpu) = address_rxtx_data ) then state <= pop_rxfifo_1;
									elsif ( unsigned(address_from_cpu) = address_status ) then
										s_data_2_cpu(0) <= parity_error; s_data_2_cpu(1) <= lost_frame;
										s_data_2_cpu(2) <= rxfifo_empty; s_data_2_cpu(3) <= txfifo_full;
										s_data_2_cpu(15 downto 4) <= (others => '0');
										state <= wait_for_deassert_strobes;
									else state <= wait_for_deassert_strobes;
									end if;

								end if;

				----------------------------------------------------------------------------------------------

				when push_txfifo_1	=>	if ( txfifo_rdy2push = '1' ) then
											data_2_txfifo <= data_from_cpu(frame_size-1 downto 0);
											push_txfifo <= '1';
											state <= wait_for_deassert_strobes;
										end if;

				----------------------------------------------------------------------------------------------

				when pop_rxfifo_1	=>	pop_rxfifo <= '1'; state <= pop_rxfifo_2;

				when pop_rxfifo_2	=>	pop_rxfifo <= '0'; state <= pop_rxfifo_3;

				when pop_rxfifo_3	=>	if ( rxfifo_rdy2pop = '1' ) then
											s_data_2_cpu(frame_size-1 downto 0) <= data_from_rxfifo;
											s_data_2_cpu(15 downto frame_size) <= (others => '0');
											state <= wait_for_deassert_strobes;
										end if;

				----------------------------------------------------------------------------------------------

				when wait_for_deassert_strobes	=>	push_txfifo <= '0'; clear_rec_error_flags <= '0';
													if (
														read_strobe_from_cpu_df1 = '0' and
														write_strobe_from_cpu_df1 = '0'
													) then state <= idle;
													end if;

				----------------------------------------------------------------------------------------------

				when others	=>	null;
			end case;
		end if;
	end process;

	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------

	-- RECEIVER [uart_receiver_ffwrp]
	L_RECEIVER:	entity work.uart_receiver_ffwrp(rtl)
					generic map (
						bit_delay_counter_max	=> bit_delay_counter_max,
						frame_size				=> frame_size,
						parity					=> parity,
						fifo_aw					=> rxfifo_aw,
						imitated_hs_latency		=> imitated_hs_latency
					)

					port map (
						clk_core			=> clk,
						rst_core			=> rst,
						clk_fifo			=> clk,
						rst_fifo			=> rst,
						clk_admin			=> clk,
						rst_admin			=> rst,
						rx					=> rx,
						fifo_empty			=> rxfifo_empty,
						pop_fifo			=> pop_rxfifo,
						fifo_rdy2pop		=> rxfifo_rdy2pop,
						data_from_fifo		=> data_from_rxfifo,
						parity_error		=> parity_error,
						lost_frame			=> lost_frame,
						clear_error_flags	=> clear_rec_error_flags
					);

	-- TRANSMITTER [uart_transmitter_ffwrp]
	L_TRANSMITTER:	entity work.uart_transmitter_ffwrp(rtl)
						generic map (
							bit_delay_counter_max	=> bit_delay_counter_max,
							frame_size				=> frame_size,
							parity					=> parity,
							fifo_aw					=> txfifo_aw,
							imitated_hs_latency		=> imitated_hs_latency
						)

						port map (
							clk_core		=> clk,
							rst_core		=> rst,
							clk_fifo		=> clk,
							rst_fifo		=> rst,
							data_2_fifo		=> data_2_txfifo,
							push_fifo		=> push_txfifo,
							fifo_full		=> txfifo_full,
							fifo_rdy2push	=> txfifo_rdy2push,
							tx				=> tx
						);

	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------

	-- 2-100. abra: interrupt event detector
	intr_event <= (parity_error or lost_frame or not rxfifo_empty) when generate_intr = 1 else '0';

	L_INTR_EVENT_DETECTOR: process ( clk, rst ) begin
		if ( rst = '1' ) then intr_event_df0 <= '0';
		elsif ( rising_edge(clk) ) then intr_event_df0 <= intr_event;
		end if;
	end process;

	intr_pulse <= intr_event and not intr_event_df0;

	-- 2-76. abra: interrupt request generation
	L_INTR_GENERATION: process ( clk, rst ) begin
		if ( rst = '1' ) then
			intr_ack_df0 <= '0'; intr_rqst <= '0';
		elsif ( rising_edge(clk) ) then

			intr_ack_df0 <= intr_ack;

			if ( intr_ack_rising = '1' ) then
				intr_rqst <= '0';
			elsif ( intr_pulse = '1' ) then
				intr_rqst <= '1';
			end if;

		end if;
	end process;
	intr_ack_rising <= intr_ack and not intr_ack_df0;

end architecture rtl;
---------------------------------------------------------------------------------------------------
