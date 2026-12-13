`timescale 1ns/1ps

module program_counter_tb;
    logic clk, reset, enable, load;
    logic [7:0] target;
    wire [7:0] pc;
    int checks = 0;

    program_counter dut ( .clk(clk), .reset(reset), .enable(enable),
                          .load(load), .target(target), .pc(pc) );

    task automatic expect_pc(input logic [7:0] expected);
        if (pc !== expected)
            $fatal(1, "FAIL PC at %0t: got %h, expected %h", $time, pc, expected);
        checks++;
    endtask

    task automatic tick(input logic [7:0] expected);
        #4 clk = 1;
        #1 expect_pc(expected);
        #4 clk = 0;
        #1 expect_pc(expected);
    endtask

    initial begin
        clk = 0;
        reset = 1;
        enable = 1;
        load = 1;
        target = 8'hA5;
        tick(8'h00); // Reset overrides a load.

        reset = 0;
        enable = 0;
        tick(8'h00); // Hold even with load asserted.

        enable = 1;
        #1 expect_pc(8'h00); // A target does not change the PC between edges.
        tick(8'hA5);

        reset = 1;
        #1 expect_pc(8'hA5); // Reset is synchronous.
        tick(8'h00);

        reset = 0;
        load = 0;
        for (int address = 1; address <= 256; address++)
            tick(address[7:0]); // Includes FF -> 00 wraparound.

        enable = 0;
        tick(8'h00); // Hold in sequential mode too.
        $display("PASS program counter: %0d checks", checks);
        $finish;
    end
endmodule
