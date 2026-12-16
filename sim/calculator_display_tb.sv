`timescale 1ns / 1ps

module calculator_display_tb;
      logic clk = 0;
      always #5 clk = ~clk;
      logic reset_n = 0;
      logic signed [10:0] display_value = 0;
      logic [1:0] display_status = 0;
      logic [3:0] anodes;
      logic [7:0] segments;
      integer tests = 0;
      integer failures = 0;
      calculator_display #(
            .ShowCycles(12),
           .BlankCycles(12),
           .SetupCycles(12)
      ) dut (
           .clk(clk),
           .reset_n(reset_n),
           .display_value(display_value),
           .display_status(display_status),
           .anodes(anodes),
           .segments(segments)
      );
      task automatic check_frame(
           input string name,
           input logic signed [10:0] value,
           input logic [1:0] status,
           input logic [7:0] digit0,
           input logic [7:0] digit1,
           input logic [7:0] digit2,
           input logic [7:0] digit3
      );
           logic [7:0] expected [0:3];
           logic [3:0] previous_anodes;
           logic [3:0] expected_anodes;
           integer seen;
           expected[0] = digit0;
           expected[1] = digit1;
           expected[2] = digit2;
           expected[3] = digit3;
           @(negedge clk);
           display_value = value;
           display_status = status;
           reset_n = 0;
           @(posedge clk);
           #1;
           reset_n = 1;
           seen = 0;
           previous_anodes = 4'b1111;
           for (integer i = 0;
                i < 500 && seen < 4;
                i++) begin
                 @(negedge clk);
                 #1;
                 if (anodes != 4'b1111 &&
                     previous_anodes == 4'b1111) begin
                       expected_anodes = ~(4'b0001 << seen);
                       tests++;
                       if (anodes !== expected_anodes ||
                           segments !== expected[seen]) begin
                             failures++;
                             $error("FAIL %s digit %0d: anodes=%b seg=%h expected=%h",
                                 name, seen, anodes,
                                 segments, expected[seen]);
                       end else begin
                             $display("PASS %s digit %0d",
                                 name, seen);
                       end
                       seen++;
                 end
                 previous_anodes = anodes;
           end
           if (seen != 4)
               $fatal(1, "Display timeout: %s", name);
      endtask
      initial begin
           check_frame("zero", 0, 0,
               8'hC0, 8'hFF, 8'hFF, 8'hFF);
           check_frame("7", 7, 0,
               8'hF8, 8'hFF, 8'hFF, 8'hFF);
           check_frame("123", 123, 0,
               8'hB0, 8'hA4, 8'hF9, 8'hFF);
           check_frame("-5", -5, 0,
               8'h92, 8'hFF, 8'hFF, 8'hBF);
           check_frame("-456", -456, 0,
               8'h82, 8'h92, 8'h99, 8'hBF);
           check_frame("999", 999, 0,
               8'h90, 8'h90, 8'h90, 8'hFF);
           check_frame("-999", -999, 0,
               8'h90, 8'h90, 8'h90, 8'hBF);
           check_frame("range error", 0, 2'b01,
               8'hAF, 8'hAF, 8'h86, 8'hFF);
           check_frame("divide by zero", 0, 2'b10,
               8'hAF, 8'hAF, 8'h86, 8'hFF);
           check_frame("reserved error", 0, 2'b11,
               8'hAF, 8'hAF, 8'h86, 8'hFF);
           check_frame("out of range", 1000, 0,
               8'hAF, 8'hAF, 8'h86, 8'hFF);
           $display("DISPLAY SUMMARY: %0d checks, %0d failures",
               tests, failures);
           if (failures)
               $fatal(1, "Display verification failed");
            $finish;
      end
 endmodule
