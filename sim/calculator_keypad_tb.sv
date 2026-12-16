`timescale 1ns / 1ps

module calculator_keypad_tb;
      logic clk = 0;
      always #5 clk = ~clk;
      logic reset_n = 0;
      logic pressed = 0;
      logic [1:0] pressed_row = 0;
      logic [1:0] pressed_col = 0;
      logic [3:0] columns;
     logic [3:0] rows;
     logic [3:0] key_code;
     logic [1:0] key_type;
     logic key_valid;
     integer tests = 0;
     integer failures = 0;
     calculator_keypad #(
         .RowCycles(20),
         .BlankCycles(3),
         .SettleCycles(3),
         .DebounceFrames(5)
     ) dut (
         .clk(clk),
         .reset_n(reset_n),
         .columns(columns),
         .rows(rows),
         .key_code(key_code),
         .key_type(key_type),
         .key_valid(key_valid)
     );
     // Model a physical connection between a row and column.
     always_comb begin
         columns = 4'b0000;
           if (pressed && rows[pressed_row])
               columns = 4'b0001 << pressed_col;
     end
     task automatic wait_for_key;
         bit detected;
           detected = 0;
           for (int i = 0; i < 900 && !detected; i++) begin
               @(negedge clk);
                 if (key_valid)
                     detected = 1;
           end
           if (!detected)
               $fatal(1, "Key detection timeout");
     endtask
     task automatic check_key(
         input logic [1:0] row,
         input logic [1:0] col,
         input logic [3:0] expected_code,
         input logic [1:0] expected_type,
         input bit check_hold
     );
         bit repeated_event;
          @(negedge clk);
          pressed_row = row;
          pressed_col = col;
          pressed = 1;
          wait_for_key();
          tests++;
          if (key_code !== expected_code ||
              key_type !== expected_type) begin
               failures++;
               $error(
                   "Incorrect key: row=%d col=%d code=%h type=%b",
                   row, col, key_code, key_type
               );
          end
          else begin
              $display("PASS: key code %h", expected_code);
          end
          // Verify that holding a key does not repeat the event.
          if (check_hold) begin
               repeated_event = 0;
               repeat (500) begin
                   @(negedge clk);
                   if (key_valid)
                       repeated_event = 1;
                end
                tests++;
                if (repeated_event) begin
                    failures++;
                    $error("Held key generated repeated events");
                end
          end
          @(negedge clk);
          pressed = 0;
          repeat (450) @(negedge clk);
     endtask
     task automatic check_brief_press;
         bit false_event;
          false_event = 0;
          @(negedge clk);
          pressed_row = 0;
          pressed_col = 0;
          pressed = 1;
          // Press is too short to satisfy debounce.
          repeat (20) begin
              @(negedge clk);
                if (key_valid)
                    false_event = 1;
          end
          pressed = 0;
          repeat (450) begin
              @(negedge clk);
                if (key_valid)
                    false_event = 1;
          end
          // Confirm that a subsequent valid press is accepted.
          pressed = 1;
          wait_for_key();
          tests++;
          if (false_event ||
              key_code !== 4'd1 ||
              key_type !== 2'b00) begin
                failures++;
                $error("Brief press rejection or recovery failed");
          end
          @(negedge clk);
          pressed = 0;
          repeat (450) @(negedge clk);
     endtask
     initial begin
          repeat (3) @(negedge clk);
          reset_n = 1;
          // Row 1: 1, 2, 3, A.
          check_key(0, 0, 4'd1, 2'b00, 0);
          check_key(0, 1, 4'd2, 2'b00, 0);
          check_key(0, 2, 4'd3, 2'b00, 0);
          check_key(0, 3, 4'hC, 2'b01, 0);
          // Row 2: 4, 5, 6, B.
          check_key(1, 0, 4'd4, 2'b00, 0);
          check_key(1, 1, 4'd5, 2'b00, 0);
          check_key(1, 2, 4'd6, 2'b00, 0);
          check_key(1, 3, 4'hD, 2'b01, 0);
          // Row 3: 7, 8, 9, C.
          check_key(2, 0, 4'd7, 2'b00, 0);
          check_key(2, 1, 4'd8, 2'b00, 0);
           check_key(2, 2, 4'd9, 2'b00, 0);
           check_key(2, 3, 4'hE, 2'b01, 0);
           // Row 4: *, 0, #, D.
           check_key(3, 0, 4'hA, 2'b10, 0);
           check_key(3, 1, 4'd0, 2'b00, 0);
           check_key(3, 2, 4'hA, 2'b10, 0);
           check_key(3, 3, 4'hF, 2'b01, 1);
           // Reject brief input and verify recovery.
           check_brief_press();
           $display(
               "KEYPAD SUMMARY: %0d checks, %0d failures",
               tests, failures
           );
           if (failures != 0)
               $fatal(1, "Keypad verification failed");
           $finish;
     end
endmodule
