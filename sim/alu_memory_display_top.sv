`timescale 1ns / 1ps

module alu_memory_display_top #(
     parameter int ShowCycles = 25000,
     parameter int BlankCycles = 20,
     parameter int SetupCycles = 20
 )(
     input logic clk,
     input logic reset_n,
     input logic write_enable,
     input logic [1:0] store_select,
     input logic [1:0] display_select,
     input logic [3:0] key_code,
     output logic [3:0] anodes,
     output logic [7:0] segments,
     output logic signed [10:0] display_value,
     output logic [1:0] display_status
 );
     logic signed [10:0] a, b, alu_result;
     logic [1:0] op, alu_status;
     // ALU + memory subsystem from Lab 9.
     alu_memory_top datapath (
         .clk(clk),
         .reset_n(reset_n),
         .write_enable(write_enable),
         .store_select(store_select),
         .display_select(display_select),
         .key_code(key_code),
         .a(a),
         .b(b),
         .op(op),
         .alu_result(alu_result),
         .alu_status(alu_status),
         .display_value(display_value),
         .display_status(display_status)
     );
     // Output I/O block.
     calculator_display #(
         .ShowCycles(ShowCycles),
         .BlankCycles(BlankCycles),
         .SetupCycles(SetupCycles)
      ) display_unit (
          .clk(clk),
          .reset_n(reset_n),
          .display_value(display_value),
          .display_status(display_status),
          .anodes(anodes),
          .segments(segments)
      );
 endmodule
