`timescale 1ns / 1ps

module alu_memory_tb;
logic clk = 0;
always #5 clk = ~clk; // 100 MHz
logic reset_n, write_enable;
logic [1:0] store_select, display_select;
logic [3:0] key_code;
logic signed [10:0] a, b;
logic [1:0] op;
logic signed [10:0] alu_result, display_value;
logic [1:0] alu_status, display_status;
integer tests = 0;
integer failures = 0;
alu_memory_top dut (
.clk(clk),
.reset_n(reset_n),
.write_enable(write_enable),
.store_select(store_select),
.display_select(display_select),
.key_code(key_code),
.a(a),
.b(b),
.op(op),
.alu_result(alu_result),
.alu_status(alu_status),
.display_value(display_value),
.display_status(display_status)
);
// Write one keypad value on a clock edge.
task automatic enter(
input logic [1:0] destination,
input logic [3:0] value
);
@(negedge clk);
store_select = destination;
key_code = value;
write_enable = 1;
@(posedge clk);
#1;
write_enable = 0;
endtask
// Verify the combinational ALU output.
task automatic check_alu(
input string name,
input logic signed [10:0] expected,
input logic [1:0] expected_status
);
#1;
tests++;
if (alu_result !== expected ||
alu_status !== expected_status) begin
failures++;
$error("FAIL %s: ALU=%0d status=%b",
name, alu_result, alu_status);
end
else
$display("PASS %s", name);
endtask
// Capture the ALU output, then check stored results.
task automatic save_and_check(
input string name,
input logic signed [10:0] expected,
input logic [1:0] expected_status
);
enter(2'b11, 4'd0);
display_select = 2'b10;
#1;
tests++;
if (display_value !== expected ||
display_status !== expected_status ||
a !== 0 || b !== 0) begin
failures++;
$error("FAIL %s: display=%0d status=%b A=%0d B=%0d",
name, display_value, display_status, a, b);
end
else
$display("PASS %s", name);
endtask
initial begin
reset_n = 0;
write_enable = 0;
store_select = 0;
display_select = 0;
key_code = 0;
@(posedge clk);
#1;
reset_n = 1;
// Test 1: 123 + 45 = 168.
enter(2'b00, 4'd1);
enter(2'b00, 4'd2);
enter(2'b00, 4'd3);
enter(2'b10, 4'hC);
enter(2'b01, 4'd4);
enter(2'b01, 4'd5);
check_alu("123 + 45", 168, 2'b00);
save_and_check("stored addition", 168, 2'b00);
// Test 2: 3 - 5 = -2.
enter(2'b00, 4'd3);
enter(2'b10, 4'hD);
enter(2'b01, 4'd5);
check_alu("3 - 5", -2, 2'b00);
save_and_check("stored subtraction", -2, 2'b00);
// Test 3: 99 * 11 = 1089, outside display range.
enter(2'b00, 4'd9);
enter(2'b00, 4'd9);
enter(2'b10, 4'hE);
enter(2'b01, 4'd1);
enter(2'b01, 4'd1);
check_alu("99 * 11", 0, 2'b01);
save_and_check("stored range error", 0, 2'b01);
// Test 4: Division by zero.
enter(2'b00, 4'd1);
enter(2'b00, 4'd0);
enter(2'b10, 4'hF);
enter(2'b01, 4'd0);
check_alu("10 / 0", 0, 2'b10);
save_and_check("stored division error", 0, 2'b10);
// Test 5: Normal operation after an error.
enter(2'b00, 4'd8);
enter(2'b10, 4'hF);
enter(2'b01, 4'd2);
check_alu("8 / 2", 4, 2'b00);
save_and_check("stored recovery", 4, 2'b00);
$display("INTEGRATION SUMMARY: %0d checks, %0d failures",
tests, failures);
if (failures != 0)
$fatal(1, "Integration test failed");
$finish;
end
endmodule
