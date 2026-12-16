`timescale 1ns / 1ps

// Sweep the complete signed 11-bit input space against 32-bit arithmetic.
module alu_exhaustive_tb;
    logic signed [10:0] a, b, result;
    logic [1:0] op, status;
    int checked_count = 0;
    int expected;
    logic [1:0] expected_status;

    alu dut (.a(a), .b(b), .op(op), .result(result), .status(status));

    initial begin
        for (int operation = 0; operation < 4; operation++) begin
            op = operation[1:0];
            for (int x = -1024; x <= 1023; x++) begin
                a = x[10:0];
                for (int y = -1024; y <= 1023; y++) begin
                    b = y[10:0];
                    expected_status = 2'b00;
                    case (operation)
                        0: expected = x + y;
                        1: expected = x - y;
                        2: expected = x * y;
                        default: begin
                            if (y == 0) begin
                                expected = 0;
                                expected_status = 2'b10;
                            end else expected = x / y;
                        end
                    endcase
                    if (expected < -999 || expected > 999) begin
                        expected = 0;
                        expected_status = 2'b01;
                    end
                    #1;
                    if (result !== expected[10:0] || status !== expected_status)
                        $fatal(1, "op=%0d a=%0d b=%0d got %0d/%b expected %0d/%b",
                               operation, x, y, result, status, expected, expected_status);
                    checked_count++;
                end
            end
        end
        $display("ALU exhaustive: %0d cases passed", checked_count);
        $finish;
    end
endmodule
