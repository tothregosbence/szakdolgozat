library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity priority_access_controller is
	generic (
		no_clients:			integer range 2 to 32		:= 4
	);
	
	port (
		clk:			in	std_logic;
		rst:			in	std_logic;
		
		priority_type:	in	std_logic;		-- 0:	fix (0...no_clients-1 descending)
											-- 1:	round-robin
		
		client_enables:	in	std_logic_vector (no_clients-1 downto 0);
		client_rqsts:	in	std_logic_vector (no_clients-1 downto 0);
		client_rdys:	out	std_logic_vector (no_clients-1 downto 0);
		
		server_rqst:	out		std_logic;
		index_2_serve:	buffer	integer range 0 to no_clients-1;
		server_rdy:		in		std_logic
	);
end entity priority_access_controller;

architecture rtl of priority_access_controller is

	signal client_rqst_df0s:		std_logic_vector (no_clients-1 downto 0);
	signal client_rqst_flags:		std_logic_vector (no_clients-1 downto 0);
	signal client_rqst_risings:		std_logic_vector (no_clients-1 downto 0);
	signal cnt:						integer range 0 to no_clients-1;
	signal ordered_requests:		std_logic_vector (no_clients-1 downto 0);
	signal server_rqst_flag:		std_logic;
	signal server_rqst_flag_df0:	std_logic;
	signal server_rdy_df0:			std_logic;
	signal server_rdy_rising:		std_logic;
	signal server_rqst_flag_rising:	std_logic;
	signal mux_chain_out:			integer range 0 to no_clients-1;
	
	type mux_array_t is array (0 to no_clients-1) of integer range 0 to no_clients-1;
	signal mux_chain: mux_array_t;

begin

	L_REQUEST_REGISTER_GENERATE: for i in 0 to no_clients-1 generate
	
		L_REQUEST_REGISTER_BLOCK: process ( clk, rst )
		begin
			if ( rst = '1' ) then
				client_rqst_df0s(i) <= '0';
				client_rqst_flags(i) <= '0';
			elsif ( rising_edge(clk) ) then
			
				client_rqst_df0s(i) <= client_rqsts(i) and client_enables(i);
				
				if ( server_rdy_rising = '1' and ( index_2_serve = i ) ) then
					client_rqst_flags(i) <= '0';
				elsif ( client_rqst_risings(i) = '1' ) then
					client_rqst_flags(i) <= '1';
				end if;
				
			
			end if;
		end process;
		
		client_rqst_risings(i) <= client_rqsts(i) and client_enables(i) and not client_rqst_df0s(i);
		client_rdys(i) <= not client_rqst_flags(i);
	
	end generate;
	
	-----------------------------------------------------------------------------------
	
	process ( clk, rst )
	begin
		if ( rst = '1' ) then
			cnt <= 0;
			server_rqst_flag <= '0';
			server_rqst_flag_df0 <= '0';
			server_rdy_df0 <= '1';
			server_rqst <= '0';
			index_2_serve <= 0;
		elsif ( rising_edge(clk) ) then
		
			if ( server_rdy_rising = '1' ) then
				if ( cnt < no_clients-1 ) then
					if ( priority_type = '1' ) then
						cnt <= cnt + 1;
					end if;
				else
					cnt <= 0;
				end if;
			end if;
			
			if ( server_rdy_rising = '1' ) then server_rqst_flag <= '0';
			elsif ( unsigned(ordered_requests) /= 0 ) then server_rqst_flag <= '1';
			else server_rqst_flag <= '0';
			end if;
			
			server_rqst <= server_rqst_flag_rising;
			server_rqst_flag_df0 <= server_rqst_flag;
			server_rdy_df0 <= server_rdy;
			
			if ( server_rqst_flag_rising = '1' ) then
				index_2_serve <= mux_chain_out;
			end if;
		
		end if;
	end process;
	
	ordered_requests <= std_logic_vector(rotate_right(unsigned(client_rqst_flags), cnt));
	server_rdy_rising <= server_rdy and not server_rdy_df0;
	server_rqst_flag_rising <= server_rqst_flag and not server_rqst_flag_df0;
	
	-----------------------------------------------------------------------------------
	
	L_MUX_CHAIN_GENERATE: for i in 0 to no_clients-2 generate
		mux_chain(i) <= i when ordered_requests(i) = '1' else mux_chain(i+1);
	end generate;
	mux_chain(no_clients-1) <= no_clients-1 when ordered_requests(no_clients-1) = '1' else 0;
	
	mux_chain_out <= (mux_chain(0) + cnt) rem (no_clients);

end architecture rtl;