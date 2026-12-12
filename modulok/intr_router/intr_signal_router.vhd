library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity intr_signal_router is
    generic(
      NUM_PERIF : integer
      ); 
    port (
      clk:							in	std_logic;
		  rst:							in	std_logic;
      intr_signals:     in  std_logic_vector(NUM_PERIF-1 downto 0);
      intr_ack:          out std_logic_vector(NUM_PERIF-1 downto 0);
      cpu1_reserve_state: in std_logic_vector(NUM_PERIF-1 downto 0);
      cpu2_reserve_state: in std_logic_vector(NUM_PERIF-1 downto 0);
      cpu1_intr_signal: out std_logic_vector(NUM_PERIF-1 downto 0);
      cpu1_intr_ack:    in std_logic_vector(NUM_PERIF-1 downto 0);    
      cpu2_intr_signal: out std_logic_vector(NUM_PERIF-1 downto 0);
      cpu2_intr_ack: in std_logic_vector(NUM_PERIF-1 downto 0);
      intr_reserve: out std_logic_vector(NUM_PERIF-1 downto 0)
      );
      
end intr_signal_router;

architecture rtl of intr_signal_router is
  type state_t is(
    idle,
    acknowledge_cpu1,
    acknowledge_cpu2,
    end_intr_cpu1,
    end_intr_cpu2,
    wait_for_deassert_strobe

  );
  type state_arr_t is array (0 to NUM_PERIF-1) of state_t;
  signal state : state_arr_t;
begin
  L_INTR_SIGNAL_ROUTER: process(clk, rst) begin
    if(rst = '1') then
      state <= (others => idle);
      intr_ack <= (others => '1');
      intr_reserve <= (others => '0');
      cpu1_intr_signal <= (others => '0');
      cpu2_intr_signal <= (others => '0');
    elsif(rising_edge(clk)) then
      for i in 0 to NUM_PERIF-1 loop
        case (state(i)) is
          when idle =>        
            if(intr_signals(i) = '1') then
              if(cpu1_reserve_state(i) = '1') then
                cpu1_intr_signal(i) <= '1';
                intr_reserve(i) <= '0';
                state(i) <= acknowledge_cpu1;
              elsif(cpu2_reserve_state(i) = '1') then
                cpu2_intr_signal(i) <= '1';
                intr_reserve(i) <= '0';
                state(i) <= acknowledge_cpu2;
              else
                intr_reserve(i) <= '1';
              end if;
            end if;

          when acknowledge_cpu1 =>
              if((cpu1_intr_ack(i) = '0')) then
                intr_ack(i) <= '0';
                state(i) <= end_intr_cpu1;
              end if;

          when end_intr_cpu1 =>
              if((cpu1_intr_ack(i) = '1')) then
                cpu1_intr_signal(i) <= '0';
                intr_ack(i) <= '1';
                state(i) <= wait_for_deassert_strobe;
              end if;

          when acknowledge_cpu2 =>
            if((cpu2_intr_ack(i) = '0')) then
              intr_ack(i) <= '0';
              state(i) <= end_intr_cpu2;
            end if;

          when end_intr_cpu2 =>
            if((cpu2_intr_ack(i) = '1')) then
              cpu2_intr_signal(i) <= '0';
              intr_ack(i) <= '1';
              state(i) <= wait_for_deassert_strobe;
            end if;

          when wait_for_deassert_strobe =>
            if(intr_signals(i) = '0') then
              state(i) <= idle;
            end if;
        end case;
      end loop;
    end if;
  end process;
end architecture; 