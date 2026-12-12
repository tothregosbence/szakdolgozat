library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
----------------------------------------------------------------------------------------------------
entity cpu is
	generic (
		imem_address_width:				integer range 2 to 16					:= 8;
		init_imem_from_file:			integer									:= 0;
		imem_initfile_path:				string									:= "";
		imem_initfile_format:			string									:= "HEX";
		reset_vector:					std_logic_vector (15 downto 0)			:= X"0000";
		interrupt_vector:				std_logic_vector (15 downto 0)			:= X"0010"
	);
	
	port (
		clk_core:					in	std_logic;
		rst_core:					in	std_logic;
		firmware_reset:				in	std_logic;
		
		-- Bootstrap interface
		clk_bootstrap:				in	std_logic;
		rst_bootstrap:				in	std_logic;
		bootstrap_rdy2wr:			out	std_logic;
		bootstrap_wstrobe:			in	std_logic;
		bootstrap_waddr:			in	std_logic_vector (imem_address_width-1 downto 0);
		bootstrap_din:				in	std_logic_vector (15 downto 0);
		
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
end entity cpu;
----------------------------------------------------------------------------------------------------
architecture rtl of cpu is

	-- instruction set
    constant i_i2rfl:                	std_logic_vector (3 downto 0) := "0000";
    constant i_load:                 	std_logic_vector (3 downto 0) := "0001";
    constant i_store:                	std_logic_vector (3 downto 0) := "0010";
    constant i_add:                  	std_logic_vector (3 downto 0) := "0011";
    constant i_sub:                  	std_logic_vector (3 downto 0) := "0100";
    constant i_and:                  	std_logic_vector (3 downto 0) := "0101";
    constant i_or:                   	std_logic_vector (3 downto 0) := "0110";
    constant i_xor:                  	std_logic_vector (3 downto 0) := "0111";
    constant i_shl:                  	std_logic_vector (3 downto 0) := "1000";
    constant i_shr:                  	std_logic_vector (3 downto 0) := "1001";
    constant i_bnz:                   	std_logic_vector (3 downto 0) := "1010";
    constant i_bnn:                   	std_logic_vector (3 downto 0) := "1011";
    constant i_jmp:                  	std_logic_vector (3 downto 0) := "1100";
    constant i_call:                 	std_logic_vector (3 downto 0) := "1101";
    constant i_ret:                  	std_logic_vector (3 downto 0) := "1110";
    constant i_ei:						std_logic_vector (3 downto 0) := "1111";
	
	signal firmware_reset_df0:				std_logic;
	signal firmware_reset_df1:				std_logic;
	signal periph_ready_df0:				std_logic;
	signal periph_ready_df1:				std_logic;
	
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
	
	signal imem_raddr:					std_logic_vector (imem_address_width-1 downto 0);
	signal imem_rstrobe:				std_logic;
	signal imem_rdy2rd:					std_logic;
	signal imem_dout:					std_logic_vector (15 downto 0);
	signal imem_waddr:					std_logic_vector (imem_address_width-1 downto 0);
	signal imem_wstrobe:				std_logic;
	signal imem_rdy2wr:					std_logic;
	signal imem_din:					std_logic_vector (15 downto 0);

	-- control lines
	signal ce_ip:						std_logic;
	signal ce_ir:						std_logic;
	signal ce_sp:						std_logic;
	signal ce_ei:						std_logic;
	signal ce_x:						std_logic;
	signal ce_y:						std_logic;
	signal ce_pdr:						std_logic;
	signal ce_par:						std_logic;
	signal ce_z:						std_logic;
	signal ce_n:						std_logic;
	signal we_rf:						std_logic;
	signal we_stack:					std_logic;
	signal sel_ip:						std_logic_vector (1 downto 0);
	signal sel_ip_add:					std_logic_vector (1 downto 0);
	signal sel_sp_add:					std_logic;
	signal sel_ei:						std_logic_vector (1 downto 0);
	signal sel_y:						std_logic_vector (1 downto 0);
	signal sel_rf:						std_logic;
	signal sel_z:						std_logic;
	signal sel_n:						std_logic;
    
    -- internal datapath signals
    -- register outputs
    signal ip:							std_logic_vector (15 downto 0);
    signal ir:							std_logic_vector (15 downto 0);
    signal sp:							std_logic_vector (3 downto 0);
    signal ei:							std_logic;
    signal x:							std_logic_vector (15 downto 0);
    signal y:							std_logic_vector (15 downto 0);
    signal pdr:							std_logic_vector (15 downto 0);
    signal par:							std_logic_vector (15 downto 0);
    signal z:							std_logic;
    signal n:							std_logic;
    signal rf_doa:						std_logic_vector (15 downto 0);
    signal rf_dob:						std_logic_vector (15 downto 0);
    signal stack_doa:					std_logic_vector (18 downto 0);
    
    -- operator outputs
    signal status_concatenate_result:	std_logic_vector (18 downto 0);
    signal alu_result:					std_logic_vector (15 downto 0);
    signal alu_z:						std_logic;
    signal alu_n:						std_logic;
    signal sp_add_result:				std_logic_vector (3 downto 0);
    signal ip_add_result:				std_logic_vector (15 downto 0);
    signal par_add_result:				std_logic_vector (15 downto 0);
    signal immediate_extend_result:		std_logic_vector (15 downto 0);
    signal sign_extend_result:			std_logic_vector (15 downto 0);
    
    -- multiplexer outputs
    signal mux_ip:						std_logic_vector (15 downto 0);
    signal mux_ip_add:					std_logic_vector (15 downto 0);
    signal mux_sp_add:					std_logic_vector (3 downto 0);
    signal mux_ei:						std_logic;
    signal mux_y:						std_logic_vector (15 downto 0);
    signal mux_rf:						std_logic_vector (3 downto 0);
    signal mux_z:						std_logic;
    signal mux_n:						std_logic;

begin

	L_IMEM_WRSYNC_BLOCK:	entity work.ram_wrsync_block(rtl)
								generic map (
									aw		=> imem_address_width,
									dw		=> 16
								)
								
								port map (
									clk_ext			=> clk_bootstrap,
									rst_ext			=> rst_bootstrap,
									clk_ram			=> clk_core,
									rst_ram			=> rst_core,
									rdy2wr_ext		=> bootstrap_rdy2wr,
									wstrobe_ext		=> bootstrap_wstrobe,
									waddr_ext		=> bootstrap_waddr,
									din_ext			=> bootstrap_din,
									rdy2wr_ram		=> imem_rdy2wr,
									wstrobe_ram		=> imem_wstrobe,
									waddr_ram		=> imem_waddr,
									din_ram			=> imem_din
								);

	L_IMEM:	entity work.singleclock_dualport_ram_hswrp(rtl)
				generic map (
					aw					=> imem_address_width,
					dw					=> 16,
					init				=> init_imem_from_file,
					initfile_path		=> imem_initfile_path,
					initfile_format		=> imem_initfile_format,
					imitated_hs_latency	=> 2
				)
				
				port map (
					clk		=> clk_core,
					rst		=> rst_core,
					waddr	=> imem_waddr,
					raddr	=> imem_raddr,
					wstrobe	=> imem_wstrobe,
					rstrobe	=> imem_rstrobe,
					rdy2rd	=> imem_rdy2rd,
					rdy2wr	=> imem_rdy2wr,
					din		=> imem_din,
					dout	=> imem_dout
				);
				
	----------------------------------------------------------------------------
	----------------------------------------------------------------------------
	----------------------------------------------------------------------------
	
	L_SIMPLE_DOUBLE_FLOPS: process ( clk_core, rst_core )
	begin
		if ( rst_core = '1' ) then
			firmware_reset_df0 <= '0';
			firmware_reset_df1 <= '0';
			periph_ready_df0 <= '1';
			periph_ready_df1 <= '1';
		elsif ( rising_edge(clk_core) ) then
			firmware_reset_df0 <= firmware_reset;
			firmware_reset_df1 <= firmware_reset_df0;
			periph_ready_df0 <= periph_ready;
			periph_ready_df1 <= periph_ready_df0;
		end if;
	end process;
	
	----------------------------------------------------------------------------
	----------------------------------------------------------------------------
	----------------------------------------------------------------------------
	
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
		
		L_CLK: process ( clk_core, rst_core )
		begin
			if ( rst_core = '1' ) then
				intr_rqst_tgl_df0 <= '0';
				intr_rqst_tgl_df1 <= '0';
				intr_rqst_tgl_df2 <= '0';
				intr_rqst_flag <= '0';
				clear_intr_rqst_flag_tgl <= '0';
			elsif ( rising_edge(clk_core) ) then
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
	
	----------------------------------------------------------------------------
	----------------------------------------------------------------------------
	----------------------------------------------------------------------------
	
	L_CPU_CORE: block begin
	
		L_CONTROLLER: block
			type state_t is (fetch_1, fetch_2, fetch_3, fetch_4, decode_1, decode_2, periph_access_0, periph_access_1, periph_access_2, periph_access_3, periph_access_4, stack, write_back_1, write_back_2);
			signal state: state_t;
		begin
			L_MAIN: process ( clk_core, rst_core )
			begin
				if ( rst_core = '1' ) then
					state <= fetch_1;
					clear_intr_rqst_flag <= '0';
					write_strobe <= '0'; read_strobe <= '0';
					imem_rstrobe <= '0';
					ce_ip <= '0'; ce_ir <= '0'; ce_sp <= '0'; ce_ei <= '0'; ce_x <= '0'; ce_y <= '0'; ce_pdr <= '0'; ce_par <= '0'; ce_z <= '0'; ce_n <= '0'; we_rf <= '0'; we_stack <= '0';
					sel_ip <= "00"; sel_ip_add <= "00"; sel_sp_add <= '0'; sel_ei <= "00"; sel_y <= "00"; sel_rf <= '0'; sel_z <= '0'; sel_n <= '0';
				elsif ( rising_edge(clk_core) ) then
				
					clear_intr_rqst_flag <= '0';
					imem_rstrobe <= '0';
					ce_ip <= '0'; ce_ir <= '0'; ce_sp <= '0'; ce_ei <= '0'; ce_x <= '0'; ce_y <= '0';
					ce_pdr <= '0'; ce_par <= '0'; ce_z <= '0'; ce_n <= '0'; we_rf <= '0'; we_stack <= '0';
				
					case state is
						when fetch_1	=>	imem_rstrobe <= '1';
											state <= fetch_2;
												
						when fetch_2	=>	state <= fetch_3;
												
						when fetch_3	=>	if ( imem_rdy2rd = '1' ) then
												if ( firmware_reset_df1 = '1' ) then
													sel_ip <= "01"; ce_ip <= '1';
													state <= fetch_1;
												elsif ( intr_rqst_flag = '1' and ei = '1' ) then
													clear_intr_rqst_flag <= '1';
													we_stack <= '1';
													sel_sp_add <= '1'; ce_sp <= '1';
													sel_ip_add <= "10";
													sel_ip <= "10"; ce_ip <= '1';
													sel_ei <= "00"; ce_ei <= '1';
													state <= fetch_1;
												else
													ce_ir <= '1';
													state <= fetch_4;
												end if;
											end if;
											
						when fetch_4	=>  state <= decode_1;
											
						when decode_1	=>	sel_rf <= '0';
											if ( ir(15 downto 12) = i_i2rfl ) then sel_y <= "00";
											else sel_y <= "01";
											end if;
											state <= decode_2;
											
						when decode_2   =>  ce_x <= '1';
											ce_y <= '1';
											state <= periph_access_0;
											
						when periph_access_0	=>	if ( ir(15 downto 12) /= i_store and ir(15 downto 12) /= i_load ) then
														state <= stack;
													else
														sel_rf <= '1';
														state <= periph_access_1;
													end if;
											
						when periph_access_1    =>  ce_pdr <= '1';
													ce_par <= '1';
													state <= periph_access_2;
													
						when periph_access_2    =>  if ( ir(15 downto 12) = i_store ) then
														write_strobe <= '1';
													end if;
													if ( ir(15 downto 12) = i_load ) then
														read_strobe <= '1';
													end if;
													
													state <= periph_access_3;
													
						when periph_access_3	=>	if ( periph_ready_df1 = '0' ) then
														write_strobe <= '0';
														read_strobe <= '0';
														state <= periph_access_4;
													end if;
													
						when periph_access_4    =>  if ( periph_ready_df1 = '1' ) then
														if ( ir(15 downto 12) = i_load ) then sel_y <= "10"; ce_y <= '1'; end if;
														state <= stack;
													end if;
						
						when stack				=>	if ( ir(15 downto 12) = i_call ) then
														sel_ei <= "00"; ce_ei <= '1';
														sel_ip_add <= "01";
														we_stack <= '1';
														sel_sp_add <= '1'; ce_sp <= '1';
													end if;
													if ( ir(15 downto 12) = i_ret ) then sel_sp_add <= '0'; ce_sp <= '1'; end if;
													
													state <= write_back_1;
													
						when write_back_1 => 	if (    ir(15 downto 12) = i_i2rfl or
														ir(15 downto 12) = i_load or
														ir(15 downto 12) = i_add or
														ir(15 downto 12) = i_sub or
														ir(15 downto 12) = i_and or
														ir(15 downto 12) = i_or or
														ir(15 downto 12) = i_xor or
														ir(15 downto 12) = i_shl or
														ir(15 downto 12) = i_shr ) then
													sel_rf <= '1'; we_rf <= '1';
													sel_z <= '1'; ce_z <= '1';
													sel_n <= '1'; ce_n <= '1';
												end if;
												
												if ( (ir(15 downto 12) = i_bnz and z = '0') or (ir(15 downto 12) = i_bnn and n = '0') or (ir(15 downto 12) = i_jmp) or (ir(15 downto 12) = i_call) ) then
													sel_ip <= "00"; sel_ip_add <= "00"; ce_ip <= '1';
												else
													sel_ip <= "00"; sel_ip_add <= "01"; ce_ip <= '1';
												end if;
												
												if ( ir(15 downto 12) = i_ei ) then sel_ei <= "01"; ce_ei <= '1'; end if;
												
												if ( ir(15 downto 12) = i_ret ) then state <= write_back_2;
												else state <= fetch_1;	end if;
												
						when write_back_2	=>	sel_ip <= "11"; ce_ip <= '1';
												sel_z <= '0'; ce_z <= '1';
												sel_n <= '0'; ce_n <= '1';
												sel_ei <= "10"; ce_ei <= '1';
												state <= fetch_1;
											
						when others		=>	null;
					end case;
				end if;
			end process;
		end block L_CONTROLLER;
		
		--------------------------------------------------------
		--------------------------------------------------------
		--------------------------------------------------------
		
		L_DATAPATH: block
		begin
		
			L_MUX_IP:	mux_ip <= 	ip_add_result when sel_ip = "00" else
									reset_vector when sel_ip = "01" else
									interrupt_vector when sel_ip = "10" else
									stack_doa(15 downto 0);
		
			L_IP:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							ip <= reset_vector;
						elsif ( rising_edge(clk_core) ) then
							if ( ce_ip = '1' ) then ip <= mux_ip; end if;
						end if;
					end process;
			
			L_IR:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							ir <= (others => '0');
						elsif ( rising_edge(clk_core) ) then
							if ( ce_ir = '1' ) then ir <= imem_dout; end if;
						end if;
					end process;
			
			L_SP:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							sp <= "0000";
						elsif ( rising_edge(clk_core) ) then
							if ( ce_sp = '1' ) then sp <= sp_add_result; end if;
						end if;
					end process;
			
			L_MUX_EI:	mux_ei <= 	'0' when sel_ei = "00" else
									ir(0) when sel_ei = "01" else
									stack_doa(18);
			
			L_EI:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							ei <= '0';
						elsif ( rising_edge(clk_core) ) then
							if ( ce_ei = '1' ) then ei <= mux_ei; end if;
						end if;
					end process;
			
			L_X:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							x <= (others => '0');
						elsif ( rising_edge(clk_core) ) then
							if ( ce_x = '1' ) then x <= rf_doa; end if;
						end if;
					end process;
			
			L_MUX_Y:	mux_y <=	immediate_extend_result when sel_y = "00" else
									rf_dob when sel_y = "01" else
									data_from_periph;
			
			L_Y:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							y <= (others => '0');
						elsif ( rising_edge(clk_core) ) then
							if ( ce_y = '1' ) then y <= mux_y; end if;
						end if;
					end process;
			
			L_PDR:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							pdr <= (others => '0');
						elsif ( rising_edge(clk_core) ) then
							if ( ce_pdr = '1' ) then pdr <= rf_doa; end if;
						end if;
					end process;
			
			L_PAR:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							par <= (others => '0');
						elsif ( rising_edge(clk_core) ) then
							if ( ce_par = '1' ) then par <= par_add_result; end if;
						end if;
					end process;
			
			L_MUX_Z:	mux_z <=	stack_doa(17) when sel_z = '0' else
									alu_z;
			
			L_Z:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							z <= '0';
						elsif ( rising_edge(clk_core) ) then
							if ( ce_z = '1' ) then z <= mux_z; end if;
						end if;
					end process;
					
			L_MUX_N:	mux_n <=	stack_doa(16) when sel_n = '0' else
									alu_n;
			
			L_N:	process ( clk_core, rst_core )
					begin
						if ( rst_core = '1' ) then
							n <= '0';
						elsif ( rising_edge(clk_core) ) then
							if ( ce_n = '1' ) then n <= mux_n; end if;
						end if;
					end process;
			
			L_MUX_RF:	mux_rf <=	ir(7 downto 4) when sel_rf = '0' else
									ir(11 downto 8);
			
			-- L_RF: block
				-- type rf_t is array (0 to 15) of std_logic_vector (15 downto 0);
				-- signal rf: rf_t;
			-- begin
				-- process ( clk_core )
				-- begin
					-- if ( rising_edge(clk_core) ) then
						-- if ( we_rf = '1' ) then rf(to_integer(unsigned(mux_rf))) <= alu_result; end if;
						-- rf_doa <= rf(to_integer(unsigned(mux_rf)));
						-- rf_dob <= rf(to_integer(unsigned(ir(3 downto 0))));
					-- end if;
				-- end process;
			-- end block;
			
			L_RF:	entity work.singleclock_tripleport_ram(rtl)
						generic map (
							aw				=> 4,
							dw				=> 16,
							init			=> 0,
							initfile_path	=> "",
							initfile_format	=> "HEX"
						)
						
						port map (
							clk				=> clk_core,
							waddr			=> mux_rf,
							raddr_a			=> mux_rf,
							raddr_b			=> ir(3 downto 0),
							wstrobe			=> we_rf,
							rstrobe_a		=> '1',
							rstrobe_b		=> '1',
							din				=> alu_result,
							dout_a			=> rf_doa,
							dout_b			=> rf_dob
						);
			
			-- L_STACK: block
				-- type stack_t is array (0 to 15) of std_logic_vector (18 downto 0);
				-- signal stack: stack_t;
			-- begin
				-- process ( clk_core )
				-- begin
					-- if ( rising_edge(clk_core) ) then
						-- if ( we_stack = '1' ) then stack(to_integer(unsigned(sp))) <= status_concatenate_result; end if;
						-- stack_doa <= stack(to_integer(unsigned(sp)));
					-- end if;
				-- end process;
			-- end block;
			
			L_STACK:	entity work.singleclock_dualport_ram(rtl)
							generic map (
								aw					=> 4,
								dw					=> 19,
								init				=> 0,
								initfile_path		=> "",
								initfile_format		=> "HEX"
							)
							
							port map (
								clk				=> clk_core,
								waddr			=> sp,
								raddr			=> sp,
								wstrobe			=> we_stack,
								rstrobe			=> '1',
								din				=> ei & z & n & ip_add_result,
								dout			=> stack_doa
							);
			 
			-- L_STATUS_CONCATENATE: status_concatenate_result <= ei & z & n & ip_add_result;
			
			L_ALU: process ( ir(15 downto 12), x, y )
				variable v_alu_result: std_logic_vector (15 downto 0);
			begin
				case ( ir(15 downto 12) ) is
					when i_i2rfl    =>  v_alu_result := y;
					when i_load     =>  v_alu_result := y;
					when i_add      =>  v_alu_result := std_logic_vector(unsigned(x) + unsigned(y));
					when i_sub      =>  v_alu_result := std_logic_vector(unsigned(x) - unsigned(y));
					when i_and      =>  v_alu_result := x and y;
					when i_or       =>  v_alu_result := x or y;
					when i_xor      =>  v_alu_result := x xor y;
					when i_shl      =>  v_alu_result := std_logic_vector(unsigned(x) sll to_integer(unsigned(y)));
					when i_shr      =>  v_alu_result := std_logic_vector(unsigned(x) srl to_integer(unsigned(y)));
					when others     =>  v_alu_result := y;
				end case;
				alu_result <= v_alu_result;
				if ( v_alu_result = X"0000" ) then alu_z <= '1'; else alu_z <= '0'; end if;
				alu_n <= v_alu_result(15);
			end process;
			
			L_MUX_SP_ADD:   mux_sp_add <= "1111" when sel_sp_add = '0' else "0001";
			
			L_SP_ADD:   sp_add_result <= std_logic_vector(unsigned(sp) + unsigned(mux_sp_add));
			
			L_MUX_IP_ADD:   mux_ip_add <=   sign_extend_result when sel_ip_add = "00" else
											X"0001" when sel_ip_add = "01" else
											X"0000";
			
			L_IP_ADD:   ip_add_result <= std_logic_vector(unsigned(ip) + unsigned(mux_ip_add));
			
			L_PAR_ADD:  par_add_result <= std_logic_vector(unsigned(x) + unsigned(y));
			
			L_IMMEDIATE_EXTEND: immediate_extend_result(15 downto 8) <= (others => '0');
								immediate_extend_result(7 downto 0) <= ir(7 downto 0);
			
			L_SIGN_EXTEND:  sign_extend_result(15 downto 12) <= (others => ir(11));
							sign_extend_result(11 downto 0) <= ir(11 downto 0);
							
			imem_raddr <= ip(imem_address_width-1 downto 0);
			address_2_periph <= par;
			data_2_periph <= pdr;
		
		end block L_DATAPATH;
		
	end block L_CPU_CORE;

end architecture rtl;
----------------------------------------------------------------------------------------------------
