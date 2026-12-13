`timescale 1ns/1ps

module cpu_tb;
    logic clk, reset_example, reset_branch;
    wire [7:0] example_pc, branch_pc;
    wire example_halted, example_illegal, branch_halted, branch_illegal;
    wire [7:0] example_ram_14 = example.data_ram.bytes[8'h14];

    cpu #(.INIT_FILE("programs/test_program.mem")) example (
        .clk(clk), .reset(reset_example), .pc(example_pc),
        .halted(example_halted), .illegal(example_illegal), .sp(), .stack_fault()
    );
    cpu #(.INIT_FILE("programs/branch_test.mem")) branch (
        .clk(clk), .reset(reset_branch), .pc(branch_pc),
        .halted(branch_halted), .illegal(branch_illegal), .sp(), .stack_fault()
    );

    task automatic tick;
        #5 clk = 1;
        #5 clk = 0;
    endtask

    task automatic expect_example(input logic [7:0] expected_pc, input logic expected_halt);
        if ({example_pc, example_halted, example_illegal} !== {expected_pc, expected_halt, 1'b0})
            $fatal(1, "FAIL example at %0t: PC=%h halt=%b illegal=%b, expected PC=%h halt=%b",
                   $time, example_pc, example_halted, example_illegal, expected_pc, expected_halt);
    endtask

    task automatic expect_example_result;
        if (example_ram_14 !== 8'h08)
            $fatal(1, "FAIL example RAM[14]=%h, expected 08", example_ram_14);
        if ({example.reg_file.registers[0], example.reg_file.registers[1],
             example.reg_file.registers[2], example.reg_file.registers[3]} !== 32'h00050308)
            $fatal(1, "FAIL example register results, expected R0/R1/R2/R3 = 00/05/03/08");
    endtask

    task automatic branch_step(input logic [7:0] expected_pc, input logic expected_halt);
        tick();
        if ({branch_pc, branch_halted, branch_illegal} !== {expected_pc, expected_halt, 1'b0})
            $fatal(1, "FAIL branch program PC=%h halt=%b illegal=%b, expected PC=%h halt=%b",
                   branch_pc, branch_halted, branch_illegal, expected_pc, expected_halt);
    endtask

    initial begin
        $dumpfile("simulation/cpu.vcd");
        $dumpvars(1, cpu_tb);
        $dumpvars(1, example);

        clk = 0;
        reset_example = 1;
        reset_branch = 1;
        tick();
        expect_example(8'h00, 1'b0);
        reset_example = 0;

        tick(); expect_example(8'h01, 1'b0); // LDI R1.
        tick(); expect_example(8'h02, 1'b0); // LDI R2.
        tick(); expect_example(8'h03, 1'b0); // ADD R3, R1, R2.
        if (example_ram_14 !== 8'hxx)
            $fatal(1, "FAIL example wrote RAM[14] before reaching the STORE edge");
        tick(); expect_example(8'h04, 1'b1); // STORE committed and HALT is fetched.
        expect_example_result();
        repeat (3) begin
            tick();
            expect_example(8'h04, 1'b1);
            expect_example_result();
            if ({example.reg_write, example.flags_write, example.data_write_enable} !== 3'b000)
                $fatal(1, "FAIL example left writes enabled at HALT");
        end
        $display("PASS example program: RAM[14]=08, R3=08, HALT held at PC=04");
        $dumpoff;

        if ({branch.zero_flag, branch.carry_flag, branch.negative_flag} !== 3'b000)
            $fatal(1, "FAIL initial reset did not clear Z/C/N");
        reset_branch = 0;
        branch_step(8'h01, 1'b0);
        branch_step(8'h02, 1'b0);
        branch_step(8'h03, 1'b0);
        if (branch.reg_file.registers[2] !== 8'h05)
            $fatal(1, "FAIL LOAD did not write RAM[22]=05 back to R2");
        branch_step(8'h04, 1'b0);
        if ({branch.zero_flag, branch.carry_flag, branch.negative_flag} !== 3'b110)
            $fatal(1, "FAIL equal SUB did not latch Z/C/N = 1/1/0");
        branch_step(8'h06, 1'b0); // JZ uses the saved flags from SUB.
        branch_step(8'h07, 1'b0);
        if ({branch.zero_flag, branch.carry_flag, branch.negative_flag} !== 3'b000)
            $fatal(1, "FAIL ADD did not update Z/C/N to 0/0/0");
        branch_step(8'h08, 1'b0); // JZ falls through with saved Z clear.
        branch_step(8'h09, 1'b0);
        branch_step(8'h0B, 1'b1); // JMP skips the reserved opcode at 0A.
        branch_step(8'h0B, 1'b1);
        if (branch.data_ram.bytes[8'h22] !== 8'h0A)
            $fatal(1, "FAIL branch program RAM[22]=%h, expected 0A", branch.data_ram.bytes[8'h22]);
        $display("PASS branch program: LOAD, JZ taken and untaken, JMP, RAM[22]=0A, and HALT");

        reset_branch = 1;
        branch_step(8'h00, 1'b0);
        if ({branch.reg_file.registers[1], branch.reg_file.registers[2],
             branch.reg_file.registers[3], branch.zero_flag,
             branch.carry_flag, branch.negative_flag} !== 27'h0)
            $fatal(1, "FAIL reset did not clear registers and flags");

        reset_branch = 0;
        branch_step(8'h01, 1'b0); // The next instruction would overwrite RAM[22] with 05.
        if ({branch.data_write_enable, branch.source_a} !== {1'b1, 8'h05})
            $fatal(1, "FAIL reset test did not reach an active STORE of 05");
        reset_branch = 1;
        branch_step(8'h00, 1'b0);
        if (branch.data_ram.bytes[8'h22] !== 8'h0A)
            $fatal(1, "FAIL reset allowed STORE to overwrite RAM[22]");
        $display("PASS reset: PC, registers, and flags clear; pending RAM write suppressed");
        $finish;
    end
endmodule
