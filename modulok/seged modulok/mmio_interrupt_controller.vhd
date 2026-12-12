library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
---------------------------------------------------------------------------------------------------
entity mmio_interrupt_controller is
	generic (
		address_mask_vector:				integer range 0 to 65535;		-- RW
		address_source_index:				integer range 0 to 65535;		-- R
		address_priority_type:				integer range 0 to 65535;		-- W
		address_source_acknowledged:		integer range 0 to 65535		-- W
	);
	
	port (
		clk_core:						in	std_logic;
		rst_core:						in	std_logic;
		
		-- INTR master interfaces
		intr_rqsts:						in	std_logic_vector (15 downto 0);
		intr_acks:						out	std_logic_vector (15 downto 0);
		intr_src_clks:					in	std_logic_vector (15 downto 0);
		intr_src_rsts:					in	std_logic_vector (15 downto 0);
		
		-- INTR slave interface
		intr_rqst_cpu:					out	std_logic;
		intr_ack_cpu:					in	std_logic;
		
		-- MMIO slave interface
		read_strobe_from_cpu:			in	std_logic;
		write_strobe_from_cpu:			in	std_logic;
		ready_2_cpu:					out	std_logic;
		address_from_cpu:				in	std_logic_vector (15 downto 0);
		data_from_cpu:					in	std_logic_vector (15 downto 0);
		data_2_cpu:						out	std_logic_vector (15 downto 0)
	);
end entity mmio_interrupt_controller;
---------------------------------------------------------------------------------------------------
architecture rtl of mmio_interrupt_controller is

	-- Metastable filter resources	
	signal write_strobe_from_cpu_df0:		std_logic;
	signal write_strobe_from_cpu_df1:		std_logic;
	signal read_strobe_from_cpu_df0:		std_logic;
	signal read_strobe_from_cpu_df1:		std_logic;
	
	type state_t is (
		idle, wait_for_deassert_strobes
	);
	signal state: state_t;
	
	signal cs:								std_logic;
	signal s_data_2_cpu:					std_logic_vector (15 downto 0);
	signal s_ready_2_cpu:					std_logic;
	signal mask_vector:						std_logic_vector (15 downto 0);
	signal priority_type:					std_logic;
	signal intr_ack_cpu_df0:				std_logic;
	signal intr_ack_cpu_rising:				std_logic;
	signal source_acknowledged:				std_logic;
	signal rdy_for_next_src:				std_logic;
	
	signal prior_server_rqst:				std_logic;
	signal prior_index_2_serve:				integer range 0 to 15;
	signal prior_client_rdys:				std_logic_vector (15 downto 0);
	signal client_rqsts:					std_logic_vector (15 downto 0);
	
	signal intr_rqsts_df0s:					std_logic_vector (15 downto 0);
	signal intr_rqsts_risings:				std_logic_vector (15 downto 0);
	signal intr_rqsts_tgls:					std_logic_vector (15 downto 0);
	
	signal intr_rqsts_tgls_df0s:			std_logic_vector (15 downto 0);
	signal intr_rqsts_tgls_df1s:			std_logic_vector (15 downto 0);
	signal intr_rqsts_tgls_df2s:			std_logic_vector (15 downto 0);
	
	signal client_rdys_df0s:				std_logic_vector (15 downto 0);
	signal client_rdys_df1s:				std_logic_vector (15 downto 0);
	signal client_rdys_df2s:				std_logic_vector (15 downto 0);
	signal client_rdys_risings:				std_logic_vector (15 downto 0);

begin

	L_MMIO_SYNCHRONIZATION: process ( clk_core, rst_core )
	begin
		if ( rst_core = '1' ) then
			write_strobe_from_cpu_df0 <= '0';
			write_strobe_from_cpu_df1 <= '0';
			read_strobe_from_cpu_df0 <= '0';
			read_strobe_from_cpu_df1 <= '0';
		elsif ( rising_edge(clk_core) ) then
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
		cs <= '1' when (unsigned(address_from_cpu) = address_mask_vector or
						unsigned(address_from_cpu) = address_source_index or
						unsigned(address_from_cpu) = address_priority_type or
						unsigned(address_from_cpu) = address_source_acknowledged) else '0';
		ready_2_cpu <= s_ready_2_cpu when cs = '1' else '0';
		data_2_cpu <= s_data_2_cpu when cs = '1' else (others => '0');
	end block;
	
	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------
	
	L_MMIO_ADAPTER_FSM: process ( clk_core, rst_core )
	begin
		if ( rst_core = '1' ) then
			state <= idle;
			s_ready_2_cpu <= '0';
			s_data_2_cpu <= (others => '0');
			mask_vector <= (others => '0');
			priority_type <= '0';
			source_acknowledged <= '0';
		elsif ( rising_edge(clk_core) ) then
			case state is
				when idle	=>	s_ready_2_cpu <= '1';
								
								-- Handle CPU writes
								if ( write_strobe_from_cpu_df1 = '1' and cs = '1' ) then
									
									s_ready_2_cpu <= '0';
									
									if ( unsigned(address_from_cpu) = address_mask_vector ) then
										mask_vector <= data_from_cpu;
										state <= wait_for_deassert_strobes;
									elsif ( unsigned(address_from_cpu) = address_priority_type ) then
										priority_type <= data_from_cpu(0);
										state <= wait_for_deassert_strobes;
									elsif ( unsigned(address_from_cpu) = address_source_acknowledged ) then
										source_acknowledged <= '1';
										state <= wait_for_deassert_strobes;
									else
										state <= wait_for_deassert_strobes;
									end if;
									
								end if;
								
								-- Handle CPU reads
								if ( read_strobe_from_cpu_df1 = '1' and cs = '1') then
									
									s_ready_2_cpu <= '0';
									
									if ( unsigned(address_from_cpu) = address_mask_vector ) then
										s_data_2_cpu <= mask_vector;
										state <= wait_for_deassert_strobes;
									elsif ( unsigned(address_from_cpu) = address_priority_type ) then
										s_data_2_cpu(15 downto 1) <= (others => '0');
										s_data_2_cpu(0) <= priority_type;
										state <= wait_for_deassert_strobes;
									elsif ( unsigned(address_from_cpu) = address_source_index ) then
										s_data_2_cpu <= std_logic_vector(to_unsigned(prior_index_2_serve, 16));
										state <= wait_for_deassert_strobes;
									else
										state <= wait_for_deassert_strobes;
									end if;
									
								end if;
										
				----------------------------------------------------------------------------------------------
				
				when wait_for_deassert_strobes	=>	source_acknowledged <= '0';
													
													if ( read_strobe_from_cpu_df1 = '0' and write_strobe_from_cpu_df1 = '0' ) then
														state <= idle;
													end if;
													
				----------------------------------------------------------------------------------------------

				when others	=>	null;
			end case;
		end if;
	end process;
	
	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------
	
	L_PRIOR_CTRL:	entity work.priority_access_controller(rtl)
						generic map (16)
						
						port map (
							clk				=> clk_core,
							rst				=> rst_core,
							priority_type	=> priority_type,
							client_enables	=> mask_vector,
							client_rqsts	=> client_rqsts,
							client_rdys		=> prior_client_rdys,
							server_rqst		=> prior_server_rqst,
							index_2_serve	=> prior_index_2_serve,
							server_rdy		=> rdy_for_next_src
						);
						
	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------
						
	L_USER_LOGIC_MMIO_SIDE: process ( clk_core, rst_core )
	begin
		if ( rst_core = '1' ) then
			intr_ack_cpu_df0 <= '0';
			intr_rqst_cpu <= '0';
			rdy_for_next_src <= '1';
		elsif ( rising_edge(clk_core) ) then
		
			intr_ack_cpu_df0 <= intr_ack_cpu;
			
			if ( intr_ack_cpu_rising = '1' ) then
				intr_rqst_cpu <= '0';
			elsif ( prior_server_rqst = '1' ) then
				intr_rqst_cpu <= '1';
			end if;
			
			if ( prior_server_rqst = '1' ) then
				rdy_for_next_src <= '0';
			elsif ( source_acknowledged = '1' ) then
				rdy_for_next_src <= '1';
			end if;
			
		end if;
	end process;
	
	intr_ack_cpu_rising <= intr_ack_cpu and not intr_ack_cpu_df0;
	
	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------
	
	L_CLOCK_SYNC_BLOCKS_GENERATE: for i in 0 to 15 generate
		
		L_CLK_DOMAIN: process ( clk_core, rst_core )
		begin
			if ( rst_core = '1' ) then
				intr_rqsts_tgls_df0s(i) <= '0';
				intr_rqsts_tgls_df1s(i) <= '0';
				intr_rqsts_tgls_df2s(i) <= '0';
			elsif ( rising_edge(clk_core) ) then
				intr_rqsts_tgls_df0s(i) <= intr_rqsts_tgls(i);
				intr_rqsts_tgls_df1s(i) <= intr_rqsts_tgls_df0s(i);
				intr_rqsts_tgls_df2s(i) <= intr_rqsts_tgls_df1s(i);
			end if;
		end process;
		
		client_rqsts(i) <= intr_rqsts_tgls_df2s(i) xor intr_rqsts_tgls_df1s(i);
		
		--------------------------------------
		
		L_SOURCE_DOMAIN: process ( intr_src_clks(i), intr_src_rsts(i) )
		begin
			if ( intr_src_rsts(i) = '1' ) then
				intr_rqsts_df0s(i) <= '0';
				intr_rqsts_tgls(i) <= '0';
				client_rdys_df0s(i) <= '1';
				client_rdys_df1s(i) <= '1';
				client_rdys_df2s(i) <= '1';
				intr_acks(i) <= '1';
			elsif ( rising_edge(intr_src_clks(i)) ) then
				
				intr_rqsts_df0s(i) <= intr_rqsts(i);
				
				if ( intr_rqsts_risings(i) = '1' ) then
					intr_rqsts_tgls(i) <= not intr_rqsts_tgls(i);
				end if;
				
				client_rdys_df0s(i) <= prior_client_rdys(i);
				client_rdys_df1s(i) <= client_rdys_df0s(i);
				client_rdys_df2s(i) <= client_rdys_df1s(i);
				
				if ( intr_rqsts_risings(i) = '1' ) then
					intr_acks(i) <= '0';
				elsif ( client_rdys_risings(i) = '1' ) then
					intr_acks(i) <= '1';
				end if;
				
			end if;
		end process;
		
		intr_rqsts_risings(i) <= intr_rqsts(i) and not intr_rqsts_df0s(i);
		client_rdys_risings(i) <= client_rdys_df1s(i) and not client_rdys_df2s(i);
		
	end generate;

end architecture rtl;
---------------------------------------------------------------------------------------------------