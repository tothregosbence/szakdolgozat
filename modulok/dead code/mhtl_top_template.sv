//
//	0x0000 ... 0x00FF	RAM
//
//	0x0100:				INTR CTRL mask_vector
//	0x0101:				INTR CTRL source_index
//	0x0102:				INTR CTRL priority_type
//	0x0103:				INTR CTRL source_acknowledged
//
//	0x0104:				DBG GPIO direction
//	0x0105:				DBG GPIO data
//
//	0x0106:				DBG UART status
//	0x0107:				DBG UART rxtx_data
//	0x0108:				DBG UART clear_error_flags
//
//	0x0109:				TIMER ps1_counter_max
//	0x010A:				TIMER ps2_counter_max
//	0x010B:				TIMER enable
//	0x010C:				TIMER reset
module mhtl_top_template
#(
	parameter				init_imem_from_file = "false",
	parameter				imem_address_width	= 9,
	parameter				imem_initfile_path	= "",
	parameter				interrupt_vector	= 16'd256
)(
	input	logic			clk_50MHz,
	input	logic			rst_n_raw,
	input	logic			rx_fw_and_dbg,
	output	logic			tx_dbg_uart,
	output	logic			firmware_update_ok,
	output	logic			firmware_update_failed,
	output	logic [7:0]		dbg_ssd_digit3,
	output	logic [7:0]		dbg_ssd_digit2,
	output	logic [7:0]		dbg_ssd_digit1,
	output	logic [7:0]		dbg_ssd_digit0
);

	// Declarations -------------------------------------------------------------------------------
	
	logic							rst_raw;
	logic							rst_sync;
	logic							dbg_uart_active;
	logic							rx_2_bootstrap;
	logic							rx_2_dbg_uart;
			
	logic							bootstrap_cpu_firmware_reset;
	logic							bootstrap_imem_wstrobe;
	logic [imem_address_width-1:0]	bootstrap_imem_waddr;
	logic [15:0]					bootstrap_imem_din;
	logic [1:0]						bootstrap_boot_mode;
	
	logic							cpu_bootstrap_rdy2wr;
	logic							cpu_intr_ack;
	logic [15:0]					cpu_address_2_periph;
	logic [15:0]					cpu_data_2_periph;
	logic							cpu_write_strobe;
	logic							cpu_read_strobe;
	
	logic							ram_ready_2_cpu;
	logic [15:0]					ram_data_2_cpu;
	
	logic [15:0]					intr_ctrl_intr_acks;
	logic							intr_ctrl_ready_2_cpu;
	logic [15:0]					intr_ctrl_data_2_cpu;
	
	logic							intr_ctrl_intr_rqst_cpu;
	logic							ready_2_cpu;
	logic [15:0]					data_2_cpu;
	
	logic [15:0]					intr_rqsts_2_intr_ctrl;
	
	wire logic  [15:0]				dbg_gpio_dio;
	logic							dbg_gpio_ready_2_cpu;
	logic [15:0]					dbg_gpio_data_2_cpu;
	
	logic							dbg_uart_ready_2_cpu;
	logic [15:0]					dbg_uart_data_2_cpu;
	
	logic							timer_intr_rqst;
	logic							timer_ready_2_cpu;
	logic [15:0]					timer_data_2_cpu;
	
	
	
	
	// End of declarations ------------------------------------------------------------------------
	
	
	
	// Reset synchronizer
	assign rst_raw = ~rst_n_raw;
	
	reset_synchronizer L_RESET_SYNCRONIZER (
		.clk(clk_50MHz),
		.rst_raw(rst_raw),
		.rst_sync(rst_sync)
	);
	
	
	
	assign dbg_uart_active = ( init_imem_from_file == 1 || firmware_update_ok == 1'b1 ) ? 1'b1 : 1'b0;
	assign rx_2_bootstrap	= ( dbg_uart_active == 1'b0 ) ? rx_fw_and_dbg : 1'b1;
	assign rx_2_dbg_uart 	= ( dbg_uart_active == 1'b1 ) ? rx_fw_and_dbg : 1'b1;
	assign bootstrap_boot_mode = ( init_imem_from_file == 1 ) ? 2'b11 : 2'b01;
	
	
	
	// Bootstrap module
	bootstrap #(
		.bit_delay_counter_max	(434),	// 115.2 kbps @ 50 MHz
		.imem_address_width		(imem_address_width),
		.bootmem_address_width	(17)
	) L_BOOTSTRAP (
		.clk					(clk_50MHz),
		.rst					(rst_sync),
		.boot_mode				(bootstrap_boot_mode),
		.firmware_update_ok		(firmware_update_ok),
		.firmware_update_failed	(firmware_update_failed),
		.firmware_rx			(rx_2_bootstrap),
		.cpu_firmware_reset		(bootstrap_cpu_firmware_reset),
		.bootmem_ifa_error_flag	(1'b0),
		.imem_rdy2wr			(cpu_bootstrap_rdy2wr),
		.imem_wstrobe			(bootstrap_imem_wstrobe),
		.imem_waddr				(bootstrap_imem_waddr),
		.imem_din				(bootstrap_imem_din),
		.bootmem_rdy2wr			(1'b0),
		.bootmem_wstrobe		(),
		.bootmem_waddr			(),
		.bootmem_din			(),
		.bootmem_rdy2rd			(1'b0),
		.bootmem_rstrobe		(),
		.bootmem_raddr			(),
		.bootmem_dout			(8'd0)
	);
	
	
	
	// CPU
	cpu #(
		.imem_address_width		(imem_address_width),
		.init_imem_from_file	(init_imem_from_file),
		.imem_initfile_path		(imem_initfile_path),
		.imem_initfile_format	("HEX"),
		.reset_vector			(16'd0),
		.interrupt_vector		(interrupt_vector)
	) L_CPU (
		.clk_core				(clk_50MHz),
		.rst_core				(rst_sync),
		.firmware_reset			(bootstrap_cpu_firmware_reset),
		.clk_bootstrap			(clk_50MHz),
		.rst_bootstrap			(rst_sync),
		.bootstrap_rdy2wr		(cpu_bootstrap_rdy2w)
	);
	
	assign ready_2_cpu =	ram_ready_2_cpu |
							intr_ctrl_ready_2_cpu |
							dbg_gpio_ready_2_cpu |
							dbg_uart_ready_2_cpu |
							timer_ready_2_cpu;
							//...
	
	assign data_2_cpu =		ram_data_2_cpu |
							intr_ctrl_data_2_cpu |
							dbg_gpio_data_2_cpu |
							dbg_uart_data_2_cpu |
							timer_data_2_cpu;
							//...
	
	
	
	// RAM
	mmio_bram #(
		.imitated_hs_latency	(1),
		.aw						(8),
		.dw						(16),
		.address_low			(16'h0000),
		.address_high			(16'h00FF)
	) L_RAM (
		.clk					(clk_50MHz),
		.rst					(rst_sync),
		.read_strobe_from_cpu	(cpu_read_strobe),
		.write_strobe_from_cpu	(cpu_write_strobe),
		.ready_2_cpu			(ram_ready_2_cpu),
		.address_from_cpu		(cpu_address_2_periph),
		.data_from_cpu			(cpu_data_2_periph),
		.data_2_cpu				(ram_data_2_cpu)
	);
	
	
	
	// Interrupt controller
	assign intr_rqsts_2_intr_ctrl[0] = timer_intr_rqst;
	//...
	assign intr_rqsts_2_intr_ctrl[15:1]	= 0;
	
	mmio_interrupt_controller #(
		.address_mask_vector			(16'h0100),
		.address_source_index			(16'h0101),
		.address_priority_type			(16'h0102),
		.address_source_acknowledged	(16'h0103)
	) L_INTR_CTRL (
		.clk_core						(clk_50MHz),
		.rst_core						(rst_sync),
		.intr_rqsts						(intr_rqsts_2_intr_ctrl),
		.intr_acks						(intr_ctrl_intr_acks),
		.intr_src_clks					( { 16{clk_50MHz} } ),
		.intr_src_rsts					( { 16{rst_sync} } ),
		.intr_rqst_cpu					(intr_ctrl_intr_rqst_cpu),
		.intr_ack_cpu					(cpu_intr_ack),
		.read_strobe_from_cpu			(cpu_read_strobe),
		.write_strobe_from_cpu			(cpu_write_strobe),
		.ready_2_cpu					(intr_ctrl_ready_2_cpu),
		.address_from_cpu				(cpu_address_2_periph),
		.data_from_cpu					(cpu_data_2_periph),
		.data_2_cpu						(intr_ctrl_data_2_cpu)
	);
	
	
	
	// Debug GPIO
	mmio_gpio #(
		.dw							(16),
		.generate_intr				(0),
		.intr_gen_type				(0),
		.intr_gen_edge_type			(0),
		.intr_gen_index				(0),
		.init_value					(16'h0000),
		.address_direction			(16'h0104),
		.address_data				(16'h0105)
	) L_DBG_GPIO (
		.clk						(clk_50MHz),
		.rst						(rst_sync),
		.dio						(dbg_gpio_dio),
		.intr_rqst					(),
		.intr_ack					(1'b0),
		.read_strobe_from_cpu		(cpu_read_strobe),
		.write_strobe_from_cpu		(cpu_write_strobe),
		.ready_2_cpu				(dbg_gpio_ready_2_cpu),
		.address_from_cpu			(cpu_address_2_periph),
		.data_from_cpu				(cpu_data_2_periph),
		.data_2_cpu					(dbg_gpio_data_2_cpu)
	);
	
	// Seven-segment encoders for the debug GPIO
	seven_segment_encoder L_DBG_SSD_D3 (
		.data_in	(dbg_gpio_dio[15:12]),
		.dp_off		(1'b1),
		.data_out	(dbg_ssd_digit3)
	);
	
	seven_segment_encoder L_DBG_SSD_D2 (
		.data_in	(dbg_gpio_dio[11:8]),
		.dp_off		(1'b1),
		.data_out	(dbg_ssd_digit2)
	);
	
	seven_segment_encoder L_DBG_SSD_D1 (
		.data_in	(dbg_gpio_dio[7:4]),
		.dp_off		(1'b1),
		.data_out	(dbg_ssd_digit1)
	);
	
	seven_segment_encoder L_DBG_SSD_D0 (
		.data_in	(dbg_gpio_dio[3:0]),
		.dp_off		(1'b1),
		.data_out	(dbg_ssd_digit0)
	);
	
	
	
	// Debug UART
	mmio_uart #(
		.bit_delay_counter_max			(434),	// 115.2 kbps @ 50 MHz
		.frame_size						(8),
		.parity							(0),	// no parity
		.rxfifo_addr_width				(4),
		.txfifo_addr_width				(4),
		.generate_intr					(1'b0),
		.address_status					(16'h0106),
		.address_rxtx_data				(16'h0107),
		.address_clear_error_flags		(16'h0108)
	) L_DBG_UART (
		.clk							(clk_50MHz),
		.rst							(rst_sync),
		.rx								(rx_2_dbg_uart),
		.tx								(tx_dbg_uart),
		.intr_rqst						(),
		.intr_ack						(1'b0),
		.read_strobe_from_cpu			(cpu_read_strobe),
		.write_strobe_from_cpu			(cpu_write_strobe),
		.ready_2_cpu					(dbg_uart_ready_2_cpu),
		.address_from_cpu				(cpu_address_2_periph),
		.data_from_cpu					(cpu_data_2_periph),
		.data_2_cpu						(dbg_uart_data_2_cpu)
	);
	
	
	
	// Timer
	mmio_timer #(
		.address_ps1_counter_max		(16'h0109),
		.address_ps2_counter_max		(16'h010A),
		.address_enable					(16'h010B),
		.address_reset					(16'h010C)
	) L_TIMER (
		.clk							(clk_50MHz),
		.rst							(rst_sync),
		.intr_rqst						(timer_intr_rqst),
		.intr_ack						(intr_ctrl_intr_acks[0]),
		.read_strobe_from_cpu			(cpu_read_strobe),
		.write_strobe_from_cpu			(cpu_write_strobe),
		.ready_2_cpu					(timer_ready_2_cpu),
		.address_from_cpu				(cpu_address_2_periph),
		.data_from_cpu					(cpu_data_2_periph),
		.data_2_cpu						(timer_data_2_cpu)
	);
	
	//---------------------------------------------------------------------------------------------
	//---------------------------------------------------------------------------------------------

endmodule