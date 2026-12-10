`timescale 1ns/1ps

`include "constants.svh"
`include "tournament_predictor.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd5000
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

module tournament_predictor_tb;

	localparam int ADDRESS_WIDTH         = 32;
	localparam int COUNTER_TABLE_ENTRIES = 512;
	localparam int HISTORY_LENGTH        = $clog2(COUNTER_TABLE_ENTRIES);
	localparam int LOCAL_HISTORY_ENTRIES = 32;

	logic clk = 0;
	logic rst = 1;
	always #1 clk = ~clk;

	/*
	 * DUT
	 */
	logic [ADDRESS_WIDTH-1:0]  fetch_pc = '0;
	logic                      final_prediction;
	logic [HISTORY_LENGTH-1:0] fetch_global_history;
	logic [HISTORY_LENGTH-1:0] fetch_local_history;
	logic                      fetch_local_prediction;
	logic                      fetch_global_prediction;
	logic                      fetch_shift_history_enable = 1'b0;
	logic                      fetch_shift_history_value  = 1'b0;

	logic                      execute_conditional_branch_resolved = 1'b0;
	logic [ADDRESS_WIDTH-1:0]  execute_pc = '0;
	logic                      execute_actual_taken = 1'b0;
	logic [HISTORY_LENGTH-1:0] execute_global_history = '0;
	logic [HISTORY_LENGTH-1:0] execute_local_history  = '0;
	logic                      execute_local_prediction  = 1'b0;
	logic                      execute_global_prediction = 1'b0;
	logic                      execute_redirect = 1'b0;
	logic                      execute_is_conditional_branch = 1'b0;

	tournament_predictor #(
		.ADDRESS_WIDTH        (ADDRESS_WIDTH),
		.COUNTER_TABLE_ENTRIES(COUNTER_TABLE_ENTRIES),
		.LOCAL_HISTORY_ENTRIES(LOCAL_HISTORY_ENTRIES)
	) hut (
		.clock                          (clk),
		.reset                          (rst),
		.fetch_pc                       (fetch_pc),
		.final_prediction               (final_prediction),
		.fetch_global_history           (fetch_global_history),
		.fetch_local_history            (fetch_local_history),
		.fetch_local_prediction         (fetch_local_prediction),
		.fetch_global_prediction        (fetch_global_prediction),
		.fetch_shift_history_enable     (fetch_shift_history_enable),
		.fetch_shift_history_value      (fetch_shift_history_value),
		.execute_conditional_branch_resolved(execute_conditional_branch_resolved),
		.execute_pc                     (execute_pc),
		.execute_actual_taken           (execute_actual_taken),
		.execute_global_history         (execute_global_history),
		.execute_local_history          (execute_local_history),
		.execute_local_prediction       (execute_local_prediction),
		.execute_global_prediction      (execute_global_prediction),
		.execute_redirect               (execute_redirect),
		.execute_is_conditional_branch  (execute_is_conditional_branch)
	);

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;

	localparam logic [ADDRESS_WIDTH-1:0] PC_A = 32'h01000000;
	localparam logic [ADDRESS_WIDTH-1:0] PC_B = 32'h01000014;	// separate table index from PC_A

	// Apply a fetch PC at a negedge and let combinational outputs settle
	// before the following posedge
	task automatic fetch(input logic [ADDRESS_WIDTH-1:0] pc);
		@(negedge clk);
		fetch_pc = pc;
		#0.25;
	endtask

	// Train a branch at pc for n resolutions.
	task automatic train(input logic [ADDRESS_WIDTH-1:0] pc, input logic taken, input int n);
		repeat (n) begin
			@(negedge clk);
			fetch_pc = pc;
			#0.25;
			execute_pc                    = pc;
			execute_actual_taken          = taken;
			execute_local_history         = fetch_local_history;
			execute_global_history        = fetch_global_history;
			execute_local_prediction      = fetch_local_prediction;
			execute_global_prediction     = fetch_global_prediction;
			execute_is_conditional_branch = 1'b1;
			execute_conditional_branch_resolved = 1'b1;
			fetch_shift_history_enable    = 1'b1;
			fetch_shift_history_value     = taken;
		end
		@(negedge clk);
		fetch_shift_history_enable          = 1'b0;
		fetch_shift_history_value           = 1'b0;
		execute_conditional_branch_resolved = 1'b0;
		execute_is_conditional_branch       = 1'b0;
	endtask

	// Push one bit into the global history
	task automatic shift_history(input logic value);
		@(negedge clk);
		fetch_shift_history_enable = 1'b1;
		fetch_shift_history_value  = value;
		@(negedge clk);
		fetch_shift_history_enable = 1'b0;
		fetch_shift_history_value  = 1'b0;
	endtask

	task automatic reset_dut();
		@(negedge clk) rst = 1'b1;
		repeat (`RESET_CYCLES) @(negedge clk);
		rst = 1'b0;
	endtask

	// Check final prediction for a fetch PC
	task automatic expect_final(input logic [ADDRESS_WIDTH-1:0] pc, input logic exp, input string name);
		fetch(pc);
		checks++;
		if (final_prediction !== exp) begin
			errors++;
			$display("[FAIL] %s (final=%b, expected %b)", name, final_prediction, exp);
		end else if (fetch_local_prediction == fetch_global_prediction &&
		             final_prediction != fetch_global_prediction) begin
			errors++;
			$display("[FAIL] %s (local and global agree but final disagrees)", name);
		end
	endtask

	// Check the local history seen for a fetch PC
	task automatic check_local_history(input logic [ADDRESS_WIDTH-1:0] pc,
	                                   input logic [HISTORY_LENGTH-1:0] exp,
	                                   input string name);
		fetch(pc);
		checks++;
		if (fetch_local_history !== exp) begin
			errors++;
			$display("[FAIL] %s (local=%b, expected %b)", name, fetch_local_history, exp);
		end
	endtask

	// Check the global history (independent of fetch PC)
	task automatic check_global_history(input logic [HISTORY_LENGTH-1:0] exp, input string name);
		checks++;
		if (fetch_global_history !== exp) begin
			errors++;
			$display("[FAIL] %s (global=%b, expected %b)", name, fetch_global_history, exp);
		end
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		rst = 1;
		repeat (`RESET_CYCLES) @(posedge clk);
		@(negedge clk) rst = 0;

		// T1: state after reset predicts not-taken with empty histories
		expect_final(PC_A, 1'b0, "T1 untrained branch predicts not-taken");
		check_local_history(PC_A, '0, "T1 local history empty after reset");
		check_global_history('0, "T1 global history empty after reset");

		// T2: global history shifts in new bits at the LSB
		shift_history(1'b1);
		shift_history(1'b0);
		check_global_history(HISTORY_LENGTH'(2), "T2 shift 1 then 0 gives ...10");
		reset_dut();

		// T3: a repeatedly taken branch is learned as taken
		train(PC_A, 1'b1, 20);
		expect_final(PC_A, 1'b1, "T3 trained taken branch predicts taken");
		check_local_history(PC_A, '1, "T3 local history filled with taken outcomes");

		// T4: a different, untrained branch is unaffected
		expect_final(PC_B, 1'b0, "T4 untrained branch still predicts not-taken");

		// T5: a branch that changes direction is relearned
		train(PC_A, 1'b0, 30);
		expect_final(PC_A, 1'b0, "T5 retrained branch predicts not-taken");

		// T6: reset clears learned predictor and history state
		train(PC_A, 1'b1, 20);
		shift_history(1'b1);
		reset_dut();
		expect_final(PC_A, 1'b0, "T6 reset clears trained prediction");
		check_local_history(PC_A, '0, "T6 reset clears local history");
		check_global_history('0, "T6 reset clears global history");

		// ---------------- summary ----------------
		$display("=========================================");
		$display("Tournament predictor testbench: %0d checks, %0d errors", checks, errors);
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
		$dumpfile("tournament_predictor_tb.vcd");
		$dumpvars(0, tournament_predictor_tb);
		$system("date");
	end

endmodule : tournament_predictor_tb
