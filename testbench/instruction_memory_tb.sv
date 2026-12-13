`timescale 1ns/1ps

module instruction_memory_tb;
    localparam [5:0] REG_WRITE   = 6'b100000,
                     MEM_WRITE   = 6'b001000,
                     FLAGS_WRITE = 6'b000100,
                     HALT        = 6'b000010;

    logic clk, reset, use_pc;
    logic [7:0] probe_address;
    wire [7:0] pc, imm8;
    wire [7:0] address = use_pc ? pc : probe_address;
    wire [15:0] instruction, blank_instruction;
    wire [3:0] opcode;
    wire [1:0] writeback_sel;
    wire reg_write, mem_read, mem_write, flags_write, pc_enable, pc_load, halt, illegal;
    int address_reads = 0;
    int fetch_checks = 0;

    instruction_memory #(.INIT_FILE("programs/test_program.mem")) dut (
        .address(address), .instruction(instruction)
    );
    instruction_memory blank_rom ( .address(probe_address), .instruction(blank_instruction) );
    instruction_decoder decoder ( .instruction(instruction), .opcode(opcode),
                                  .rd(), .rs1(), .rs2(), .imm8(imm8) );
    control_unit control ( .opcode(opcode), .zero_flag(1'b0), .alu_op(),
                          .writeback_sel(writeback_sel), .reg_write(reg_write),
                          .mem_read(mem_read), .mem_write(mem_write), .flags_write(flags_write),
                          .pc_enable(pc_enable), .pc_load(pc_load), .halt(halt), .illegal(illegal),
                          .stack_push(), .stack_pop() );
    program_counter counter ( .clk(clk), .reset(reset), .enable(pc_enable),
                              .load(pc_load), .target(imm8), .pc(pc) );

    task automatic tick;
        #4 clk = 1;
        #4 clk = 0;
        #1;
    endtask

    task automatic expect_fetch(
        input logic [7:0] expected_pc,
        input logic [15:0] expected_word,
        input logic [5:0] expected_controls,
        input logic [1:0] expected_writeback
    );
        logic [5:0] controls;
        controls = {reg_write, mem_read, mem_write, flags_write, halt, illegal};
        if ({pc, instruction, controls, writeback_sel} !==
            {expected_pc, expected_word, expected_controls, expected_writeback})
            $fatal(1, "FAIL fetch: PC/word/controls/WB=%h/%h/%b/%b expected=%h/%h/%b/%b",
                   pc, instruction, controls, writeback_sel,
                   expected_pc, expected_word, expected_controls, expected_writeback);
        fetch_checks++;
    endtask

    function automatic logic [15:0] expected_word(input logic [7:0] location);
        case (location)
            8'h00: expected_word = 16'h7405;
            8'h01: expected_word = 16'h7803;
            8'h02: expected_word = 16'h0D80;
            8'h03: expected_word = 16'h9314;
            default: expected_word = 16'hC000;
        endcase
    endfunction

    initial begin
        $dumpfile("simulation/instruction_memory.vcd");
        $dumpvars(1, instruction_memory_tb);

        clk = 0;
        reset = 1;
        use_pc = 1;
        probe_address = 0;
        tick();
        expect_fetch(8'h00, 16'h7405, REG_WRITE, 2'b01);
        reset = 0;
        tick();
        expect_fetch(8'h01, 16'h7803, REG_WRITE, 2'b01);
        tick();
        expect_fetch(8'h02, 16'h0D80, REG_WRITE | FLAGS_WRITE, 2'b00);
        tick();
        expect_fetch(8'h03, 16'h9314, MEM_WRITE, 2'b00);
        tick();
        expect_fetch(8'h04, 16'hC000, HALT, 2'b00);
        repeat (2) begin
            tick();
            expect_fetch(8'h04, 16'hC000, HALT, 2'b00);
        end
        $dumpoff;

        use_pc = 0;
        for (int index = 0; index < 256; index++) begin
            probe_address = index[7:0];
            #1;
            if (instruction !== expected_word(probe_address))
                $fatal(1, "FAIL program ROM address %h: got %h, expected %h",
                       probe_address, instruction, expected_word(probe_address));
            if (blank_instruction !== 16'hC000)
                $fatal(1, "FAIL blank ROM address %h: got %h, expected C000",
                       probe_address, blank_instruction);
            address_reads += 2;
        end

        $display("PASS instruction memory: %0d address reads and %0d fetch checks",
                 address_reads, fetch_checks);
        $finish;
    end
endmodule
