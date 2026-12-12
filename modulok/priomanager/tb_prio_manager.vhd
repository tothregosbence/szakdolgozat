library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity tb_prio_manager is
end entity tb_prio_manager;

architecture bhv of tb_prio_manager is
    

	signal  clk:								std_logic := '0';
	signal  rst:								std_logic := '0';
    signal cpus_r_strobe:                        std_logic_vector (1 downto 0) := (others => '0');
    signal cpus_w_strobe :                       std_logic_vector (1 downto 0) := (others => '0');
    signal bus_ready :                           std_logic := '1';
    signal rdy_2_master :                        std_logic_vector (1 downto 0) := (others => '0');
    signal rqst_2_perif :                        std_logic;
    signal index_2_serve:                        std_logic;

	
begin

	L_CLOCK: process begin
		wait for 10 ns;
		clk <= not clk;
	end process;

	L_DUV:	entity work.prio_manager(rtl)
						port map (
							clk => clk,
                            rst => rst,
                            cpus_r_strobe => cpus_r_strobe ,    
                            cpus_w_strobe => cpus_w_strobe ,    
                            bus_ready     => bus_ready     ,    
                            rdy_2_master  => rdy_2_master  ,    
                            rqst_2_perif  => rqst_2_perif ,
                            index_2_serve => index_2_serve       
						);
	

	L_TEST_SEQ: process
    begin

        wait for 67ns;
        rst <= '1';
        cpus_r_strobe <= "00";
        cpus_w_strobe <= "00";
        
        wait for 420ns;
        
        rst <= '0';
        
        wait for 42ns;
        wait until rising_edge(clk);
        cpus_w_strobe(0) <= '1';
        cpus_w_strobe(1) <= '1';
        wait until rdy_2_master(0) = '0';
        cpus_w_strobe(0) <= '0';
        
        wait until rising_edge(clk);
        if rqst_2_perif = '0' then
            wait until rqst_2_perif = '1';
        end if;
        bus_ready <= '0';
		wait for 300ns;
        bus_ready <= '1';
        wait until rdy_2_master(1) = '0';
        cpus_w_strobe(1) <= '0';
        wait until rising_edge(clk);
        if rqst_2_perif = '0' then
            wait until rqst_2_perif = '1';
        end if;
        bus_ready <= '0';
        wait for 300ns;
        bus_ready <= '1';
        wait;
	end process;

end architecture bhv;