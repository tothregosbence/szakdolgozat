library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bootstrap is
	generic (
		bit_delay_counter_max:			integer range 20 to 100000;
		imem_address_width:				integer range 2 to 16;
		bootmem_address_width:			integer range 4 to 17
	);
	
	port (
		clk:							in	std_logic;
		rst:							in	std_logic;
		boot_mode:						in	std_logic_vector (1 downto 0);	-- 00: EXT ROM programming
																			-- 01: direct CPU IMEM programming
																			-- 10: boot from EXT ROM
																			-- 11: silent
		firmware_update_ok:				out	std_logic;
		firmware_update_failed:			out	std_logic;
		firmware_rx:					in	std_logic;
		cpu_firmware_reset:				out	std_logic;
		
		bootmem_ifa_error_flag:			in	std_logic;
		
		-- CPU's internal instruction memory interface
		imem_rdy2wr:					in	std_logic;
		imem_wstrobe:					out	std_logic;
		imem_waddr:						out	std_logic_vector (imem_address_width-1 downto 0);
		imem_din:						out	std_logic_vector (15 downto 0);
		
		-- Byte-accessable external memory
		bootmem_rdy2wr:					in	std_logic;
		bootmem_wstrobe:				out	std_logic;
		bootmem_waddr:					buffer	std_logic_vector (bootmem_address_width-1 downto 0);
		bootmem_din:					out	std_logic_vector (7 downto 0);
		bootmem_rdy2rd:					in	std_logic;
		bootmem_rstrobe:				out	std_logic;
		bootmem_raddr:					out	std_logic_vector (bootmem_address_width-1 downto 0);
		bootmem_dout:					in	std_logic_vector (7 downto 0)
	);
end entity bootstrap;

architecture rtl of bootstrap is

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
	
	-- UART receiver outputs
	signal ut_new_data_received:				std_logic;
	signal ut_data_from_transmitter:			std_logic_vector (7 downto 0);
	signal ut_parity_error:						std_logic;
	
	-- Packet decoder outputs
	type state_dec_t is (
		idle, check_data, push_iff_1, push_iff_2, end_of_packet, error
	);
	signal state_dec: state_dec_t;
	
	signal push_iff:							std_logic;
	signal data_2_iff:							std_logic_vector (7 downto 0);
	signal esc_received_flag:					std_logic;
	signal no_7es:								integer range 0 to 3;
	signal packet_decode_done:					std_logic;
	signal dec_parity_error:					std_logic;
				
	-- Instruction FIFO outputs			
	signal iff_empty:							std_logic;
	signal data_from_iff:						std_logic_vector (7 downto 0);
	signal iff_full:							std_logic;
	
	-- Main CTRL FSM outputs
	type state_main_t is (
		read_boot_mode,
		boot_1, boot_2, boot_3, boot_4, boot_5, boot_6, boot_7, boot_8, boot_9, boot_10, boot_11, boot_12, boot_13, boot_done,
		pop_fifo,
		get_fifo_data_1, get_fifo_data_2, check_cs,
		write_instruction_imem_1, write_instruction_imem_2,
		write_instruction_bootmem_1, write_instruction_bootmem_2, write_instruction_bootmem_3, write_instruction_bootmem_4, write_instruction_bootmem_5, write_instruction_bootmem_6, write_instruction_bootmem_7, write_instruction_bootmem_8,
		calculate_crc_for_storing_1, calculate_crc_for_storing_2, calculate_crc_for_checking_1, calculate_crc_for_checking_2, calculate_crc_for_checking_3,
		pop_done_1, pop_done_2, pop_done_3,
		write_metadata_into_rom_1, write_metadata_into_rom_2, write_metadata_into_rom_3, write_metadata_into_rom_4, write_metadata_into_rom_5, rom_write_done,
		write_byte_bootmem_1, write_byte_bootmem_2, write_byte_bootmem_3, write_byte_bootmem_4,
		read_byte_bootmem_1, read_byte_bootmem_2, read_byte_bootmem_3, read_byte_bootmem_4,
		error
	);
	signal state_main: state_main_t;
	signal return_state_main: state_main_t;
	
	signal pop_iff:								std_logic;
	signal byte_counter:						integer range 0 to 2;
	signal local_cs:							std_logic_vector (7 downto 0);
	signal recent_instr:						std_logic_vector (15 downto 0);
	signal instr_counter:						integer range 0 to 2**imem_address_width;
	signal main_cs_error:						std_logic;
	signal main_too_many_instructions_error:	std_logic;
	signal main_bootmem_error:					std_logic;
	signal mar:									std_logic_vector (bootmem_address_width-1 downto 0);
	signal mdr:									std_logic_vector (15 downto 0);
	signal no_instructions:						unsigned (23 downto 0);
	signal main_no_instructions_cs_error:		std_logic;
	signal main_crc_error:						std_logic;
	signal request_crc:							std_logic;
	signal chunk_2_crc:							std_logic_vector (15 downto 0);
	signal last_chunk_crc:						std_logic;
	
	-- CRC outputs
	signal crc_ready:							std_logic;
	signal crc_checksum:						std_logic_vector (7 downto 0);

begin

	L_UART_RECEIVER: uart_receiver
						generic map (
							bit_delay_counter_max	=> bit_delay_counter_max,
							frame_size				=> 8,
							parity					=> 2	-- odd
						)
						
						port map (
							clk						=> clk,
							rst						=> rst,
							rx						=> firmware_rx,
							new_data_received		=> ut_new_data_received,
							new_data_ack			=> '1',
							data_from_transmitter	=> ut_data_from_transmitter,
							parity_error			=> ut_parity_error
						);
	
	-------------------------------------------------
	-------------------------------------------------
	-------------------------------------------------

	L_PACKET_DECODER_FSM: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			state_dec <= idle;
			push_iff <= '0';
			data_2_iff <= (others => '0');
			esc_received_flag <= '0';
			no_7es <= 0;
			packet_decode_done <= '0';
			dec_parity_error <= '0';
		elsif ( rising_edge(clk) ) then
			case state_dec is
				when idle	=>	if ( ut_new_data_received = '1' ) then
									
									if ( ut_parity_error = '0' ) then
										state_dec <= check_data;
									else
										dec_parity_error <= '1';
										state_dec <= error;
									end if;
									
								end if;
								
				when check_data	=>	if ( esc_received_flag = '0' ) then
										
										if ( ut_data_from_transmitter = X"7E" ) then
											
											if ( no_7es < 1 ) then
												no_7es <= no_7es + 1;
												state_dec <= idle;
											else
												no_7es <= 0;
												state_dec <= end_of_packet;
											end if;
											
										elsif ( ut_data_from_transmitter = X"7D" ) then
											esc_received_flag <= '1';
											state_dec <= idle;
										else
											data_2_iff <= ut_data_from_transmitter;
											state_dec <= push_iff_1;
										end if;
										
									else
										esc_received_flag <= '0';
										data_2_iff <= X"20" xor ut_data_from_transmitter;
										state_dec <= push_iff_1;
									end if;
									
				when push_iff_1	=>	if ( iff_full = '0' ) then
										push_iff <= '1';
										state_dec <= push_iff_2;
									end if;
									
				when push_iff_2	=>	push_iff <= '0';
									state_dec <= idle;
									
				when end_of_packet	=>	packet_decode_done <= '1';
				
				when error	=>	null;
				when others	=>	null;
			end case;
		end if;
	end process;
	
	-------------------------------------------------
	-------------------------------------------------
	-------------------------------------------------
	
	L_INSTRUCTION_FIFO:	entity work.singleclock_fifo(rtl)
							generic map (
								aw					=> 4,
								dw					=> 8,
								init				=> 0,
								initfile_path		=> "",
								initfile_format		=> "HEX"
							)
							
							port map (
								clk			=> clk,
								rst			=> rst,
								empty		=> iff_empty,
								pop			=> pop_iff,
								dout		=> data_from_iff,
								full		=> iff_full,
								push		=> push_iff,
								din			=> data_2_iff,
								free_space	=> open
							);
						
	-------------------------------------------------
	-------------------------------------------------
	-------------------------------------------------
	
	L_MAIN_CTRL_FSM: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			state_main <= read_boot_mode;
			return_state_main <= boot_2;
			pop_iff <= '0';
			byte_counter <= 0;
			instr_counter <= 0;
			local_cs <= X"00";
			recent_instr <= X"0000";
			firmware_update_ok <= '0';
			cpu_firmware_reset <= '1';
			imem_wstrobe <= '0';
			imem_waddr <= (others => '0');
			imem_din <= (others => '0');
			bootmem_rstrobe <= '0';
			bootmem_raddr <= (others => '0');
			bootmem_wstrobe <= '0';
			bootmem_waddr <= (others => '0');
			bootmem_din <= (others => '0');
			main_cs_error <= '0';
			main_too_many_instructions_error <= '0';
			mar <= (others => '0');
			mdr <= (others => '0');
			no_instructions <= (others => '0');
			main_no_instructions_cs_error <= '0';
			main_crc_error <= '0';
			main_bootmem_error <= '0';
			request_crc <= '0';
			chunk_2_crc <= (others => '0');
			last_chunk_crc <= '0';
		elsif ( rising_edge(clk) ) then
			case state_main is
				when read_boot_mode	=>	case boot_mode is
											when "00"	=>	state_main <= pop_fifo;			-- EXT ROM programming
											when "01"	=>	state_main <= pop_fifo;			-- direct CPU IMEM programming
											when "10"	=>	state_main <= boot_1;			-- boot from EXT ROM
											when others	=>	firmware_update_ok <= '1';		-- silent
															cpu_firmware_reset <= '0';
										end case;
				
				-----------------------------------------------------------
				
				when boot_1	=>	-- Read no. instructions, check checksum
								-- Read instructions
								-- Write instructions into IMEM, while calculating CRC
								-- Read CRC from ROM and check
								-- Release soft reset, if CRC OK
								
								bootmem_raddr <= std_logic_vector(to_unsigned(0, bootmem_address_width));
								return_state_main <= boot_2;
								state_main <= read_byte_bootmem_1;
				
				when boot_2	=>	no_instructions(7 downto 0) <= unsigned(bootmem_dout);
								local_cs <= std_logic_vector(unsigned(local_cs) + unsigned(bootmem_dout));
								
								bootmem_raddr <= std_logic_vector(to_unsigned(1, bootmem_address_width));
								return_state_main <= boot_3;
								state_main <= read_byte_bootmem_1;
								
				when boot_3	=>	no_instructions(15 downto 8) <= unsigned(bootmem_dout);
								local_cs <= std_logic_vector(unsigned(local_cs) + unsigned(bootmem_dout));
				
								bootmem_raddr <= std_logic_vector(to_unsigned(2, bootmem_address_width));
								return_state_main <= boot_4;
								state_main <= read_byte_bootmem_1;
								
				when boot_4	=>	no_instructions(23 downto 16) <= unsigned(bootmem_dout);
								local_cs <= std_logic_vector(unsigned(local_cs) + unsigned(bootmem_dout));
				
								bootmem_raddr <= std_logic_vector(to_unsigned(3, bootmem_address_width));
								return_state_main <= boot_5;
								state_main <= read_byte_bootmem_1;
								
				when boot_5	=>	if ( bootmem_dout /= local_cs ) then
									main_no_instructions_cs_error <= '1';
									state_main <= error;
								else
									instr_counter <= 0;
									state_main <= boot_6;
								end if;
								
				when boot_6	=>	-- Read the instructions...
				
								bootmem_raddr <= std_logic_vector(shift_left(to_unsigned(instr_counter, bootmem_address_width), 1) + 5);
								return_state_main <= boot_7;
								state_main <= read_byte_bootmem_1;
								
				when boot_7	=>	recent_instr(7 downto 0) <= bootmem_dout;
								
								bootmem_raddr <= std_logic_vector(shift_left(to_unsigned(instr_counter, bootmem_address_width), 1) + 5 + 1);
								return_state_main <= boot_8;
								state_main <= read_byte_bootmem_1;
								
				when boot_8	=>	recent_instr(15 downto 8) <= bootmem_dout;
								chunk_2_crc <= bootmem_dout & recent_instr(7 downto 0);
								request_crc <= '1';
								state_main <= calculate_crc_for_checking_1;
				
				when calculate_crc_for_checking_1	=>	state_main <= calculate_crc_for_checking_2;
				
				when calculate_crc_for_checking_2	=>	if ( crc_ready = '1' ) then
															request_crc <= '0';
															state_main <= boot_9;
														end if;
													
				when boot_9	=>	-- Write recent instruction into IMEM
								
								mar <= std_logic_vector(to_unsigned(instr_counter, bootmem_address_width));
								mdr <= recent_instr;
								return_state_main <= boot_10;
								state_main <= write_instruction_imem_1;
								
				when boot_10	=>	if ( instr_counter < no_instructions-1 ) then
										instr_counter <= instr_counter + 1;
										state_main <= boot_6;
									else
										instr_counter <= 0;
										
										-- close CRC calculation..
										chunk_2_crc <= X"0000";
										last_chunk_crc <= '1';
										request_crc <= '1';
										
										state_main <= boot_11;
									end if;
									
				when boot_11	=>	state_main <= boot_12;
									
				when boot_12	=>	if ( crc_ready = '1' ) then
										request_crc <= '0';
										
										-- Read CRC from ROM and check.
										bootmem_raddr <= std_logic_vector(to_unsigned(4, bootmem_address_width));
										return_state_main <= boot_13;
										state_main <= read_byte_bootmem_1;
									end if;
									
				when boot_13	=>	if ( crc_checksum /= bootmem_dout ) then
										-- CRC error in stored data...
										main_crc_error <= '1';
										state_main <= error;
									else
										state_main <= boot_done;
									end if;
									
				when boot_done	=>	firmware_update_ok <= '1';
									cpu_firmware_reset <= '0';
				
				-----------------------------------------------------------
				
				when pop_fifo	=>	if ( iff_empty = '1' ) then
									
										if ( packet_decode_done = '1' ) then
											-- no more data from packet decoder...
											state_main <= pop_done_1;
										end if;
										
									else
										pop_iff <= '1';
										state_main <= get_fifo_data_1;
									end if;
								
				when get_fifo_data_1	=>	pop_iff <= '0';
											state_main <= get_fifo_data_2;
				
				when get_fifo_data_2	=>	case byte_counter is
												when 0	=>	recent_instr(7 downto 0) <= data_from_iff;
															byte_counter <= byte_counter + 1;
															state_main <= pop_fifo;
												when 1	=>	recent_instr(15 downto 8) <= data_from_iff;
															byte_counter <= byte_counter + 1;
															state_main <= pop_fifo;
												when 2	=>	local_cs <= std_logic_vector(unsigned(recent_instr(15 downto 8)) + unsigned(recent_instr(7 downto 0)));
															byte_counter <= 0;
															state_main <= check_cs;
											end case;
											
				when check_cs	=>	if ( local_cs /= data_from_iff ) then
										main_cs_error <= '1';
										state_main <= error;
									else
										
										if ( instr_counter < 2**imem_address_width ) then
											instr_counter <= instr_counter + 1;
											
											mar <=  std_logic_vector(to_unsigned(instr_counter, bootmem_address_width));
											mdr <= recent_instr;
											return_state_main <= pop_fifo;
											
											if ( boot_mode = "00" ) then					-- EXT ROM programming
												state_main <= write_instruction_bootmem_1;
											else											-- direct CPU IMEM programming
												state_main <= write_instruction_imem_1;
											end if;
											
										else
											-- too many instructions received...
											main_too_many_instructions_error <= '1';
											state_main <= error;
										end if;
										
									end if;
									
				-----------------------------------------------------------
									
				when pop_done_1	=>	if ( boot_mode = "00" ) then					-- EXT ROM programming
										-- close CRC calculation...
										chunk_2_crc <= X"0000";
										last_chunk_crc <= '1';
										request_crc <= '1';
										state_main <= pop_done_2;
									else											-- direct CPU IMEM programming
										firmware_update_ok <= '1';
										cpu_firmware_reset <= '0';
									end if;
									
				when pop_done_2	=>	state_main <= pop_done_3;
				
				when pop_done_3	=>	if ( crc_ready = '1' ) then
										request_crc <= '0';
										state_main <= write_metadata_into_rom_1;
									end if;
									
				-----------------------------------------------------------
									
				when write_metadata_into_rom_1	=>	-- write...
													--	- no. instructions into ROM[0...2]
													--	- checksum for no. instructions into ROM[3]
													--	- instructions CRC into ROM[4]
													bootmem_waddr <= std_logic_vector(to_unsigned(0, bootmem_address_width));
													bootmem_din <= std_logic_vector(to_unsigned(instr_counter, 24)(7 downto 0));
													return_state_main <= write_metadata_into_rom_2;
													state_main <= write_byte_bootmem_1;
													
				when write_metadata_into_rom_2	=>	bootmem_waddr <= std_logic_vector(to_unsigned(1, bootmem_address_width));
													bootmem_din <= std_logic_vector(to_unsigned(instr_counter, 24)(15 downto 8));
													return_state_main <= write_metadata_into_rom_3;
													state_main <= write_byte_bootmem_1;
													
				when write_metadata_into_rom_3	=>	bootmem_waddr <= std_logic_vector(to_unsigned(2, bootmem_address_width));
													bootmem_din <= std_logic_vector(to_unsigned(instr_counter, 24)(23 downto 16));
													return_state_main <= write_metadata_into_rom_4;
													state_main <= write_byte_bootmem_1;
													
				when write_metadata_into_rom_4	=>	bootmem_waddr <= std_logic_vector(to_unsigned(3, bootmem_address_width));
													bootmem_din <= 	std_logic_vector(
																		to_unsigned(instr_counter, 24)(7 downto 0) +
																		to_unsigned(instr_counter, 24)(15 downto 8) +
																		to_unsigned(instr_counter, 24)(23 downto 16)
																	);
													return_state_main <= write_metadata_into_rom_5;
													state_main <= write_byte_bootmem_1;
													
				when write_metadata_into_rom_5	=>	bootmem_waddr <= std_logic_vector(to_unsigned(4, bootmem_address_width));
													bootmem_din <= crc_checksum;
													return_state_main <= rom_write_done;
													state_main <= write_byte_bootmem_1;
													
				when rom_write_done	=>	firmware_update_ok <= '1';
									
				-----------------------------------------------------------
				-----------------------------------------------------------
				-----------------------------------------------------------
									
				when write_instruction_imem_1	=>	imem_waddr <= mar(imem_address_width-1 downto 0);
													imem_din <= mdr;
													
													if ( imem_rdy2wr = '1' ) then
														imem_wstrobe <= '1';
														state_main <= write_instruction_imem_2;
													end if;
												
				when write_instruction_imem_2	=>	imem_wstrobe <= '0';
													state_main <= return_state_main;
													
				-----------------------------------------------------------
				
				when write_instruction_bootmem_1	=>	bootmem_waddr <= std_logic_vector(shift_left(unsigned(mar), 1) + 5);	-- offset:	0...2: no. instructions
																																--			3: checksum for no. instructions
																																--			4: CRC on instructions
														bootmem_din <= mdr(7 downto 0);											-- bootmem[n] 	<= instruction LSB
																																-- bootmem[n+1] <= instruction MSB
														bootmem_wstrobe <= '1';
														state_main <= write_instruction_bootmem_2;
														
				when write_instruction_bootmem_2	=>	bootmem_wstrobe <= '0';
														state_main <= write_instruction_bootmem_3;
														
				when write_instruction_bootmem_3	=>	state_main <= write_instruction_bootmem_4;
				
				when write_instruction_bootmem_4	=>	if ( bootmem_rdy2wr = '1' ) then
															if ( bootmem_ifa_error_flag = '1' ) then
																main_bootmem_error <= '1';
																state_main <= error;
															else
																bootmem_waddr <= std_logic_vector(unsigned(bootmem_waddr) + 1);
																bootmem_din <= mdr(15 downto 8);
																bootmem_wstrobe <= '1';
																state_main <= write_instruction_bootmem_5;
															end if;
														end if;
														
				when write_instruction_bootmem_5	=>	bootmem_wstrobe <= '0';
														state_main <= write_instruction_bootmem_6;
														
				when write_instruction_bootmem_6	=>	state_main <= write_instruction_bootmem_7;
				
				when write_instruction_bootmem_7	=>	if ( bootmem_rdy2wr = '1' ) then
															if ( bootmem_ifa_error_flag = '1' ) then
																main_bootmem_error <= '1';
																state_main <= error;
															else
																state_main <= write_instruction_bootmem_8;
															end if;
														end if;
													
				when write_instruction_bootmem_8	=>	chunk_2_crc <= mdr;
														request_crc <= '1';
														state_main <= calculate_crc_for_storing_1;
													
				when calculate_crc_for_storing_1	=>	state_main <= calculate_crc_for_storing_2;
				
				when calculate_crc_for_storing_2	=>	if ( crc_ready = '1' ) then
															request_crc <= '0';
															state_main <= return_state_main;
														end if;
				
				-----------------------------------------------------------
				
				when write_byte_bootmem_1	=>	bootmem_wstrobe <= '1';
												state_main <= write_byte_bootmem_2;
												
				when write_byte_bootmem_2	=>	bootmem_wstrobe <= '0';
												state_main <= write_byte_bootmem_3;
												
				when write_byte_bootmem_3	=>	state_main <= write_byte_bootmem_4;
												
				when write_byte_bootmem_4	=>	if ( bootmem_rdy2wr = '1' ) then
													if ( bootmem_ifa_error_flag = '1' ) then
														main_bootmem_error <= '1';
														state_main <= error;
													else
														state_main <= return_state_main;
													end if;
												end if;
				
				-----------------------------------------------------------
				
				when read_byte_bootmem_1	=>	bootmem_rstrobe <= '1';
												state_main <= read_byte_bootmem_2;
											
				when read_byte_bootmem_2	=>	bootmem_rstrobe <= '0';
												state_main <= read_byte_bootmem_3;
												
				when read_byte_bootmem_3	=>	state_main <= read_byte_bootmem_4;
											
				when read_byte_bootmem_4	=>	if ( bootmem_rdy2rd = '1' ) then
													if ( bootmem_ifa_error_flag = '1' ) then
														main_bootmem_error <= '1';
														state_main <= error;
													else
														state_main <= return_state_main;
													end if;
												end if;
				
				-----------------------------------------------------------
			
				when error	=>	null;
				when others	=>	null;
			end case;
		end if;
	end process;
	
	-------------------------------------------------
	-------------------------------------------------
	-------------------------------------------------
	
	firmware_update_failed <= dec_parity_error or main_cs_error or main_too_many_instructions_error or main_no_instructions_cs_error or main_crc_error or main_bootmem_error;
	
	-------------------------------------------------
	-------------------------------------------------
	-------------------------------------------------
				
	L_CRC:	entity work.crc_chunk_feed_wrp(rtl)
				generic map (
					code_size				=> 8,
					generator_polynomial	=> B"0000_0000_0000_0000_0000_0000_1000_0111",	-- 0x87
					chunk_size				=> 16
				)
				
				port map (
					clk				=> clk,
					rst				=> rst,
					request			=> request_crc,
					ready			=> crc_ready,
					chunk_in		=> chunk_2_crc,
					reset_lfsr		=> '0',
					last_chunk		=> last_chunk_crc,
					checksum		=> crc_checksum
				);

end architecture rtl;