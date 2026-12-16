`timescale 1ns / 1ps

module calculator_board_top (
     input   logic clk,
     input   logic reset_n,
     input   logic [3:0] columns,
     output logic [3:0] rows,
     output logic [3:0] anodes,
     output logic [7:0] segments,
     output logic [3:0] unused_anodes,
     output logic [7:0] unused_segments,
     output logic [15:0] led
);
     // Divide the board's 100 MHz clock to 5 MHz.
     logic [3:0] div_count = 4'd0;
     (* DONT_TOUCH = "TRUE" *)
     logic slow_clk = 1'b0;
     wire calc_clk;
     always_ff @(posedge clk) begin
          if (div_count == 4'd9) begin
                div_count <= 4'd0;
                slow_clk <= ~slow_clk;
          end else begin
                div_count <= div_count + 1'b1;
          end
     end
     // Dedicated FPGA global clock buffer.
     BUFG calc_clk_buf (
           .I(slow_clk),
           .O(calc_clk)
     );
     // Synchronize the physical reset switch.
     (* ASYNC_REG = "TRUE" *)
     logic [1:0] reset_pipe = 2'b00;
     always_ff @(posedge calc_clk) begin
           reset_pipe <= {reset_pipe[0], reset_n};
     end
     wire core_reset_n = reset_pipe[1];
     // Internal calculator signals.
     logic [3:0] key_code;
     logic [1:0] key_type;
     logic key_valid;
     logic write_enable;
     logic [1:0] store_select;
     logic [1:0] display_select;
     logic signed [10:0] a;
     logic signed [10:0] b;
     logic [1:0] op;
     logic signed [10:0] alu_result;
     logic [1:0] alu_status;
     logic signed [10:0] display_value;
     logic [1:0] display_status;
     // Keypad scanner.
     // Adjusted for 5 MHz with 20 ms debouncing.
     calculator_keypad #(
          .RowCycles(1250),
          .BlankCycles(20),
          .SettleCycles(20),
          .DebounceFrames(20)
     ) input_unit (
          .clk(calc_clk),
          .reset_n(core_reset_n),
          .columns(columns),
          .rows(rows),
          .key_code(key_code),
          .key_type(key_type),
          .key_valid(key_valid)
     );
     // Calculator controller.
     calculator_controller controller_unit (
          .clk(calc_clk),
          .reset_n(core_reset_n),
          .key_code(key_code),
          .key_type(key_type),
          .key_valid(key_valid),
          .write_enable(write_enable),
          .store_select(store_select),
          .display_select(display_select)
     );
     // Operand and result storage.
     calculator_memory memory_unit (
          .clk(calc_clk),
          .reset_n(core_reset_n),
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
     // Arithmetic logic unit.
     alu alu_unit (
          .a(a),
          .b(b),
          .op(op),
          .result(alu_result),
          .status(alu_status)
     );
     // Active seven-segment display.
     calculator_display #(
          .ShowCycles(1250),
          .BlankCycles(20),
          .SetupCycles(20)
     ) output_unit (
          .clk(calc_clk),
          .reset_n(core_reset_n),
          .display_value(display_value),
          .display_status(display_status),
          .anodes(anodes),
          .segments(segments)
     );
     // Explicitly disable the unused display bank.
     // Both anodes and segments are active-low.
     assign unused_anodes = 4'b1111;
     assign unused_segments = 8'b11111111;
     // Hardware diagnostic LEDs.
     logic [3:0] last_key;
     logic key_seen;
     logic event_toggle;
     // Store the most recently accepted keypad input.
     always_ff @(posedge calc_clk) begin
          if (!core_reset_n) begin
               last_key <= 4'd0;
               key_seen <= 1'b0;
               event_toggle <= 1'b0;
          end else if (key_valid) begin
               last_key <= key_code;
               key_seen <= 1'b1;
                  event_toggle <= ~event_toggle;
           end
     end
     // Illuminate the LED corresponding to the decoded key.
     // LED 11 toggles for every accepted keypress.
     always_comb begin
           led = 16'b0;
           if (key_seen)
                  led[last_key] = 1'b1;
           led[11] = event_toggle;
     end
endmodule
