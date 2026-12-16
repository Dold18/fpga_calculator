`timescale 1ns / 1ps

module calculator_memory_tb;
      logic clk = 0;
      always #5 clk = ~clk;
      logic reset_n;
      logic write_enable;
      logic [1:0] store_select;
      logic [1:0] display_select;
      logic [3:0] key_code;
      logic signed [10:0] alu_result;
      logic [1:0] alu_status;
      logic signed [10:0] a;
      logic signed [10:0] b;
      logic signed [10:0] display_value;
      logic [1:0] op;
      logic [1:0] display_status;
      integer tests = 0;
      integer failures = 0;
      calculator_memory dut (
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
      task automatic write_data(
          input logic [1:0] location,
          input logic [3:0] value
      );
           @(negedge clk);
           store_select = location;
           key_code = value;
           write_enable = 1'b1;
           @(posedge clk);
           #1;
           write_enable = 1'b0;
      endtask
      task automatic check(
          input string name,
          input logic signed [10:0] expected_a,
          input logic signed [10:0] expected_b,
          input logic [1:0] expected_op,
          input logic signed [10:0] expected_display,
          input logic [1:0] expected_status
      );
           #1;
           tests++;
           if (a !== expected_a ||
                 b !== expected_b ||
                 op !== expected_op ||
                 display_value !== expected_display ||
                 display_status !== expected_status) begin
                 failures++;
                 $error("FAIL %s: A=%0d B=%0d op=%b display=%0d status=%b",
                     name, a, b, op,
                     display_value, display_status);
           end else begin
                 $display("PASS %s", name);
           end
      endtask
      initial begin
           // Initialize all inputs.
           reset_n = 0;
           write_enable = 0;
           store_select = 0;
           display_select = 0;
           key_code = 0;
           alu_result = 0;
           alu_status = 0;
           @(posedge clk);
           #1;
           reset_n = 1;
           check("reset", 0, 0, 0, 0, 0);
           // Store operand A.
           write_data(2'b00, 4'd1);
           check("A = 1", 1, 0, 0, 1, 0);
           write_data(2'b00, 4'd2);
           write_data(2'b00, 4'd3);
           check("A = 123", 123, 0, 0, 123, 0);
           // Verify three-digit limit.
           write_data(2'b00, 4'd4);
           check("fourth digit ignored",
               123, 0, 0, 123, 0);
           // Verify invalid digit rejection.
           write_data(2'b00, 4'hF);
           check("invalid digit ignored",
               123, 0, 0, 123, 0);
           // Store operand B.
           write_data(2'b01, 4'd4);
           write_data(2'b01, 4'd5);
           display_select = 2'b01;
           check("B = 45", 123, 45, 0, 45, 0);
           // Verify operation storage.
           write_data(2'b10, 4'hC);
           check("addition", 123, 45, 0, 45, 0);
           write_data(2'b10, 4'hD);
           check("subtraction", 123, 45, 1, 45, 0);
           write_data(2'b10, 4'hE);
           check("multiplication", 123, 45, 2, 45, 0);
           write_data(2'b10, 4'hF);
           check("division", 123, 45, 3, 45, 0);
           write_data(2'b10, 4'd5);
           check("invalid operation ignored",
               123, 45, 3, 45, 0);
           // Verify disabled writes.
           @(negedge clk);
           write_enable = 0;
           store_select = 2'b10;
           key_code = 4'hC;
           @(posedge clk);
           #1;
           check("write disabled",
               123, 45, 3, 45, 0);
           // Store a negative result.
           alu_result = -11'sd72;
           alu_status = 2'b00;
           write_data(2'b11, 4'd0);
           display_select = 2'b10;
           check("negative result",
               0, 0, 3, -72, 0);
           // Verify result retention.
           write_data(2'b00, 4'd7);
           check("result retained",
               7, 0, 3, -72, 0);
           // Verify range error storage.
           alu_result = 0;
           alu_status = 2'b01;
           write_data(2'b11, 4'd0);
           check("range error",
               0, 0, 3, 0, 1);
           // Verify division error storage.
           alu_status = 2'b10;
            write_data(2'b11, 4'd0);
            check("divide error",
                0, 0, 3, 0, 2);
            // Verify reset after operation.
            @(negedge clk);
            reset_n = 0;
            @(posedge clk);
            #1;
            reset_n = 1;
            check("reset clears", 0, 0, 0, 0, 0);
            $display("MEMORY SUMMARY: %0d checks, %0d failures",
                tests, failures);
            if (failures)
                $fatal(1, "Memory verification failed");
            $finish;
      end
endmodule
