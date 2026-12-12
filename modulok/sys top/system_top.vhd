library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_map.all;

--2 cpu, reset sync mmio bram, 
--FPAU
--what needs to be done: signal width need to be checked.
--signal assigment and default values need to be checked
-- signal connection check 
--address assigment per cpu:
/*
            - 2 perif 
                bram 00 to ff with this config
                fixed point 4 addresses
            -1 mmio intr controller 
            -registry adrress 
                2 address
*/      
--py setup 


entity system_top is 
    
    port(
        clk_50Mhz: in std_logic;
        rst_n_raw: in std_logic;
        --todo port for bootstrap
        --bootstrap1 
        frimware_update_ok_cpu1: out std_logic;
        firmware_update_failed_cpu1: out std_logic;
        firmware_rx_cpu1: in std_logic;
        
        frimware_update_ok_cpu2: out std_logic;
        firmware_update_failed_cpu2: out std_logic;
        firmware_rx_cpu2: in std_logic;
        rx : in std_logic;
        tx : out std_logic
    );

end entity system_top;

architecture rtl of system_top is 
--mmio sys cont param

-- bram can be from 
--x"1000" to x"2000"
-- FPAU can be from 
--x"3000" to x"30ff"
--intr controller for both is:
--x"0008" x"0009" x"000A" x"000B"

--reg bits are x"0000" x"0001"
    constant REG_BASE_ADD : std_logic_vector (15 downto 0) := x"0000";
    constant SLAVE_PERIF : integer := 5;
    constant SLAVE_PERIF_B1 : integer := 3;
    constant SLAVE_PERIF_B2 : integer := 2;
    constant ADDR_MAP_BUS_1 : address_map_array_t := (0 => (base_addr => x"1000", high_addr => x"1063"),1 => (base_addr => x"1064", high_addr => x"10CA"),2 => (base_addr => x"10CB", high_addr => x"10FF"));
    constant ADDR_MAP_BUS_2 : address_map_array_t := (0 => (base_addr => x"3000", high_addr => x"30ff"),1 => (base_addr => x"4000", high_addr => x"40ff"));
    constant ACM1_CPUID : integer := 0;
    constant ACM2_CPUID : integer := 1;
    constant REG_BITS : integer := 5;
    constant PRIORITY_CPU : integer := 0;
    constant NUM_INTR_PERIF : integer := 5;
    constant ADDR_MASK_VECTOR1 : integer range 0 to 65535 := 8;
    constant ADDR_SOURCE_INDEX1 : integer range 0 to 65535 := 9;
    constant ADDR_PRIO_TYPE1 : integer range 0 to 65535 := 10;
    constant ADDR_SOURCE_ACK1 : integer range 0 to 65535 := 11;
    constant ADDR_MASK_VECTOR2 : integer range 0 to 65535 := 8;
    constant ADDR_SOURCE_INDEX2 : integer range 0 to 65535 := 9;
    constant ADDR_PRIO_TYPE2 : integer range 0 to 65535 := 10;
    constant ADDR_SOURCE_ACK2 : integer range 0 to 65535 := 11;

--cpu1 param
    constant imem_address_width_cpu1 : integer                      := 12; --todo fill paramater
    constant init_imem_from_file_cpu1 : integer                     := 0;
	constant imem_initfile_path_cpu1 : string                       := "G:\My Drive\egyetem jegyzetek\6felev\onlab\dokumentumok\asm\kimenet\parhuzamos_es_utkozes_cpu1.abc";
	constant interrupt_vector_cpu1 : std_logic_vector (15 downto 0) := x"0040";
--cpu2 param
    constant imem_address_width_cpu2 : integer                      := 12; 
    constant init_imem_from_file_cpu2 : integer                     := 0;
    constant imem_initfile_path_cpu2 : string                       := "G:\My Drive\egyetem jegyzetek\6felev\onlab\dokumentumok\asm\kimenet\parhuzamos_es_utkozes_cpu2.abc";
    constant interrupt_vector_cpu2 : std_logic_vector(15 downto 0)  := x"0040";


    --fixed point constants
    constant address_op1                : integer := 12288;
    constant address_op2                : integer := 12289;
    constant address_operator_status    : integer := 12290;
    constant address_result             : integer := 12291;
    constant operand_size               : integer := 16;
    constant fraction_part_size         : integer := 4;


    --bootstrap 1 and 2 const todo actual value
    constant bit_delay_counter_max_cpu1: integer range 20 to  100000 := 434;
    constant bootmem_address_width_cpu1: integer := 12;
    constant bit_delay_counter_max_cpu2: integer range 20 to  100000 := 434;
    constant bootmem_address_width_cpu2: integer := 12;
    
    
    
    signal rst_sync : std_logic;
    signal rst_raw : std_logic;
    --cpu1 mmio interface
    signal read_strobe_cpu1         : std_logic;
    signal write_strobe_cpu1        : std_logic;
    signal address_from_cpu_cpu1    : std_logic_vector (15 downto 0);
    signal data_from_cpu_cpu1       : std_logic_vector (15 downto 0);
    signal data_2_cpu_cpu1          : std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu1         : std_logic;
    --cpu2 mmio interface
    signal read_strobe_cpu2 : std_logic ;
    signal write_strobe_cpu2 : std_logic ;
    signal address_from_cpu_cpu2 : std_logic_vector (15 downto 0) ;
    signal data_from_cpu_cpu2 : std_logic_vector (15 downto 0) ;
    signal data_2_cpu_cpu2 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu2 : std_logic;
    
    --bus 1 interace 
    signal read_strobe_bus1 : std_logic;
    signal write_strobe_bus1 : std_logic;
    signal address_bus1 : std_logic_vector (15 downto 0);
    signal data_from_cpu_bus1 : std_logic_vector (15 downto 0);
    signal data_2_cpu_bus1 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_bus1 : std_logic ;
    signal cpu_id_bus1 : std_logic;
    
    
    --bus 2  interace
    signal read_strobe_bus2 : std_logic;
    signal write_strobe_bus2 : std_logic;
    signal address_bus2 : std_logic_vector (15 downto 0);
    signal data_from_cpu_bus2 : std_logic_vector (15 downto 0);
    signal data_2_cpu_bus2 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_bus2 : std_logic ;
    signal cpu_id_bus2 : std_logic;
    
    --intr downstream interface
    signal intr_signals : std_logic_vector(SLAVE_PERIF-1 downto 0) ;
    signal intr_acks : std_logic_vector(SLAVE_PERIF-1 downto 0);
    
    --intr inteface cpu1 
    signal intr_ack_cpu1 : std_logic;
    signal intr_signal_cpu1 : std_logic;
    --intr inteface cpu2 
    signal intr_ack_cpu2 : std_logic ;
    signal intr_signal_cpu2 : std_logic;

    --ram perif
    signal ram_data_2_cpu : std_logic_vector(15 downto 0);
    signal ram_ready_2_cpu : std_logic;

    --fixed point
    signal fixpau_data_2_cpu: std_logic_vector(15 downto 0);
    signal fixpau_ready_2_cpu: std_logic;
--todo const
--done signal width

--bootstrap 2 signal
    --bootstrap specific not needid for simulation
    
    signal bootstrap_boot_mode_cpu1         : std_logic_vector (1 downto 0);
    /*signal frimware_update_ok_cpu1          : std_logic;
    signal firmware_update_failed_cpu1      : std_logic;
    signal firmware_rx_cpu1                 : std_logic; */   
    signal bootmem_ifa_error_flag_cpu1      : std_logic;

    signal cpu_firmware_reset_cpu1          : std_logic;
    signal imem_rdy2wr_cpu1                 : std_logic;
    signal imem_wstrobe_cpu1                : std_logic;
    signal imem_waddr_cpu1                  : std_logic_vector(imem_address_width_cpu1-1 downto 0);
    signal imem_din_cpu1                    : std_logic_vector(15 downto 0);
    --bootstrap specific not needid for simulation
    
    signal bootmem_rdywr_cpu1               : std_logic;
    signal bootmem_wstrobe_cpu1             : std_logic;
    signal bootmem_waddr_cpu1               : std_logic_vector (bootmem_address_width_cpu1-1 downto 0);
    signal bootmem_din_cpu1                 : std_logic_vector (7 downto 0);
    signal bootmem_rdy2rd_cpu1              : std_logic;
    signal bootmem_rstrobe_cpu1             : std_logic;
    signal bootmem_raddr_cpu1               : std_logic_vector (bootmem_address_width_cpu1-1 downto 0);
    signal bootmem_dout_cpu1                : std_logic_vector (7 downto 0);


    --bootstrap 2 signal
    --bootstrap specific not needed for simulation

    signal bootstrap_boot_mode_cpu2         : std_logic_vector (1 downto 0);
    /*signal frimware_update_ok_cpu2          : std_logic;
    signal firmware_update_failed_cpu2      : std_logic;
    signal firmware_rx_cpu2                 : std_logic; */   
    signal bootmem_ifa_error_flag_cpu2      : std_logic;

    signal cpu_firmware_reset_cpu2          : std_logic;
    signal imem_rdy2wr_cpu2                 : std_logic;
    signal imem_wstrobe_cpu2                : std_logic;
    signal imem_waddr_cpu2                  : std_logic_vector(imem_address_width_cpu2-1 downto 0);
    signal imem_din_cpu2                    : std_logic_vector(15 downto 0);
    --bootstrap specific not needed for simulation

    signal bootmem_rdywr_cpu2               : std_logic;
    signal bootmem_wstrobe_cpu2             : std_logic;
    signal bootmem_waddr_cpu2               : std_logic_vector (bootmem_address_width_cpu2-1 downto 0);
    signal bootmem_din_cpu2                 : std_logic_vector (7 downto 0);
    signal bootmem_rdy2rd_cpu2              : std_logic;
    signal bootmem_rstrobe_cpu2             : std_logic;
    signal bootmem_raddr_cpu2               : std_logic_vector (bootmem_address_width_cpu1-1 downto 0);
    signal bootmem_dout_cpu2                : std_logic_vector (7 downto 0);
    --uart
    signal uart_data_2_cpu : std_logic_vector(15 downto 0);
    signal uart_ready_2_cpu : std_logic;
    
begin


    L_RESET: block begin
        rst_raw <= not rst_n_raw; 
    end block;
    ready_2_cpu_bus1 <= ram_ready_2_cpu;
    data_2_cpu_bus1 <= ram_data_2_cpu;
    ready_2_cpu_bus2 <= fixpau_ready_2_cpu or uart_ready_2_cpu;
    data_2_cpu_bus2 <= fixpau_data_2_cpu or uart_data_2_cpu;
    intr_signals(2 downto 0) <= "000";

L_RESET_SYNC: entity work.reset_synchronizer(rtl)
    port map(
        clk => clk_50Mhz,
        rst_raw => rst_raw,
        rst_sync => rst_sync
    );



L_CPU1: entity work.cpu(rtl)
        generic map(
            imem_address_width  => imem_address_width_cpu1,
            init_imem_from_file	=> init_imem_from_file_cpu1,
            imem_initfile_path	=>	imem_initfile_path_cpu1,
            imem_initfile_format =>	"HEX",
            reset_vector    	=>	x"0000",
            interrupt_vector	=>	interrupt_vector_cpu1
        )
        port map(--todo  should be done
            clk_core            => clk_50Mhz,
            rst_core            => rst_sync,
            firmware_reset      => cpu_firmware_reset_cpu1,
            clk_bootstrap       => clk_50Mhz,
            rst_bootstrap       => rst_sync,
            bootstrap_rdy2wr    => imem_rdy2wr_cpu1,
            bootstrap_wstrobe   => imem_wstrobe_cpu1,
            bootstrap_waddr     => imem_waddr_cpu1,
            bootstrap_din       => imem_din_cpu1,
            clk_intr_src        => clk_50Mhz,
            rst_intr_src        => rst_sync,
            intr_rqst           => intr_signal_cpu1,
            intr_ack            => intr_ack_cpu1,
            address_2_periph    => address_from_cpu_cpu1, 
            data_2_periph       => data_from_cpu_cpu1,
            write_strobe        => write_strobe_cpu1,
            read_strobe         => read_strobe_cpu1,
            periph_ready        => ready_2_cpu_cpu1,
            data_from_periph    => data_2_cpu_cpu1
            );



L_CPU2: entity work.cpu(rtl)
        generic map(
            imem_address_width      => imem_address_width_cpu2,
            init_imem_from_file	    => init_imem_from_file_cpu2,
            imem_initfile_path	    =>	imem_initfile_path_cpu2,
            imem_initfile_format    =>	"HEX",
            reset_vector    	    =>	x"0000",
            interrupt_vector	    =>	interrupt_vector_cpu2
        )
        port map( -- todo should be done
            clk_core =>             clk_50Mhz,
            rst_core =>             rst_sync,
            firmware_reset =>       cpu_firmware_reset_cpu2,
            clk_bootstrap =>        clk_50Mhz,
            rst_bootstrap =>        rst_sync,
            bootstrap_rdy2wr =>     imem_rdy2wr_cpu2,
            bootstrap_wstrobe =>    imem_wstrobe_cpu2,
            bootstrap_waddr =>      imem_waddr_cpu2,
            bootstrap_din =>        imem_din_cpu2,
            clk_intr_src =>         clk_50Mhz,
            rst_intr_src =>         rst_sync,
            intr_rqst =>            intr_signal_cpu2,
            intr_ack =>             intr_ack_cpu2,
            address_2_periph =>     address_from_cpu_cpu2,
            data_2_periph =>        data_from_cpu_cpu2,
            write_strobe =>         write_strobe_cpu2,
            read_strobe =>          read_strobe_cpu2,
            periph_ready =>         ready_2_cpu_cpu2,
            data_from_periph =>     data_2_cpu_cpu2
        );





L_MMIO_SYS_CONT: entity work.mmio_sys_controller_top(rtl)
        generic map (
            REG_BASE_ADD       => REG_BASE_ADD,
            SLAVE_PERIF        => SLAVE_PERIF,
            SLAVE_PERIF_B1     => SLAVE_PERIF_B1,
            SLAVE_PERIF_B2     => SLAVE_PERIF_B2,
            ADDR_MAP_BUS_1     => ADDR_MAP_BUS_1,
            ADDR_MAP_BUS_2     => ADDR_MAP_BUS_2,
            ACM1_CPUID         => ACM1_CPUID,
            ACM2_CPUID         => ACM2_CPUID,
            REG_BITS           => REG_BITS,
            PRIORITY_CPU       => PRIORITY_CPU,
            NUM_INTR_PERIF     => NUM_INTR_PERIF,
            ADDR_MASK_VECTOR1  => ADDR_MASK_VECTOR1,
            ADDR_SOURCE_INDEX1 => ADDR_SOURCE_INDEX1,
            ADDR_PRIO_TYPE1    => ADDR_PRIO_TYPE1,
            ADDR_SOURCE_ACK1   => ADDR_SOURCE_ACK1,
            ADDR_MASK_VECTOR2  => ADDR_MASK_VECTOR2,
            ADDR_SOURCE_INDEX2 => ADDR_SOURCE_INDEX2,
            ADDR_PRIO_TYPE2    => ADDR_PRIO_TYPE2,
            ADDR_SOURCE_ACK2   => ADDR_SOURCE_ACK2
        )
        port map (
            clk                   => clk_50Mhz,
            rst                   => rst_sync,
            read_strobe_cpu1      => read_strobe_cpu1,
            write_strobe_cpu1     => write_strobe_cpu1,
            address_from_cpu_cpu1 => address_from_cpu_cpu1,
            data_from_cpu_cpu1    => data_from_cpu_cpu1,
            data_2_cpu_cpu1       => data_2_cpu_cpu1,
            ready_2_cpu_cpu1      => ready_2_cpu_cpu1,
            read_strobe_cpu2      => read_strobe_cpu2,
            write_strobe_cpu2     => write_strobe_cpu2,
            address_from_cpu_cpu2 => address_from_cpu_cpu2,
            data_from_cpu_cpu2    => data_from_cpu_cpu2,
            data_2_cpu_cpu2       => data_2_cpu_cpu2,
            ready_2_cpu_cpu2      => ready_2_cpu_cpu2,
            read_strobe_bus1      => read_strobe_bus1,
            write_strobe_bus1     => write_strobe_bus1,
            address_bus1          => address_bus1,
            data_from_cpu_bus1    => data_from_cpu_bus1,
            data_2_cpu_bus1       => data_2_cpu_bus1,
            ready_2_cpu_bus1      => ready_2_cpu_bus1,
            cpu_id_bus1           => cpu_id_bus1,
            read_strobe_bus2      => read_strobe_bus2,
            write_strobe_bus2     => write_strobe_bus2,
            address_bus2          => address_bus2,
            data_from_cpu_bus2    => data_from_cpu_bus2,
            data_2_cpu_bus2       => data_2_cpu_bus2,
            ready_2_cpu_bus2      => ready_2_cpu_bus2,
            cpu_id_bus2           => cpu_id_bus2,
            intr_signals          => intr_signals,
            intr_acks             => intr_acks,
            intr_ack_cpu1         => intr_ack_cpu1,
            intr_signal_cpu1      => intr_signal_cpu1,
            intr_ack_cpu2         => intr_ack_cpu2,
            intr_signal_cpu2      => intr_signal_cpu2,
            intr_src_clks         => (others => clk_50Mhz),
            intr_src_rsts         => (others => rst_sync)
        );

L_BOOTSTRAP_CPU1_GEN: if init_imem_from_file_cpu1 = 0 generate
    L_BOOTSTRAP_CPU1: entity work.bootstrap(rtl)
            generic map( --todo bootmem signal assignment
                bit_delay_counter_max   => bit_delay_counter_max_cpu1,
                imem_address_width      => imem_address_width_cpu1,
                bootmem_address_width   => bootmem_address_width_cpu1
            )
            port map(
                clk                         => clk_50Mhz,
                rst                         => rst_sync,
                boot_mode                   => bootstrap_boot_mode_cpu1,
                firmware_update_ok          => frimware_update_ok_cpu1,
                firmware_update_failed      => firmware_update_failed_cpu1,
                firmware_rx                 => firmware_rx_cpu1,
                cpu_firmware_reset          => cpu_firmware_reset_cpu1,
                bootmem_ifa_error_flag      => bootmem_ifa_error_flag_cpu1,
                imem_rdy2wr                 => imem_rdy2wr_cpu1,
                imem_wstrobe                => imem_wstrobe_cpu1,
                imem_waddr                  => imem_waddr_cpu1,
                imem_din                    => imem_din_cpu1,
                bootmem_rdy2wr              => bootmem_rdywr_cpu1,
                bootmem_wstrobe             => bootmem_wstrobe_cpu1,
                bootmem_waddr               => bootmem_waddr_cpu1,
                bootmem_din                 => bootmem_din_cpu1,
                bootmem_rdy2rd              => bootmem_rdy2rd_cpu1,
                bootmem_rstrobe             => bootmem_rstrobe_cpu1,
                bootmem_raddr               => bootmem_raddr_cpu1,
                bootmem_dout                => bootmem_dout_cpu1
            );
                bootmem_rdywr_cpu1 <= '1';
                bootmem_rdy2rd_cpu1 <= '1';
                bootmem_dout_cpu1 <= (others => '0');
                bootmem_ifa_error_flag_cpu1 <= '0';
                bootstrap_boot_mode_cpu1 <= "01";
            else generate
                cpu_firmware_reset_cpu1     <= '0';
                imem_wstrobe_cpu1           <= '0';
                imem_waddr_cpu1             <= (others => '0');
                imem_din_cpu1               <= (others => '0');
            end generate L_BOOTSTRAP_CPU1_GEN;


L_BOOTSTRAP_CPU2_GEN: if init_imem_from_file_cpu2 = 0 generate
    L_BOOTSTRAP_CPU2: entity work.bootstrap(rtl)
            generic map( --todo bootmem signal assignment
                bit_delay_counter_max =>bit_delay_counter_max_cpu2,
                imem_address_width => imem_address_width_cpu2,
                bootmem_address_width =>bootmem_address_width_cpu2
            )
            port map(
                clk                         => clk_50Mhz,
                rst                         => rst_sync,
                boot_mode                   =>bootstrap_boot_mode_cpu2,
                firmware_update_ok          =>frimware_update_ok_cpu2,
                firmware_update_failed      =>firmware_update_failed_cpu2,
                firmware_rx                 =>firmware_rx_cpu2,
                cpu_firmware_reset          =>cpu_firmware_reset_cpu2,
                bootmem_ifa_error_flag      =>bootmem_ifa_error_flag_cpu2,
                imem_rdy2wr                 =>imem_rdy2wr_cpu2,
                imem_wstrobe                =>imem_wstrobe_cpu2,
                imem_waddr                  =>imem_waddr_cpu2,
                imem_din                    =>imem_din_cpu2,
                bootmem_rdy2wr              =>bootmem_rdywr_cpu2,
                bootmem_wstrobe             =>bootmem_wstrobe_cpu2,
                bootmem_waddr               =>bootmem_waddr_cpu2,
                bootmem_din                 =>bootmem_din_cpu2,
                bootmem_rdy2rd              =>bootmem_rdy2rd_cpu2,
                bootmem_rstrobe             =>bootmem_rstrobe_cpu2,
                bootmem_raddr               =>bootmem_raddr_cpu2,
                bootmem_dout                =>bootmem_dout_cpu2
            );
            
                bootmem_rdywr_cpu2 <= '1';
                bootmem_rdy2rd_cpu2 <= '1';
                bootmem_dout_cpu2 <= (others => '0');
                bootmem_ifa_error_flag_cpu2 <= '0';
                bootstrap_boot_mode_cpu2 <= "01";
            else generate
                cpu_firmware_reset_cpu2     <= '0';
                imem_wstrobe_cpu2          <= '0';
                imem_waddr_cpu2            <= (others => '0');
                imem_din_cpu2              <= (others => '0');
            end generate L_BOOTSTRAP_CPU2_GEN;

L_MMIO_BRAM: entity work.mmio_bram(rtl)
                generic map(
		            imitated_hs_latency	    => 1,
		            aw						=> 8,
		            dw						=> 16,
		            address_low			    => 4096, --done address space
		            address_high			=> 4351
	            ) 
                port map (
		            clk					    => clk_50Mhz,
		            rst					    => rst_sync,
		            read_strobe_from_cpu	=> read_strobe_bus1,
		            write_strobe_from_cpu	=> write_strobe_bus1,
		            ready_2_cpu			    => ram_ready_2_cpu,
		            address_from_cpu		=> address_bus1,
		            data_from_cpu			=> data_from_cpu_bus1,
		            data_2_cpu				=> ram_data_2_cpu
	);

L_FIXED_POINT: entity work.mmio_fixed_point(rtl)
                        generic map ( --done
                            address_op1             => address_op1,			
                            address_op2             => address_op2,			
                            address_operator_status => address_operator_status,
                            address_result          => address_result,			
                            operand_size            => operand_size,			
                            fraction_part_size      => fraction_part_size		                            
                        )

						port map (
							clk => clk_50Mhz,
                            rst => rst_sync,
                            intr_rqst => intr_signals(3),
                            intr_ack => intr_acks(3),
                            read_strobe_from_cpu => read_strobe_bus2,
                            write_strobe_from_cpu => write_strobe_bus2,
                            ready_2_cpu => fixpau_ready_2_cpu,
                            address_from_cpu => address_bus2,
                            data_from_cpu => data_from_cpu_bus2,
                            data_2_cpu => fixpau_data_2_cpu
						);
L_MMIO_UART: entity work.mmio_uart(rtl)
    generic map (
        bit_delay_counter_max     => 434,       -- 434: 115200 baud @ 50 MHz
        frame_size                => 16,
        parity                    => 0,
        rxfifo_aw                 => 4,         -- 16-byte FIFOs
        txfifo_aw                 => 4,
        generate_intr             => 1,
        address_status            => 16#4000#,
        address_rxtx_data         => 16#4001#,
        address_clear_error_flags => 16#4002#
    )
    port map (
        clk                   => clk_50Mhz,
        rst                   => rst_sync,
        rx                    => rx,
        tx                    => tx,
        intr_rqst             => intr_signals(4),
        intr_ack              => intr_acks(4),
        read_strobe_from_cpu  => read_strobe_bus2,
        write_strobe_from_cpu => write_strobe_bus2,
        ready_2_cpu           => uart_ready_2_cpu,
        address_from_cpu      => address_bus2,
        data_from_cpu         => data_from_cpu_bus2,
        data_2_cpu            => uart_data_2_cpu
    );

	
end architecture rtl;


