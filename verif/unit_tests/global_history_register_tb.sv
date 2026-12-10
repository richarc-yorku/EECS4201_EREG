`timescale 1ns/1ps

`include "constants.svh"
`include "tournament_predictor.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd5000
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

module global_history_register_tb;

	localparam int HL = 9;

	logic clock = 0;
	logic reset = 1;
	always #1 clock = ~clock;

	/*
	 * DUT
	 */
	logic          shift_enable = 1'b0;
	logic          shift_taken = 1'b0;
	logic          repair_enable = 1'b0;
	logic          repair_was_conditional_branch = 1'b0;
	logic          repair_actual_taken = 1'b0;
	logic [HL-1:0] repair_snapshot = '0;
	logic [HL-1:0] global_history;

	global_history_register #(
		.HISTORY_LENGTH(HL)
	) dut (
		.clock                        (clock),
		.reset                        (reset),
		.shift_enable                 (shift_enable),
		.shift_taken                  (shift_taken),
		.repair_enable                (repair_enable),
		.repair_was_conditional_branch(repair_was_conditional_branch),
		.repair_actual_taken          (repair_actual_taken),
		.repair_snapshot              (repair_snapshot),
		.global_history               (global_history)
	);

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;

	task automatic check(input logic [HL-1:0] exp, input string name);
		checks++;
		if (global_history !== exp) begin
			errors++;
			$display("[FAIL] %s (history=%b, expected %b)", name, global_history, exp);
		end
	endtask

	// Drive controls at negedge, let one posedge happen, settle 1ns
	task automatic step(input logic sh_en, input logic sh_val,
						input logic rep_en, input logic rep_cond,
						input logic rep_taken, input logic [HL-1:0] rep_snap);
		@(negedge clock);
		shift_enable = sh_en;
		shift_taken = sh_val;
		repair_enable = rep_en;
		repair_was_conditional_branch = rep_cond;
		repair_actual_taken = rep_taken;
		repair_snapshot = rep_snap;
		@(posedge clock);
		@(negedge clock);          // outputs settled; deassert so no extra edge sees these
		shift_enable = 1'b0;
		repair_enable = 1'b0;
	endtask

	task automatic shift(input logic v);
		step(1'b1, v, 1'b0, 1'b0, 1'b0, '0);
	endtask

	task automatic repair(input logic cond, input logic taken, input logic [HL-1:0] snap);
		step(1'b0, 1'b0, 1'b1, cond, taken, snap);
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		reset = 1;
		repeat (`RESET_CYCLES) @(posedge clock);

		// T1: reset clears the history
		@(negedge clock) reset = 0;
		#0.4;
		check('0, "T1 history is zero after reset");

		// T2: shift-in order, newest outcome at bit 0
		shift(1'b1);  check(9'b000000001, "T2 shift 1");
		shift(1'b0);  check(9'b000000010, "T2 shift 0");
		shift(1'b1);  check(9'b000000101, "T2 shift 1");
		shift(1'b1);  check(9'b000001011, "T2 shift 1");

		// T3: no shift_enable -> history holds
		step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, '0);
		check(9'b000001011, "T3 history holds without shift_enable");

		// T4: repair of a conditional branch = snapshot shifted with actual outcome
		repair(1'b1, 1'b1, 9'b101010100);
		check(9'b010101001, "T4 cond repair, taken=1 -> {snap[7:0],1}");
		repair(1'b1, 1'b0, 9'b101010100);
		check(9'b010101000, "T4 cond repair, taken=0 -> {snap[7:0],0}");

		// T5: repair of a non-conditional redirect restores the snapshot exactly
		repair(1'b0, 1'b0, 9'b101010100);
		check(9'b101010100, "T5 non-cond repair, taken=0 -> snapshot");
		repair(1'b0, 1'b1, 9'b101010100);
		check(9'b101010100, "T5 non-cond repair ignores actual_taken");

		// T6: repair has priority over a same-cycle shift
		step(1'b1, 1'b1, 1'b1, 1'b0, 1'b1, 9'h0F0);
		check(9'h0F0, "T6 repair beats shift in the same cycle");

		// T7: shifting continues from the repaired value (0x0F0 -> {snap[7:0], 1})
		shift(1'b1);
		check(9'b111100001, "T7 shift after repair = {snap[7:0], 1}");

		// T8: a long run of ones fills the register, then zeros flush it out
		for (int i = 0; i < HL; i++) shift(1'b1);
		check(9'h1FF, "T8 nine 1s fill the history");
		for (int i = 0; i < HL; i++) shift(1'b0);
		check(9'h000, "T8 nine 0s flush the history");

		// T9: only the last HL outcomes are kept
		begin
			static logic [HL-1:0] exp = '0;
			logic b;
			for (int i = 0; i < 2*HL+3; i++) begin
				b = i[0] ^ i[1];              // arbitrary pattern
				shift(b);
				exp = {exp[HL-2:0], b};
			end
			check(exp, "T9 register equals last HL shifted bits");
		end

		// T10: asynchronous reset clears the history without a clock edge
		shift(1'b1);
		shift(1'b1);
		@(negedge clock);
		reset = 1;
		#0.4;
		check('0, "T10 async reset clears immediately");
		@(negedge clock);
		reset = 0;
		#0.4;
		check('0, "T10 stays zero after reset release");

		// ---------------- summary ----------------
		$display("=========================================");
		$display("GHR testbench: %0d checks, %0d errors", checks, errors);
		if (errors == 0) $display("Test Passed");
		else             $display("Test Failed");
		$display("=========================================");
		$finish;
	end

	integer counter = 0;
	always_ff @(posedge clock) begin
		counter <= counter + 1;
		if (counter >= `TIMEOUT) begin
			$display("========== Simulation TIMEOUT!!! ==========");
			$finish;
		end
	end

	// Dump commands to produce waveform files.
	initial begin
		$dumpfile("global_history_register_tb.vcd");
		$dumpvars(0, global_history_register_tb);
		$system("date");
	end

endmodule : global_history_register_tb
