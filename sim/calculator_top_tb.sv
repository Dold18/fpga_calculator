`timescale 1ns / 1ps

module calculator_top_tb;
     logic clk = 0;
     always #5 clk = ~clk;
     logic reset_n = 0;
     logic pressed = 0;
     logic [1:0] pressed_row = 0;
     logic [1:0] pressed_col = 0;
     logic [3:0] columns, rows, anodes;
     logic [7:0] segments;
     integer tests = 0;
     integer failures = 0;
     calculator_top #(
         .RowCycles(20),
         .KeyBlankCycles(3),
         .KeySettleCycles(3),
         .DebounceFrames(5),
         .ShowCycles(12),
         .DisplayBlankCycles(3),
         .DisplaySetupCycles(3)
     ) dut (
         .clk(clk),
         .reset_n(reset_n),
         .columns(columns),
         .rows(rows),
         .anodes(anodes),
         .segments(segments)
     );
     // Model physical keypad connections.
     always_comb begin
          columns = 4'b0000;
          if (pressed && rows[pressed_row])
                columns = 4'b0001 << pressed_col;
    end
    // Apply one physical keypad input.
    task automatic press_key(
        input logic [1:0] row,
        input logic [1:0] col
    );
          bit detected;
          detected = 0;
          @(negedge clk);
          pressed_row = row;
          pressed_col = col;
          pressed = 1;
          for (int i = 0; i < 900 && !detected; i++) begin
                @(negedge clk);
                if (dut.key_valid)
                    detected = 1;
          end
          if (!detected)
              $fatal(1, "Key detection timeout");
          // Confirm that holding a key does not repeat it.
          repeat (8) begin
                @(negedge clk);
                if (dut.key_valid)
                    $fatal(1, "Repeated key event");
          end
          pressed = 0;
          repeat (450) @(negedge clk);
    endtask
    // Verify the saved result and all display digits.
    task automatic check_result(
         input string name,
         input logic signed [10:0] expected_value,
         input logic [1:0] expected_status,
         input logic [7:0] digit0,
         input logic [7:0] digit1,
         input logic [7:0] digit2,
         input logic [7:0] digit3
    );
         logic [7:0] expected [0:3];
         bit found;
         expected[0] = digit0;
         expected[1] = digit1;
         expected[2] = digit2;
         expected[3] = digit3;
         tests++;
         // Verify the stored result and status.
         if (dut.display_value !== expected_value ||
             dut.display_status !== expected_status) begin
               failures++;
               $error(
                   "FAIL %s value=%0d status=%b",
                   name,
                   dut.display_value,
                   dut.display_status
               );
         end
         // Verify each time-multiplexed display digit.
         for (int d = 0; d < 4; d++) begin
               found = 0;
               for (int t = 0; t < 150 && !found; t++) begin
                     @(negedge clk);
                     // Boolean Board anodes are active-low.
                     if (anodes == ~(4'b0001 << d)) begin
                           found = 1;
                           tests++;
                           if (segments !== expected[d]) begin
                                 failures++;
                                 $error(
                                     "FAIL %s digit %0d: %h vs %h",
                                     name,
                                     d,
                                     segments,
                                     expected[d]
                                 );
                           end
                     end
               end
               if (!found) begin
                     tests++;
                     failures++;
                     $error(
                         "FAIL %s digit %0d timeout",
                         name, d
                     );
               end
         end
         $display("CHECKED %s", name);
    endtask
    initial begin
         repeat (3) @(negedge clk);
         reset_n = 1;
         // Test 1: 1 + 2 = 3.
         press_key(0, 0);
         press_key(0, 3);
         press_key(0, 1);
         press_key(3, 0);
         check_result(
             "1+2", 3, 2'b00,
             8'hB0, 8'hFF, 8'hFF, 8'hFF
         );
         // Test 2: 3 - 5 = -2.
         press_key(0, 2);
         press_key(1, 3);
         press_key(1, 1);
         press_key(3, 2);
         check_result(
             "3-5", -2, 2'b00,
             8'hA4, 8'hFF, 8'hFF, 8'hBF
         );
         // Test 3: 99 * 11 = 1089.
         // Expected range error.
         press_key(2, 2);
         press_key(2, 2);
         press_key(2, 3);
         press_key(0, 0);
         press_key(0, 0);
         press_key(3, 0);
         check_result(
             "Range error", 0, 2'b01,
             8'hAF, 8'hAF, 8'h86, 8'hFF
         );
          // Test 4: 10 / 0.
          // Expected division-by-zero error.
          press_key(0, 0);
          press_key(3, 1);
          press_key(3, 3);
          press_key(3, 1);
          press_key(3, 2);
          check_result(
              "Division by zero", 0, 2'b10,
              8'hAF, 8'hAF, 8'h86, 8'hFF
          );
          // Test 5: Recovery with 8 / 2 = 4.
          press_key(2, 1);
          press_key(3, 3);
          press_key(0, 1);
          press_key(3, 0);
          check_result(
              "Recovery", 4, 2'b00,
              8'h99, 8'hFF, 8'hFF, 8'hFF
          );
          $display(
              "FULL CALCULATOR SUMMARY: %0d checks, %0d failures",
              tests, failures
          );
          if (failures != 0)
              $fatal(1, "Complete calculator test failed");
          $finish;
    end
endmodule
