library ieee;
use ieee.std_logic_1164.all;
---------------------------------------------------------------------------------------------------
-- Dual-clock FIFO with synchronous handshake interfaces
--
-- Source: Digitalis rendszerek modellezese es szintezise. Gyakorlati RTL-tervezes,
--         4.2.5. CDC dual-clock blokk-RAM modulokkal: 4-27. abra.
--
-- The dualclock_fifo (4-26. abra) is extended with two hs_acknowledge_logic instances
-- (4-20. abra): the PUSH ACK LOGIC runs from wclk, the POP ACK LOGIC from rclk. As in
-- singleclock_dualport_ram_hswrp, the latency of both is set by imitated_hs_latency.
---------------------------------------------------------------------------------------------------
entity dualclock_fifo_hswrp is
	generic (
		aw:						integer range 2 to 16;
		dw:						integer range 4 to 128;
		imitated_hs_latency:	integer range 0 to 100
	);

	port (
		-- Push interface (write clock domain)
		wclk:				in	std_logic;
		wrst:				in	std_logic;
		push:				in	std_logic;
		rdy2push:			out	std_logic;
		full:				out	std_logic;
		din:				in	std_logic_vector (dw-1 downto 0);
		free_space_wclk:	out	std_logic_vector (aw downto 0);

		-- Pop interface (read clock domain)
		rclk:				in	std_logic;
		rrst:				in	std_logic;
		pop:				in	std_logic;
		rdy2pop:			out	std_logic;
		empty:				out	std_logic;
		dout:				out	std_logic_vector (dw-1 downto 0);
		free_space_rclk:	out	std_logic_vector (aw downto 0)
	);
end entity dualclock_fifo_hswrp;
---------------------------------------------------------------------------------------------------
architecture rtl of dualclock_fifo_hswrp is

	-- SystemVerilog model (dualclock_fifo.sv)
	component dualclock_fifo is
		generic (
			aw:		integer;
			dw:		integer
		);

		port (
			wclk:				in	std_logic;
			wrst:				in	std_logic;
			push:				in	std_logic;
			din:				in	std_logic_vector (dw-1 downto 0);
			full:				out	std_logic;
			free_space_wclk:	out	std_logic_vector (aw downto 0);
			rclk:				in	std_logic;
			rrst:				in	std_logic;
			pop:				in	std_logic;
			dout:				out	std_logic_vector (dw-1 downto 0);
			empty:				out	std_logic;
			free_space_rclk:	out	std_logic_vector (aw downto 0)
		);
	end component;

	signal push_2_mem:	std_logic;
	signal pop_2_mem:	std_logic;

begin

	L_PUSH_ACK_LOGIC:	entity work.hs_acknowledge_logic(rtl)
							generic map (imitated_hs_latency)
							port map (wclk, wrst, push, push_2_mem, rdy2push);

	---------------------------------------------------------------------------------

	L_POP_ACK_LOGIC:	entity work.hs_acknowledge_logic(rtl)
							generic map (imitated_hs_latency)
							port map (rclk, rrst, pop, pop_2_mem, rdy2pop);

	---------------------------------------------------------------------------------

	L_FIFO:	dualclock_fifo
				generic map (
					aw		=> aw,
					dw		=> dw
				)

				port map (
					wclk			=> wclk,
					wrst			=> wrst,
					push			=> push_2_mem,
					din				=> din,
					full			=> full,
					free_space_wclk	=> free_space_wclk,
					rclk			=> rclk,
					rrst			=> rrst,
					pop				=> pop_2_mem,
					dout			=> dout,
					empty			=> empty,
					free_space_rclk	=> free_space_rclk
				);

end architecture rtl;
---------------------------------------------------------------------------------------------------
