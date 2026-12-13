`timescale 1ns/1ps

module data_memory_tb;
    logic clk, read_enable, write_enable;
    logic [7:0] address, write_data;
    wire [7:0] read_data;
    int checks = 0;

    data_memory dut ( .clk(clk), .read_enable(read_enable), .write_enable(write_enable),
                      .address(address), .write_data(write_data), .read_data(read_data) );

    task automatic expect_read(input string scenario, input logic [7:0] expected);
        if (read_data !== expected)
            $fatal(1, "FAIL %s at address %h: got %h, expected %h",
                   scenario, address, read_data, expected);
        checks++;
    endtask

    initial begin
        $dumpfile("simulation/data_memory.vcd");
        $dumpvars(1, data_memory_tb);

        clk = 0;
        read_enable = 0;
        write_enable = 1;
        address = 8'h14;
        write_data = 8'hB1;
        #1 expect_read("disabled read masks uninitialized storage", 8'h00);
        #4 clk = 1;
        #1 expect_read("read remains disabled during write", 8'h00);
        #4 clk = 0;
        read_enable = 1;
        #1 expect_read("read port sees the stored byte without a clock edge", 8'hB1);

        write_data = 8'h08;
        #1 expect_read("old byte before rising edge", 8'hB1);
        #4 clk = 1;
        #1 expect_read("new byte after rising edge", 8'h08);
        write_data = 8'hFF;
        #4 clk = 0;
        #1 expect_read("falling edge does not write", 8'h08);

        write_enable = 0;
        #4 clk = 1;
        #1 expect_read("disabled write retains the byte", 8'h08);
        #4 clk = 0;
        read_enable = 0;
        #1 expect_read("read disable masks stored data", 8'h00);
        read_enable = 1;
        #1 expect_read("read enable reveals the unchanged byte", 8'h08);
        $dumpoff;

        // Fill every address with a distinct byte, then read them back without clocking.
        write_enable = 1;
        read_enable = 0;
        for (int index = 0; index < 256; index++) begin
            address = index[7:0];
            write_data = index[7:0] ^ 8'hA5;
            #4 clk = 1;
            #4 clk = 0;
        end

        write_enable = 0;
        read_enable = 1;
        for (int index = 0; index < 256; index++) begin
            address = index[7:0];
            #1 expect_read("full address readback", index[7:0] ^ 8'hA5);
        end

        $display("PASS data memory: %0d read checks", checks);
        $finish;
    end
endmodule
