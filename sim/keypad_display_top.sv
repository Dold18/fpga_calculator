`timescale 1ns / 1ps

module keypad_display_top #(
  parameter int RowCycles = 25000,
  parameter int BlankCycles = 20,
  parameter int SettleCycles = 20,
  parameter int DebounceFrames = 5,
  parameter int ShowCycles = 25000
 )(
 input logic clk,
 input logic reset_n,
 input logic [3:0] columns,
 output logic [3:0] rows,
 output logic [3:0] key_code,
 output logic [1:0] key_type,
 output logic key_valid,
 output logic signed [10:0] last_number,
 output logic [3:0] anodes,
 output logic [7:0] segments
);
calculator_keypad #(
.RowCycles(RowCycles),
.BlankCycles(BlankCycles),
.SettleCycles(SettleCycles),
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
// Save valid numerical key presses for display.
always_ff @(posedge clk) begin
if (!reset_n)
last_number <= 11'sd0;
else if (key_valid && key_type == 2'b00)
last_number <= $signed({7'b0, key_code});
end
calculator_display #(
.ShowCycles(ShowCycles),
.BlankCycles(BlankCycles),
.SetupCycles(SettleCycles)
) output_unit (
.clk(clk),
.reset_n(reset_n),
.display_value(last_number),
.display_status(2'b00),
.anodes(anodes),
.segments(segments)
);
endmodule
