`timescale 1ns/1ps

module alu_tb;
    logic [7:0] a, b;
    logic [2:0] op;
    wire [7:0] result;
    wire carry, zero, negative;
    int checks = 0;
    int arithmetic;
    logic [7:0] expected_result;
    logic expected_carry;

    alu dut ( .a(a), .b(b), .op(op), .result(result),
              .carry(carry), .zero(zero), .negative(negative) );

    task automatic check(
        input logic [2:0] selector,
        input logic [7:0] left, right, expected,
        input logic expected_c, expected_z, expected_n
    );
        op = selector;
        a = left;
        b = right;
        #1;
        if ({result, carry, zero, negative} !== {expected, expected_c, expected_z, expected_n})
            $fatal(1, "FAIL op=%b a=%h b=%h got result=%h CZN=%b%b%b expected result=%h CZN=%b%b%b",
                   op, a, b, result, carry, zero, negative,
                   expected, expected_c, expected_z, expected_n);
        checks++;
    endtask

    initial begin
        $dumpfile("simulation/alu.vcd");
        $dumpvars(1, alu_tb);

        // Selector, A, B, expected result, carry, zero, negative.
        check(3'b000, 8'h05, 8'h03, 8'h08, 0, 0, 0);
        check(3'b000, 8'hFF, 8'h01, 8'h00, 1, 1, 0);
        check(3'b000, 8'h7F, 8'h01, 8'h80, 0, 0, 1);
        check(3'b000, 8'h80, 8'h80, 8'h00, 1, 1, 0);
        check(3'b001, 8'h00, 8'h01, 8'hFF, 0, 0, 1);
        check(3'b001, 8'h80, 8'h01, 8'h7F, 1, 0, 0);
        check(3'b001, 8'h09, 8'h09, 8'h00, 1, 1, 0);
        check(3'b010, 8'hA5, 8'h3C, 8'h24, 0, 0, 0);
        check(3'b011, 8'hA5, 8'h3C, 8'hBD, 0, 0, 1);
        check(3'b100, 8'hA5, 8'h3C, 8'h99, 0, 0, 1);
        check(3'b101, 8'hA5, 8'h00, 8'h5A, 0, 0, 0);
        check(3'b101, 8'hA5, 8'hFF, 8'h5A, 0, 0, 0);
        check(3'b110, 8'hA5, 8'hFF, 8'h00, 0, 1, 0);
        check(3'b111, 8'hA5, 8'hFF, 8'h00, 0, 1, 0);
        $dumpoff;

        // Integer arithmetic keeps the full value for the reference checks.
        for (int selector = 0; selector < 8; selector++) begin
            for (int left = 0; left < 256; left++) begin
                for (int right = 0; right < 256; right++) begin
                    expected_carry = 0;
                    case (selector)
                        0: begin
                            arithmetic = left + right;
                            expected_result = arithmetic[7:0];
                            expected_carry = (arithmetic > 255);
                        end
                        1: begin
                            arithmetic = left - right;
                            expected_result = arithmetic[7:0];
                            expected_carry = (arithmetic >= 0);
                        end
                        2: expected_result = left[7:0] & right[7:0];
                        3: expected_result = left[7:0] | right[7:0];
                        4: expected_result = left[7:0] ^ right[7:0];
                        5: expected_result = 8'hFF ^ left[7:0];
                        default: expected_result = 8'h00;
                    endcase
                    check(selector[2:0], left[7:0], right[7:0], expected_result,
                          expected_carry, expected_result == 0, expected_result >= 128);
                end
            end
        end

        $display("PASS ALU: %0d vectors (14 directed + 524288 exhaustive)", checks);
        $finish;
    end
endmodule
