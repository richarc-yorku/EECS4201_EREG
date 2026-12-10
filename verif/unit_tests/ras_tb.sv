`timescale 1ns/1ps

`include "constants.svh"
`include "branch_logic_control.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd500
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

module ras_tb;

	logic clk = 0;
	logic rst = 1;
	always #1 clk = ~clk;

	localparam int AWIDTH  = 32;
	localparam int ENTRIES = 8;
	
	/*
	 * DUT
	 */
	logic [AWIDTH-1:0] f_pc	 = '0;
	logic			   f_push	 = 1'b0;
	logic			   f_pop	 = 1'b0;
	logic [AWIDTH-1:0] f_target;
	logic			   f_valid;

	ras #(
		.AWIDTH (AWIDTH),
		.ENTRIES(ENTRIES)
	) hut (
		.clk     (clk),
		.rst     (rst),
		.f_pc    (f_pc),
		.f_push  (f_push),
		.f_pop   (f_pop),
		.f_target(f_target),
		.f_valid (f_valid)
	);

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;

	// Apply input for one cycle, then stop at the following negedge
	task automatic op(input logic [AWIDTH-1:0] pc, input logic push, input logic pop);
		@(negedge clk);
		f_pc = pc; f_push = push; f_pop = pop;
		@(negedge clk);
		f_pc = '0; f_push = 1'b0; f_pop = 1'b0;
	endtask

	task automatic push(input logic [AWIDTH-1:0] pc);	 op(pc, 1'b1, 1'b0); endtask
	task automatic pop();                                op('0, 1'b0, 1'b1); endtask
	task automatic pushpop(input logic [AWIDTH-1:0] pc); op(pc, 1'b1, 1'b1); endtask

	// Check outputs (target only checked when valid is expected)
	task automatic check(input logic exp_valid,
						 input logic [AWIDTH-1:0] exp_target,
						 input string name);
		checks++;
		if (f_valid !== exp_valid) begin
			errors++;
			$display("[FAIL] %s (valid=%b, expected %b)", name, f_valid, exp_valid);
		end else if (exp_valid && f_target !== exp_target) begin
			errors++;
			$display("[FAIL] %s (target=%h, expected %h)", name, f_target, exp_target);
		end
	endtask

	// Return address stored for a call at pc
	function automatic logic [AWIDTH-1:0] ret(input logic [AWIDTH-1:0] pc);
		return pc + 32'd4;
	endfunction

	localparam logic [AWIDTH-1:0] PC_A = 32'h01000000;
	localparam logic [AWIDTH-1:0] PC_B = 32'h01000100;
	localparam logic [AWIDTH-1:0] PC_C = 32'h01000200;
	localparam logic [AWIDTH-1:0] PC_D = 32'h01000300;

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		rst = 1;
		repeat (`RESET_CYCLES) @(posedge clk);
		@(negedge clk) rst = 0;

		// T1: empty after reset
		check(1'b0, '0, "T1 empty after reset");

		// T2: push stores pc+4 and exposes it
		push(PC_A);
		check(1'b1, ret(PC_A), "T2 push A");

		// T3: LIFO order
		push(PC_B);
		check(1'b1, ret(PC_B), "T3 top is B");
		push(PC_C);
		check(1'b1, ret(PC_C), "T3 top is C");
		pop();
		check(1'b1, ret(PC_B), "T3 pop -> B");
		pop();
		check(1'b1, ret(PC_A), "T3 pop -> A");
		pop();
		check(1'b0, '0,        "T3 pop -> empty");

		// T4: pop on empty is harmless
		pop();
		pop();
		check(1'b0, '0,        "T4 still empty after extra pops");
		push(PC_D);
		check(1'b1, ret(PC_D), "T4 push after empty pops works");
		pop();

		// T5: push+pop together replaces the top
		push(PC_A);
		push(PC_B);
		pushpop(PC_C);
		check(1'b1, ret(PC_C), "T5 pushpop replaces top");
		pop();
		check(1'b1, ret(PC_A), "T5 depth unchanged by pushpop");
		pop();
		check(1'b0, '0,        "T5 empty");

		// T6: push+pop on empty behaves as a push
		pushpop(PC_D);
		check(1'b1, ret(PC_D), "T6 pushpop on empty = push");
		pop();
		check(1'b0, '0,        "T6 empty");

		// T7: fill to capacity, pop everything back out
		for (int i = 0; i < ENTRIES; i++)
			push(PC_A + 32'(16*i));
		for (int i = ENTRIES-1; i >= 0; i--) begin
			check(1'b1, ret(PC_A + 32'(16*i)), $sformatf("T7 full stack entry %0d", i));
			pop();
		end
		check(1'b0, '0, "T7 empty after draining");

		// T8: overflow overwrites oldest, count saturates at ENTRIES
		for (int i = 0; i < ENTRIES + 2; i++)
			push(PC_A + 32'(16*i));
		for (int i = ENTRIES+1; i >= 2; i--) begin
			check(1'b1, ret(PC_A + 32'(16*i)), $sformatf("T8 overflow entry %0d", i));
			pop();
		end
		check(1'b0, '0, "T8 oldest 2 entries lost, now empty");

		// T9: reset clears the stack
		push(PC_A);
		push(PC_B);
		@(negedge clk) rst = 1;
		@(negedge clk) rst = 0;
		check(1'b0, '0, "T9 reset empties stack");

		// ---------------- summary ----------------
		$display("=========================================");
		$display("RAS testbench: %0d checks, %0d errors", checks, errors);
		if (errors == 0) $display("Test Passed");
		else             $display("Test Failed");
		$display("=========================================");
		$finish;
	end

	integer counter = 0;
    always_ff @(posedge clk) begin
        counter <= counter + 1;
        if (counter >= `TIMEOUT) begin
            $display("========== Simulation TIMEOUT!!! ==========");
            $finish;
        end
    end

	// Dump commands to produce waveform files.
	initial begin
		$dumpfile("ras_tb.vcd");
		$dumpvars(0, ras_tb);
		$system("date");
	end

endmodule : ras_tb