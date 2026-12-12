library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
---------------------------------------------------------------------------------------------------
entity mmio_bram is
	generic (
		init:					integer					:= 0;
		initfile_path:			string					:= "";
		initfile_format:		string					:= "HEX";
		imitated_hs_latency:	integer range 0 to 10;
		aw:						integer range 3 to 16;
		dw:						integer range 4 to 16;
		address_low:			integer range 0 to 65528;
		address_high:			integer range 7 to 65535
	);
	
	port (
		clk:							in	std_logic;
		rst:							in	std_logic;
		
		-- MMIO slave interface
		read_strobe_from_cpu:			in	std_logic;
		write_strobe_from_cpu:			in	std_logic;
		ready_2_cpu:					out	std_logic;
		address_from_cpu:				in	std_logic_vector (15 downto 0);
		data_from_cpu:					in	std_logic_vector (15 downto 0);
		data_2_cpu:						out	std_logic_vector (15 downto 0)
	);
end entity mmio_bram;
---------------------------------------------------------------------------------------------------
architecture rtl of mmio_bram is
		
	-- Metastable filter resources	
	signal write_strobe_from_cpu_df0:		std_logic;
	signal write_strobe_from_cpu_df1:		std_logic;
	signal read_strobe_from_cpu_df0:		std_logic;
	signal read_strobe_from_cpu_df1:		std_logic;
	
	type state_t is (
		idle,
		write_1, write_2, write_3,
		read_1, read_2, read_3,
		wait_for_deassert_strobes
	);
	signal state: state_t;
	
	signal cs:					std_logic;
	signal s_data_2_cpu:		std_logic_vector (15 downto 0);
	signal s_ready_2_cpu:		std_logic;
	signal wstrobe_ram:			std_logic;
	signal rstrobe_ram:			std_logic;
	signal waddr_ram:			std_logic_vector (aw-1 downto 0);
	signal raddr_ram:			std_logic_vector (aw-1 downto 0);
	signal din_ram:				std_logic_vector (dw-1 downto 0);
	signal dout_ram:			std_logic_vector (dw-1 downto 0);
	signal rdy2wr_ram:			std_logic;
	signal rdy2rd_ram:			std_logic;
	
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
		cs <= '1' when (unsigned(address_from_cpu) >= address_low and unsigned(address_from_cpu) <= address_high) else '0';
		ready_2_cpu <= s_ready_2_cpu when cs = '1' else '0';
		data_2_cpu <= s_data_2_cpu when cs = '1' else (others => '0');
	end block;
	
	--------------------------------------------------------
	--------------------------------------------------------
	--------------------------------------------------------
	
	L_MMIO_PERIPHERAL_ADAPTER: process ( clk, rst )
	begin
		if ( rst = '1' ) then
			state <= idle;
			s_ready_2_cpu <= '0';
			s_data_2_cpu <= (others => '0');
			din_ram <= (others => '0');
			wstrobe_ram <= '0';
			rstrobe_ram <= '0';
			waddr_ram <= (others => '0');
			raddr_ram <= (others => '0');
		elsif ( rising_edge(clk) ) then
			case state is
				when idle	=>	s_ready_2_cpu <= '1';
								
								-- Handle CPU writes
								if ( write_strobe_from_cpu_df1 = '1' and cs = '1' ) then
									s_ready_2_cpu <= '0';
									state <= write_1;
								end if;
								
								-- Handle CPU reads
								if ( read_strobe_from_cpu_df1 = '1' and cs = '1') then
									s_ready_2_cpu <= '0';
									state <= read_1;
								end if;
				
				----------------------------------------------------------------------------------------------
				
				when write_1	=>	waddr_ram <= std_logic_vector(unsigned(address_from_cpu(aw-1 downto 0)) - address_low);
									din_ram <= data_from_cpu(dw-1 downto 0);
									wstrobe_ram <= '1';
									state <= write_2;
									
				when write_2	=>	wstrobe_ram <= '0';
									state <= write_3;
									
				when write_3	=>	if ( rdy2wr_ram = '1' ) then
										state <= wait_for_deassert_strobes;
									end if;
									
				when read_1		=>	raddr_ram <= std_logic_vector(unsigned(address_from_cpu(aw-1 downto 0)) - address_low);
									rstrobe_ram <= '1';
									state <= read_2;
									
				when read_2		=>	rstrobe_ram <= '0';
									state <= read_3;
									
				when read_3		=>	if ( rdy2rd_ram = '1' ) then
										s_data_2_cpu(dw-1 downto 0) <= dout_ram;
										s_data_2_cpu(15 downto dw) <= (others => '0');
										state <= wait_for_deassert_strobes;
									end if;
				
				----------------------------------------------------------------------------------------------
				
				when wait_for_deassert_strobes	=>	if ( read_strobe_from_cpu_df1 = '0' and write_strobe_from_cpu_df1 = '0' ) then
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
	
	L_BRAM:	entity work.singleclock_dualport_ram_hswrp(rtl)
				generic map (
					aw					=> aw,
					dw					=> dw,
					init				=> init,
					initfile_path		=> initfile_path,
					initfile_format		=> initfile_format,
					imitated_hs_latency	=> imitated_hs_latency
				)
				
				port map (
					clk			=> clk,
					rst			=> rst,
					waddr		=> waddr_ram,
					raddr		=> raddr_ram,
					wstrobe		=> wstrobe_ram,
					rstrobe		=> rstrobe_ram,
					rdy2rd		=> rdy2rd_ram,
					rdy2wr		=> rdy2wr_ram,
					din			=> din_ram,
					dout		=> dout_ram
				);

end architecture rtl;
---------------------------------------------------------------------------------------------------