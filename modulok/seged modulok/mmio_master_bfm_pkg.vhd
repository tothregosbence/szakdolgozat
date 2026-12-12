library ieee;
use ieee.std_logic_1164.all;
---------------------------------------------------------------------------------------------------
package mmio_master_bfm_pkg is
	
	procedure mmio_master_write_bfm (
		address:	in	std_logic_vector (15 downto 0);
		data:		in	std_logic_vector (15 downto 0);
		
		-- MMIO master write interface signals
		signal mmio_clk:				in	std_logic;
		signal mmio_address_2_slave:	out	std_logic_vector (15 downto 0);
		signal mmio_data_2_slave:		out	std_logic_vector (15 downto 0);
		signal mmio_write_strobe:		out	std_logic;
		signal mmio_slave_ready:		in	std_logic
	);
	
	procedure mmio_master_read_bfm (
		address:	in	std_logic_vector (15 downto 0);
		data:		out	std_logic_vector (15 downto 0);
		
		-- MMIO master read interface signals
		signal mmio_clk:				in	std_logic;
		signal mmio_address_2_slave:	out	std_logic_vector (15 downto 0);
		signal mmio_data_from_slave:	in	std_logic_vector (15 downto 0);
		signal mmio_read_strobe:		out	std_logic;
		signal mmio_slave_ready:		in	std_logic
	);
	
end package mmio_master_bfm_pkg;
---------------------------------------------------------------------------------------------------
package body mmio_master_bfm_pkg is

	procedure mmio_master_write_bfm (
		address:	in	std_logic_vector (15 downto 0);
		data:		in	std_logic_vector (15 downto 0);
		
		-- MMIO master write interface signals
		signal mmio_clk:				in	std_logic;
		signal mmio_address_2_slave:	out	std_logic_vector (15 downto 0);
		signal mmio_data_2_slave:		out	std_logic_vector (15 downto 0);
		signal mmio_write_strobe:		out	std_logic;
		signal mmio_slave_ready:		in	std_logic
	) is begin
	
		wait until rising_edge(mmio_clk);
		mmio_address_2_slave <= address;
		mmio_data_2_slave <= data;
		mmio_write_strobe <= '1';
		wait until rising_edge(mmio_clk); --utolagos beallitas:  azért kellet mivel ha címtartomány váltásnál( amikor másik periféria ismeri fel az új címet a buszon)
											-- akkor a szimulátorban egy tranziens jelenik meg amikor az egyik periféria ready jele lemegy de a másik felmegy és a vagy kapuzásnál megjelenik egy tranziens állapot
											-- ez a bfm modellben azt eredményezte, hogy lefutó élként érzékelte ezt a tranziens ami miatt a bfm modell a tranzakció következő lépésére ment ami a ready jel 1-be váltását jelentette volna
											-- ez helyzelen mivel a ready jel a valóságban még le se ment.
											-- ez éles rendszerben nem probléma mivel a processzor ezt szűri sőt szikron működés miatt nem is jön elő a probléma ez csak a bfm modell sajátossága
											-- a jelenlegi hozzáadott sor ezt fixálja de csak akkor ha a periféria clk-ja egyenlő vagy kisebb az mmio clk-val. van valamennyi tolerancia felfele is de 2-szeres esetben arra gyanakszom hogy már eltörne és ez a megoldás sem lenne helyes
		wait until falling_edge(mmio_slave_ready);
		wait until rising_edge(mmio_clk);
		mmio_write_strobe <= '0';
		wait until rising_edge(mmio_slave_ready);
		wait until rising_edge(mmio_clk);
	
	end procedure;
	
	---------------------------------------------------------------
	
	procedure mmio_master_read_bfm (
		address:	in	std_logic_vector (15 downto 0);
		data:		out	std_logic_vector (15 downto 0);
		
		-- MMIO master read interface signals
		signal mmio_clk:				in	std_logic;
		signal mmio_address_2_slave:	out	std_logic_vector (15 downto 0);
		signal mmio_data_from_slave:	in	std_logic_vector (15 downto 0);
		signal mmio_read_strobe:		out	std_logic;
		signal mmio_slave_ready:		in	std_logic
	) is begin
	
		wait until rising_edge(mmio_clk);
		mmio_address_2_slave <= address;
		mmio_read_strobe <= '1';
		wait until rising_edge(mmio_clk); --utolagos beallitas:  azért kellet mivel ha címtartomány váltásnál( amikor másik periféria ismeri fel az új címet a buszon)
											-- akkor a szimulátorban egy tranziens jelenik meg amikor az egyik periféria ready jele lemegy de a másik felmegy és a vagy kapuzásnál megjelenik egy tranziens állapot
											-- ez a bfm modellben azt eredményezte, hogy lefutó élként érzékelte ezt a tranziens ami miatt a bfm modell a tranzakció következő lépésére ment ami a ready jel 1-be váltását jelentette volna
											-- ez helyzelen mivel a ready jel a valóságban még le se ment.
											-- ez éles rendszerben nem probléma mivel a processzor ezt szűri sőt szikron működés miatt nem is jön elő a probléma ez csak a bfm modell sajátossága
											-- a jelenlegi hozzáadott sor ezt fixálja de csak akkor ha a periféria clk-ja egyenlő vagy kisebb az mmio clk-val. van valamennyi tolerancia felfele is de 2-szeres esetben arra gyanakszom hogy már eltörne és ez a megoldás sem lenne helyes
		
		wait until falling_edge(mmio_slave_ready);
		wait until rising_edge(mmio_clk);
		mmio_read_strobe <= '0';
		wait until rising_edge(mmio_slave_ready);
		wait until rising_edge(mmio_clk);
		data := mmio_data_from_slave;
		wait until rising_edge(mmio_clk);
	
	end procedure;

end package body mmio_master_bfm_pkg;
---------------------------------------------------------------------------------------------------