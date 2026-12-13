`timescale 1ns/1ps

module control_unit_tb;
    localparam [9:0] REG_WRITE   = 10'b10_0000_0000,
                     MEM_READ    = 10'b01_0000_0000,
                     MEM_WRITE   = 10'b00_1000_0000,
                     FLAGS_WRITE = 10'b00_0100_0000,
                     PC_ENABLE   = 10'b00_0010_0000,
                     PC_LOAD     = 10'b00_0001_0000,
                     HALT        = 10'b00_0000_1000,
                     ILLEGAL     = 10'b00_0000_0100,
                     STACK_PUSH  = 10'b00_0000_0010,
                     STACK_POP   = 10'b00_0000_0001;

    logic [15:0] instruction;
    logic clk, reset, zero_flag;
    wire [3:0] opcode;
    wire [7:0] imm8, pc;
    wire [2:0] alu_op;
    wire [1:0] writeback_sel;
    wire reg_write, mem_read, mem_write, flags_write, pc_enable, pc_load, halt, illegal;
    wire stack_push, stack_pop;
    int control_checks = 0;
    int pc_steps = 0;

    instruction_decoder decoder ( .instruction(instruction), .opcode(opcode),
                                  .rd(), .rs1(), .rs2(), .imm8(imm8) );
    control_unit dut ( .opcode(opcode), .zero_flag(zero_flag), .alu_op(alu_op),
                      .writeback_sel(writeback_sel), .reg_write(reg_write),
                      .mem_read(mem_read), .mem_write(mem_write), .flags_write(flags_write),
                      .pc_enable(pc_enable), .pc_load(pc_load), .halt(halt), .illegal(illegal),
                      .stack_push(stack_push), .stack_pop(stack_pop) );
    program_counter counter ( .clk(clk), .reset(reset), .enable(pc_enable),
                              .load(pc_load), .target(imm8), .pc(pc) );

    task automatic check_control(
        input logic [3:0] op,
        input logic [2:0] expected_alu,
        input logic [1:0] expected_writeback,
        input logic [9:0] expected_enables
    );
        logic [9:0] enables;
        instruction = {op, 12'h5A3};
        #1;
        enables = {reg_write, mem_read, mem_write, flags_write, pc_enable, pc_load,
                   halt, illegal, stack_push, stack_pop};
        if ({alu_op, writeback_sel, enables} !== {expected_alu, expected_writeback, expected_enables})
            $fatal(1, "FAIL control opcode=%h Z=%b: ALU/WB/enables=%h/%h/%h expected=%h/%h/%h",
                   op, zero_flag, alu_op, writeback_sel, enables,
                   expected_alu, expected_writeback, expected_enables);
        control_checks++;
    endtask

    task automatic step(
        input logic [15:0] word,
        input logic zero,
        input logic [7:0] expected_pc
    );
        instruction = word;
        zero_flag = zero;
        #4 clk = 1;
        #1;
        if (pc !== expected_pc)
            $fatal(1, "FAIL decoder/control/PC instruction=%h Z=%b: PC=%h expected=%h",
                   word, zero, pc, expected_pc);
        pc_steps++;
        #5 clk = 0;
    endtask

    initial begin
        clk = 0;
        reset = 1;
        for (int flag = 0; flag < 2; flag++) begin
            zero_flag = flag[0];
            for (int op = 0; op < 6; op++)
                check_control(op[3:0], op[2:0], 2'b00, REG_WRITE | FLAGS_WRITE | PC_ENABLE);
            check_control(4'h6, 0, 2'b00, PC_ENABLE);
            check_control(4'h7, 0, 2'b01, REG_WRITE | PC_ENABLE);
            check_control(4'h8, 0, 2'b10, REG_WRITE | MEM_READ | PC_ENABLE);
            check_control(4'h9, 0, 2'b00, MEM_WRITE | PC_ENABLE);
            check_control(4'hA, 0, 2'b00, PC_ENABLE | PC_LOAD);
            check_control(4'hB, 0, 2'b00, PC_ENABLE | (flag[0] ? PC_LOAD : 10'h000));
            check_control(4'hC, 0, 2'b00, HALT);
            check_control(4'hD, 0, 2'b00, MEM_WRITE | STACK_PUSH | PC_ENABLE);
            check_control(4'hE, 0, 2'b10, REG_WRITE | MEM_READ | STACK_POP | PC_ENABLE);
            check_control(4'hF, 0, 2'b00, ILLEGAL);
        end

        // Trace only the clocked sequence. Each step supplies an instruction directly.
        $dumpfile("simulation/control_unit.vcd");
        $dumpvars(1, control_unit_tb);
        step(16'hA0E1, 0, 8'h00); // Reset wins over JMP.
        reset = 0;
        step(16'h6000, 0, 8'h01); // NOP.
        step(16'h7412, 0, 8'h02); // LDI advances the PC.
        step(16'hB025, 0, 8'h03); // JZ falls through.
        step(16'hB025, 1, 8'h25); // JZ takes the absolute target.
        step(16'h0D80, 1, 8'h26); // ADD advances the PC.
        step(16'hA0FF, 0, 8'hFF); // JMP takes the full byte target.
        step(16'h6000, 0, 8'h00); // Sequential wraparound.
        step(16'hA040, 0, 8'h40);
        step(16'hC000, 0, 8'h40); // HALT holds across multiple edges.
        step(16'hC000, 0, 8'h40);
        step(16'hF000, 0, 8'h40); // Reserved opcode holds as well.
        reset = 1;
        step(16'hC000, 0, 8'h00); // Reset wins over a hold.

        $display("PASS control unit: %0d opcode/flag cases and %0d PC integration steps",
                 control_checks, pc_steps);
        $finish;
    end
endmodule
