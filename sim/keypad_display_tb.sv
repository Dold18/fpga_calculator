`timescale 1ns / 1ps

module keypad_display_tb;
     logic clk = 0;
     always #5 clk = ~clk;
     logic reset_n = 0;
     logic pressed = 0;
     logic [1:0] pressed_row = 0;
     logic [1:0] pressed_col = 0;
     logic [3:0] columns, rows;
     logic [3:0] key_code, anodes;
     logic [1:0] key_type;
     logic key_valid;
     logic signed [10:0] last_number;
     logic [7:0] segments;
     integer tests = 0;
     integer failures = 0;
     keypad_display_top #(
         .RowCycles(20),
         .BlankCycles(3),
         .SettleCycles(3),
         .DebounceFrames(5),
         .ShowCycles(12)
     ) dut (
         .clk(clk),
         .reset_n(reset_n),
         .columns(columns),
         .rows(rows),
         .key_code(key_code),
         .key_type(key_type),
         .key_valid(key_valid),
         .last_number(last_number),
         .anodes(anodes),
           .segments(segments)
     );
     // Model the electrical connection of a pressed key.
     always_comb begin
         columns = 4'b0000;
           if (pressed && rows[pressed_row])
               columns = 4'b0001 << pressed_col;
     end
     task automatic check_entry(
         input logic [1:0] row,
         input logic [1:0] col,
         input logic signed [10:0] expected_value,
         input logic [7:0] expected_segments
     );
           bit got_key;
           bit got_display;
           got_key = 0;
           got_display = 0;
           @(negedge clk);
           pressed_row = row;
           pressed_col = col;
           pressed = 1;
           // Verify the decoded keypad output.
           for (int i = 0; i < 900 && !got_key; i++) begin
              @(negedge clk);
              if (key_valid) begin
                   got_key = 1;
                   tests++;
                   if (key_type !== 2'b00 ||
                       key_code !== expected_value[3:0]) begin
                        failures++;
                            $error("Incorrect keypad output");
                      end
                end
          end
          if (!got_key)
              $fatal(1, "Keypad detection timeout");
          // Verify the retained numerical value.
          @(posedge clk);
          #1;
          tests++;
          if (last_number !== expected_value) begin
              failures++;
              $error("Stored key value mismatch");
          end
          // Verify the rightmost display digit.
          for (int i = 0; i < 500 && !got_display; i++) begin
                @(negedge clk);
                if (anodes == 4'b1110 &&
                    segments == expected_segments)
                    got_display = 1;
          end
          tests++;
          if (!got_display) begin
              failures++;
              $error("Display pattern not found");
          end
          // Release the key and allow debouncing.
          @(negedge clk);
          pressed = 0;
              repeat (520) @(negedge clk);
        endtask
        initial begin
              repeat (3) @(negedge clk);
              reset_n = 1;
              // Verify numerical key 7.
              check_entry(
                  2'd2, 2'd0, 11'sd7, 8'hF8
              );
              // Verify numerical key 0.
              check_entry(
                  2'd3, 2'd1, 11'sd0, 8'hC0
              );
              $display(
                  "KEYPAD-DISPLAY SUMMARY: %0d checks, %0d failures",
                  tests, failures
              );
              if (failures != 0)
                  $fatal(1, "Keypad-display integration failed");
              $finish;
        end
 endmodule
