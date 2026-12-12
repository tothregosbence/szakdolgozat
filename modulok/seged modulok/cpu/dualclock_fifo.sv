// Asynchronous dual-clock FIFO
//
// Source: Digitalis rendszerek modellezese es szintezise. Gyakorlati RTL-tervezes,
//         4.2.5. CDC dual-clock blokk-RAM modulokkal: 4-26. abra (push/pop logic, structure),
//         5.5. Fuggelek: 527. abra (Gray encoder / decoder).
//
// The book shows the push and pop logic and the structure only; the module header below
// collects the ports of 4-26. abra with the names used in 4-27. abra.
//
// wp / rp are aw+1 bits wide: the FIFO is full when only their MSBs differ, and empty when
// they are equal. Both pointers cross the clock domain boundary as Gray codes through
// two flip-flops (rp_gray_df0/df1, wp_gray_df0/df1).

module dualclock_fifo
#(
	parameter aw,
	parameter dw
)(
	// Push interface (write clock domain)
	input	logic				wclk,
	input	logic				wrst,
	input	logic				push,
	input	logic [dw-1:0]		din,
	output	logic				full,
	output	logic [aw:0]		free_space_wclk,

	// Pop interface (read clock domain)
	input	logic				rclk,
	input	logic				rrst,
	input	logic				pop,
	output	logic [dw-1:0]		dout,
	output	logic				empty,
	output	logic [aw:0]		free_space_rclk
);

	// Declarations ----------------------------------------------------------
	logic	[dw-1:0]	content [2**aw-1:0];

	logic	[aw:0]		wp, wp_gray, wp_gray_df0, wp_gray_df1, wp_rclk;
	logic	[aw:0]		rp, rp_gray, rp_gray_df0, rp_gray_df1, rp_wclk;

	// Gray encoder (527. abra) ----------------------------------------------
	function [aw:0] gray_encoder;
		input [aw:0] bin_in;
		logic [aw:0] tmp;
	begin
		tmp = 0;
		for ( int i = 0; i <= aw-1; i = i+1 )
			tmp[i] = bin_in[i] ^ bin_in[i+1];
		tmp[aw] = bin_in[aw];
		gray_encoder = tmp;
	end
	endfunction

	// Gray decoder (527. abra) ----------------------------------------------
	function [aw:0] gray_decoder;
		input [aw:0] gray_in;
		logic [aw:0] tmp;
	begin
		tmp = 0;
		tmp[aw] = gray_in[aw];
		for ( int i = aw-1; i >= 0; i = i-1 )
			tmp[i] = tmp[i+1] ^ gray_in[i];
		gray_decoder = tmp;
	end
	endfunction

	// Push logic (4-26. abra, left) -----------------------------------------
	always @ ( posedge wclk, posedge wrst )
	begin
		if ( wrst == 1'b1 ) begin
			wp <= 0; wp_gray <= 0;
			rp_gray_df0 <= 0; rp_gray_df1 <= 0;
		end else begin
			if ( push == 1'b1 && full == 1'b0 ) begin
				content[wp[aw-1:0]] <= din;
				wp <= wp + 1;
			end
			wp_gray <= gray_encoder(wp);
			rp_gray_df0 <= rp_gray;
			rp_gray_df1 <= rp_gray_df0;
		end
	end

	assign full = ((wp[aw-1:0] == rp_wclk[aw-1:0]) &&
				   (wp[aw] != rp_wclk[aw])) ?
				   1'b1 : 1'b0;
	assign rp_wclk = gray_decoder(rp_gray_df1);
	assign free_space_wclk = (rp_wclk - wp) + 2**aw;

	// Pop logic (4-26. abra, right) -----------------------------------------
	always @ ( posedge rclk, posedge rrst )
	begin
		if ( rrst == 1'b1 ) begin
			rp <= 0; rp_gray <= 0;
			wp_gray_df0 <= 0; wp_gray_df1 <= 0;
			dout <= 0;
		end else begin
			if ( pop == 1'b1 && empty == 1'b0 ) begin
				dout <= content[rp[aw-1:0]];
				rp <= rp + 1;
			end
			rp_gray <= gray_encoder(rp);
			wp_gray_df0 <= wp_gray;
			wp_gray_df1 <= wp_gray_df0;
		end
	end

	assign empty = (wp_rclk == rp) ? 1'b1 : 1'b0;
	assign wp_rclk = gray_decoder(wp_gray_df1);
	assign free_space_rclk = (rp - wp_rclk) + 2**aw;

endmodule
