module uart_receiver
#(
	parameter bit_delay_counter_max,
	parameter frame_size,
	parameter parity									// 0: no parity; 1: even; 2: odd
)(
	input	logic					clk,
	input	logic					rst,
	input	logic					rx,
	output	logic					new_data_received,
	input	logic					new_data_ack,
	output	logic [frame_size-1:0]	data_from_transmitter,
	output	logic					parity_error
);


	// Declarations ----------------------------------------------------------
	logic	rx_df0, rx_df1, rx_df2, rx_df3, rx_df4, rx_df5, rx_df6, rx_falling;
	
	typedef enum logic [2:0] {
		idle, get_start, get_data, get_parity
	} state_t;
	state_t state;
	
	logic	[$clog2(bit_delay_counter_max):0]	delay_counter;
	logic	[frame_size-1:0]					bit_counter;
	logic										even_parity;
	logic										new_data_received_pulse;
	logic										parity_error_pulse;
	logic	[frame_size-1:0]					reception_buffer;
	logic										received_parity;
	logic										sample_0, sample_1, sample_2;
	
	// End of declarations ---------------------------------------------------
	
	// RX FALLING EDGE (START-BIT) DETECTOR
	always @ ( posedge clk, posedge rst )
	begin
		if ( rst == 1 ) begin
			rx_df0 <= 1;
			rx_df1 <= 1;
			rx_df2 <= 1;
			rx_df3 <= 1;
			rx_df4 <= 1;
			rx_df5 <= 1;
			rx_df6 <= 1;
		end else begin
			rx_df0 <= rx;
			rx_df1 <= rx_df0;
			rx_df2 <= rx_df1;
			rx_df3 <= rx_df2;
			rx_df4 <= rx_df3;
			rx_df5 <= rx_df4;
			rx_df6 <= rx_df5;
		end
	end
	assign rx_falling = rx_df6 & ~rx_df5 & ~rx_df4 & ~rx_df3 & ~rx_df2 & ~rx_df1;
	
	//--------------------------------------------------
	
	// MAIN FSM
	always @ ( posedge clk, posedge rst ) begin
		if ( rst == 1 ) begin
			state <= idle;
			delay_counter <= 0;
			bit_counter <= 0;
			new_data_received_pulse <= 0;
			parity_error_pulse <= 0;
			received_parity <= 0;
			sample_0 <= 0;
			sample_1 <= 0;
			sample_2 <= 0;
			even_parity <= 0;
			reception_buffer <= 0;
		end else begin
		
			new_data_received_pulse <= 0;
			parity_error_pulse <= 0;
		
			case ( state )
				idle:	if ( rx_falling == 1 ) state <= get_start;
				
				get_start:	if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
							else begin
								delay_counter <= 0;
								state <= get_data;
							end
							
				get_data:	begin
				
								if ( delay_counter == bit_delay_counter_max/3 ) sample_0 <= rx_df5;
								if ( delay_counter == bit_delay_counter_max/2 ) sample_1 <= rx_df5;
								if ( delay_counter == (2*bit_delay_counter_max)/3 ) sample_2 <= rx_df5;
							
								if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
								else begin
									
									delay_counter <= 0;
									
									reception_buffer[bit_counter] <= (sample_0 & sample_1) | (sample_0 & sample_2) | (sample_1 & sample_2);
									
									if ( bit_counter < frame_size - 1) bit_counter <= bit_counter + 1;
									else begin
										bit_counter <= 0;
										if ( parity != 0 ) state <= get_parity;
										else begin
											new_data_received_pulse <= 1;
											state <= idle;
										end
									end
									
								end
								
							end
							
				get_parity:	begin
								
								if ( delay_counter == bit_delay_counter_max/2 ) received_parity <= rx_df1;
							
								if ( delay_counter < bit_delay_counter_max ) delay_counter <= delay_counter + 1;
								else begin
									delay_counter <= 0;
									
									even_parity = 0;
								
									for ( int i = 0; i < frame_size; i = i+1 ) begin
										even_parity = even_parity ^ reception_buffer[i];
									end
									
									if (
										(parity == 1 & (received_parity != even_parity)) |
										(parity == 2 & (received_parity == even_parity))
									) parity_error_pulse <= 1;
									
									new_data_received_pulse <= 1;
									state <= idle;
									
								end
								
							end
								
				default: ;
			endcase
		end
	end
	
	//-----------------------------------
	
	always @ ( posedge clk, posedge rst )
	begin
		if ( rst == 1 ) begin
			new_data_received <= 0;
			parity_error <= 0;
			data_from_transmitter <= 0;
		end else begin
			if ( new_data_received_pulse == 1 ) begin
				new_data_received <= 1;
				data_from_transmitter <= reception_buffer;
				parity_error <= parity_error_pulse;
			end else if ( new_data_ack == 1 ) begin
				new_data_received <= 0;
				parity_error <= 0;
			end
		end
	end

endmodule
