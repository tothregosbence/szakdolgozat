module uart_transmitter
#(
	parameter bit_delay_counter_max,
	parameter frame_size,
	parameter parity									// 0: no parity; 1: even; 2: odd
)(
	input	logic					clk,
	input	logic					rst,
	input	logic					request,
	output	logic					ready,
	input	logic [frame_size-1:0]	data_2_send,
	output	logic					tx
);


	// Declarations ----------------------------------------------------------
	logic	request_df0;
	logic	request_rising;
	
	typedef enum logic [2:0] {
		idle, send_start, send_data, send_parity, send_stop
	} state_t;
	state_t state;
	
	logic	[$clog2(bit_delay_counter_max):0]	delay_counter;
	logic	[frame_size-1:0]					bit_counter;
	logic										even_parity;
	
	// End of declarations ---------------------------------------------------
	
	// REQUEST RISING EDGE DETECTOR
	always @ ( posedge clk, posedge rst )
	begin
		if ( rst == 1'b1 ) request_df0 <= 1'b0;
		else request_df0 <= request;
	end
	assign request_rising = request & ~request_df0;
	
	//----------------------------------------------------
	
	// MAIN FSM
	always @ ( posedge clk, posedge rst ) begin
		if ( rst == 1 ) begin
			state <= idle;
			ready <= 1;
			tx <= 1;
			delay_counter <= 0;
			bit_counter <= 0;
			even_parity <= 0;
		end else begin
		
			case ( state )
				idle:	if ( request_rising == 1 ) begin
							ready <= 0;
							state <= send_start;
						end
								
				send_start:	begin
								tx <= 0;
								if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
								else begin
									delay_counter <= 0;
									state <= send_data;
								end
							end
					
				send_data:	begin
				
								tx <= data_2_send[bit_counter];
								
								if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
								else begin
								
									delay_counter <= 0;
									
									if ( bit_counter < frame_size - 1 ) bit_counter <= bit_counter + 1;
									else begin
										bit_counter <= 0;
										if ( parity != 0 ) state <= send_parity;
										else state <= send_stop;
									end
								
								end
								
							end
						
				send_parity:	begin
									even_parity = 0;
								
									for ( int i = 0; i < frame_size; i = i+1 ) begin
										even_parity = even_parity ^ data_2_send[i];
									end
								
									if ( parity == 2 ) tx <= ~even_parity;
									else tx <= even_parity;
									
									if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
									else begin
										delay_counter <= 0;
										state <= send_stop;
									end
								end
							
				send_stop:	begin
								tx <= 1;
								
								if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
								else begin
									delay_counter <= 0;
									ready <= 1;
									state <= idle;
								end
							end
				
				default: ;
			endcase
		end
	end
	
	//-----------------------------------

endmodule