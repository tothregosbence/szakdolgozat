library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mmio_arbiter is
	port (
		clk:								in	std_logic;
		rst:								in	std_logic;
		
		
		
		-- MMIO master #0 interface
		read_strobe_from_master_0:			in	std_logic;
		write_strobe_from_master_0:			in	std_logic;
		ready_2_master_0:					out	std_logic;
		address_from_master_0:				in	std_logic_vector (15 downto 0);
		data_from_master_0:					in	std_logic_vector (15 downto 0);
		data_2_master_0:					out	std_logic_vector (15 downto 0);
		
		-- MMIO master #1 interface
		read_strobe_from_master_1:			in	std_logic;
		write_strobe_from_master_1:			in	std_logic;
		ready_2_master_1:					out	std_logic;
		address_from_master_1:				in	std_logic_vector (15 downto 0);
		data_from_master_1:					in	std_logic_vector (15 downto 0);
		data_2_master_1:					out	std_logic_vector (15 downto 0);
		
		
		
		-- MMIO slave interface
		read_strobe_2_slave:				out	std_logic;
		write_strobe_2_slave:				out	std_logic;
		ready_from_slave:					in	std_logic;
		address_2_slave:					out	std_logic_vector (15 downto 0);
		data_2_slave:						out	std_logic_vector (15 downto 0);
		data_from_slave:					in	std_logic_vector (15 downto 0);
		cpu_id: 							out std_logic;

		invalid_state_error:				out	std_logic;
		recover_fsm_n:						in	std_logic
	);
end entity mmio_arbiter;

architecture rtl of mmio_arbiter is

	
	signal rnw_from_master_0:					std_logic;
	signal rnw_from_master_1:					std_logic;
	

	signal pac_client_rqsts:					std_logic_vector (3 downto 0);
	signal pac_client_rdys:						std_logic_vector (3 downto 0);
	signal pac_server_rqst:						std_logic;
	signal pac_index_2_serve:					integer range 0 to 1;
	signal rqst_2_arbfsm:						std_logic;
	signal server_rdy_2_pac:					std_logic;

	type state_t is (
		idle, s1, s2, s3,
		error_1, error_2
	);
	signal state: state_t;
	
	signal arbfsm_rdy_pulse:					std_logic;

begin
	L_CPU_ID: block begin
		cpu_id <= '1' when pac_index_2_serve = 1 else '0';
	end block;
	
	pac_client_rqsts(0) <= read_strobe_from_master_0 or write_strobe_from_master_0;
	pac_client_rqsts(1) <= read_strobe_from_master_1 or write_strobe_from_master_1;

	
	ready_2_master_0 <= pac_client_rdys(0);
	ready_2_master_1 <= pac_client_rdys(1);
	

	L_PRIOR_CTRL:	entity work.prio_manager(rtl)
						port map (
							clk => clk,
                            rst => rst,
                            master_rqsts =>  pac_client_rqsts(1 downto 0),    
                            bus_ready     => server_rdy_2_pac ,    
                            rdy_2_master  => pac_client_rdys (1 downto 0),    
                            rqst_2_perif  => pac_server_rqst ,
                            index_2_serve => pac_index_2_serve
						);
	
	--------------------------------------------------------------------------
	
	process ( clk, rst )
	begin
		if ( rst = '1' ) then
			rqst_2_arbfsm <= '0';
			server_rdy_2_pac <= '1';
			rnw_from_master_0 <= '0';
			rnw_from_master_1 <= '0';
			
		elsif ( rising_edge(clk) ) then
			
			if ( arbfsm_rdy_pulse = '1' ) then
				rqst_2_arbfsm <= '0';
			elsif ( pac_server_rqst = '1' ) then
				rqst_2_arbfsm <= '1';
			end if;
			
			if ( pac_server_rqst = '1' ) then
				server_rdy_2_pac <= '0';
			elsif ( arbfsm_rdy_pulse = '1' ) then
				server_rdy_2_pac <= '1';
			end if;
			
			if ( write_strobe_from_master_0 = '1' ) then rnw_from_master_0 <= '0';
			elsif ( read_strobe_from_master_0 = '1' ) then rnw_from_master_0 <= '1';
			end if;
			
			if ( write_strobe_from_master_1 = '1' ) then rnw_from_master_1 <= '0';
			elsif ( read_strobe_from_master_1 = '1' ) then rnw_from_master_1 <= '1';
			end if;
			
			
		end if;
	end process;
	
	--------------------------------------------------------------------------
	
	L_ARB_FSM:	process ( clk, rst )
	begin
		if ( rst = '1' ) then
			state <= idle;
			arbfsm_rdy_pulse <= '0';
			data_2_master_0 <= (others => '0');
			data_2_master_1 <= (others => '0');
			address_2_slave <= (others => '0');
			data_2_slave <= (others => '0');
			invalid_state_error <= '0';
			read_strobe_2_slave <= '0';
			write_strobe_2_slave <= '0';
		elsif ( rising_edge(clk) ) then
case state is
	when idle	=>	if ( rqst_2_arbfsm = '1' ) then
			case pac_index_2_serve is
				when 0	=>	address_2_slave <= address_from_master_0;
							data_2_slave <= data_from_master_0;
							if ( rnw_from_master_0 = '0' ) then 
								write_strobe_2_slave <= '1';
							else read_strobe_2_slave <= '1';
							end if;
				when 1	=>	address_2_slave <= address_from_master_1;
							data_2_slave <= data_from_master_1;
							
							if ( rnw_from_master_1 = '0' ) then 
								write_strobe_2_slave <= '1';
							else read_strobe_2_slave <= '1';
							end if;
				end case;
				state <= s1;
			end if;
	when s1	=>	if ( ready_from_slave = '0' ) then
					write_strobe_2_slave <= '0';
					read_strobe_2_slave <= '0';
					state <= s2;
				end if;
	when s2	=>	if ( ready_from_slave = '1' ) then
					data_2_master_0 <= data_from_slave;
					data_2_master_1 <= data_from_slave;
					arbfsm_rdy_pulse <= '1';
					state <= s3;
				end if;
	when s3	=>	arbfsm_rdy_pulse <= '0';
				state <= idle;
				-------------------------------------------------------------------------
			
				when error_1	=>	invalid_state_error <= '1';
									state <= error_2;
						
				when error_2	=>	arbfsm_rdy_pulse <= '0';
									data_2_master_0 <= (others => '0');
									data_2_master_1 <= (others => '0');
									
									if ( recover_fsm_n = '0' ) then
										invalid_state_error <= '0';
										state <= idle;
									end if;
				
				when others		=>	invalid_state_error <= '1';
									state <= error_1;
			end case;
		end if;
	end process;

end architecture rtl;