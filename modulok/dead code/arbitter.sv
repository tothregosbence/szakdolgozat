// Basic module syntax with port list
module arbitter #(
        parameter DATA_WIDTH = 16,
        parameter CORE_ID_FOR_MMIOP_WIRE_SIZE = 2;
    )
    (
        input clk,
        input rst,

        // CPU1 MMIO bus
        input [DATA_WIDTH-1 : 0] address_2_arb_cpu1, 	
        input [DATA_WIDTH-1 : 0] data_2_arb_cpu1,		
        input write_strobe_cpu1,		
        input read_strobe_cpu1,			
        input periph_ready_cpu1,		
        input [DATA_WIDTH-1 : 0] data_from_perif_cpu1
        // CPU2 MMIO bus
        input [DATA_WIDTH-1 : 0] address_2_arb_cpu2, 	
        input [DATA_WIDTH-1 : 0] data_2_arb_cpu2,		
        input write_strobe_cpu2,		
        input read_strobe_cpu2,			
        input periph_ready_cpu2,		
        input [DATA_WIDTH-1 : 0] data_from_perif_cpu2,
        //MMIO+ bus for memory
        output [DATA_WIDTH-1 : 0] address_2_perif_mmiop, 	
        output [DATA_WIDTH-1 : 0] data_2_perif_mmiop,		
        output write_strobe_mmiop,		
        output read_strobe_mmiop,			
        output periph_ready_mmiop,		
        output [DATA_WIDTH-1 : 0] data_from_perif_mmiop,
        output [CORE_ID_FOR_MMIOP_WIRE_SIZE-1:0] core_id,
        //MMIO1 bus
        output [DATA_WIDTH-1 : 0] address_2_perif_mmio1, 	
        output [DATA_WIDTH-1 : 0] data_2_perif_mmio1,		
        output write_strobe_mmio1,		
        output read_strobe_mmio1,			
        output periph_ready_mmio1,		
        output [DATA_WIDTH-1 : 0] data_from_perif_mmio1 
    );
    //Adaptive round robin reg
    reg [4:0] cpu1_credit;
    reg [4:0] cpu2_credit;
    state_t state;
    always @(posedge clk, rst) begin
        if(rst = 1) begin
            cpu1_credit <= 15;
            cpu2_credit <= 15;
        end
        else 
            case (state)
                IDLE: begin
                    if((write_strobe_cpu1 || read_strobe_cpu1) && (write_strobe_cpu2 || periph_ready_cpu2)) begin
                        state <= BOTH_CPU;
                    end
                    else if(write_strobe_cpu1 || read_strobe_cpu1) begin
                       state <= CPU1; 
                    end
                    else if(write_strobe_cpu2 || periph_ready_cpu2) begin
                        state <= CPU2;
                    end
                end
                BOTH_CPU: begin
                    if(cpu1_credit>=cpu2_credit)begin
                        cpu1_credit = cpu1_credit - 1;
                        state <= CPU1;
                    end
                    else if(cpu1_credit<=cpu2_credit)begin
                        cpu1_credit = cpu1_credit - 1;
                        state <= CPU2;
                    end
                end
                CPU1: begin
                    // CPU1 kiszolgalasa
                    
                end
                CPU2: begin
                    // CPU2 kiszolgalasa
                
                end
                default:
            endcase
    end        
endmodule

