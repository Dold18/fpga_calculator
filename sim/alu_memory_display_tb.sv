`timescale 1ns / 1ps

module alu_memory_display_tb;
      logic clk = 0;
      always #5 clk = ~clk;
      logic reset_n = 0;
      logic write_enable = 0;
      logic [1:0] store_select = 0;
      logic [1:0] display_select = 0;
      logic [3:0] key_code = 0;
      logic [3:0] anodes;
      logic [7:0] segments;
      logic signed [10:0] display_value;
      logic [1:0] display_status;
      integer tests = 0;
      integer failures = 0;
      alu_memory_display_top #(
           .ShowCycles(12),
           .BlankCycles(12),
           .SetupCycles(12)
      ) dut (
           .clk(clk),
           .reset_n(reset_n),
           .write_enable(write_enable),
           .store_select(store_select),
           .display_select(display_select),
           .key_code(key_code),
           .anodes(anodes),
           .segments(segments),
           .display_value(display_value),
           .display_status(display_status)
      );
      task automatic enter(
          input logic [1:0] location,
          input logic [3:0] value
      );
           @(negedge clk);
           store_select = location;
           key_code = value;
           write_enable = 1;
           @(posedge clk);
           #1;
           write_enable = 0;
      endtask
      task automatic capture_result;
           enter(2'b11, 4'd0);
           display_select = 2'b10;
           // Allow one complete display refresh.
           repeat (150) @(negedge clk);
      endtask
      task automatic check_result(
          input logic signed [10:0] expected_value,
          input logic [1:0] expected_status
      );
           tests++;
           if (display_value !== expected_value ||
               display_status !== expected_status) begin
                 failures++;
                 $error("Result mismatch: value=%0d status=%b",
                     display_value, display_status);
           end
      endtask
      task automatic check_digit(
          input logic [3:0] expected_anode,
          input logic [7:0] expected_segments
      );
           bit found;
           found = 0;
           for (int i = 0; i < 300 && !found; i++) begin
                 @(negedge clk);
                 #1;
                 if (anodes == expected_anode) begin
                    found = 1;
                    tests++;
                    if (segments !== expected_segments) begin
                         failures++;
                         $error("Segment mismatch: %h expected %h",
                             segments, expected_segments);
                       end
                 end
           end
           if (!found)
               $fatal(1, "Display digit timeout");
      endtask
      initial begin
           @(posedge clk);
           #1;
           reset_n = 1;
           // Test 1: 3 - 5 = -2
           enter(2'b00, 4'd3);
           enter(2'b10, 4'hD);
           enter(2'b01, 4'd5);
           capture_result();
           check_result(-2, 2'b00);
           check_digit(4'b1110, 8'hA4);
           check_digit(4'b0111, 8'hBF);
           // Test 2: 99 * 11 = 1089
           // Expected range error.
           enter(2'b00, 4'd9);
           enter(2'b00, 4'd9);
           enter(2'b10, 4'hE);
           enter(2'b01, 4'd1);
           enter(2'b01, 4'd1);
           capture_result();
           check_result(0, 2'b01);
           check_digit(4'b1011, 8'h86);
            check_digit(4'b1110, 8'hAF);
            // Test 3: Recovery with 8 / 2 = 4
            enter(2'b00, 4'd8);
            enter(2'b10, 4'hF);
            enter(2'b01, 4'd2);
            capture_result();
            check_result(4, 2'b00);
            check_digit(4'b1110, 8'h99);
            $display("THREE-BLOCK SUMMARY: %0d checks, %0d failures",
                tests, failures);
            if (failures)
                $fatal(1, "Three-block integration failed");
            $finish;
      end
 endmodule
