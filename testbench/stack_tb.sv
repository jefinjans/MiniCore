`timescale 1ns/1ps

module stack_tb;
    logic clk, reset_demo, reset_underflow, reset_overflow;
    wire [7:0] demo_pc, demo_sp, underflow_pc, underflow_sp, overflow_pc, overflow_sp;
    wire demo_halted, demo_illegal, demo_fault;
    wire underflow_halted, underflow_illegal, underflow_fault;
    wire overflow_halted, overflow_illegal, overflow_fault;
    wire [7:0] ram_ff = demo.data_ram.bytes[8'hFF];
    wire [7:0] ram_fe = demo.data_ram.bytes[8'hFE];
    wire [7:0] reg_r0 = demo.reg_file.registers[0];
    wire [7:0] reg_r3 = demo.reg_file.registers[3];
    logic [7:0] push_address;

    cpu #(.INIT_FILE("programs/stack_demo.mem")) demo (
        .clk(clk), .reset(reset_demo), .pc(demo_pc), .halted(demo_halted),
        .illegal(demo_illegal), .sp(demo_sp), .stack_fault(demo_fault)
    );
    cpu #(.INIT_FILE("testbench/fixtures/stack_underflow.mem")) underflow (
        .clk(clk), .reset(reset_underflow), .pc(underflow_pc), .halted(underflow_halted),
        .illegal(underflow_illegal), .sp(underflow_sp), .stack_fault(underflow_fault)
    );
    cpu #(.INIT_FILE("testbench/fixtures/stack_overflow.mem")) overflow (
        .clk(clk), .reset(reset_overflow), .pc(overflow_pc), .halted(overflow_halted),
        .illegal(overflow_illegal), .sp(overflow_sp), .stack_fault(overflow_fault)
    );

    task automatic tick;
        #5 clk = 1;
        #5 clk = 0;
    endtask

    task automatic demo_step(
        input logic [7:0] expected_pc, expected_sp,
        input logic expected_halt
    );
        tick();
        if ({demo_pc, demo_sp, demo_halted, demo_fault, demo_illegal} !==
            {expected_pc, expected_sp, expected_halt, 2'b00})
            $fatal(1, "FAIL demo PC=%h SP=%h halt=%b fault=%b illegal=%b, expected PC=%h SP=%h halt=%b",
                   demo_pc, demo_sp, demo_halted, demo_fault, demo_illegal,
                   expected_pc, expected_sp, expected_halt);
    endtask

    initial begin
        $dumpfile("simulation/stack.vcd");
        $dumpvars(1, stack_tb);
        $dumpvars(1, demo);

        clk = 0;
        reset_demo = 1;
        reset_underflow = 1;
        reset_overflow = 1;
        demo_step(8'h00, 8'hFF, 1'b0);
        reset_demo = 0;
        demo_step(8'h01, 8'hFF, 1'b0); // LDI R1, 11.
        demo_step(8'h02, 8'hFF, 1'b0); // LDI R2, 22.
        demo_step(8'h03, 8'hFE, 1'b0); // PUSH R1 to FF.
        if (ram_ff !== 8'h11)
            $fatal(1, "FAIL first PUSH: RAM[FF]=%h, expected 11", ram_ff);
        demo_step(8'h04, 8'hFD, 1'b0); // PUSH R2 to FE.
        if ({ram_ff, ram_fe} !== 16'h1122)
            $fatal(1, "FAIL second PUSH: RAM[FF]/RAM[FE]=%h/%h, expected 11/22", ram_ff, ram_fe);
        demo_step(8'h05, 8'hFE, 1'b0); // POP R0 from FE.
        if (reg_r0 !== 8'h22)
            $fatal(1, "FAIL first POP: R0=%h, expected 22", reg_r0);
        demo_step(8'h06, 8'hFF, 1'b0); // POP R3 from FF.
        if ({reg_r3, ram_ff, ram_fe} !== 24'h111122)
            $fatal(1, "FAIL second POP: R3=%h, RAM[FF]/RAM[FE]=%h/%h, expected 11/11/22",
                   reg_r3, ram_ff, ram_fe);
        demo_step(8'h07, 8'hFF, 1'b0); // STORE R0, [15].
        demo_step(8'h08, 8'hFF, 1'b1); // STORE R3, [16], then HALT.
        demo_step(8'h08, 8'hFF, 1'b1);
        if ({demo.data_ram.bytes[8'h15], demo.data_ram.bytes[8'h16]} !== 16'h2211)
            $fatal(1, "FAIL demo results: RAM[15]/RAM[16]=%h/%h, expected 22/11",
                   demo.data_ram.bytes[8'h15], demo.data_ram.bytes[8'h16]);
        $display("PASS stack demo: popped 22 then 11, RAM[15]=22, RAM[16]=11, SP=FF, HALT");
        $dumpoff;

        reset_underflow = 0;
        tick(); // LDI sets R2 to A5 before the empty POP reaches decode.
        repeat (3) begin
            if ({underflow_pc, underflow_sp, underflow_fault, underflow_halted,
                 underflow_illegal, underflow.reg_file.registers[2]} !== {8'h01, 8'hFF, 3'b100, 8'hA5})
                $fatal(1, "FAIL underflow: POP must hold PC/SP and preserve R2=A5");
            tick();
        end
        $display("PASS stack underflow: empty POP holds PC and SP and preserves R2");

        reset_overflow = 0;
        tick(); // LDI sets R1 to A5 for every push.
        for (int index = 0; index < 128; index++) begin
            push_address = 8'hFF - index[7:0];
            tick();
            if ({overflow_pc, overflow_sp, overflow_fault} !==
                {8'h02, (push_address - 8'd1), 1'b0})
                $fatal(1, "FAIL legal PUSH %0d: PC=%h SP=%h fault=%b",
                       index + 1, overflow_pc, overflow_sp, overflow_fault);
            if (overflow.data_ram.bytes[push_address] !== 8'hA5)
                $fatal(1, "FAIL legal PUSH %0d: RAM[%h] must contain A5", index + 1, push_address);
            tick(); // JMP back to PUSH. The fault is expected only when full.
            if ({overflow_pc, overflow_fault} !== {8'h01, (index == 127)})
                $fatal(1, "FAIL after PUSH %0d: PC=%h fault=%b", index + 1, overflow_pc, overflow_fault);
        end
        repeat (2) begin
            tick();
            if ({overflow_pc, overflow_sp, overflow_fault, overflow_halted, overflow_illegal,
                 overflow.data_ram.bytes[8'h7F]} !== {8'h01, 8'h7F, 3'b100, 8'hxx})
                $fatal(1, "FAIL overflow: full PUSH must hold PC/SP and leave RAM[7F] unwritten");
        end

        reset_overflow = 1;
        tick();
        if ({overflow_pc, overflow_sp, overflow_fault, overflow.data_ram.bytes[8'h80]} !==
            {8'h00, 8'hFF, 1'b0, 8'hA5})
            $fatal(1, "FAIL stack reset: PC and SP must reset while RAM retains its bytes");
        $display("PASS stack overflow: all 128 pushes work, full PUSH is blocked, reset empties stack");
        $finish;
    end
endmodule
