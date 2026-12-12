library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity prio_manager is    
	port (
		clk:								in	std_logic;
		rst:	    						in	std_logic;
        
        bus_ready:                          in  std_logic;
        index_2_serve:                      out integer range 0 to 1;
        rdy_2_master:                       out std_logic_vector(1 downto 0);
        rqst_2_perif:                       out std_logic;
        master_rqsts:                       in std_logic_vector(1 downto 0)
        );
end entity prio_manager;

architecture rtl of prio_manager is
	type state_t is (
		idle, start_serving, busy
	);
    signal next_2_serve :       std_logic;
    signal state: state_t;

begin
  	--------------------------------------------------------------------------
	L_PRIO_MANAGER: process ( clk, rst )
    begin
        if ( rst = '1' ) then
            index_2_serve <= 0;                       
            rdy_2_master  <= "11";          
            rqst_2_perif  <= '0';                     
            state <= idle;
            next_2_serve <= '0';
        elsif(rising_edge(clk)) then  
            case state is 
                when idle =>           
                        if(next_2_serve = '1')then
                            if(master_rqsts(1) = '1')then
                                index_2_serve <= 1;
                                rdy_2_master(1) <= '0';
                                rqst_2_perif <= '1';
                                next_2_serve <= '0';
                                state <= start_serving;
                            elsif(master_rqsts(0) = '1') then
                                index_2_serve <= 0;
                                rdy_2_master(0) <= '0';
                                rqst_2_perif <= '1'; 
                                state <= start_serving;
                            end if;
                        else
                            if(master_rqsts(0) = '1')then
                                index_2_serve <= 0;
                                rdy_2_master(0) <= '0';
                                rqst_2_perif <= '1';
                                next_2_serve <= '1';
                                state <= start_serving;
                            elsif(master_rqsts(1) = '1') then
                                index_2_serve <= 1;
                                rdy_2_master(1) <= '0'; 
                                rqst_2_perif <= '1';
                                state <= start_serving;
                            end if;
                        end if;   
                when start_serving =>
                            if(bus_ready = '0') then 
                                rqst_2_perif <= '0';
                                state <= busy;
                            end if;
                when busy =>
                            if(bus_ready = '1') then
                                rdy_2_master <= "11";
                                state <= idle;
                            end if;
            end case;
        end if;
    end process;
end architecture rtl;