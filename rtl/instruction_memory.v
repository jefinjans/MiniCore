`timescale 1ns/1ps

module instruction_memory #(
    parameter INIT_FILE = ""
) (
    input  wire [7:0]  address,
    output wire [15:0] instruction
);
    localparam [15:0] HALT_WORD = 16'hC000;
    reg [15:0] words [0:255];
    integer index;

    initial begin
        for (index = 0; index < 256; index = index + 1)
            words[index] = HALT_WORD;

        if (INIT_FILE != "")
            $readmemh(INIT_FILE, words);
    end

    assign instruction = words[address];
endmodule
