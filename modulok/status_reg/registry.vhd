library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_misc.all;
entity registry is
    generic(
      BASE_ADD:             std_logic_vector (15 downto 0) := x"0000";
      NUM_PERIF:            integer := 2                             ;
      REG_BITS:             integer := 5                             ; -- 5 nek kell lennie jelenleg
      PRIORITY_CPU:         integer := 0                               --CPU1 is 0
    ); 
    port (
      clk:							in	std_logic;
		  rst:							in	std_logic;
      cpu1_reserved :             out std_logic_vector(NUM_PERIF-1 downto 0);
      cpu1_access_denied :        in std_logic_vector(NUM_PERIF-1 downto 0);
      
      cpu2_reserved :             out std_logic_vector(NUM_PERIF-1 downto 0);
      cpu2_access_denied :        in std_logic_vector(NUM_PERIF-1 downto 0);
      
      intr_reserve :              in std_logic_vector(NUM_PERIF-1 downto 0);
      --MMIO slave interfész
		  read_strobe_from_cpu:			  in	std_logic;
		  write_strobe_from_cpu:			in	std_logic;
		  ready_2_cpu:					      out	std_logic;
		  address_from_cpu:				    in	std_logic_vector (15 downto 0);
		  data_from_cpu:					    in	std_logic_vector (15 downto 0);
		  data_2_cpu:						      out	std_logic_vector (15 downto 0);
      cpu_id:                     in std_logic --supports 2 cpus
    );
      
end registry;

architecture rtl of registry is

  type regs_t is array (0 to NUM_PERIF-1) of std_logic_vector(REG_BITS-1 downto 0);
  signal regs: regs_t;

  type state_t is(
    idle,
		wait_for_deassert_strobes,
    send_reserve_signal,
    send_free_signal,
    send_data_to_cpu
  );
  
  signal cpu1_reserve_req:          std_logic_vector(NUM_PERIF-1 downto 0);
  signal cpu2_reserve_req:          std_logic_vector(NUM_PERIF-1 downto 0);
  signal cpu1_free_req:             std_logic_vector(NUM_PERIF-1 downto 0);
  signal cpu2_free_req:             std_logic_vector(NUM_PERIF-1 downto 0);
  signal cpu_offset:                std_logic_vector(5 downto 0); --64 supported perif
  --signal cs:                        std_logic;
  signal s_data_2_cpu:					    std_logic_vector (15 downto 0);
	signal s_ready_2_cpu:					    std_logic;
  signal state:                     state_t;
begin

L_ADDRESS_DECODER: block begin
 -- cs <= '1' when (address_from_cpu >= BASE_ADD and 
  --                address_from_cpu < std_logic_vector(unsigned(BASE_ADD) + NUM_PERIF)) else '0';
  
  cpu_offset <= std_logic_vector(resize(unsigned(address_from_cpu) - unsigned(BASE_ADD), cpu_offset'length));

  ready_2_cpu <= s_ready_2_cpu;-- when cs = '1' else '0';
	data_2_cpu <= s_data_2_cpu; --when cs = '1' else (others => '0');               
end block;

L_MMIO_ADAPTER_FSM: process (clk, rst)begin
  if(rst) then
    cpu1_reserve_req <= (others => '0');
    cpu2_reserve_req <= (others => '0');
    cpu1_free_req <= (others => '0');
    cpu2_free_req <= (others => '0');
    s_data_2_cpu <= (others => '0');
    s_ready_2_cpu <= '0';
    state <= idle;
  elsif(rising_edge(clk)) then
    case( state ) is
      when idle =>
        s_ready_2_cpu <= '1';	
        if(write_strobe_from_cpu = '1') then
          s_ready_2_cpu <= '0';
          --reserve request
          if(data_from_cpu(0) = '1' ) then
            --check perif already reserved
            if(regs(to_integer(unsigned(cpu_offset)))(0) = '0' and regs(to_integer(unsigned(cpu_offset)))(1) = '0') then --hibát nem jelez a rendszer
              --send reserve signal
              if (cpu_id = '0')then
                cpu1_reserve_req(to_integer(unsigned(cpu_offset))) <= '1';
                state <= send_reserve_signal; 
              elsif (cpu_id = '1') then
                cpu2_reserve_req(to_integer(unsigned(cpu_offset))) <= '1';
                state <= send_reserve_signal;
              end if;
            --invalid request 
            else 
              state <= wait_for_deassert_strobes;
            end if;
          --free request
          elsif (data_from_cpu(0) = '0') then
            --check if free request is valid
            if(regs(to_integer(unsigned(cpu_offset)))(0) = '1' and cpu_id = '0' ) then
              cpu1_free_req(to_integer(unsigned(cpu_offset))) <= '1';
              state <= send_free_signal;
            elsif( regs(to_integer(unsigned(cpu_offset)))(1) = '1' and cpu_id = '1')then
              cpu2_free_req(to_integer(unsigned(cpu_offset))) <= '1';
              state <= send_free_signal;
            --invalid request
            else
              state <= wait_for_deassert_strobes;
            end if;
          end if;
        --status read
        elsif( read_strobe_from_cpu = '1') then
          s_ready_2_cpu <= '0';
          state <= send_data_to_cpu;
        end if;
      
      when send_reserve_signal =>
          if(( or_reduce(cpu1_reserve_req)= '1') or (or_reduce(cpu2_reserve_req)= '1')) then
            cpu1_reserve_req(to_integer(unsigned(cpu_offset))) <= '0';
            cpu2_reserve_req(to_integer(unsigned(cpu_offset))) <= '0';
            state <= wait_for_deassert_strobes;
          end if;

      when send_free_signal =>
        if(( or_reduce(cpu1_free_req)= '1') or (or_reduce(cpu2_free_req)= '1') ) then
          cpu1_free_req(to_integer(unsigned(cpu_offset))) <= '0';
          cpu2_free_req(to_integer(unsigned(cpu_offset))) <= '0';
          state <= wait_for_deassert_strobes;
        end if;
      
      when send_data_to_cpu =>
        s_data_2_cpu(REG_BITS-1 downto 0) <= regs(to_integer(unsigned(cpu_offset))); 
        state <= wait_for_deassert_strobes;

      when wait_for_deassert_strobes	=>	if ( read_strobe_from_cpu = '0' and write_strobe_from_cpu = '0' ) then
				                  s_ready_2_cpu <= '1';										
                          state <= idle;
													end if;
    end case ;
  end if;
end process;

L_INTERNAL_LOGIC: process (clk, rst) begin
  if(rst = '1') then
    regs <= (others => (others => '0'));
    cpu1_reserved <= (others => '0');
    cpu2_reserved <= (others => '0');
  elsif( rising_edge(clk) ) then
    for i in 0 to NUM_PERIF-1 loop
      --CPU RESERVED bits
      --bit 0 = CPU1 
      --bit 1 = CPU2
      if(regs(i)(0) = '1' or regs(i)(1) = '1') then
        if(cpu1_free_req(i) = '1') then
          regs(i)(0) <= '0'; 
          regs(i)(4) <= '0';
        elsif (cpu2_free_req(i) = '1') then
          regs(i)(1) <= '0';
          regs(i)(4) <= '0';
        end if;
      elsif (intr_reserve(i) = '1') then
        regs(i)(PRIORITY_CPU) <= '1';
      --INTR not connected bits
        regs(i)(4) <= '1';
      elsif (cpu1_reserve_req(i) = '1') then
        regs(i)(0) <= '1';
      elsif (cpu2_reserve_req(i) = '1') then
        regs(i)(1) <= '1';
      end if;
      
      --ACCESS DENIED bits
      regs(i)(2) <= cpu1_access_denied(i);
      regs(i)(3) <= cpu2_access_denied(i);
 
      --ACCESS bits
      cpu1_reserved(i) <= regs(i)(0);
      cpu2_reserved(i) <= regs(i)(1);
    end loop;
  end if;
end process;


end architecture; 