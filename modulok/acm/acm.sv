typedef struct packed {
    logic [15:0] base_addr;
    logic [15:0] high_addr;
} memory_map;

module acm #(
    parameter int NUM_of_perif_b1,
    parameter int NUM_of_perif_b2,
    parameter int NUM_of_perif,
    parameter int CPU_ID,
    parameter memory_map ADDR_MAP_BUS_1[NUM_of_perif_b1],
    parameter memory_map ADDR_MAP_BUS_2[NUM_of_perif_b2]
)(
    input wire clk,
    input wire rst,
    //mmio slave bus
    input read_strobe,
    input write_strobe,
    output logic ready_2_cpu,
    input [15:0] address_from_cpu,
    input [15:0] data_from_cpu,
    output logic [15:0] data_2_cpu,
    // mmio master bus 1 
    output logic bus_1_read_strobe,
    output logic bus_1_write_strobe,
    input bus_1_cpu_ready,
    output logic [15:0] bus_1_address,
    output logic [15:0] bus_1_data_from_cpu,
    input [15:0] bus_1_data_2_cpu,
    
    // mmio master bus 2 
    output logic bus_2_read_strobe,
    output logic bus_2_write_strobe,
    input bus_2_cpu_ready,
    output logic [15:0] bus_2_address,
    output logic [15:0] bus_2_data_from_cpu,
    input [15:0] bus_2_data_2_cpu,
    
    //reg status 
    input  [NUM_of_perif-1:0] registry_cpu_reserved,
    output logic [NUM_of_perif-1:0] registry_cpu_access_denied
    
    );
    // state parameter for fsm use                      done
    typedef enum logic[2:0] {idle,
                            start_serving_b1, 
                            start_serving_b2,
                            end_transaction_b1, 
                            end_transaction_b2,
                            deny_access,
                            deassert_strobes
                            } state_t;
    state_t state; 
    logic [NUM_of_perif_b1-1:0] b1_request;
    logic [NUM_of_perif_b2-1:0] b2_request;
    logic [NUM_of_perif_b1-1:0] allowed_b1;
    logic [NUM_of_perif_b2-1:0] allowed_b2;
    logic [NUM_of_perif-1:0] requests;
    logic [15:0] s_data_2_cpu;
    logic s_ready_2_cpu;
    // address map                                      done 
    // generic parameter                                done
    // combinational logic block generation             done
    always_comb begin
        for (int i=0; i<NUM_of_perif_b1; ++i) begin
            b1_request[i] =  (ADDR_MAP_BUS_1[i].base_addr <= address_from_cpu) && (ADDR_MAP_BUS_1[i].high_addr >= address_from_cpu);
        end
        for (int i=0; i<NUM_of_perif_b2; ++i) begin
            b2_request[i] =  (ADDR_MAP_BUS_2[i].base_addr <= address_from_cpu) && (ADDR_MAP_BUS_2[i].high_addr >= address_from_cpu);
        end
        requests = {b2_request,b1_request};

        for(int i=0; i < NUM_of_perif_b1; ++i ) begin
            allowed_b1[i] = registry_cpu_reserved[i] && b1_request[i];
        end
        
        for(int i=0; i < NUM_of_perif_b2; ++i ) begin
            allowed_b2[i] = registry_cpu_reserved[NUM_of_perif_b1+i] && b2_request[i];
        end
        if(|requests) begin
            data_2_cpu = s_data_2_cpu;
        end else begin
            data_2_cpu = 0;
        end
        
        if(|requests) begin
            ready_2_cpu = s_ready_2_cpu;
        end else begin
            ready_2_cpu = 0;
        end
    end
    
    // syncron logic for fms 
    always_ff @(posedge clk or posedge rst) begin
        if(rst) begin
            state <= idle;
            bus_1_write_strobe <= 0;
            bus_2_write_strobe <= 0;
            bus_1_read_strobe <= 0;
            bus_2_read_strobe <= 0;
            bus_1_address <= 0;
            bus_2_address <= 0;
            bus_1_data_from_cpu <= 0;
            bus_2_data_from_cpu <= 0;
            s_ready_2_cpu <= 0;
            registry_cpu_access_denied <= 0;
            s_data_2_cpu <= 0;    
        end else begin
            case (state)
                idle: begin
                    s_ready_2_cpu <= 1;
                    if(write_strobe == 1 || read_strobe == 1 ) begin
                        s_ready_2_cpu <= 0;
                        if(|allowed_b1) begin 
                            bus_1_write_strobe <= write_strobe;
                            bus_1_read_strobe <= read_strobe;
                            bus_1_address <= address_from_cpu;
                            bus_1_data_from_cpu <= data_from_cpu;
                            registry_cpu_access_denied[NUM_of_perif_b1-1:0] <= registry_cpu_access_denied[NUM_of_perif_b1-1:0] & (~allowed_b1);
                            state <= start_serving_b1;
                        end else if (|allowed_b2) begin
                            bus_2_write_strobe <= write_strobe;
                            bus_2_read_strobe <= read_strobe;
                            bus_2_address <= address_from_cpu;
                            bus_2_data_from_cpu <= data_from_cpu;
                            registry_cpu_access_denied[NUM_of_perif-1:NUM_of_perif_b1] <= registry_cpu_access_denied[NUM_of_perif-1:NUM_of_perif_b1] & (~allowed_b2);
                            state <= start_serving_b2;    
                        end else if (|requests)begin
                            registry_cpu_access_denied <= registry_cpu_access_denied | requests;
                            s_data_2_cpu <= 0;
                            state <= deassert_strobes;
                        end
                    end
                end
                start_serving_b1: begin
                    if(bus_1_cpu_ready == 0) begin
                        bus_1_write_strobe <= 0;
                        bus_1_read_strobe <= 0;
                        state <= end_transaction_b1;
                    end
                end
                start_serving_b2: begin
                    if(bus_2_cpu_ready == 0) begin
                        bus_2_write_strobe <= 0;
                        bus_2_read_strobe <= 0;
                        state <= end_transaction_b2;
                    end
                end
                end_transaction_b1: begin
                    if(bus_1_cpu_ready == 1) begin
                        //s_ready_2_cpu <= 1;
                        s_data_2_cpu <= bus_1_data_2_cpu;
                        state <= deassert_strobes;
                    end
                end
                end_transaction_b2: begin
                    if(bus_2_cpu_ready == 1) begin
                        //s_ready_2_cpu <= 1;
                        s_data_2_cpu <= bus_2_data_2_cpu;
                        state <= deassert_strobes;
                    end
                end
                deny_access: begin
                    s_data_2_cpu <= 0;
                    //s_ready_2_cpu <= 1;
                    state <= deassert_strobes;
                end
                deassert_strobes: begin
                    if(write_strobe == 0 && read_strobe == 0) begin
                        s_ready_2_cpu <= 1;
                        state <= idle; 
                    end
                end
            endcase
        end
    end
endmodule


