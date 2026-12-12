module edge_detector (
    input wire clk,
    input wire rst,
    input wire sig,
    output logic pulse
);
    logic ff_edge_detector;

    always_ff @(posedge clk or posedge rst) begin
        if(rst == 1) begin
            ff_edge_detector <= 0;
        end else
            ff_edge_detector <= sig;
    end

    always_comb begin
        pulse =  ~ff_edge_detector & sig; 
    end
endmodule

module counter #(
    parameter int N = 8
)(
    input clk,
    input rst,
    input enable,
    input clear,
    output logic [N-1:0]count,
    output logic wrap

);
    always_ff @(posedge clk or posedge rst) begin
        if(rst == 1) begin
            count <= 0;

        end
        else if (clear == 1) begin
            count <= 0;
        end
        else if(enable == 1) begin
            count <= count + 1;
        end
    end
    always_comb begin
        if((&count) && (enable ==1) && (clear == 0)) begin
            wrap = 1;
        end else  begin
            wrap = 0;
        end
    end
    
endmodule