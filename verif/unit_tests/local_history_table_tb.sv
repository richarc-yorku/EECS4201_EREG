`timescale 1ns/1ps

`include "constants.svh"
`include "tournament_predictor.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd5000
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

module local_history_table_tb;

	localparam int AWIDTH  = 32;
	localparam int ENTRIES = 32;
	localparam int HL      = 9;

	logic clock = 0;
	logic reset = 1;
	always #1 clock = ~clock;

	/*
	 * DUT
	 */
	logic [AWIDTH-1:0] read_pc = '0;
	logic [HL-1:0]     local_history;
	logic              update_enable = 1'b0;
	logic [AWIDTH-1:0] update_pc = '0;
	logic              update_taken = 1'b0;

	local_history_table #(
		.ADDRESS_WIDTH (AWIDTH),
		.ENTRIES       (ENTRIES),
		.HISTORY_LENGTH(HL)
	) dut (
		.clock         (clock),
		.reset         (reset),
		.read_pc       (read_pc),
		.local_history (local_history),
		.update_enable (update_enable),
		.update_pc     (update_pc),
		.update_taken  (update_taken)
	);

	// Slot n is addressed by PC bits [6:2]
	function automatic logic [AWIDTH-1:0] pc_for_slot(input int slot);
		return AWIDTH'(slot) << 2;
	endfunction

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;

	// Read combinationally at the current time and compare
	task automatic check_read(input logic [AWIDTH-1:0] pc, input logic [HL-1:0] exp, input string name);
		checks++;
		read_pc = pc;
		#0.4;
		if (local_history !== exp) begin
			errors++;
			$display("[FAIL] %s (history=%b, expected %b)", name, local_history, exp);
		end
	endtask

	// Shift one outcome into the history of the slot for pc (one clock)
	task automatic update(input logic [AWIDTH-1:0] pc, input logic taken);
		@(negedge clock);
		update_enable = 1'b1;
		update_pc     = pc;
		update_taken  = taken;
		@(posedge clock);
		@(negedge clock);
		update_enable = 1'b0;
	endtask

	// Same as update but with update_enable low: the table must not change
	task automatic idle_update(input logic [AWIDTH-1:0] pc, input logic taken);
		@(negedge clock);
		update_enable = 1'b0;
		update_pc     = pc;
		update_taken  = taken;
		@(posedge clock);
		@(negedge clock);
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		reset = 1;
		repeat (`RESET_CYCLES) @(posedge clock);
		@(negedge clock) reset = 0;

		// T1: every slot starts with an empty history
		check_read(pc_for_slot(0),  '0, "T1 slot 0 zero after reset");
		check_read(pc_for_slot(5),  '0, "T1 slot 5 zero after reset");
		check_read(pc_for_slot(31), '0, "T1 slot 31 zero after reset");

		// T2: outcomes shift into the addressed slot, newest at bit 0
		update(pc_for_slot(3), 1'b1);
		check_read(pc_for_slot(3), 9'b000000001, "T2 slot 3 after 1");
		update(pc_for_slot(3), 1'b1);
		update(pc_for_slot(3), 1'b0);
		check_read(pc_for_slot(3), 9'b000000110, "T2 slot 3 after 1,1,0");

		// T3: other slots are untouched
		check_read(pc_for_slot(4), '0, "T3 neighbouring slot 4 untouched");
		check_read(pc_for_slot(2), '0, "T3 neighbouring slot 2 untouched");

		// T4: update_enable low does not change the history
		idle_update(pc_for_slot(3), 1'b1);
		check_read(pc_for_slot(3), 9'b000000110, "T4 disabled update ignored");

		// T5: PCs that differ only above bit 6 alias to the same slot
		check_read(32'h1000_0000 | pc_for_slot(3), 9'b000000110, "T5 high-bit alias sees slot 3");
		check_read(32'h8000_0000 | pc_for_slot(3), 9'b000000110, "T5 top-bit alias sees slot 3");

		// T6: PC bits [1:0] do not select a different slot
		check_read(pc_for_slot(3) + 32'd1, 9'b000000110, "T6 byte offset +1 same slot");
		check_read(pc_for_slot(3) + 32'd3, 9'b000000110, "T6 byte offset +3 same slot");

		// T7: a long run keeps only the last HL outcomes
		begin
			static logic [HL-1:0] exp = '0;
			logic b;
			for (int i = 0; i < 12; i++) begin
				b = (i % 2 == 0);             // 1,0,1,0,...
				update(pc_for_slot(7), b);
				exp = {exp[HL-2:0], b};
			end
			check_read(pc_for_slot(7), exp, "T7 slot 7 keeps last 9 outcomes");
			check_read(pc_for_slot(7), 9'b010101010, "T7 expected pattern 010101010");
		end

		// T8: read is combinational from the current contents; the update
		//     is not visible until the clock edge
		@(negedge clock);
		read_pc       = pc_for_slot(2);
		update_enable = 1'b1;
		update_pc     = pc_for_slot(2);
		update_taken  = 1'b1;
		#0.4;
		checks++;
		if (local_history !== '0) begin
			errors++;
			$display("[FAIL] T8 read before edge should show old value (got %b)", local_history);
		end
		@(posedge clock);
		@(negedge clock);
		update_enable = 1'b0;
		check_read(pc_for_slot(2), 9'b000000001, "T8 read after edge shows new value");

		// T9: asynch reset clears every slot
		@(negedge clock) reset = 1;
		#0.4;
		check_read(pc_for_slot(3), '0, "T10 async reset clears slot 3 immediately");
		check_read(pc_for_slot(7), '0, "T10 async reset clears slot 7");
		@(negedge clock) reset = 0;
		check_read(pc_for_slot(3), '0, "T10 still clear after release");

		// ---------------- summary ----------------
		$display("=========================================");
		$display("LHT testbench: %0d checks, %0d errors", checks, errors);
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
		$dumpfile("local_history_table_tb.vcd");
		$dumpvars(0, local_history_table_tb);
		$system("date");
	end

endmodule : local_history_table_tb
