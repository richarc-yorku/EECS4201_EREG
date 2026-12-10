`timescale 1ns/1ps

`include "constants.svh"
`include "branch_logic_control.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd500
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

module btb_tb;

	logic clk = 0;
	logic rst = 1;
	always #1 clk = ~clk;

	localparam int AWIDTH  = 32;
	localparam int SETS    = 16;
	localparam int WAYS    = 4;
	localparam int ENTRIES = SETS * WAYS;
	localparam int SET_W   = $clog2(SETS);
	localparam logic [AWIDTH-1:0] IDLE_PC = 32'hFFFFFFFF;

	/*
	 * DUT
	 */
	logic [AWIDTH-1:0]	f_pc		= '0;
	logic [AWIDTH-1:0]	x_pc		= IDLE_PC;
	logic [AWIDTH-1:0]	x_brtarget	= '0;
	logic				x_brtaken	= 1'b0;
	logic				f_hit;
	logic [AWIDTH-1:0]	f_target;

	btb #(
		.AWIDTH (AWIDTH),
		.ENTRIES(ENTRIES),
		.SETS   (SETS),
		.WAYS   (WAYS)
	) hut (
		.clk       (clk),
		.rst       (rst),
		.f_pc      (f_pc),
		.x_pc      (x_pc),
		.x_brtarget(x_brtarget),
		.x_brtaken (x_brtaken),
		.f_hit     (f_hit),
		.f_target  (f_target)
	);

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;

	// PC for a given tag and set (same set + different tag = conflicting branch)
	function automatic logic [AWIDTH-1:0] mk(input int tag, input int set);
		return (AWIDTH'(tag) << (SET_W + 2)) | (AWIDTH'(set) << 2);
	endfunction

	// Unique target per PC
	function automatic logic [AWIDTH-1:0] tgt(input int tag, input int set);
		return 32'h4000_0000 | mk(tag, set);
	endfunction

	// Update btb with execute values. Runs from negedge to negedge
	task automatic update(input int tag, input int set, input logic taken,
						  input logic [AWIDTH-1:0] target);
		@(negedge clk);
		x_pc = mk(tag, set); x_brtarget = target; x_brtaken = taken;
		@(posedge clk);
		@(negedge clk);
		x_pc = IDLE_PC; x_brtarget = '0; x_brtaken = 1'b0;
	endtask

	// Look up a PC on the fetch side and check the result
	task automatic expect_lookup(input int tag, input int set, input logic exp_hit,
								 input logic [AWIDTH-1:0] exp_target, input string name);
		@(negedge clk);
		f_pc = mk(tag, set);
		#0.2;
		checks++;
		if (f_hit !== exp_hit) begin
			errors++;
			$display("[FAIL] %s (hit=%b, expected %b)", name, f_hit, exp_hit);
		end else if (f_target !== (exp_hit ? exp_target : '0)) begin
			errors++;
			$display("[FAIL] %s (target=%h, expected %h)", name, f_target,
					 exp_hit ? exp_target : '0);
		end
	endtask

	// Shortcuts
	task automatic alloc(input int tag, input int set);
		update(tag, set, 1'b1, tgt(tag, set));
	endtask
	task automatic hit(input int tag, input int set, input string name);
		expect_lookup(tag, set, 1'b1, tgt(tag, set), name);
	endtask
	task automatic miss(input int tag, input int set, input string name);
		expect_lookup(tag, set, 1'b0, '0, name);
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		rst = 1;
		repeat (`RESET_CYCLES) @(posedge clk);
		@(negedge clk) rst = 0;

		// T1: empty table misses (tag 0 / set 0 must not hit on invalid entry)
		miss(0, 0, "T1 empty: PC 0 misses");
		miss(1, 3, "T1 empty: other PC misses");

		// T2: allocate on taken, hit with correct target
		alloc(1, 2);
		hit (1, 2, "T2 allocated entry hits");
		miss(1, 3, "T2 same tag, different set misses");
		miss(2, 2, "T2 same set, different tag misses");

		// T3: not-taken never allocates
		update(5, 4, 1'b0, tgt(5, 4));
		miss(5, 4, "T3 not-taken miss does not allocate");
		hit (1, 2, "T3 other entry unaffected");

		// T4: all ways of a set hold different tags at once
		for (int t = 1; t <= WAYS; t++) alloc(t, 3);
		for (int t = 1; t <= WAYS; t++) hit(t, 3, $sformatf("T4 way tag %0d coexists", t));

		// T5: set full -> oldest (first age-0 way, tag 1) is replaced
		alloc(WAYS+1, 3);
		hit (WAYS+1, 3, "T5 new entry allocated");
		miss(1, 3,      "T5 oldest entry evicted");
		for (int t = 2; t <= WAYS; t++) hit(t, 3, $sformatf("T5 tag %0d survives", t));

		// T6: taken hit refreshes age and protects the entry from replacement
		for (int t = 1; t <= WAYS; t++) alloc(t, 5);
		alloc(1, 5);										// refresh tag 1
		alloc(WAYS+1, 5);									// should evict tag 2, not tag 1
		hit (1, 5,       "T6 refreshed entry survives");
		miss(2, 5,       "T6 next-oldest entry evicted instead");
		hit (WAYS+1, 5,  "T6 new entry present");

		// T7: taken hit refreshes the target in place (jalr target change)
		update(1, 5, 1'b1, 32'hDEAD_BEEF);
		expect_lookup(1, 5, 1'b1, 32'hDEAD_BEEF, "T7 refresh hit updates target");
		hit (3, 5,       "T7 neighbours unaffected by refresh");
		alloc(1, 5);										// restore original target
		hit (1, 5,       "T7 target updated again on second refresh");

		// T8: not-taken on a full set (miss) does not evict anything
		update(9, 5, 1'b0, tgt(9, 5));
		miss(9, 5,       "T8 not-taken miss not allocated");
		hit (1, 5,       "T8 tag 1 still present");
		hit (3, 5,       "T8 tag 3 still present");
		hit (4, 5,       "T8 tag 4 still present");
		hit (WAYS+1, 5,  "T8 tag 5 still present");

		// T9: every set holds its own entry
		for (int s = 0; s < SETS; s++) alloc(7, s);
		for (int s = 0; s < SETS; s++) hit(7, s, $sformatf("T9 set %0d holds its entry", s));

		// T10: reset clears the table
		@(negedge clk) rst = 1;
		@(negedge clk) rst = 0;
		for (int s = 0; s < SETS; s++) miss(7, s, $sformatf("T10 set %0d cleared by reset", s));

		// ---------------- summary ----------------
		$display("=========================================");
		$display("BTB testbench: %0d checks, %0d errors", checks, errors);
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
		$dumpfile("btb_tb.vcd");
		$dumpvars(0, btb_tb);
		$system("date");
	end

endmodule : btb_tb
