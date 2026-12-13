`timescale 1ns/1ps

module data_memory (
    input  wire       clk,
    input  wire       read_enable,
    input  wire       write_enable,
    input  wire [7:0] address,
    input  wire [7:0] write_data,
    output wire [7:0] read_data
);
    reg [7:0] bytes [0:255];

    always @(posedge clk) begin
        if (write_enable)
            bytes[address] <= write_data;
    end

    assign read_data = read_enable ? bytes[address] : 8'h00;
endmodule
