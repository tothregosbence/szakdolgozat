import uart_transceiver_verification_pkg::*;

//-----------------------------------------------------------------------------

module tb_mhtl_top_template ();

	logic		clk_50MHz			= 0;
	logic		rst_n				= 1;
	logic		rx_fw_and_dbg		= 1;
	logic		frame_indicator		= 0;
	
	//-----------------------------------------------------------------------------
	
	mhtl_top_template #(
		.init_imem_from_file(1),
		.imem_initfile_path("C:/Dropbox/WORK_RTL/03_toplevels/mhtl_top_template/sw/mhtl_top_template.abc")
	) L_DUV (
		.clk_50MHz				(clk_50MHz),
		.rst_n_raw				(rst_n),
		.rx_fw_and_dbg			(rx_fw_and_dbg),
		.tx_dbg_uart			(),
		.firmware_update_ok		(),
		.firmware_update_failed	(),
		.dbg_ssd_digit3			(),
		.dbg_ssd_digit2			(),
		.dbg_ssd_digit1			(),
		.dbg_ssd_digit0			()
	);
	
	//-----------------------------------------------------------------------------
	
	always #10ns clk_50MHz <= ~clk_50MHz;
	
	//-----------------------------------------------------------------------------
	
	initial begin
		#123ns rst_n <= 0; #123ns rst_n <= 1;
		gen_uart_frame(8, 8'h42, 8.68us, 0, 0, 2ns, rx_fw_and_dbg, frame_indicator);
	end
	
	//-----------------------------------------------------------------------------

endmodule