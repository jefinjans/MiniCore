`timescale 1ns/1ps

module register_file_tb;
    logic clk, reset, write_enable;
    logic [1:0] write_addr, read_addr_a, read_addr_b;
    logic [7:0] write_data;
    wire [7:0] read_data_a, read_data_b;
    int checks = 0;

    register_file dut (
        .clk(clk), .reset(reset), .write_enable(write_enable),
        .write_addr(write_addr), .write_data(write_data),
        .read_addr_a(read_addr_a), .read_addr_b(read_addr_b),
        .read_data_a(read_data_a), .read_data_b(read_data_b)
    );

    task automatic expect_reads(
        input string scenario,
        input logic [7:0] expected_a, expected_b
    );
        if ({read_data_a, read_data_b} !== {expected_a, expected_b})
            $fatal(1, "FAIL %s at %0t: R%0d and R%0d read %h/%h, expected %h/%h",
                   scenario, $time, read_addr_a, read_addr_b,
                   read_data_a, read_data_b, expected_a, expected_b);
        checks++;
    endtask

    initial begin
        $dumpfile("simulation/register_file.vcd");
        $dumpvars(1, register_file_tb);

        clk = 0;
        reset = 1;
        write_enable = 1;
        write_addr = 0;
        write_data = 8'hFF;
        read_addr_a = 0;
        read_addr_b = 1;
        #4 clk = 1;
        #1 expect_reads("reset takes priority over write", 8'h00, 8'h00);
        #4 clk = 0;
        #1 reset = 0;

        // Write a different byte into each register, including R0.
        for (int index = 0; index < 4; index++) begin
            write_addr = index[1:0];
            write_data = 8'hA0 + index[7:0];
            read_addr_a = write_addr;
            read_addr_b = write_addr;
            #1 expect_reads("old data before rising edge", 8'h00, 8'h00);
            #4 clk = 1;
            #1 expect_reads("new data after rising edge", write_data, write_data);
            write_data = 8'hFF;
            #4 clk = 0;
            #1 expect_reads("falling edge does not write", 8'hA0 + index[7:0],
                            8'hA0 + index[7:0]);
        end

        // Exercise all 16 address pairs while the clock stays low.
        for (int left = 0; left < 4; left++) begin
            for (int right = 0; right < 4; right++) begin
                read_addr_a = left[1:0];
                read_addr_b = right[1:0];
                #1 expect_reads("independent reads without a clock edge",
                                8'hA0 + left[7:0], 8'hA0 + right[7:0]);
            end
        end

        write_enable = 0;
        write_addr = 2;
        write_data = 8'hFF;
        read_addr_a = 2;
        read_addr_b = 3;
        #4 clk = 1;
        #1 expect_reads("disabled write retains data", 8'hA2, 8'hA3);
        #4 clk = 0;

        #1 reset = 1;
        write_enable = 1;
        #1 expect_reads("reset waits for rising edge", 8'hA2, 8'hA3);
        #4 clk = 1;
        for (int index = 0; index < 4; index++) begin
            read_addr_a = index[1:0];
            read_addr_b = index[1:0];
            #1 expect_reads("reset clears every populated register", 8'h00, 8'h00);
        end

        $display("PASS register file: %0d read-pair checks", checks);
        $finish;
    end
endmodule
