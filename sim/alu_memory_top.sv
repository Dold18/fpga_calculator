`timescale 1ns / 1ps

module alu_memory_top (
      input logic clk,
      input logic reset_n,
      input logic write_enable,
      input logic [1:0] store_select,
      input logic [1:0] display_select,
      input logic [3:0] key_code,
      output logic signed [10:0] a,
      output logic signed [10:0] b,
      output logic [1:0] op,
      output logic signed [10:0] alu_result,
      output logic [1:0] alu_status,
      output logic signed [10:0] display_value,
      output logic [1:0] display_status
);
      // Memory block
      calculator_memory memory_unit (
           .clk(clk),
           .reset_n(reset_n),
           .write_enable(write_enable),
           .store_select(store_select),
           .display_select(display_select),
           .key_code(key_code),
           .alu_result(alu_result),
           .alu_status(alu_status),
           .a(a),
           .b(b),
           .op(op),
           .display_value(display_value),
           .display_status(display_status)
      );
      // Arithmetic logic unit
      alu alu_unit (
           .a(a),
           .b(b),
           .op(op),
           .result(alu_result),
           .status(alu_status)
      );
endmodule
