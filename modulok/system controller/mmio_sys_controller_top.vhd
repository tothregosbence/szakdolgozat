library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_map.all;


entity mmio_sys_controller_top is
    generic(
        REG_BASE_ADD : std_logic_vector (15 downto 0);
        SLAVE_PERIF: integer;
        SLAVE_PERIF_B1: integer;
        SLAVE_PERIF_B2: integer;
        ADDR_MAP_BUS_1: address_map_array_t ;
        ADDR_MAP_BUS_2: address_map_array_t ;
        ACM1_CPUID : integer ;
        ACM2_CPUID : integer ;
        REG_BITS : integer ;
        PRIORITY_CPU : integer;
        NUM_INTR_PERIF : integer range 1 to 16;
        ADDR_MASK_VECTOR1: integer range 0 to 65535;
        ADDR_SOURCE_INDEX1: integer range 0 to 65535;
        ADDR_PRIO_TYPE1: integer range 0 to 65535;
        ADDR_SOURCE_ACK1: integer range 0 to 65535; 
        ADDR_MASK_VECTOR2: integer range 0 to 65535;
        ADDR_SOURCE_INDEX2: integer range 0 to 65535;
        ADDR_PRIO_TYPE2: integer range 0 to 65535;
        ADDR_SOURCE_ACK2: integer range 0 to 65535
        
    );
	port(
		clk: in std_logic;
		rst: in std_logic;
		-- CPU1 mmio bus
        read_strobe_cpu1: in std_logic;
        write_strobe_cpu1: in std_logic;
        address_from_cpu_cpu1: in std_logic_vector (15 downto 0);
        data_from_cpu_cpu1: in std_logic_vector (15 downto 0);
        data_2_cpu_cpu1: out std_logic_vector(15 downto 0);
        ready_2_cpu_cpu1: out std_logic;
        -- CPU2 mmio bus
        read_strobe_cpu2: in std_logic;
        write_strobe_cpu2: in std_logic;
        address_from_cpu_cpu2: in std_logic_vector (15 downto 0);
        data_from_cpu_cpu2: in std_logic_vector (15 downto 0);
        data_2_cpu_cpu2: out std_logic_vector(15 downto 0);
        ready_2_cpu_cpu2: out std_logic;
        -- Slave bus1 mmio bus
        read_strobe_bus1: out std_logic;
        write_strobe_bus1: out std_logic;
        address_bus1 : out std_logic_vector (15 downto 0);
        data_from_cpu_bus1: out std_logic_vector (15 downto 0);
        data_2_cpu_bus1: in std_logic_vector(15 downto 0);
        ready_2_cpu_bus1: in std_logic;
        cpu_id_bus1: out std_logic;
        -- Slave bus2 mmio bus
        read_strobe_bus2: out std_logic;
        write_strobe_bus2: out std_logic;
        address_bus2: out std_logic_vector (15 downto 0);
        data_from_cpu_bus2: out std_logic_vector (15 downto 0);
        data_2_cpu_bus2: in std_logic_vector(15 downto 0);
        ready_2_cpu_bus2: in std_logic;
        cpu_id_bus2 : out std_logic;
        --INRT signals
        intr_signals: in std_logic_vector(SLAVE_PERIF-1 downto 0);
        intr_acks: out std_logic_vector(SLAVE_PERIF-1 downto 0);
        intr_ack_cpu1: in std_logic;
        intr_signal_cpu1: out std_logic;
        intr_ack_cpu2: in std_logic;
        intr_signal_cpu2: out std_logic;
        intr_src_clks: in  std_logic_vector(SLAVE_PERIF-1 downto 0);
        intr_src_rsts: in  std_logic_vector(SLAVE_PERIF-1 downto 0)
        


        
	);
end entity mmio_sys_controller_top;
    
architecture rtl of mmio_sys_controller_top is
--cpu1
    signal read_strobe_cpu1_df0 : std_logic;
    signal write_strobe_cpu1_df0 : std_logic;
    signal read_strobe_cpu1_df1 : std_logic;
    signal write_strobe_cpu1_df1 : std_logic;
--cpu2
    signal read_strobe_cpu2_df0 : std_logic;
    signal write_strobe_cpu2_df0 : std_logic;
    signal read_strobe_cpu2_df1 : std_logic;
    signal write_strobe_cpu2_df1 : std_logic;
--bus1
    signal ready_2_cpu_bus1_df0 : std_logic;
    signal ready_2_cpu_bus1_df1 : std_logic; 
--bus2
    signal ready_2_cpu_bus2_df0 : std_logic;
    signal ready_2_cpu_bus2_df1 : std_logic;
--intr
    signal intr_signals_df0 : std_logic_vector(SLAVE_PERIF-1 downto 0);
    signal intr_signals_df1 : std_logic_vector(SLAVE_PERIF-1 downto 0);
--reg decoder signal
    signal read_strobe_2_reg_cpu1  : std_logic;
    signal read_strobe_2_reg_cpu2: std_logic;
    signal write_strobe_2_reg_cpu1: std_logic;
    signal write_strobe_2_reg_cpu2: std_logic;
--internal signals 
    
--registry signals
    --internal mmio 
    signal read_strobe_from_cpu_reg: std_logic;
    signal write_strobe_from_cpu_reg :std_logic; 
    signal ready_2_cpu_reg: std_logic;
    signal address_from_cpu_reg: std_logic_vector(15 downto 0);
    signal data_from_cpu_reg :std_logic_vector (15 downto 0);
    signal data_2_cpu_reg :std_logic_vector (15 downto 0);
    signal cpu_id_reg :std_logic;
    --the rest
    signal cpu1_reserved: std_logic_vector (SLAVE_PERIF-1 downto 0);
    signal cpu1_access_denied: std_logic_vector (SLAVE_PERIF-1 downto 0);
    signal cpu2_reserved :std_logic_vector (SLAVE_PERIF-1 downto 0);
    signal cpu2_access_denied :std_logic_vector (SLAVE_PERIF-1 downto 0);
    signal intr_reserve :std_logic_vector (SLAVE_PERIF-1 downto 0);
--ACM1
    signal bus_1_cpu_ready_acm1: std_logic;
    signal bus_2_cpu_ready_acm1: std_logic;
    signal bus_1_write_strobe_acm1: std_logic;
    signal bus_2_write_strobe_acm1: std_logic;
    signal bus_1_read_strobe_acm1: std_logic;
    signal bus_2_read_strobe_acm1: std_logic;
    signal bus_1_address_acm1: std_logic_vector(15 downto 0);
    signal bus_2_address_acm1: std_logic_vector(15 downto 0);
    signal bus_1_data_from_cpu_acm1: std_logic_vector(15 downto 0);
    signal bus_2_data_from_cpu_acm1: std_logic_vector(15 downto 0);
    signal bus_1_data_2_cpu_acm1: std_logic_vector(15 downto 0);
    signal bus_2_data_2_cpu_acm1: std_logic_vector(15 downto 0);
--ACM2
    signal bus_1_cpu_ready_acm2: std_logic;
    signal bus_2_cpu_ready_acm2: std_logic;
    signal bus_1_write_strobe_acm2: std_logic;
    signal bus_2_write_strobe_acm2: std_logic;
    signal bus_1_read_strobe_acm2: std_logic;
    signal bus_2_read_strobe_acm2: std_logic;
    signal bus_1_address_acm2: std_logic_vector(15 downto 0);
    signal bus_2_address_acm2: std_logic_vector(15 downto 0);
    signal bus_1_data_from_cpu_acm2: std_logic_vector(15 downto 0);
    signal bus_2_data_from_cpu_acm2: std_logic_vector(15 downto 0);
    signal bus_1_data_2_cpu_acm2 :std_logic_vector(15 downto 0);
    signal bus_2_data_2_cpu_acm2 :std_logic_vector(15 downto 0);
    signal ready_2_cpu_bus1_mux: std_logic;
    signal ready_2_cpu_bus2_mux: std_logic;
--arbs
    signal invalid_state_error_ARB_REG :std_logic;
    signal recover_fsm_n_ARB_REG  :std_logic;
    signal invalid_state_error_ARB2: std_logic;
    signal recover_fsm_n_ARB2: std_logic;
    signal invalid_state_error_ARB1: std_logic;
    signal recover_fsm_n_ARB1 :std_logic;
--intr
    signal cpu1_intr_signal: std_logic_vector (SLAVE_PERIF-1 downto 0);
    signal cpu1_intr_ack :std_logic_vector (15 downto 0);
    signal cpu2_intr_signal: std_logic_vector (SLAVE_PERIF-1 downto 0);
    signal cpu2_intr_ack :std_logic_vector (15 downto 0);
--nemtudom
    signal data_2_cpu_cpu1_acm1: std_logic_vector (15 downto 0);
    signal ready_2_cpu_cpu1_acm1: std_logic;
    signal data_2_cpu_cpu2_acm2: std_logic_vector (15 downto 0);
    signal ready_2_cpu_cpu2_acm2: std_logic;
    signal data_2_cpu_cpu1_reg: std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu1_reg: std_logic;
    signal data_2_cpu_cpu2_reg: std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu2_reg: std_logic;
    signal data_2_cpu_cpu1_reg1 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu1_reg1 : std_logic;
    signal data_2_cpu_cpu2_reg1 : std_logic_vector(15 downto 0);
    signal ready_2_cpu_cpu2_reg1 : std_logic;
    signal data_2_cpu_intr1: std_logic_vector(15 downto 0);
    signal data_2_cpu_intr2: std_logic_vector(15 downto 0);
    signal ready_2_cpu_intr1: std_logic;
    signal ready_2_cpu_intr2: std_logic;
    signal intr_acks_router: std_logic_vector(SLAVE_PERIF-1 downto 0);
    signal intr_acks_df0:    std_logic_vector(SLAVE_PERIF-1 downto 0);
   
    
begin
    --needed to avoid ivalid address at reset
    ready_2_cpu_bus1_mux <= '1' when address_bus1 = x"0000" else ready_2_cpu_bus1;
    ready_2_cpu_bus2_mux <= '1' when address_bus2 = x"0000" else ready_2_cpu_bus2;
    -- new entity ports
    G_ACK_SYNC: for i in 0 to SLAVE_PERIF-1 generate
        L_ACK_SYNC: process (intr_src_clks(i)) begin
            if intr_src_rsts(i) = '1' then
                intr_acks_df0(i) <= '1';          -- ack idles high
                intr_acks(i)     <= '1';
            elsif rising_edge(intr_src_clks(i)) then
                intr_acks_df0(i) <= intr_acks_router(i);
                intr_acks(i)     <= intr_acks_df0(i);
            end if;
        end process;
    end generate;
    L_DOUBLE_FLOPS: process(clk)
    begin
        if(rst = '1')then
            read_strobe_cpu1_df0   <= '0';
            read_strobe_cpu1_df1 <= '0';
            read_strobe_cpu2_df0 <= '0';
            read_strobe_cpu2_df1 <= '0';
            write_strobe_cpu1_df0 <= '0';
            write_strobe_cpu1_df1 <= '0';
            write_strobe_cpu2_df0 <= '0';
            write_strobe_cpu2_df1 <= '0';
            ready_2_cpu_bus1_df0 <= '0';
            ready_2_cpu_bus1_df1 <= '0';
            ready_2_cpu_bus2_df0 <= '0';
            ready_2_cpu_bus2_df1 <= '0';
            intr_signals_df0 <= (others => '0');
            intr_signals_df1 <= (others => '0');
            
        elsif(rising_edge(clk))then
            read_strobe_cpu1_df0   <= read_strobe_cpu1;
            read_strobe_cpu1_df1 <= read_strobe_cpu1_df0;
            read_strobe_cpu2_df0 <= read_strobe_cpu2;
            read_strobe_cpu2_df1 <= read_strobe_cpu2_df0;
            write_strobe_cpu1_df0 <= write_strobe_cpu1;
            write_strobe_cpu1_df1 <= write_strobe_cpu1_df0;
            write_strobe_cpu2_df0 <= write_strobe_cpu2;
            write_strobe_cpu2_df1 <= write_strobe_cpu2_df0;
            ready_2_cpu_bus1_df0 <= ready_2_cpu_bus1_mux;
            ready_2_cpu_bus1_df1 <= ready_2_cpu_bus1_df0;
            ready_2_cpu_bus2_df0 <= ready_2_cpu_bus2_mux;
            ready_2_cpu_bus2_df1 <= ready_2_cpu_bus2_df0;
            intr_signals_df0 <= intr_signals;
            intr_signals_df1 <= intr_signals_df0;

        end if;
    end process;
    L_REG_ARB_DECODER: process(all) begin
        if((address_from_cpu_cpu1 >= REG_BASE_ADD)  and  (address_from_cpu_cpu1 < std_logic_vector(unsigned(REG_BASE_ADD) + SLAVE_PERIF ))) then
            read_strobe_2_reg_cpu1 <= read_strobe_cpu1_df1;
            write_strobe_2_reg_cpu1 <= write_strobe_cpu1_df1;
            data_2_cpu_cpu1_reg1 <= data_2_cpu_cpu1_reg;
            ready_2_cpu_cpu1_reg1 <= ready_2_cpu_cpu1_reg;
        else
            read_strobe_2_reg_cpu1 <= '0';
            write_strobe_2_reg_cpu1 <= '0';
            data_2_cpu_cpu1_reg1 <= (others => '0');
            ready_2_cpu_cpu1_reg1 <= '0';
        end if;
        
        if((address_from_cpu_cpu2 >= REG_BASE_ADD) and (address_from_cpu_cpu2 < std_logic_vector(unsigned(REG_BASE_ADD) + SLAVE_PERIF  ))) then
            read_strobe_2_reg_cpu2 <= read_strobe_cpu2_df1;
            write_strobe_2_reg_cpu2 <= write_strobe_cpu2_df1;
            data_2_cpu_cpu2_reg1 <= data_2_cpu_cpu2_reg;
            ready_2_cpu_cpu2_reg1 <= ready_2_cpu_cpu2_reg;
        else
            read_strobe_2_reg_cpu2 <= '0';
            write_strobe_2_reg_cpu2 <= '0';
            data_2_cpu_cpu2_reg1 <= (others => '0');
            ready_2_cpu_cpu2_reg1 <= '0';
        end if;
    end process;
    L_MMIO_COMBINATIONAL_LOGIC: block begin
        data_2_cpu_cpu1 <=  data_2_cpu_cpu1_acm1 or data_2_cpu_cpu1_reg1 or data_2_cpu_intr1;
        ready_2_cpu_cpu1 <= ready_2_cpu_cpu1_acm1 or ready_2_cpu_cpu1_reg1 or ready_2_cpu_intr1;
        data_2_cpu_cpu2 <=  data_2_cpu_cpu2_acm2 or data_2_cpu_cpu2_reg1 or data_2_cpu_intr2;
        ready_2_cpu_cpu2 <= ready_2_cpu_cpu2_acm2 or ready_2_cpu_cpu2_reg1 or ready_2_cpu_intr2;
    end block;
    
	L_REGISTRY:	entity work.registry(rtl) --done 
                        generic map (
                            BASE_ADD => REG_BASE_ADD,
                            NUM_PERIF => SLAVE_PERIF,
                            REG_BITS => REG_BITS,
                            PRIORITY_CPU => PRIORITY_CPU  		                            
                        )

						port map (
                            clk                   => clk,
                            rst                   => rst,
                            cpu1_reserved         => cpu1_reserved,
                            cpu1_access_denied    => cpu1_access_denied,
                            cpu2_reserved         => cpu2_reserved,
                            cpu2_access_denied    => cpu2_access_denied,
                            intr_reserve          => intr_reserve,

                            read_strobe_from_cpu  => read_strobe_from_cpu_reg,
                            write_strobe_from_cpu => write_strobe_from_cpu_reg,
                            ready_2_cpu           => ready_2_cpu_reg,
                            address_from_cpu      => address_from_cpu_reg,
                            data_from_cpu         => data_from_cpu_reg,
                            data_2_cpu            => data_2_cpu_reg,
                            cpu_id                => cpu_id_reg
						);
    L_MMIO_ARBITER_B1: entity work.mmio_arbiter(rtl) --done
                            port map(
                                clk                        => clk,
                                rst                        => rst,
                                read_strobe_from_master_0  => bus_1_read_strobe_acm1,
                                write_strobe_from_master_0 => bus_1_write_strobe_acm1,
                                ready_2_master_0           => bus_1_cpu_ready_acm1,
                                address_from_master_0      => bus_1_address_acm1,
                                data_from_master_0         => bus_1_data_from_cpu_acm1,
                                data_2_master_0            => bus_1_data_2_cpu_acm1,

                                read_strobe_from_master_1  => bus_1_read_strobe_acm2,
                                write_strobe_from_master_1 => bus_1_write_strobe_acm2,
                                ready_2_master_1           => bus_1_cpu_ready_acm2,
                                address_from_master_1      => bus_1_address_acm2,
                                data_from_master_1         => bus_1_data_from_cpu_acm2,
                                data_2_master_1            => bus_1_data_2_cpu_acm2,
                                
                                read_strobe_2_slave        => read_strobe_bus1,
                                write_strobe_2_slave       => write_strobe_bus1,
                                ready_from_slave           => ready_2_cpu_bus1_df1,
                                address_2_slave            => address_bus1,
                                data_2_slave               => data_from_cpu_bus1,
                                data_from_slave            => data_2_cpu_bus1,
                                cpu_id                     => cpu_id_bus1,
                                invalid_state_error        => invalid_state_error_ARB1,
                                recover_fsm_n              => recover_fsm_n_ARB1
                            );
    L_MMIO_ARBITER_B2: entity work.mmio_arbiter(rtl) --done
                            port map(
                                clk                        => clk,
                                rst                        => rst,
                                read_strobe_from_master_0  => bus_2_read_strobe_acm1,
                                write_strobe_from_master_0 => bus_2_write_strobe_acm1,
                                ready_2_master_0           => bus_2_cpu_ready_acm1,
                                address_from_master_0      => bus_2_address_acm1,
                                data_from_master_0         => bus_2_data_from_cpu_acm1,
                                data_2_master_0            => bus_2_data_2_cpu_acm1,
                                read_strobe_from_master_1  => bus_2_read_strobe_acm2,
                                write_strobe_from_master_1 => bus_2_write_strobe_acm2,
                                ready_2_master_1           => bus_2_cpu_ready_acm2,
                                address_from_master_1      => bus_2_address_acm2,
                                data_from_master_1         => bus_2_data_from_cpu_acm2,
                                data_2_master_1            => bus_2_data_2_cpu_acm2,
                                read_strobe_2_slave        => read_strobe_bus2,
                                write_strobe_2_slave       => write_strobe_bus2,
                                ready_from_slave           => ready_2_cpu_bus2_df1,
                                address_2_slave            => address_bus2,
                                data_2_slave               => data_from_cpu_bus2,
                                data_from_slave            => data_2_cpu_bus2,
                                cpu_id                     => cpu_id_bus2,
                                invalid_state_error        => invalid_state_error_ARB2,
                                recover_fsm_n              => recover_fsm_n_ARB2
                            );  
    L_MMIO_ARBITER_REG: entity work.mmio_arbiter(rtl)
                            port map( --done 
                                clk                        => clk,
                                rst                        => rst,
                                read_strobe_from_master_0  => read_strobe_2_reg_cpu1,
                                write_strobe_from_master_0 => write_strobe_2_reg_cpu1,
                                ready_2_master_0           => ready_2_cpu_cpu1_reg,
                                address_from_master_0      => address_from_cpu_cpu1,
                                data_from_master_0         => data_from_cpu_cpu1,
                                data_2_master_0            => data_2_cpu_cpu1_reg,

                                read_strobe_from_master_1  => read_strobe_2_reg_cpu2,
                                write_strobe_from_master_1 => write_strobe_2_reg_cpu2,
                                ready_2_master_1           => ready_2_cpu_cpu2_reg,
                                address_from_master_1      => address_from_cpu_cpu2,
                                data_from_master_1         => data_from_cpu_cpu2,
                                data_2_master_1            => data_2_cpu_cpu2_reg,
                                
                                read_strobe_2_slave        => read_strobe_from_cpu_reg,
                                write_strobe_2_slave       => write_strobe_from_cpu_reg,
                                ready_from_slave           => ready_2_cpu_reg,
                                address_2_slave            => address_from_cpu_reg,
                                data_2_slave               => data_from_cpu_reg,
                                data_from_slave            => data_2_cpu_reg,
                                cpu_id                     => cpu_id_reg,
                                invalid_state_error        => invalid_state_error_ARB_REG,
                                recover_fsm_n              => recover_fsm_n_ARB_REG
                            );     
    L_ACM_CPU1: entity work.acm(rtl)
                        generic map(
                            NUM_of_perif_b1 => SLAVE_PERIF_B1,
                            NUM_of_perif_b2 => SLAVE_PERIF_B2,
                            NUM_of_perif    => SLAVE_PERIF,
                            CPU_ID          => ACM1_CPUID,
                            ADDR_MAP_BUS_1  => ADDR_MAP_BUS_1,
                            ADDR_MAP_BUS_2  => ADDR_MAP_BUS_2
                        )
                        port map( --done 
                            clk                        => clk,
                            rst                        => rst,
                            read_strobe                => read_strobe_cpu1_df1,
                            write_strobe               => write_strobe_cpu1_df1,
                            ready_2_cpu                => ready_2_cpu_cpu1_acm1,
                            address_from_cpu           => address_from_cpu_cpu1,
                            data_from_cpu              => data_from_cpu_cpu1,
                            data_2_cpu                 => data_2_cpu_cpu1_acm1,
                            registry_cpu_reserved      => cpu1_reserved,
                            registry_cpu_access_denied => cpu1_access_denied,
                            bus_1_cpu_ready            => bus_1_cpu_ready_acm1,
                            bus_2_cpu_ready            => bus_2_cpu_ready_acm1,
                            bus_1_write_strobe         => bus_1_write_strobe_acm1,
                            bus_2_write_strobe         => bus_2_write_strobe_acm1,
                            bus_1_read_strobe          => bus_1_read_strobe_acm1,
                            bus_2_read_strobe          => bus_2_read_strobe_acm1,
                            bus_1_address              => bus_1_address_acm1,
                            bus_2_address              => bus_2_address_acm1,
                            bus_1_data_from_cpu        => bus_1_data_from_cpu_acm1,
                            bus_2_data_from_cpu        => bus_2_data_from_cpu_acm1,
                            bus_1_data_2_cpu           => bus_1_data_2_cpu_acm1,
                            bus_2_data_2_cpu           => bus_2_data_2_cpu_acm1
                        );
    L_ACM_CPU2: entity work.acm(rtl)
                        generic map(
                            NUM_of_perif_b1 => SLAVE_PERIF_B1,
                            NUM_of_perif_b2 => SLAVE_PERIF_B2,
                            NUM_of_perif    => SLAVE_PERIF,
                            CPU_ID          => ACM2_CPUID,
                            ADDR_MAP_BUS_1  => ADDR_MAP_BUS_1,
                            ADDR_MAP_BUS_2  => ADDR_MAP_BUS_2  
                        )
                        port map( --done 
                            clk                        => clk,
                            rst                        => rst,
                            read_strobe                => read_strobe_cpu2_df1,
                            write_strobe               => write_strobe_cpu2_df1,
                            ready_2_cpu                => ready_2_cpu_cpu2_acm2,
                            address_from_cpu           => address_from_cpu_cpu2,
                            data_from_cpu              => data_from_cpu_cpu2,
                            data_2_cpu                 => data_2_cpu_cpu2_acm2,
                            registry_cpu_reserved      => cpu2_reserved,
                            registry_cpu_access_denied => cpu2_access_denied,
                            bus_1_cpu_ready            => bus_1_cpu_ready_acm2,
                            bus_2_cpu_ready            => bus_2_cpu_ready_acm2,
                            bus_1_write_strobe         => bus_1_write_strobe_acm2,
                            bus_2_write_strobe         => bus_2_write_strobe_acm2,
                            bus_1_read_strobe          => bus_1_read_strobe_acm2,
                            bus_2_read_strobe          => bus_2_read_strobe_acm2,
                            bus_1_address              => bus_1_address_acm2,
                            bus_2_address              => bus_2_address_acm2,
                            bus_1_data_from_cpu        => bus_1_data_from_cpu_acm2,
                            bus_2_data_from_cpu        => bus_2_data_from_cpu_acm2,
                            bus_1_data_2_cpu           => bus_1_data_2_cpu_acm2,
                            bus_2_data_2_cpu           => bus_2_data_2_cpu_acm2
                        );
    L_INTR_SIGNAL_ROUTER: entity work.intr_signal_router(rtl)
                        generic map(
                            NUM_PERIF => NUM_INTR_PERIF
                        )
                        port map(
                            clk                => clk,
                            rst                => rst,
                            intr_signals       => intr_signals_df1,
                            intr_ack           => intr_acks_router,
                            cpu1_reserve_state => cpu1_reserved,
                            cpu2_reserve_state => cpu2_reserved,
                            cpu1_intr_signal   => cpu1_intr_signal,
                            cpu1_intr_ack      => cpu1_intr_ack (NUM_INTR_PERIF-1 downto 0),
                            cpu2_intr_signal   => cpu2_intr_signal,
                            cpu2_intr_ack      => cpu2_intr_ack ( NUM_INTR_PERIF-1 downto 0),
                            intr_reserve       => intr_reserve
                        );
    L_INTR_CONTROLLER_1: entity work.mmio_interrupt_controller(rtl)
                        generic map (
                            address_mask_vector =>          ADDR_MASK_VECTOR1, 
                            address_source_index =>         ADDR_SOURCE_INDEX1,
                            address_priority_type =>        ADDR_PRIO_TYPE1,
                            address_source_acknowledged =>	ADDR_SOURCE_ACK1	     
                                                )
                        
                        port map(
                            clk_core =>	clk,					
                            rst_core =>	rst,					
                            
                            -- INTR master interfaces
                            intr_rqsts => (15 downto NUM_INTR_PERIF => '0' )& cpu1_intr_signal,		
                            intr_acks =>  cpu1_intr_ack,		
                            intr_src_clks => (others => clk),
                            intr_src_rsts => (others => rst),				
                            
                            -- INTR slave interface
                            intr_rqst_cpu => intr_signal_cpu1,			
                            intr_ack_cpu =>	intr_ack_cpu1,		
                            
                            -- MMIO slave interface
                            read_strobe_from_cpu =>	read_strobe_cpu1_df1,
                            write_strobe_from_cpu	=>	write_strobe_cpu1_df1,
                            ready_2_cpu => ready_2_cpu_intr1,	
                            address_from_cpu =>	address_from_cpu_cpu1,
                            data_from_cpu => data_from_cpu_cpu1,			
                            data_2_cpu => data_2_cpu_intr1	 
                        );

    L_INTR_CONTROLLER_2: entity work.mmio_interrupt_controller(rtl)
                        generic map (
                            address_mask_vector =>          ADDR_MASK_VECTOR2,
                            address_source_index =>         ADDR_SOURCE_INDEX2,
                            address_priority_type =>        ADDR_PRIO_TYPE2,
                            address_source_acknowledged =>  ADDR_SOURCE_ACK2  
                                                )
                        
                        port map (
                            clk_core => clk,	
                            rst_core =>	rst,	
                            
                            -- INTR master interfaces
                            intr_rqsts => (15 downto NUM_INTR_PERIF => '0') & cpu2_intr_signal,						
                            intr_acks => cpu2_intr_ack,				
                            intr_src_clks => (others => clk),				
                            intr_src_rsts => (others => rst),				
                            
                            -- INTR slave interface
                            intr_rqst_cpu  => intr_signal_cpu2,			
                            intr_ack_cpu =>	intr_ack_cpu2,	
                            
                            -- MMIO slave interface
                            read_strobe_from_cpu =>	read_strobe_cpu2_df1,	
                            write_strobe_from_cpu => write_strobe_cpu2_df1,		
                            ready_2_cpu => ready_2_cpu_intr2,	
                            address_from_cpu =>	address_from_cpu_cpu2,
                            data_from_cpu => data_from_cpu_cpu2,
                            data_2_cpu => data_2_cpu_intr2
                        );


end architecture rtl;