

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_map.all;
use ieee.std_logic_misc.all;
entity acm is
    generic(
        NUM_of_perif_b1 : integer;
        NUM_of_perif_b2 : integer;
        NUM_of_perif : integer;
        CPU_ID : integer; --CPU1 is 0
        ADDR_MAP_BUS_1 : address_map_array_t;
        ADDR_MAP_BUS_2 : address_map_array_t
    );
    port(
        clk : in std_logic;
        rst : in std_logic;
        read_strobe: in std_logic;
        write_strobe: in std_logic;
        ready_2_cpu: out std_logic;
        address_from_cpu: in std_logic_vector(15 downto 0);
        data_from_cpu: in std_logic_vector(15 downto 0);
        data_2_cpu: out std_logic_vector(15 downto 0);
        registry_cpu_reserved : in std_logic_vector(NUM_of_perif-1 downto 0);
        registry_cpu_access_denied : out std_logic_vector(NUM_of_perif-1 downto 0);
        bus_1_cpu_ready : in std_logic;
        bus_2_cpu_ready : in std_logic;
        bus_1_write_strobe : out std_logic;
        bus_2_write_strobe : out std_logic;
        bus_1_read_strobe : out std_logic;
        bus_2_read_strobe : out std_logic;
        bus_1_address : out std_logic_vector(15 downto 0);
        bus_2_address : out std_logic_vector(15 downto 0);
        bus_1_data_from_cpu : out std_logic_vector(15 downto 0);
        bus_2_data_from_cpu : out std_logic_vector(15 downto 0);
        bus_1_data_2_cpu : in std_logic_vector(15 downto 0);
        bus_2_data_2_cpu : in std_logic_vector(15 downto 0)
    );
end acm;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_map.all;

architecture rtl of acm is
    signal b1_request : std_logic_vector(NUM_of_perif_b1-1 downto 0);
    signal b2_request : std_logic_vector(NUM_of_perif_b2-1 downto 0);
    signal allowed_b1 : std_logic_vector(NUM_of_perif_b1-1 downto 0);
    signal allowed_b2 : std_logic_vector(NUM_of_perif_b2-1 downto 0);
    signal requests : std_logic_vector(NUM_of_perif-1 downto 0);
    signal s_data_2_cpu : std_logic_vector(15 downto 0);
    signal s_ready_2_cpu : std_logic;

    type state_t is (
        idle,
        start_serving_b1, start_serving_b2,
        end_transaction_b1, end_transaction_b2,
        deassert_strobes
    );
    signal state : state_t;
begin 
    L_ADD_DECODER: block begin
        G_B1_DECODE: for i in 0 to NUM_of_perif_b1 - 1  generate
            b1_request(i) <= '1'    when (unsigned(address_from_cpu) >= ADDR_MAP_BUS_1(i).base_addr 
                                    and unsigned(address_from_cpu) <= ADDR_MAP_BUS_1(i).high_addr) 
                                    else '0';
        end generate G_B1_DECODE;

        G_B2_DECODE: for i in 0 to NUM_of_perif_b2 - 1 generate
            b2_request(i) <= '1'    when (unsigned(address_from_cpu) >= ADDR_MAP_BUS_2(i).base_addr 
                                    and unsigned(address_from_cpu) <= ADDR_MAP_BUS_2(i).high_addr) 
                                    else '0';
        end generate G_B2_DECODE;

        requests <= b2_request & b1_request;
    end block;

        ready_2_cpu <= s_ready_2_cpu when or_reduce(requests) = '1' else '0';
	    data_2_cpu <= s_data_2_cpu when or_reduce(requests) = '1' else (others => '0');
    
    L_ACCESS_CONTROL: block begin
        G_ACCESS_B1: for i in 0 to NUM_of_perif_b1-1 generate
            allowed_b1(i) <= '1' when (requests(i) = '1' and registry_cpu_reserved(i) = '1') else '0';
        end generate G_ACCESS_B1;
            
        G_ACCESS_B2: for i in 0 to NUM_of_perif_b2-1 generate
            allowed_b2(i) <= '1' when (requests(i+NUM_of_perif_b1) = '1' and registry_cpu_reserved(i+NUM_of_perif_b1) = '1') else '0';         
        end generate G_ACCESS_B2;
    end block;
        
    

    L_BUS_HANDELER: process(clk, rst) begin
        if (rst = '1') then
            state <= idle;
            bus_1_write_strobe <= '0';
            bus_2_write_strobe <= '0';
            bus_1_read_strobe <= '0';
            bus_2_read_strobe <= '0';
            bus_1_address <= (others => '0');
            bus_2_address <= (others => '0');
            bus_1_data_from_cpu <= (others => '0');
            bus_2_data_from_cpu <= (others => '0');
            s_ready_2_cpu <= '0';
            registry_cpu_access_denied <= (others => '0');
            s_data_2_cpu <= (others => '0');
        elsif (rising_edge(clk)) then    
            case state is
                when idle =>
                    s_ready_2_cpu <= '1';
                    if((write_strobe = '1' or read_strobe = '1') and or_reduce(requests) = '1' ) then
                        s_ready_2_cpu <= '0';
                        if(or_reduce(allowed_b1) = '1') then
                            bus_1_write_strobe <= write_strobe;
                            bus_1_read_strobe <= read_strobe;
                            bus_1_address <= address_from_cpu;
                            bus_1_data_from_cpu <= data_from_cpu;
                            registry_cpu_access_denied(NUM_of_perif_b1 - 1 downto 0) <= (registry_cpu_access_denied(NUM_of_perif_b1-1 downto 0)) and (not allowed_b1);  
                            state <= start_serving_b1;
                        elsif(or_reduce(allowed_b2) = '1') then
                            bus_2_write_strobe <= write_strobe;
                            bus_2_read_strobe <= read_strobe;
                            bus_2_address <= address_from_cpu;
                            bus_2_data_from_cpu <= data_from_cpu;
                            registry_cpu_access_denied(NUM_of_perif - 1 downto NUM_of_perif_b1) <= (registry_cpu_access_denied(NUM_of_perif-1 downto NUM_of_perif_b1)) and (not allowed_b2);
                            state <= start_serving_b2;
                        else
                            registry_cpu_access_denied <= registry_cpu_access_denied or requests;
                            s_data_2_cpu <= (others => '0');
                            state <= deassert_strobes;
                        end if;
                    end if;
                when start_serving_b1 =>
                    if(bus_1_cpu_ready = '0') then
                        bus_1_write_strobe <= '0';
                        bus_1_read_strobe <= '0';
                        state <= end_transaction_b1;
                    end if;
                when start_serving_b2 =>
                    if(bus_2_cpu_ready = '0') then
                        bus_2_write_strobe <= '0';
                        bus_2_read_strobe <= '0';
                        state <= end_transaction_b2;
                    end if;
                when end_transaction_b1 =>
                    if(bus_1_cpu_ready = '1') then
                        s_data_2_cpu <= bus_1_data_2_cpu;
                        state <= deassert_strobes;
                    end if;
                when end_transaction_b2 =>
                    if(bus_2_cpu_ready = '1') then
                        s_data_2_cpu <= bus_2_data_2_cpu;
                        state <= deassert_strobes;
                    end if;
                when deassert_strobes =>
                    if (write_strobe = '0' and read_strobe = '0') then
                        s_ready_2_cpu <= '1';
                        state <= idle;
                    end if;
            end case;
        
        end if;
    end process;

end architecture;