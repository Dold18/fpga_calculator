`timescale 1ns / 1ps

module calculator_controller_tb;
    logic clk = 0;
    always #5 clk = ~clk;
    logic reset_n = 0;
    logic [3:0] key_code = 0;
    logic [1:0] key_type = 0;
    logic key_valid = 0;
    logic write_enable;
    logic [1:0] store_select;
    logic [1:0] display_select;
    integer tests = 0;
    integer failures = 0;
    calculator_controller dut (
        .clk(clk),
        .reset_n(reset_n),
        .key_code(key_code),
        .key_type(key_type),
        .key_valid(key_valid),
        .write_enable(write_enable),
        .store_select(store_select),
        .display_select(display_select)
    );
    // Apply one key and verify the control outputs.
    task automatic send_key(
        input logic [3:0] code,
        input logic [1:0] type_code,
        input logic expected_write,
        input logic [1:0] expected_store
    );
        @(negedge clk);
         key_code = code;
         key_type = type_code;
         key_valid = 1'b1;
         #1;
         tests++;
         if (write_enable !== expected_write ||
              (expected_write &&
               store_select !== expected_store)) begin
              failures++;
              $error("FAIL code=%h write=%b store=%b",
                     code, write_enable, store_select);
         end
         else
             $display("PASS key %h", code);
        @(posedge clk);
        #1;
        key_valid = 1'b0;
    endtask
    initial begin
        // Reset controller.
        @(posedge clk);
        #1;
        reset_n = 1'b1;
         // Reject operation before first operand.
         send_key(4'hC, 2'b01, 0, 2'b00);
         // Enter operand A = 12.
         send_key(4'd1, 2'b00, 1, 2'b00);
         send_key(4'd2, 2'b00, 1, 2'b00);
         // Store addition operation.
         send_key(4'hC, 2'b01, 1, 2'b10);
         // Reject equals before B has a digit.
         send_key(4'hA, 2'b10, 0, 2'b00);
         // Enter operand B = 3.
         send_key(4'd3, 2'b00, 1, 2'b01);
         // Equals advances to SAVE_RESULT.
         send_key(4'hA, 2'b10, 0, 2'b00);
         // Confirm result-storage controls.
         #1;
         tests++;
         if (write_enable !== 1'b1 ||
              store_select !== 2'b11) begin
              failures++;
              $error("FAIL: result-storage controls");
         end
         else
              $display("PASS result-storage controls");
         @(posedge clk);
           #1;
           // Controller must select the saved answer.
           tests++;
           if (display_select !== 2'b10) begin
                failures++;
                $error("FAIL: result not selected");
           end
           else
                $display("PASS result display selection");
           // Start a new calculation.
           send_key(4'd8, 2'b00, 1, 2'b00);
           $display("CONTROLLER SUMMARY: %0d checks, %0d failures",
                    tests, failures);
           if (failures != 0)
               $fatal(1, "Controller test failed");
           $finish;
    end
endmodule
