`timescale 1ns / 1ps

module calculator_controller (
     input logic clk,
     input logic reset_n,
     input logic [3:0] key_code,
     input logic [1:0] key_type,
     input logic key_valid,
     output logic write_enable,
     output logic [1:0] store_select,
     output logic [1:0] display_select
 );
     // The state tracks which part of the expression
     // is currently being entered or displayed.
     typedef enum logic [2:0] {
         WAIT_A,
         ENTER_A,
         WAIT_B,
         ENTER_B,
         SAVE_RESULT,
         SHOW_RESULT
     } state_t;
     state_t state, next_state;
     // Clocked state register.
     always_ff @(posedge clk) begin
         if (!reset_n)
             state <= WAIT_A;
         else
             state <= next_state;
     end
     // Next-state logic and memory control outputs.
     always_comb begin
         next_state     = state;
         write_enable   = 1'b0;
         store_select   = 2'b00;
         display_select = 2'b00;
            case (state)
                // Waiting for the first digit of operand A.
                WAIT_A: begin
                    if (key_valid &&
                        key_type == 2'b00 &&
                        key_code <= 4'd9) begin
                              write_enable = 1'b1;
                              store_select = 2'b00;
                              next_state = ENTER_A;
                       end
                end
                // Continue A or select an arithmetic operator.
                ENTER_A: begin
                    if (key_valid) begin
                        if (key_type == 2'b00 &&
                            key_code <= 4'd9) begin
                                     write_enable = 1'b1;
                                     store_select = 2'b00;
                              end
                              else if (key_type == 2'b01 &&
                                       key_code >= 4'hC &&
                                       key_code <= 4'hF) begin
                                     write_enable = 1'b1;
                                     store_select = 2'b10;
                                     next_state = WAIT_B;
                              end
                       end
                end
                // First digit of operand B.
                WAIT_B: begin
                     display_select = 2'b01;
                     if (key_valid &&
                         key_type == 2'b00 &&
                         key_code <= 4'd9) begin
                            write_enable = 1'b1;
                            store_select = 2'b01;
                            next_state = ENTER_B;
                     end
              end
              // Continue B, or request a completed result.
              ENTER_B: begin
                  display_select = 2'b01;
                     if (key_valid) begin
                         if (key_type == 2'b00 &&
                             key_code <= 4'd9) begin
                                   write_enable = 1'b1;
                                   store_select = 2'b01;
                            end
                            else if (key_type == 2'b10 &&
                                     key_code == 4'hA) begin
                                   next_state = SAVE_RESULT;
                            end
                     end
              end
              // Store the combinational ALU output.
              // This state lasts exactly one clock cycle.
              SAVE_RESULT: begin
                   display_select = 2'b01;
                   write_enable = 1'b1;
                   store_select = 2'b11;
                   next_state = SHOW_RESULT;
              end
              // Show the saved answer until a new digit.
              SHOW_RESULT: begin
                  display_select = 2'b10;
                     if (key_valid &&
                               key_type == 2'b00 &&
                               key_code <= 4'd9) begin
                               write_enable = 1'b1;
                               store_select = 2'b00;
                               next_state = ENTER_A;
                        end
                 end
                 default: next_state = WAIT_A;
             endcase
      end
 endmodule
