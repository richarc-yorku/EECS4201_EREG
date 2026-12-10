`timescale 1ns/1ps

`include "constants.svh"
`include "tournament_predictor.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd5000
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

module prediction_table_tb;

	localparam int ENTRIES = 512;
	localparam int IW      = $clog2(ENTRIES);

	logic clock = 0;
	logic reset = 1;
	always #1 clock = ~clock;

	/*
	 * DUT 1: standard weakly-not-taken reset (2'b01)
	 */
	logic [IW-1:0] lookup_index = '0;
	logic          prediction_o;
	logic          update_enable = 1'b0;
	logic [IW-1:0] update_index = '0;
	logic          update_taken = 1'b0;

	prediction_table #(
		.ENTRIES    (ENTRIES),
		.RESET_VALUE(2'b01)
	) dut (
		.clock       (clock),
		.reset       (reset),
		.lookup_index(lookup_index),
		.prediction_o(prediction_o),
		.update_enable(update_enable),
		.update_index(update_index),
		.update_taken(update_taken)
	);

	/*
	 * DUT 2: strongly-taken reset (2'b11), small table, same behaviour otherwise
	 */
	localparam int HI_ENTRIES = 16;
	localparam int HI_IW      = $clog2(HI_ENTRIES);

	logic [HI_IW-1:0] hi_lookup_index = '0;
	logic             hi_prediction_o;
	logic             hi_update_enable = 1'b0;
	logic [HI_IW-1:0] hi_update_index = '0;
	logic             hi_update_taken = 1'b0;

	prediction_table #(
		.ENTRIES    (HI_ENTRIES),
		.RESET_VALUE(2'b11)
	) dut_hi (
		.clock       (clock),
		.reset       (reset),
		.lookup_index(hi_lookup_index),
		.prediction_o(hi_prediction_o),
		.update_enable(hi_update_enable),
		.update_index(hi_update_index),
		.update_taken(hi_update_taken)
	);

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;

	// Expected next state of a 2-bit saturating counter
	function automatic logic [1:0] sat_next(input logic [1:0] c, input logic t);
		if (t) return (c == 2'b11) ? 2'b11 : c + 2'b01;
		else   return (c == 2'b00) ? 2'b00 : c - 2'b01;
	endfunction

	// Check the counter state and the predicted bit for an index
	task automatic check_entry(input int idx, input logic [1:0] exp_state, input string name);
		checks++;
		lookup_index = IW'(idx);
		#0.4;
		if (dut.counters[idx] !== exp_state) begin
			errors++;
			$display("[FAIL] %s (counter[%0d]=%b, expected %b)", name, idx, dut.counters[idx], exp_state);
		end else if (prediction_o !== exp_state[1]) begin
			errors++;
			$display("[FAIL] %s (prediction=%b, expected %b)", name, prediction_o, exp_state[1]);
		end
	endtask

	// One training update on the standard table (clocked)
	task automatic train(input int idx, input logic taken);
		@(negedge clock);
		update_enable = 1'b1;
		update_index  = IW'(idx);
		update_taken  = taken;
		@(posedge clock);
		@(negedge clock);
		update_enable = 1'b0;
	endtask

	// One training update on the small strongly-taken table
	task automatic train_hi(input int idx, input logic taken);
		@(negedge clock);
		hi_update_enable = 1'b1;
		hi_update_index  = HI_IW'(idx);
		hi_update_taken  = taken;
		@(posedge clock);
		@(negedge clock);
		hi_update_enable = 1'b0;
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		reset = 1;
		repeat (`RESET_CYCLES) @(posedge clock);
		@(negedge clock) reset = 0;

		// T1: reset value is weakly not-taken everywhere
		check_entry(0,   2'b01, "T1 idx 0 reset to 01");
		check_entry(1,   2'b01, "T1 idx 1 reset to 01");
		check_entry(100, 2'b01, "T1 idx 100 reset to 01");
		check_entry(511, 2'b01, "T1 idx 511 reset to 01");

		// T2: one taken moves weakly-NT to weakly-T (predict flips)
		train(10, 1'b1);
		check_entry(10, 2'b10, "T2 one taken: 01 -> 10 (predict taken)");

		// T3: saturates at strongly-taken
		train(10, 1'b1);
		check_entry(10, 2'b11, "T3 second taken: 10 -> 11");
		train(10, 1'b1);
		check_entry(10, 2'b11, "T3 taken at 11 stays 11");

		// T4: hysteresis - one not-taken from strong state keeps predicting taken
		train(10, 1'b0);
		check_entry(10, 2'b10, "T4 not-taken at 11 -> 10 still predicts taken");
		train(10, 1'b0);
		check_entry(10, 2'b01, "T4 not-taken at 10 -> 01 predicts not-taken");

		// T5: saturates at strongly-not-taken
		train(10, 1'b0);
		check_entry(10, 2'b00, "T5 not-taken at 01 -> 00");
		train(10, 1'b0);
		check_entry(10, 2'b00, "T5 not-taken at 00 stays 00");

		// T6: hysteresis from the bottom: one taken does not flip a strong state
		train(10, 1'b1);
		check_entry(10, 2'b01, "T6 taken at 00 -> 01 (still not-taken)");

		// T7: update_enable low leaves the counter alone
		@(negedge clock);
		update_enable = 1'b0;
		update_index  = 10;
		update_taken  = 1'b1;
		@(posedge clock);
		@(negedge clock);
		check_entry(10, 2'b01, "T7 disabled update ignored");

		// T8: entries are independent
		for (int i = 0; i < 3; i++) train(20, 1'b1);
		check_entry(20, 2'b11, "T8 idx 20 trained to 11");
		check_entry(19, 2'b01, "T8 idx 19 untouched");
		check_entry(21, 2'b01, "T8 idx 21 untouched");

		// T9: update and lookup on the same index in the same cycle.
		//     The lookup result is the value before the clock edge.
		@(negedge clock);
		lookup_index  = 20;
		update_enable = 1'b1;
		update_index  = 20;
		update_taken  = 1'b0;
		#0.4;
		checks++;
		if (prediction_o !== 1'b1) begin
			errors++;
			$display("[FAIL] T9 lookup before edge should predict taken (got %b)", prediction_o);
		end
		@(posedge clock);
		@(negedge clock);
		update_enable = 1'b0;
		check_entry(20, 2'b10, "T9 after edge, not-taken update applied");

		// T10: the second table uses its own reset value (strongly taken)
		hi_lookup_index = 4'd3;
		#0.4;
		if (dut_hi.counters[3] !== 2'b11 || hi_prediction_o !== 1'b1) begin
			errors++;
			$display("[FAIL] T10 RESET_VALUE=11 table should predict taken from reset");
		end
		train_hi(3, 1'b0);
		checks++;
		#0.4;
		if (dut_hi.counters[3] !== 2'b10) begin
			errors++;
			$display("[FAIL] T10 RESET_VALUE=11: one not-taken should give 10");
		end
		train_hi(3, 1'b0);
		train_hi(3, 1'b0);
		checks++;
		#0.4;
		if (dut_hi.counters[3] !== 2'b00 || hi_prediction_o !== 1'b0) begin
			errors++;
			$display("[FAIL] T10 RESET_VALUE=11: three not-taken should saturate at 00");
		end

		// T11: reset restores RESET_VALUE in both tables
		@(negedge clock) reset = 1;
		#0.4;
		checks++;
		if (dut.counters[10] !== 2'b01 || dut.counters[20] !== 2'b01) begin
			errors++;
			$display("[FAIL] T11 async reset should restore 01 in standard table");
		end
		checks++;
		if (dut_hi.counters[3] !== 2'b11) begin
			errors++;
			$display("[FAIL] T11 async reset should restore 11 in strong table");
		end
		@(negedge clock) reset = 0;

		// ---------------- summary ----------------
		$display("=========================================");
		$display("Prediction table testbench: %0d checks, %0d errors", checks, errors);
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
		$dumpfile("prediction_table_tb.vcd");
		$dumpvars(0, prediction_table_tb);
		$system("date");
	end

endmodule : prediction_table_tb
