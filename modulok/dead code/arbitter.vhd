library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

---------------------------------------------------------------------------------------------------
entity arbiter is
	generic (
		NUM_MASTER => 2;
        NUM_SLAVE=> 2;
        BUS_1_START => x"0000";
        BUS_2_START => x"8000";
        DATA_WIDTH => 16;
        ADRESS_WIDTH => 16;
	);
	
	port (
		clk:							in	std_logic;
		rst:							in	std_logic;
        -- CPU1 MMIO bus
        address_2_arb_cpu1              in std_logic_vector (ADRESS_WIDTH-1 downto 0);  	
        data_2_arb_cpu1				    in std_logic_vector (DATA_WIDTH-1 downto 0);																														
        write_strobe_cpu1		        in std_logic;
        read_strobe_cpu1			    in std_logic;
        periph_ready_cpu1		        out std_logic;
        data_from_perif_cpu1            out std_logic_vector (DATA_WIDTH-1 downto 0);
        -- CPU2 MMIO bus
        address_2_arb_cpu2              in std_logic_vector (ADRESS_WIDTH-1 downto 0);  	
        data_2_arb_cpu2				    in std_logic_vector (DATA_WIDTH-1 downto 0);																														
        write_strobe_cpu2		        in std_logic;
        read_strobe_cpu2			    in std_logic;
        periph_ready_cpu2		        out std_logic;
        data_from_perif_cpu2            out std_logic_vector (DATA_WIDTH-1 downto 0);
        --MMIO+ bus for memory
        address_2_perif_mmiop 	        out std_logic_vector (ADRESS_WIDTH-1 downto 0);  	
        data_2_perif_mmiop		        out std_logic_vector (DATA_WIDTH-1 downto 0);
        write_strobe_mmiop		        out std_logic;
        read_strobe_mmiop               out std_logic;
        periph_ready_mmiop		        in std_logic;
        data_from_perif_mmiop           in std_logic_vector (DATA_WIDTH-1 downto 0);  	
        core_id                         out std_logic;
        --MMIO1 bus
        address_2_perif_mmiop 	        out std_logic_vector (ADRESS_WIDTH-1 downto 0);  	
        data_2_perif_mmiop		        out std_logic_vector (DATA_WIDTH-1 downto 0);
        write_strobe_mmiop		        out std_logic;
        read_strobe_mmiop               out std_logic;
        periph_ready_mmiop		        in std_logic;
        data_from_perif_mmiop           in std_logic_vector (DATA_WIDTH-1 downto 0);
    );
end entity arbiter;

architecture rtl of arbiter is
    -- cimtartomany const
	constant MMIOP_START : std_logic_vector := BUS_1_START;
    constant MMIO1_START: std_logic_vector := BUS_2_START;
    -- prioritaskezelő fele menő jelek
    --cpu1
    signal MMIOp_CPU1_REQUEST            std_logic;
    signal MMIO1_CPU1_REQUEST            std_logic;
    --cpu2
    signal MMIOp_CPU2_REQUEST            std_logic;
    signal MMIO1_CPU2_REQUEST            std_logic;
    
	type state_t is (
		idle
        
	);
	signal state: state_t;


begin
    L_DECODER1_CPU1: block begin
        MMIOp_CPU1_REQUEST <= when (
            write_strobe_cpu1 = '1'or
            read_strobe_cpu1 = '1' and 
            address_2_arb_cpu1 >= MMIOP_START and
            MMIO1_START > address_2_arb_cpu1 
            
        )else '0';
    end block;

    L_DECODER2_CPU1: block begin
        MMIOp_CPU1_REQUEST <= when (
            write_strobe_cpu1 = '1'or
            read_strobe_cpu1 = '1' and 
            address_2_arb_cpu1 >= MMIOP_START and
            MMIO1_START > address_2_arb_cpu1 
            
        )else '0';
    end block;

    L_DECODER1_CPU2: block begin
        MMIOp_CPU2_REQUEST <= when (
            write_strobe_cpu2 = '1'or
            read_strobe_cpu2 = '1' and 
            address_2_arb_cpu2 >= MMIOP_START and
            MMIO1_START > address_2_arb_cpu2 
            
        )else '0';
    end block;
    
    L_DECODER2_CPU2: block begin
        MMIOp_CPU2_REQUEST <= when (
            write_strobe_cpu2 = '1'or
            read_strobe_cpu2 = '1' and 
            address_2_arb_cpu2 >= MMIOP_START and
            MMIO1_START > address_2_arb_cpu2 
            
        )else '0';
    end block;

    L_PRIORITY_CONTROLLER_MMIOp: process (clk, rst)begin

    end process;

    L_PRIORITY_CONTROLLER_MMIO1: process (clk, rst)begin

    end process;
    
end architecture rtl;