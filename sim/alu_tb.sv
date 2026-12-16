`timescale 1ns / 1ps

module alu_tb;
      logic signed [10:0] a, b;
      logic [1:0] op;
      logic signed [10:0] result;
      logic [1:0] status;
      integer test_count = 0;
      integer failure_count = 0;
      alu dut (
          .a(a),
          .b(b),
          .op(op),
          .result(result),
          .status(status)
      );
      task automatic check_case (
          input string test_name,
          input logic signed [10:0] test_a,
          input logic signed [10:0] test_b,
          input logic [1:0] test_op,
          input logic signed [10:0] expected_result,
          input logic [1:0] expected_status
      );
           begin
                 a = test_a;
                 b = test_b;
                 op = test_op;
                 #10;
                 test_count = test_count + 1;
                 if ((result !== expected_result) ||
                     (status !== expected_status)) begin
                       failure_count = failure_count + 1;
                $error("FAIL %s: a=%0d b=%0d op=%b result=%0d status=%b expected=%0d expected_status=%b",
                    test_name, a, b, op, result, status,
                    expected_result, expected_status);
                 end else begin
                       $display("PASS %s: result=%0d status=%b",
                           test_name, result, status);
                 end
           end
      endtask
      initial begin
           // Addition
           check_case("add ordinary",
               123, 45, 2'b00, 168, 2'b00);
           check_case("add zero",
               0, 0, 2'b00, 0, 2'b00);
           check_case("add boundary",
               999, 0, 2'b00, 999, 2'b00);
           check_case("add range error",
                999, 1, 2'b00, 0, 2'b01);
           check_case("add negative",
               -500, 100, 2'b00, -400, 2'b00);
           // Subtraction
           check_case("subtract positive",
               18, 7, 2'b01, 11, 2'b00);
           check_case("subtract negative",
               3, 5, 2'b01, -2, 2'b00);
           check_case("subtract boundary",
               0, 999, 2'b01, -999, 2'b00);
           check_case("subtract range error",
               -999, 1, 2'b01, 0, 2'b01);
           // Multiplication
           check_case("multiply ordinary",
               12, 12, 2'b10, 144, 2'b00);
           check_case("multiply three-digit",
               20, 30, 2'b10, 600, 2'b00);
           check_case("multiply range error",
               99, 11, 2'b10, 0, 2'b01);
           check_case("multiply negative",
               -9, 8, 2'b10, -72, 2'b00);
           check_case("multiply large",
               999, 999, 2'b10, 0, 2'b01);
           check_case("multiply zero",
               0, 999, 2'b10, 0, 2'b00);
           // Division
           check_case("divide exact",
               84, 7, 2'b11, 12, 2'b00);
           check_case("divide remainder",
                7, 2, 2'b11, 3, 2'b00);
            check_case("divide negative",
                -7, 2, 2'b11, -3, 2'b00);
            check_case("divide zero numerator",
                0, 9, 2'b11, 0, 2'b00);
            check_case("divide by zero",
                10, 0, 2'b11, 0, 2'b10);
            check_case("divide boundary",
                999, 1, 2'b11, 999, 2'b00);
            check_case("divide signed",
                999, -1, 2'b11, -999, 2'b00);
            $display("ALU TEST SUMMARY: %0d checked, %0d failed",
                test_count, failure_count);
            if (failure_count != 0)
                $fatal(1, "ALU verification failed");
            $finish;
      end
endmodule
