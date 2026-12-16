`timescale 1ns / 1ps

module calculator_top #(
     parameter int RowCycles = 25000,
     parameter int KeyBlankCycles = 20,
     parameter int KeySettleCycles = 20,
     parameter int DebounceFrames = 5,
     parameter int ShowCycles = 25000,
     parameter int DisplayBlankCycles = 20,
     parameter int DisplaySetupCycles = 20
)(
     input logic clk,
     input logic reset_n,
     input logic [3:0] columns,
     output logic [3:0] rows,
     output logic [3:0] anodes,
     output logic [7:0] segments
);
     // Decoded keypad signals.
     logic [3:0] key_code;
     logic [1:0] key_type;
     logic key_valid;
     // Controller and memory control signals.
     logic write_enable;
     logic [1:0] store_select;
     logic [1:0] display_select;
     // ALU operands and operation.
     logic signed [10:0] a;
     logic signed [10:0] b;
    logic [1:0] op;
    // Arithmetic result and status.
    logic signed [10:0] alu_result;
    logic [1:0] alu_status;
    // Display value and status.
    logic signed [10:0] display_value;
    logic [1:0] display_status;
    // Block 1: Keypad input interface.
    calculator_keypad #(
        .RowCycles(RowCycles),
        .BlankCycles(KeyBlankCycles),
        .SettleCycles(KeySettleCycles),
        .DebounceFrames(DebounceFrames)
    ) input_unit (
        .clk(clk),
        .reset_n(reset_n),
        .columns(columns),
        .rows(rows),
        .key_code(key_code),
        .key_type(key_type),
        .key_valid(key_valid)
    );
    // Block 2: Calculator controller.
    calculator_controller controller_unit (
        .clk(clk),
        .reset_n(reset_n),
        .key_code(key_code),
        .key_type(key_type),
        .key_valid(key_valid),
        .write_enable(write_enable),
        .store_select(store_select),
        .display_select(display_select)
    );
    // Block 3: Calculator memory.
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
    // Block 4: Arithmetic logic unit.
    alu alu_unit (
        .a(a),
        .b(b),
        .op(op),
        .result(alu_result),
        .status(alu_status)
    );
    // Block 5: Seven-segment output interface.
    calculator_display #(
        .ShowCycles(ShowCycles),
        .BlankCycles(DisplayBlankCycles),
        .SetupCycles(DisplaySetupCycles)
    ) output_unit (
        .clk(clk),
        .reset_n(reset_n),
        .display_value(display_value),
        .display_status(display_status),
        .anodes(anodes),
        .segments(segments)
    );
endmodule
