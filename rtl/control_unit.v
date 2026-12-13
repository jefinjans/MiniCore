`timescale 1ns/1ps

module control_unit (
    input  wire [3:0] opcode,
    input  wire       zero_flag,
    output reg  [2:0] alu_op,
    output reg  [1:0] writeback_sel,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        flags_write,
    output reg        pc_enable,
    output reg        pc_load,
    output reg        halt,
    output reg        illegal,
    output reg        stack_push,
    output reg        stack_pop
);
    localparam [3:0] OP_ADD   = 4'h0,
                     OP_SUB   = 4'h1,
                     OP_AND   = 4'h2,
                     OP_OR    = 4'h3,
                     OP_XOR   = 4'h4,
                     OP_NOT   = 4'h5,
                     OP_NOP   = 4'h6,
                     OP_LDI   = 4'h7,
                     OP_LOAD  = 4'h8,
                     OP_STORE = 4'h9,
                     OP_JMP   = 4'hA,
                     OP_JZ    = 4'hB,
                     OP_HALT  = 4'hC,
                     OP_PUSH  = 4'hD,
                     OP_POP   = 4'hE;

    localparam [1:0] WB_ALU = 2'b00,
                     WB_IMM = 2'b01,
                     WB_MEM = 2'b10;

    always @* begin
        alu_op = 3'b000;
        writeback_sel = WB_ALU;
        reg_write = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        flags_write = 1'b0;
        pc_enable = 1'b1;
        pc_load = 1'b0;
        halt = 1'b0;
        illegal = 1'b0;
        stack_push = 1'b0;
        stack_pop = 1'b0;

        case (opcode)
            // These six opcodes share their low bits with the ALU selectors.
            OP_ADD, OP_SUB, OP_AND, OP_OR, OP_XOR, OP_NOT: begin
                alu_op = opcode[2:0];
                reg_write = 1'b1;
                flags_write = 1'b1;
            end
            OP_NOP: begin end
            OP_LDI: begin
                writeback_sel = WB_IMM;
                reg_write = 1'b1;
            end
            OP_LOAD: begin
                writeback_sel = WB_MEM;
                reg_write = 1'b1;
                mem_read = 1'b1;
            end
            OP_STORE: mem_write = 1'b1;
            OP_JMP:   pc_load = 1'b1;
            OP_JZ:    pc_load = zero_flag;
            OP_HALT: begin
                pc_enable = 1'b0;
                halt = 1'b1;
            end
            OP_PUSH: begin
                mem_write = 1'b1;
                stack_push = 1'b1;
            end
            OP_POP: begin
                writeback_sel = WB_MEM;
                reg_write = 1'b1;
                mem_read = 1'b1;
                stack_pop = 1'b1;
            end
            default: begin
                pc_enable = 1'b0;
                illegal = 1'b1;
            end
        endcase
    end
endmodule
