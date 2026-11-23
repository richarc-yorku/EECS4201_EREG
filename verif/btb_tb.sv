`include "constants.svh"
`include "btb.sv"

`timescale 1ns/1ps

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
	localparam int ENTRIES = 16;
	localparam int IDXW    = $clog2(ENTRIES);

	localparam logic [AWIDTH-1:0] BASE_PC = 32'h01000000;
	localparam logic [AWIDTH-1:0] IDLE_PC = 32'hFFFFFFFF;
	// Adding this to a PC gives another PC with the same index, different tag
	localparam logic [AWIDTH-1:0] ALIAS   = ENTRIES * 4;

	/*
	 * DUT
	 */
	logic [AWIDTH-1:0]	f_pc			= BASE_PC;
	logic [AWIDTH-1:0]	x_pc			= IDLE_PC;
	logic [AWIDTH-1:0]	x_brtarget		= '0;
	logic				x_brtaken		= 1'b0;
	logic				f_pred_taken;
	logic [AWIDTH-1:0]	f_pred_target;

	btb #(
		.AWIDTH (AWIDTH),
		.ENTRIES(ENTRIES)
	) hut (
		.clk          (clk),
		.rst          (rst),
		.f_pc         (f_pc),
		.x_pc         (x_pc),
		.x_brtarget   (x_brtarget),
		.x_brtaken    (x_brtaken),
		.f_pred_taken (f_pred_taken),
		.f_pred_target(f_pred_target)
	);

	// ------------------------------------------------------------------------
	// Utility Functions
	// ------------------------------------------------------------------------
	int errors = 0;
	int checks = 0;
	
	// Failure message w/ diagnostic info
	task automatic fail(input string name);
		errors++;
		$display("[FAIL] t=%0t  %s", $time, name);
		$display("f_pc=%h  pred_taken=%b  pred_target=%h", f_pc, f_pred_taken, f_pred_target);
	endtask
	
	// Compare fetch outputs against expected values
	task automatic check_lookup(input logic exp_taken,
								input logic [AWIDTH-1:0] exp_target,
								input string name);
		checks++;
		if (f_pred_taken !== exp_taken) begin
			fail({name, "(pred_taken wrong)"});
			$display("expected pred_taken=%b", exp_taken);
		end else if (f_pred_target !== (exp_taken ? exp_target : {AWIDTH{1'b0}})) begin
			fail({name, "(pred_target wrong)"});
			$display("expected pred_target=%h", exp_taken ? exp_target : {AWIDTH{1'b0}});
		end
	endtask
	
	// Update btb with new execute values, Runs from negedge to negedge
	task automatic update(input logic [AWIDTH-1:0] pc,
						  input logic [AWIDTH-1:0] tgt,
						  input logic			   taken);
		@(negedge clk);
		x_pc       = pc;
		x_brtarget = tgt;
		x_brtaken  = taken;
		@(posedge clk);
		@(negedge clk);
		x_pc       = IDLE_PC;
		x_brtarget = '0;
		x_brtaken  = 1'b0;
	endtask
	
	// Look up a PC on the fetch side and check the result
	task automatic expect_lookup(input logic [AWIDTH-1:0] pc,
								 input logic			  exp_taken,
								 input logic [AWIDTH-1:0] exp_target,
								 input string			  name);
		@(negedge clk);
		f_pc = pc;
		#0.2;
		check_lookup(exp_taken, exp_target, name);
	endtask
	
	// ------------------------------------------------------------------------
	// Test PCs and targets
	// ------------------------------------------------------------------------
	localparam logic [AWIDTH-1:0] PC_A  = BASE_PC + 32'h00;	// index 0
	localparam logic [AWIDTH-1:0] PC_B  = BASE_PC + 32'h04;	// index 1
	localparam logic [AWIDTH-1:0] PC_C  = BASE_PC + 32'h08;	// index 2
	localparam logic [AWIDTH-1:0] PC_D  = BASE_PC + 32'h0C;	// index 3
	localparam logic [AWIDTH-1:0] PC_E  = BASE_PC + 32'h10;	// index 4
	localparam logic [AWIDTH-1:0] PC_J  = BASE_PC + 32'h14;	// index 5 (for testing jalr-like)
	localparam logic [AWIDTH-1:0] PC_A2 = PC_A + ALIAS;		// index 0 (for testing aliasing)
	
	localparam logic [AWIDTH-1:0] TGT_A  = 32'h01000200;
	localparam logic [AWIDTH-1:0] TGT_B  = 32'h01000300;
	localparam logic [AWIDTH-1:0] TGT_C  = 32'h01000400;
	localparam logic [AWIDTH-1:0] TGT_D  = 32'h01000500;
	localparam logic [AWIDTH-1:0] TGT_E  = 32'h01000600;
	localparam logic [AWIDTH-1:0] TGT_J1 = 32'h01000700;
	localparam logic [AWIDTH-1:0] TGT_J2 = 32'h01000800;
	localparam logic [AWIDTH-1:0] TGT_A2 = 32'h01000900;
	
	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		rst = 1;
		repeat (`RESET_CYCLES) @(posedge clk);
		@(negedge clk) rst = 0;
		
		// T1: empty table misses everywhere
		expect_lookup(PC_A, 1'b0, '0,  "T1 empty table: A misses");
		expect_lookup(PC_B, 1'b0, '0,  "T1 empty table: B misses");
		expect_lookup(32'h0, 1'b0, '0, "T1 empty table: PC 0 misses (valid bit stops hit)");
		
		// T2: allocate on a taken branch
		update(PC_A, TGT_A, 1'b1);
		expect_lookup(PC_A, 1'b1, TGT_A, "T2 allocated entry hits with correct target");
		expect_lookup(PC_B, 1'b0, '0,    "T2 unrelated PC still misses");
		
		// T3: not-taken on a miss does not disturb anything
		update(PC_B, TGT_B, 1'b0);
		expect_lookup(PC_B, 1'b0, '0,    "T3 not-taken miss does not allocate");
		expect_lookup(PC_A, 1'b1, TGT_A, "T3 other entry unaffected");
		
		// T4a: hysteresis, weak entry is dropped by one not-taken
		update(PC_C, TGT_C, 1'b1);									// alloc, weak
		expect_lookup(PC_C, 1'b1, TGT_C, "T4a weak entry hits after alloc");
		update(PC_C, TGT_C, 1'b0);									// weak -> invalid
		expect_lookup(PC_C, 1'b0, '0,    "T4a weak entry invalidated by one not-taken");
		
		// T4b: hysteresis, strong entry survives one not-taken, dies on the second
		update(PC_D, TGT_D, 1'b1);									// alloc, weak
		update(PC_D, TGT_D, 1'b1);									// hit+taken -> strong
		expect_lookup(PC_D, 1'b1, TGT_D, "T4b strong entry hits");
		update(PC_D, TGT_D, 1'b0);									// strong -> weak
		expect_lookup(PC_D, 1'b1, TGT_D, "T4b strong entry survives first not-taken");
		update(PC_D, TGT_D, 1'b0);									// weak -> invalid
		expect_lookup(PC_D, 1'b0, '0,    "T4b entry dropped by second not-taken");
		
		// T4c: hysteresis recovers after a taken
		update(PC_E, TGT_E, 1'b1);									// alloc, weak
		update(PC_E, TGT_E, 1'b1);									// strong
		update(PC_E, TGT_E, 1'b0);									// weak
		update(PC_E, TGT_E, 1'b1);									// strong again
		update(PC_E, TGT_E, 1'b0);									// weak
		expect_lookup(PC_E, 1'b1, TGT_E, "T4c taken outcome restores strength");
		update(PC_E, TGT_E, 1'b0);									// invalid
		expect_lookup(PC_E, 1'b0, '0,    "T4c entry finally dropped");
		
		// T5: target refresh on a taken hit (jalr target changes)
		update(PC_J, TGT_J1, 1'b1);
		expect_lookup(PC_J, 1'b1, TGT_J1, "T5 initial jalr target cached");
		update(PC_J, TGT_J2, 1'b1);
		expect_lookup(PC_J, 1'b1, TGT_J2, "T5 target refreshed on taken hit");
		
		// T6: aliasing, same index and different tag must not false-hit
		expect_lookup(PC_A2, 1'b0, '0,     "T6 aliasing PC does not false-hit");
		update(PC_A2, TGT_A2, 1'b1);								// replaces A
		expect_lookup(PC_A2, 1'b1, TGT_A2, "T6 alias allocated, replaces original");
		expect_lookup(PC_A,  1'b0, '0,     "T6 original entry evicted");
		
		// T7: update for an evicted branch must not touch the entry that replaced it
		update(PC_A, TGT_A, 1'b0);									// miss + not-taken
		expect_lookup(PC_A2, 1'b1, TGT_A2, "T7 not-taken miss does not weaken alias entry");
		update(PC_A, TGT_A, 1'b1);									// evicts A2 again
		expect_lookup(PC_A,  1'b1, TGT_A,  "T7 A re-allocated");
		expect_lookup(PC_A2, 1'b0, '0,     "T7 A2 evicted");
		
		// T8: every index can hold a separate entry at the same time
		for (int i = 0; i < ENTRIES; i++)
			update(BASE_PC + 32'h2000 + 32'(4*i), 32'h02000000 + 32'(4*i), 1'b1);
		for (int i = 0; i < ENTRIES; i++)
			expect_lookup(BASE_PC + 32'h2000 + 32'(4*i), 1'b1, 32'h02000000 + 32'(4*i),
						  $sformatf("T8 index %0d holds its own entry", i));
		
		// T9: asynchronous reset clears the table
		expect_lookup(BASE_PC + 32'h2000, 1'b1, 32'h02000000, "T9 entry present before reset");
		@(negedge clk);
		rst = 1;
		for (int i = 0; i < ENTRIES; i++)
			expect_lookup(BASE_PC + 32'h2000 + 32'(4*i), 1'b0, 32'b0,
						  $sformatf("T9 index %0d reset", i));
		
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
