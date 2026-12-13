`timescale 1ns/1ps

module cpu #(
    parameter INIT_FILE = ""
) (
    input  wire       clk,
    input  wire       reset,
    output wire [7:0] pc,
    output wire       halted,
    output wire       illegal,
    output reg  [7:0] sp,
    output wire       stack_fault
);
    localparam [1:0] WB_ALU = 2'b00,
                     WB_IMM = 2'b01,
                     WB_MEM = 2'b10;
    localparam [7:0] STACK_EMPTY = 8'hFF,
                     STACK_FULL  = 8'h7F;

    wire [15:0] instruction;
    wire [3:0] opcode;
    wire [1:0] rd, rs1, rs2;
    wire [7:0] imm8;
    wire [2:0] alu_op;
    wire [1:0] writeback_sel;
    wire reg_write, mem_read, mem_write, flags_write;
    wire pc_enable, pc_load, halt_decoded, illegal_decoded;
    wire stack_push, stack_pop, stack_blocked;
    wire [7:0] source_a, source_b, alu_result, memory_data;
    wire [7:0] stack_address, data_address;
    wire alu_zero, alu_carry, alu_negative;
    wire data_write_enable;
    reg [7:0] writeback_data;
    reg zero_flag, carry_flag, negative_flag;

    program_counter counter (
        .clk(clk), .reset(reset), .enable(pc_enable && !stack_blocked), .load(pc_load),
        .target(imm8), .pc(pc)
    );

    instruction_memory #(.INIT_FILE(INIT_FILE)) instruction_rom (
        .address(pc), .instruction(instruction)
    );

    instruction_decoder decoder (
        .instruction(instruction), .opcode(opcode), .rd(rd),
        .rs1(rs1), .rs2(rs2), .imm8(imm8)
    );

    control_unit control (
        .opcode(opcode), .zero_flag(zero_flag), .alu_op(alu_op),
        .writeback_sel(writeback_sel), .reg_write(reg_write),
        .mem_read(mem_read), .mem_write(mem_write), .flags_write(flags_write),
        .pc_enable(pc_enable), .pc_load(pc_load), .halt(halt_decoded),
        .illegal(illegal_decoded), .stack_push(stack_push), .stack_pop(stack_pop)
    );

    register_file reg_file (
        .clk(clk), .reset(reset), .write_enable(reg_write && !stack_blocked),
        .write_addr(rd), .write_data(writeback_data), .read_addr_a(rs1),
        .read_addr_b(rs2), .read_data_a(source_a), .read_data_b(source_b)
    );

    alu arithmetic (
        .a(source_a), .b(source_b), .op(alu_op), .result(alu_result),
        .carry(alu_carry), .zero(alu_zero), .negative(alu_negative)
    );

    // SP marks the next free address. The top occupied byte is one address higher.
    assign stack_address = stack_pop ? (sp + 8'd1) : sp;
    assign data_address = (stack_push || stack_pop) ? stack_address : imm8;
    assign stack_blocked = (stack_push && (sp == STACK_FULL)) ||
                           (stack_pop && (sp == STACK_EMPTY));
    assign data_write_enable = mem_write && !reset && !stack_blocked;
    data_memory data_ram (
        .clk(clk), .read_enable(mem_read && !reset && !stack_blocked),
        .write_enable(data_write_enable), .address(data_address),
        .write_data(source_a), .read_data(memory_data)
    );

    always @* begin
        case (writeback_sel)
            WB_ALU:  writeback_data = alu_result;
            WB_IMM:  writeback_data = imm8;
            WB_MEM:  writeback_data = memory_data;
            default: writeback_data = 8'h00;
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            zero_flag <= 1'b0;
            carry_flag <= 1'b0;
            negative_flag <= 1'b0;
        end else if (flags_write) begin
            zero_flag <= alu_zero;
            carry_flag <= alu_carry;
            negative_flag <= alu_negative;
        end
    end

    always @(posedge clk) begin
        if (reset)
            sp <= STACK_EMPTY;
        else if (stack_push && !stack_blocked)
            sp <= sp - 8'd1;
        else if (stack_pop && !stack_blocked)
            sp <= stack_address;
    end

    assign halted = halt_decoded && !reset;
    assign illegal = illegal_decoded && !reset;
    assign stack_fault = stack_blocked && !reset;
endmodule
