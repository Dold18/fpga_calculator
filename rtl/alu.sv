`timescale 1ns / 1ps

module alu (
     input logic signed [10:0] a,
     input logic signed [10:0] b,
     input logic         [1:0] op,
     output logic signed [10:0] result,
     output logic        [1:0] status
 );
       // 22-bit intermediate prevents premature truncation.
       logic signed [21:0] full_result;
       always_comb begin
              // Default assignments prevent inferred latches.
              full_result = 22'sd0;
              result      = 11'sd0;
              status      = 2'b00;
              case (op)
                  // Addition
                  2'b00: full_result = a + b;
                  // Subtraction
                  2'b01: full_result = a - b;
                  // Multiplication
                  2'b10: full_result = a * b;
                  // Division
                  2'b11: begin
                      if (b == 11'sd0)
                          status = 2'b10;
                      else
                          full_result = a / b;
                  end
                  default: status = 2'b11;
            endcase
            // Verify that the result fits the display range.
            if (status == 2'b00) begin
                  if (full_result > 22'sd999 ||
                      full_result < -22'sd999)
                      status = 2'b01;
                  else
                      result = full_result[10:0];
            end
      end
endmodule
