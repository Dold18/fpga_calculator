`timescale 1ns / 1ps

module calculator_memory (
    input logic clk,
    input logic reset_n,
    input logic write_enable,
    input logic [1:0] store_select,
    input logic [1:0] display_select,
    input logic [3:0] key_code,
    input logic signed [10:0] alu_result,
    input logic [1:0] alu_status,
    output logic signed [10:0] a,
    output logic signed [10:0] b,
    output logic [1:0] op,
    output logic signed [10:0] display_value,
    output logic [1:0] display_status
);
    // Registers for the saved calculation.
    logic signed [10:0] result_reg;
    logic [1:0] result_status_reg;
    // Number of digits entered for each operand.
    logic [1:0] a_count, b_count;
    // All storage updates happen on the rising clock edge.
    always_ff @(posedge clk) begin
        if (!reset_n) begin
            a                 <= 11'sd0;
            b                 <= 11'sd0;
            op                <= 2'b00;
            result_reg        <= 11'sd0;
            result_status_reg <= 2'b00;
                a_count            <= 2'd0;
                b_count            <= 2'd0;
           end
           else if (write_enable) begin
                case (store_select)
                     // Append one decimal digit to A.
                     2'b00: begin
                          if (key_code <= 4'd9 && a_count < 3) begin
                               a <= (a * 11'sd10)
                                  + $signed({7'b0, key_code});
                               a_count <= a_count + 1'b1;
                          end
                     end
                     // Append one decimal digit to B.
                     2'b01: begin
                          if (key_code <= 4'd9 && b_count < 3) begin
                               b <= (b * 11'sd10)
                                  + $signed({7'b0, key_code});
                               b_count <= b_count + 1'b1;
                          end
                     end
                     // Decode keypad operation values C, D, E, F.
                     2'b10: begin
                          case (key_code)
                              4'hC: op <= 2'b00; // Addition
                              4'hD: op <= 2'b01; // Subtraction
                              4'hE: op <= 2'b10; // Multiplication
                              4'hF: op <= 2'b11; // Division
                              default: ;        // Ignore invalid codes
                          endcase
                     end
                     // Save the calculation; clear both operands.
                     2'b11: begin
                         result_reg        <= alu_result;
                         result_status_reg <= alu_status;
                         a                 <= 11'sd0;
                         b                 <= 11'sd0;
                         a_count           <= 2'd0;
                             b_count                <= 2'd0;
                      end
                     default: ;
                 endcase
             end
             // Without write enable, every register retains its value.
      end
      // Display selection is purely combinational.
      always_comb begin
          display_value = 11'sd0;
          display_status = 2'b00;
             case (display_select)
                 2'b00: display_value = a;
                 2'b01: display_value = b;
                 2'b10: begin
                      display_value = result_reg;
                      display_status = result_status_reg;
                 end
                 default: ; // Reserved: display zero
             endcase
      end
endmodule
