library ieee;
use ieee.std_logic_1164.all;

entity ram_wrsync_block is
	generic (
		aw:					integer range 2 to 32;
		dw:					integer range 4 to 128
	);
	
	port (
		clk_ext, clk_ram:	in	std_logic;
		rst_ext, rst_ram:	in	std_logic;
		rdy2wr_ext:			out	std_logic;
		wstrobe_ext:		in	std_logic;
		waddr_ext:			in	std_logic_vector (aw-1 downto 0);
		din_ext:			in	std_logic_vector (dw-1 downto 0);
		rdy2wr_ram:			in	std_logic;
		wstrobe_ram:		buffer	std_logic;
		waddr_ram:			out	std_logic_vector (aw-1 downto 0);
		din_ram:			out	std_logic_vector (dw-1 downto 0)
	);
end entity ram_wrsync_block;

architecture rtl of ram_wrsync_block is

	signal wstrobe_ext_d:			std_logic;
	signal wstrobe_ext_rising:		std_logic;
	signal wstrobe_ext_tgl:			std_logic;
	signal rdy2wr_ram_tgl_df0:		std_logic;
	signal rdy2wr_ram_tgl_df1:		std_logic;
	signal rdy2wr_ram_tgl_df2:		std_logic;
	signal rdy2wr:					std_logic;
		
	signal wstrobe_ext_tgl_df0:		std_logic;
	signal wstrobe_ext_tgl_df1:		std_logic;
	signal wstrobe_ext_tgl_df2:		std_logic;
	signal wstrobe:					std_logic;
	signal rdy2wr_ram_d:			std_logic;
	signal rdy2wr_ram_tgl:			std_logic;
	signal rdy2wr_ram_tmp:			std_logic;
	signal rdy2wr_ram_rising:		std_logic;

begin

	L_EXT_BLOCK: process ( clk_ext, rst_ext )
	begin
		if ( rst_ext = '1' ) then
			wstrobe_ext_d <= '0';
			wstrobe_ext_tgl <= '0';
			rdy2wr_ram_tgl_df0 <= '0';
			rdy2wr_ram_tgl_df1 <= '0';
			rdy2wr_ram_tgl_df2 <= '0';
			rdy2wr_ext <= '1';
		elsif ( rising_edge(clk_ext) ) then
			
			wstrobe_ext_d <= wstrobe_ext;
			
			if ( wstrobe_ext_rising = '1' ) then
				wstrobe_ext_tgl <= not wstrobe_ext_tgl;
			end if;
			
			rdy2wr_ram_tgl_df0 <= rdy2wr_ram_tgl;
			rdy2wr_ram_tgl_df1 <= rdy2wr_ram_tgl_df0;
			rdy2wr_ram_tgl_df2 <= rdy2wr_ram_tgl_df1;
			
			if ( wstrobe_ext_rising = '1' ) then
				rdy2wr_ext <= '0';
			elsif ( rdy2wr = '1' ) then
				rdy2wr_ext <= '1';
			end if;
			
		end if;
	end process;
	wstrobe_ext_rising <= wstrobe_ext and not wstrobe_ext_d;
	rdy2wr <= rdy2wr_ram_tgl_df2 xor rdy2wr_ram_tgl_df1;
	
	---------------------------------------------
	
	L_INT_BLOCK: process ( clk_ram, rst_ram )
	begin
		if ( rst_ram = '1' ) then
			wstrobe_ext_tgl_df0 <= '0';
			wstrobe_ext_tgl_df1 <= '0';
			wstrobe_ext_tgl_df2 <= '0';
			wstrobe_ram <= '0';
			waddr_ram <= (others => '0');
			din_ram <= (others => '0');
			rdy2wr_ram_d <= '1';
			rdy2wr_ram_tgl <= '0';
		elsif ( rising_edge(clk_ram) ) then
			
			wstrobe_ext_tgl_df0 <= wstrobe_ext_tgl;
			wstrobe_ext_tgl_df1 <= wstrobe_ext_tgl_df0;
			wstrobe_ext_tgl_df2 <= wstrobe_ext_tgl_df1;
			
			wstrobe_ram <= wstrobe;
			
			if ( wstrobe = '1' ) then
				waddr_ram <= waddr_ext;
				din_ram <= din_ext;
			end if;
			
			rdy2wr_ram_d <= rdy2wr_ram_tmp;
			
			if ( rdy2wr_ram_rising = '1' ) then
				rdy2wr_ram_tgl <= not rdy2wr_ram_tgl;
			end if;
			
		end if;
	end process;
	wstrobe <= wstrobe_ext_tgl_df2 xor wstrobe_ext_tgl_df1;
	rdy2wr_ram_tmp <= '0' when wstrobe_ram = '1' else rdy2wr_ram;
	rdy2wr_ram_rising <= rdy2wr_ram_tmp and not rdy2wr_ram_d;
	
	---------------------------------------------

end architecture;