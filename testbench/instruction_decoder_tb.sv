`timescale 1ns/1ps

module instruction_decoder_tb;
    logic [15:0] instruction;
    wire [3:0] opcode;
    wire [1:0] rd, rs1, rs2;
    wire [7:0] imm8;

    instruction_decoder dut ( .instruction(instruction), .opcode(opcode),
                              .rd(rd), .rs1(rs1), .rs2(rs2), .imm8(imm8) );

    initial begin
        for (int word = 0; word < 65536; word++) begin
            instruction = word[15:0];
            #1;
            if ((opcode !== 4'(word / 4096)) || (rd !== 2'((word / 1024) % 4)) ||
                (rs1 !== 2'((word / 256) % 4)) || (rs2 !== 2'((word / 64) % 4)) ||
                (imm8 !== 8'(word % 256)))
                $fatal(1, "FAIL decode %h: opcode=%h rd=%h rs1=%h rs2=%h imm8=%h",
                       instruction, opcode, rd, rs1, rs2, imm8);
        end

        $display("PASS instruction decoder: 65536 instruction words");
        $finish;
    end
endmodule
