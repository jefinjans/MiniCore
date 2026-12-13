`timescale 1ns/1ps

module program_counter (
    input  wire       clk,
    input  wire       reset,
    input  wire       enable,
    input  wire       load,
    input  wire [7:0] target,
    output reg  [7:0] pc
);
    always @(posedge clk) begin
        if (reset) begin
            pc <= 8'h00;
        end else if (enable) begin
            if (load)
                pc <= target;
            else
                pc <= pc + 8'd1;
        end
    end
endmodule
