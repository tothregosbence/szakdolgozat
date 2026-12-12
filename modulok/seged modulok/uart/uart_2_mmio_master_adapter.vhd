library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_2_mmio_master_adapter is
	generic (
		bit_delay_counter_max:			integer range 20 to 100000;
		mmio_timeout_counter_max:		integer range 0 to 100000000
	);
	
	port (
		clk:						in	std_logic;
		rst:						in	std_logic;
			
		rx:							in	std_logic;
		tx:							out	std_logic;
		
		-- INTR master interface
		clk_intr_src:				in	std_logic;
		rst_intr_src:				in	std_logic;
		intr_rqst:					in	std_logic;
		intr_ack:					out	std_logic;
		
		-- MMIO master interface
		address_2_periph:			out	std_logic_vector (15 downto 0);
		data_2_periph:				out	std_logic_vector (15 downto 0);
		write_strobe:				out	std_logic;
		read_strobe:				out	std_logic;
        periph_ready:				in  std_logic;
		data_from_periph:			in	std_logic_vector (15 downto 0)
	);
end entity uart_2_mmio_master_adapter;

architecture rtl of uart_2_mmio_master_adapter is

	component uart_receiver is
		generic (
			bit_delay_counter_max: integer;
			frame_size:		integer;
			parity:			integer
		);
		
		port (
			clk:			in	std_logic;
			rst:			in	std_logic;
			rx:				in	std_logic;
			new_data_received:	out	std_logic;
			new_data_ack:		in	std_logic;
			data_from_transmitter:	out	std_logic_vector (frame_size-1 downto 0);
			parity_error:			out	std_logic
		);
	end component;
	
	component uart_transmitter is
		generic (
			bit_delay_counter_max: integer;
			frame_size:		integer;
			parity:			integer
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

	signal new_uart_data_received:			std_logic;
	signal data_from_uart:					std_logic_vector (7 downto 0);
	signal uart_transmitter_ready:			std_logic;

	signal intr_rqst_df0:					std_logic;
	signal intr_rqst_rising:				std_logic;
	signal intr_rqst_tgl:					std_logic;
	signal intr_rqst_tgl_df0:				std_logic;
	signal intr_rqst_tgl_df1:				std_logic;
	signal intr_rqst_tgl_df2:				std_logic;
	signal intr_rqst_tgl_pulse:				std_logic;
	signal intr_rqst_flag:					std_logic;
	signal clear_intr_rqst_flag_tgl:		std_logic;
	signal clear_intr_rqst_flag_tgl_df0:	std_logic;
	signal clear_intr_rqst_flag_tgl_df1:	std_logic;
	signal clear_intr_rqst_flag_tgl_df2:	std_logic;
	signal clear_intr_rqst_flag_tgl_pulse:	std_logic;
	signal clear_intr_rqst_flag:			std_logic;
	
	type state_t is (
		idle, intr_message,
		get_address_1, get_address_2, check_1, check_2,
		write_1, write_2, write_3, write_4, write_5,
		read_1, read_2, read_3,
		send_reply_1, send_reply_2, send_reply_3
	);
	signal state: state_t;
	signal rnw:								std_logic;
	signal mar:								std_logic_vector (15 downto 0);
	signal mdr:								std_logic_vector (15 downto 0);
	
	type reply_packet_t is array (0 to 3) of std_logic_vector (7 downto 0);		-- [0]:	- E0: reply to a write request
																				--		- E1: reply to a read request
																				--		- E2: interrupt received from slave
																				-- [1]:	error code:	- 0x00: no error
																				--					- 0x01: MMIO address error
																				--					- 0x02: non-responsive MMIO adapter FSM
																				--					- 0x03: MMIO transaction finishing timed out
																				-- [2]: if succesful read request then data [15:8], 0x00 otherwise
																				-- [3]: if succesful read request then data [7:0], 0x00 otherwise
	signal reply_packet: reply_packet_t;
	signal reply_byte_counter:				integer range 0 to 3;
	signal send_uart_frame:					std_logic;
	signal data_2_uart:						std_logic_vector (7 downto 0);
	signal mmio_timeout_counter:			integer range 0 to mmio_timeout_counter_max;

begin

	-----------------------------------------------------------------------------
	-----------------------------------------------------------------------------
	-----------------------------------------------------------------------------

	L_UART_RECEIVER:	uart_receiver
							generic map (
								bit_delay_counter_max	=> bit_delay_counter_max,
								frame_size				=> 8,
								parity					=> 0	-- no parity
							)
							
							port map (
								clk						=> clk,
								rst						=> rst,
								rx						=> rx,
								new_data_received		=> new_uart_data_received,
								new_data_ack			=> '1',
								data_from_transmitter	=> data_from_uart,
								parity_error			=> open
							);
							
	-----------------------------------------------------------------------------
	-----------------------------------------------------------------------------
	-----------------------------------------------------------------------------
	
	L_UART_TRANSMITTER:	uart_transmitter
							generic map (
								bit_delay_counter_max	=> bit_delay_counter_max,
								frame_size				=> 8,
								parity					=> 0	-- no parity
							)
							
							port map (
								clk					=> clk,
								rst					=> rst,
								request				=> send_uart_frame,
								ready				=> uart_transmitter_ready,
								data_2_send			=> data_2_uart,
								tx					=> tx
							);
	
	-----------------------------------------------------------------------------
	-----------------------------------------------------------------------------
	-----------------------------------------------------------------------------

	L_INTR_IF_SYNCHRONIZATION: block begin
		
		L_CLK_INTR_SRC:	process ( clk_intr_src, rst_intr_src )
		begin
			if ( rst_intr_src = '1' ) then
				intr_rqst_df0 <= '0';
				intr_rqst_tgl <= '0';
				clear_intr_rqst_flag_tgl_df0 <= '0';
				clear_intr_rqst_flag_tgl_df1 <= '0';
				clear_intr_rqst_flag_tgl_df2 <= '0';
				intr_ack <= '1';
			elsif ( rising_edge(clk_intr_src) ) then
				
				intr_rqst_df0 <= intr_rqst;
				
				if ( intr_rqst_rising = '1' ) then
					intr_rqst_tgl <= not intr_rqst_tgl;
				end if;
				
				clear_intr_rqst_flag_tgl_df0 <= clear_intr_rqst_flag_tgl;
				clear_intr_rqst_flag_tgl_df1 <= clear_intr_rqst_flag_tgl_df0;
				clear_intr_rqst_flag_tgl_df2 <= clear_intr_rqst_flag_tgl_df1;
				
				if ( intr_rqst_rising = '1' ) then
					intr_ack <= '0';
				elsif ( clear_intr_rqst_flag_tgl_pulse = '1' ) then
					intr_ack <= '1';
				end if;
				
			end if;
		end process;
		
		intr_rqst_rising <= intr_rqst and not intr_rqst_df0;
		clear_intr_rqst_flag_tgl_pulse <= clear_intr_rqst_flag_tgl_df2 xor clear_intr_rqst_flag_tgl_df1;
		
		---------------------------------------------------------
		
		L_CLK: process ( clk, rst )
		begin
			if ( rst = '1' ) then
				intr_rqst_tgl_df0 <= '0';
				intr_rqst_tgl_df1 <= '0';
				intr_rqst_tgl_df2 <= '0';
				intr_rqst_flag <= '0';
				clear_intr_rqst_flag_tgl <= '0';
			elsif ( rising_edge(clk) ) then
				intr_rqst_tgl_df0 <= intr_rqst_tgl;
				intr_rqst_tgl_df1 <= intr_rqst_tgl_df0;
				intr_rqst_tgl_df2 <= intr_rqst_tgl_df1;
				
				if ( clear_intr_rqst_flag = '1' ) then
					intr_rqst_flag <= '0';
				elsif ( intr_rqst_tgl_pulse = '1' ) then
					intr_rqst_flag <= '1';
				end if;
				
				if ( clear_intr_rqst_flag = '1' ) then
					clear_intr_rqst_flag_tgl <= not clear_intr_rqst_flag_tgl;
				end if;
				
			end if;
		end process;
		
		intr_rqst_tgl_pulse <= intr_rqst_tgl_df2 xor intr_rqst_tgl_df1;
		
	end block L_INTR_IF_SYNCHRONIZATION;
	
	------------------------------------------------------------------
	------------------------------------------------------------------
	------------------------------------------------------------------
	
	L_CTRL_FSM:	process ( clk, rst )
	begin
		if ( rst = '1' ) then
			state <= idle;
			clear_intr_rqst_flag <= '0';
			rnw <= '0';
			mar <= X"0000";
			mdr <= X"0000";
			address_2_periph <= X"0000";
			data_2_periph <= X"0000";
			read_strobe <= '0';
			write_strobe <= '0';
			send_uart_frame <= '0';
			data_2_uart <= X"00";
			reply_packet <= ( others => ( others => '0' ) );
			reply_byte_counter <= 0;
			mmio_timeout_counter <= 0;
		elsif ( rising_edge(clk) ) then
			case state is
				when idle	=>	if ( new_uart_data_received = '1' ) then
									rnw <= data_from_uart(0);
									state <= get_address_1;
								elsif ( intr_rqst_flag = '1' ) then
									clear_intr_rqst_flag <= '1';
									reply_packet(0) <= X"E2";
									reply_packet(1) <= X"00";
									reply_packet(2) <= X"00";
									reply_packet(3) <= X"00";
									state <= send_reply_1;
								end if;
								
				-----------------------------------------------------------------
								
				when get_address_1	=>	if ( new_uart_data_received = '1' ) then
											mar(15 downto 8) <= data_from_uart;
											state <= get_address_2;
										end if;
										
				when get_address_2	=>	if ( new_uart_data_received = '1' ) then
											mar(7 downto 0) <= data_from_uart;
											state <= check_1;
										end if;
										
				-----------------------------------------------------------------
				
				when check_1	=>	-- Check, whether the local address decoder of the MMIO slave is
									-- sensitive to the address received through the UART link.
									address_2_periph <= mar;
									state <= check_2;
									
				when check_2	=>	if ( periph_ready = '0' ) then
										
										-- The ready signal remained LOW, which means that the local address
										-- decoder of the MMIO slave did not recognize the address as its own.
										reply_packet(0) <= X"E" & "000" & rnw;
										reply_packet(1) <= X"01";
										reply_packet(2) <= X"00";
										reply_packet(3) <= X"00";
										state <= send_reply_1;
										
									else
										
										if ( rnw = '0' ) then state <= write_1;
										else state <= read_1;
										end if;
										
									end if;
				
				-----------------------------------------------------------------
				
				when write_1	=>	if ( new_uart_data_received = '1' ) then
										mdr(15 downto 8) <= data_from_uart;
										state <= write_2;
									end if;
									
				when write_2	=>	if ( new_uart_data_received = '1' ) then
										mdr(7 downto 0) <= data_from_uart;
										state <= write_3;
									end if;
									
				when write_3	=>	data_2_periph <= mdr;
									write_strobe <= '1';
									state <= write_4;
									
				when write_4	=>	if ( periph_ready = '0' ) then
										mmio_timeout_counter <= 0;
										write_strobe <= '0';
										state <= write_5;
									else
										
										if ( mmio_timeout_counter < mmio_timeout_counter_max ) then
											mmio_timeout_counter <= mmio_timeout_counter + 1;
										else
											-- The ready signal did not get LOW in time.
											-- The local address decoder of the MMIO slave recognized the address,
											-- however, the MMIO adapter FSM did not react to the write request.
											mmio_timeout_counter <= 0;
											reply_packet(0) <= X"E0";
											reply_packet(1) <= X"02";
											reply_packet(2) <= X"00";
											reply_packet(3) <= X"00";
											state <= send_reply_1;
										end if;
										
									end if;
									
				when write_5	=>	if ( periph_ready = '1' ) then
										mmio_timeout_counter <= 0;
										reply_packet(0) <= X"E0";
										reply_packet(1) <= X"00";
										reply_packet(2) <= X"00";
										reply_packet(3) <= X"00";
										state <= send_reply_1;
									else
										
										if ( mmio_timeout_counter < mmio_timeout_counter_max ) then
											mmio_timeout_counter <= mmio_timeout_counter + 1;
										else
											-- The ready signal did not get HIGH in time (the MMIO transaction did not finish in time).
											-- The local address decoder of the MMIO slave recognized the address,
											-- and the MMIO adapter FSM initiated the transaction,
											-- but the transaction did not finish in time.
											mmio_timeout_counter <= 0;
											reply_packet(0) <= X"E0";
											reply_packet(1) <= X"03";
											reply_packet(2) <= X"00";
											reply_packet(3) <= X"00";
											state <= send_reply_1;
										end if;
										
									end if;
				
				-----------------------------------------------------------------
				
				when read_1	=>	read_strobe <= '1';
								state <= read_2;
								
				when read_2	=>	if ( periph_ready = '0' ) then
									mmio_timeout_counter <= 0;
									read_strobe <= '0';
									state <= read_3;
								else
									
									if ( mmio_timeout_counter < mmio_timeout_counter_max ) then
										mmio_timeout_counter <= mmio_timeout_counter + 1;
									else
										-- The ready signal did not get LOW in time.
										-- The local address decoder of the MMIO slave recognized the address,
										-- however, the MMIO adapter FSM did not react to the write request.
										mmio_timeout_counter <= 0;
										reply_packet(0) <= X"E1";
										reply_packet(1) <= X"02";
										reply_packet(2) <= X"00";
										reply_packet(3) <= X"00";
										state <= send_reply_1;
									end if;
									
								end if;
								
				when read_3	=>	if ( periph_ready = '1' ) then
									mmio_timeout_counter <= 0;
									reply_packet(0) <= X"E1";
									reply_packet(1) <= X"00";
									reply_packet(2) <= data_from_periph(15 downto 8);
									reply_packet(3) <= data_from_periph(7 downto 0);
									state <= send_reply_1;
								else
									
									if ( mmio_timeout_counter < mmio_timeout_counter_max ) then
										mmio_timeout_counter <= mmio_timeout_counter + 1;
									else
										-- The ready signal did not get HIGH in time (the MMIO transaction did not finish in time).
										-- The local address decoder of the MMIO slave recognized the address,
										-- and the MMIO adapter FSM initiated the transaction,
										-- but the transaction did not finish in time.
										mmio_timeout_counter <= 0;
										reply_packet(0) <= X"E1";
										reply_packet(1) <= X"03";
										reply_packet(2) <= X"00";
										reply_packet(3) <= X"00";
										state <= send_reply_1;
									end if;
									
								end if;
				
				-----------------------------------------------------------------
				
				when send_reply_1	=>	clear_intr_rqst_flag <= '0';
				
										data_2_uart <= reply_packet(reply_byte_counter);
										send_uart_frame <= '1';
										state <= send_reply_2;
									
				when send_reply_2	=>	send_uart_frame <= '0';
										state <= send_reply_3;
										
				when send_reply_3	=>	if ( uart_transmitter_ready = '1' ) then
											if ( reply_byte_counter < 3 ) then
												reply_byte_counter <= reply_byte_counter + 1;
												state <= send_reply_1;
											else
												reply_byte_counter <= 0;
												state <= idle;
											end if;
										end if;
				
				-----------------------------------------------------------------
				
				when others	=>	null;
			end case;
		end if;
	end process;

end architecture rtl;