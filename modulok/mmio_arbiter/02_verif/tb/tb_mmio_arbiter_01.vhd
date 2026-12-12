library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.acu_bfm_read_write_pkg.all;

entity tb_mmio_arbiter_01 is
end entity tb_mmio_arbiter_01;

architecture bhv of tb_mmio_arbiter_01 is

	constant clk_period_m0:				time								:= 10 ns;
	constant clk_period_m1:				time								:= 5 ns;
	constant clk_period_m2:				time								:= 100 ns;
	constant clk_period_m3:				time								:= 30 ns;
	constant clk_period_arb:			time								:= 12 ns;
	constant clk_period_slave:			time								:= 21 ns;
	
	signal clk_m0:						std_logic							:= '0';
	signal clk_m1:						std_logic							:= '0';
	signal clk_m2:						std_logic							:= '0';
	signal clk_m3:						std_logic							:= '0';
	signal clk_arb:						std_logic							:= '0';
	signal clk_slave:					std_logic							:= '0';
	
	signal as_reset_n:					std_logic							:= '0';
	signal master_enables:				std_logic_vector (3 downto 0)		:= "1111";
	signal priority_type:				std_logic							:= '0';			-- fixed
	
	-- Master #0
	signal generate_read_m0:			std_logic							:= '0';
	signal generate_write_m0:			std_logic							:= '0';
	signal address_2_bfm_0:				std_logic_vector (15 downto 0)		:= X"0000";
	signal data_2_bfm_0:				std_logic_vector (15 downto 0)		:= X"0000";
	signal bfm_busy_0:					std_logic;
	signal write_strobe_from_m0:		std_logic;
	signal read_strobe_from_m0:			std_logic;
	signal ready_2_m0:					std_logic;
	signal address_from_m0:				std_logic_vector (15 downto 0);
	signal data_2_m0:					std_logic_vector (15 downto 0);
	signal data_from_m0:				std_logic_vector (15 downto 0);
	
	-- Master #1
	signal generate_read_m1:			std_logic							:= '0';
	signal generate_write_m1:			std_logic							:= '0';
	signal address_2_bfm_1:				std_logic_vector (15 downto 0)		:= X"0000";
	signal data_2_bfm_1:				std_logic_vector (15 downto 0)		:= X"0000";
	signal bfm_busy_1:					std_logic;
	signal write_strobe_from_m1:		std_logic;
	signal read_strobe_from_m1:			std_logic;
	signal ready_2_m1:					std_logic;
	signal address_from_m1:				std_logic_vector (15 downto 0);
	signal data_2_m1:					std_logic_vector (15 downto 0);
	signal data_from_m1:				std_logic_vector (15 downto 0);
	
	-- Master #2
	signal generate_read_m2:			std_logic							:= '0';
	signal generate_write_m2:			std_logic							:= '0';
	signal address_2_bfm_2:				std_logic_vector (15 downto 0)		:= X"0000";
	signal data_2_bfm_2:				std_logic_vector (15 downto 0)		:= X"0000";
	signal bfm_busy_2:					std_logic;
	signal write_strobe_from_m2:		std_logic;
	signal read_strobe_from_m2:			std_logic;
	signal ready_2_m2:					std_logic;
	signal address_from_m2:				std_logic_vector (15 downto 0);
	signal data_2_m2:					std_logic_vector (15 downto 0);
	signal data_from_m2:				std_logic_vector (15 downto 0);
	
	-- Master #3
	signal generate_read_m3:			std_logic							:= '0';
	signal generate_write_m3:			std_logic							:= '0';
	signal address_2_bfm_3:				std_logic_vector (15 downto 0)		:= X"0000";
	signal data_2_bfm_3:				std_logic_vector (15 downto 0)		:= X"0000";
	signal bfm_busy_3:					std_logic;
	signal write_strobe_from_m3:		std_logic;
	signal read_strobe_from_m3:			std_logic;
	signal ready_2_m3:					std_logic;
	signal address_from_m3:				std_logic_vector (15 downto 0);
	signal data_2_m3:					std_logic_vector (15 downto 0);
	signal data_from_m3:				std_logic_vector (15 downto 0);
	
	-- Slave
	signal read_strobe_2_slave:			std_logic;
	signal write_strobe_2_slave:		std_logic;
	signal ready_from_slave:			std_logic;
	signal address_2_slave:				std_logic_vector (15 downto 0);
	signal data_2_slave:				std_logic_vector (15 downto 0);
	signal data_from_slave:				std_logic_vector (15 downto 0);

begin

	L_CLOCK_M0:	process begin
		wait for clk_period_m0 / 2;
		clk_m0 <= not clk_m0;
	end process;
	
	L_CLOCK_M1:	process begin
		wait for 12 ns;
		loop
			wait for clk_period_m1 / 2;
			clk_m1 <= not clk_m1;
		end loop;
	end process;
	
	L_CLOCK_M2:	process begin
		wait for 25 ns;
		loop
			wait for clk_period_m2 / 2;
			clk_m2 <= not clk_m2;
		end loop;
	end process;
	
	L_CLOCK_M3:	process begin
		wait for 37 ns;
		loop
			wait for clk_period_m3 / 2;
			clk_m3 <= not clk_m3;
		end loop;
	end process;
	
	L_CLOCK_ARBITER:	process begin
		wait for 45 ns;
		loop
			wait for clk_period_arb / 2;
			clk_arb <= not clk_arb;
		end loop;
	end process;
	
	L_CLOCK_SLAVE:	process begin
		wait for 14 ns;
		loop
			wait for clk_period_slave / 2;
			clk_slave <= not clk_slave;
		end loop;
	end process;
	
	------------------------------------------------------------------------------------
	
	L_M0:	entity work.acu_mmio_bfm(behavior)
				port map (
					generate_read_cycle						=> generate_read_m0,
					generate_write_cycle					=> generate_write_m0,
					address									=> address_2_bfm_0,
					data_2_write							=> data_2_bfm_0,
					data_read								=> open,
					busy									=> bfm_busy_0,
					interrupt_received_and_acknowledged		=> open,
					clk										=> clk_m0,
					intr_rqst								=> '0',
					intr_ack								=> open,
					write_strobe							=> write_strobe_from_m0,
					read_strobe								=> read_strobe_from_m0,
					dmem_ready								=> ready_2_m0,
					address_2_dmem							=> address_from_m0,
					data_from_dmem							=> data_2_m0,
					data_2_dmem								=> data_from_m0
				);
				
	------------------------------------------------------------------------------------
	
	L_M1:	entity work.acu_mmio_bfm(behavior)
				port map (
					generate_read_cycle						=> generate_read_m1,
					generate_write_cycle					=> generate_write_m1,
					address									=> address_2_bfm_1,
					data_2_write							=> data_2_bfm_1,
					data_read								=> open,
					busy									=> bfm_busy_1,
					interrupt_received_and_acknowledged		=> open,
					clk										=> clk_m1,
					intr_rqst								=> '0',
					intr_ack								=> open,
					write_strobe							=> write_strobe_from_m1,
					read_strobe								=> read_strobe_from_m1,
					dmem_ready								=> ready_2_m1,
					address_2_dmem							=> address_from_m1,
					data_from_dmem							=> data_2_m1,
					data_2_dmem								=> data_from_m1
				);
				
	------------------------------------------------------------------------------------
	
	L_M2:	entity work.acu_mmio_bfm(behavior)
				port map (
					generate_read_cycle						=> generate_read_m2,
					generate_write_cycle					=> generate_write_m2,
					address									=> address_2_bfm_2,
					data_2_write							=> data_2_bfm_2,
					data_read								=> open,
					busy									=> bfm_busy_2,
					interrupt_received_and_acknowledged		=> open,
					clk										=> clk_m2,
					intr_rqst								=> '0',
					intr_ack								=> open,
					write_strobe							=> write_strobe_from_m2,
					read_strobe								=> read_strobe_from_m2,
					dmem_ready								=> ready_2_m2,
					address_2_dmem							=> address_from_m2,
					data_from_dmem							=> data_2_m2,
					data_2_dmem								=> data_from_m2
				);
				
	------------------------------------------------------------------------------------
	
	L_M3:	entity work.acu_mmio_bfm(behavior)
				port map (
					generate_read_cycle						=> generate_read_m3,
					generate_write_cycle					=> generate_write_m3,
					address									=> address_2_bfm_3,
					data_2_write							=> data_2_bfm_3,
					data_read								=> open,
					busy									=> bfm_busy_3,
					interrupt_received_and_acknowledged		=> open,
					clk										=> clk_m3,
					intr_rqst								=> '0',
					intr_ack								=> open,
					write_strobe							=> write_strobe_from_m3,
					read_strobe								=> read_strobe_from_m3,
					dmem_ready								=> ready_2_m3,
					address_2_dmem							=> address_from_m3,
					data_from_dmem							=> data_2_m3,
					data_2_dmem								=> data_from_m3
				);
				
	------------------------------------------------------------------------------------
	
	L_ARBITER:	entity work.mmio_arbiter(rtl)
					port map (
						clk									=> clk_arb,
						as_reset_n							=> as_reset_n,
						master_enables						=> master_enables,
						priority_type						=> priority_type,
						
						read_strobe_from_master_0			=> read_strobe_from_m0,
						write_strobe_from_master_0			=> write_strobe_from_m0,
						ready_2_master_0					=> ready_2_m0,
						address_from_master_0				=> address_from_m0,
						data_from_master_0					=> data_from_m0,
						data_2_master_0						=> data_2_m0,
						
						read_strobe_from_master_1			=> read_strobe_from_m1,
						write_strobe_from_master_1			=> write_strobe_from_m1,
						ready_2_master_1					=> ready_2_m1,
						address_from_master_1				=> address_from_m1,
						data_from_master_1					=> data_from_m1,
						data_2_master_1						=> data_2_m1,
															   
						read_strobe_from_master_2			=> read_strobe_from_m2,
						write_strobe_from_master_2			=> write_strobe_from_m2,
						ready_2_master_2					=> ready_2_m2,
						address_from_master_2				=> address_from_m2,
						data_from_master_2					=> data_from_m2,
						data_2_master_2						=> data_2_m2,
															   
						read_strobe_from_master_3			=> read_strobe_from_m3,
						write_strobe_from_master_3			=> write_strobe_from_m3,
						ready_2_master_3					=> ready_2_m3,
						address_from_master_3				=> address_from_m3,
						data_from_master_3					=> data_from_m3,
						data_2_master_3						=> data_2_m3,
															   
						read_strobe_2_slave					=> read_strobe_2_slave,
						write_strobe_2_slave				=> write_strobe_2_slave,
						ready_from_slave					=> ready_from_slave,
						address_2_slave						=> address_2_slave,
						data_2_slave						=> data_2_slave,
						data_from_slave						=> data_from_slave,
						
						invalid_state_error					=> open,
						recover_fsm_n						=> '1'
					);
	
	------------------------------------------------------------------------------------
	
	L_SLAVE:	entity work.acu_mmio_edac_protected_shared_ram(rtl)
					generic map (
						metastable_filter_bypass_master					=> false,
						metastable_filter_bypass_slave					=> false,
						metastable_filter_bypass_reset_error_flags_n	=> false,
						metastable_filter_bypass_recover_fsm_n			=> false,
						memory_model									=> "UNPROTECTED_REG",
						prot_bram_scrubber_present						=> false,
						prot_bram_scrb_prescaler_width					=> 1,
						prot_bram_scrb_timer_width						=> 1,
						init_from_file									=> false,
						initfile_path									=> "",
						initfile_format									=> "HEX",
						address_width									=> 4,
						data_width										=> 16,
						address_low										=> 0,
						address_high									=> 15
					)
					
					port map (
						clk							=> clk_slave,
						as_reset_n					=> as_reset_n,
						read_strobe_master			=> read_strobe_2_slave,
						write_strobe_master			=> write_strobe_2_slave,
						ready_2_master				=> ready_from_slave,
						address_from_master			=> address_2_slave,
						data_from_master			=> data_2_slave,
						data_2_master				=> data_from_slave,
						read_strobe_slave			=> '0',
						write_strobe_slave			=> '0',
						ready_2_slave				=> open,
						address_from_slave			=> X"0",
						data_from_slave				=> X"0000",
						data_2_slave				=> open,
						invalid_state_error			=> open,
						recover_fsm_n				=> '1',
						recover_fsm_n_ack			=> open,
						reset_error_flags_n			=> '1',
						reset_error_flags_n_ack		=> open,
						uncorrectable_error			=> open
					);
	
	------------------------------------------------------------------------------------
	
	L_MMIO_BFM_RQSTS_0: process begin
		wait for 5 us;
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"A000", address_2_bfm_0, data_2_bfm_0, generate_write_m0, bfm_busy_0);
		
		wait for 10 us;
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"B000", address_2_bfm_0, data_2_bfm_0, generate_write_m0, bfm_busy_0);
		wait;
	end process;
	
	L_MMIO_BFM_RQSTS_1: process begin
		wait for 5 us;
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"A001", address_2_bfm_1, data_2_bfm_1, generate_write_m1, bfm_busy_1);
		-- bfm_read(std_logic_vector(to_unsigned(2, 16)), address_2_bfm_1, generate_read_m1, bfm_busy_1);
		
		wait for 10 us;
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"B001", address_2_bfm_1, data_2_bfm_1, generate_write_m1, bfm_busy_1);
		wait;
	end process;
	
	L_MMIO_BFM_RQSTS_2: process begin
		wait for 5 us;
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"A002", address_2_bfm_2, data_2_bfm_2, generate_write_m2, bfm_busy_2);
		
		wait for 10 us;
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"B002", address_2_bfm_2, data_2_bfm_2, generate_write_m2, bfm_busy_2);
		wait;
	end process;
	
	L_MMIO_BFM_RQSTS_3: process begin
		wait for 1 us;
		priority_type <= '1';
		bfm_write(std_logic_vector(to_unsigned(2, 16)), X"A003", address_2_bfm_3, data_2_bfm_3, generate_write_m3, bfm_busy_3);
		wait;
	end process;
	
	------------------------------------------------------------------------------------
	
	L_RESET: process begin
		wait for 245 ns; as_reset_n <= '1';
		wait;
	end process;

end architecture bhv;