`timescale 1ns/1ps

`include "constants.svh"
`include "branch_logic_control.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd200000
`endif

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif

/*
 * Directed integration tests for branch_logic_control.
 *
 * Drives fetch and execute stimulus the way rv_core does, with one
 * instruction in flight at a time (fetch cycle, then execute cycle). Covers:
 *   - non-branch and JAL prediction, and JAL mispredict redirects
 *   - indirect JALR via the BTB, and bit-0 clearing of JALR targets
 *   - return prediction through the RAS (nested, empty, wrong target)
 *   - conditional branch learning: always taken, never taken, alternating
 *   - global history: no shift when not accepted, repair after mispredict
 *   - reset clears predictor state
 */
module branch_logic_control_tb;

	localparam int AWIDTH = 32;
	localparam int DWIDTH = 32;
	localparam int BHT   = 512;
	localparam int HL    = $clog2(BHT);
	localparam int BTB_SETS = 8;

	logic clk = 0;
	logic rst = 1;
	always #1 clk = ~clk;

	/*
	 * DUT
	 */
	logic [AWIDTH-1:0] fetch_PC = '0;
	logic [DWIDTH-1:0] fetch_instruct = `NOP;
	logic              fetch_accept = 1'b0;
	logic              predict_taken;
	logic [AWIDTH-1:0] prediction_target;
	logic [HL-1:0]     fetch_ghist;
	logic [HL-1:0]     fetch_lhist;
	logic              fetch_pred_local;
	logic              fetch_pred_global;

	logic [AWIDTH-1:0] execute_PC = '0;
	logic [6:0]        execute_opcode = '0;
	logic [2:0]        executeFunct3 = '0;
	logic [4:0]        execute_RD = '0;
	logic [4:0]        execute_RS1 = '0;
	logic [DWIDTH-1:0] execute_op1 = '0;
	logic [DWIDTH-1:0] execute_op2 = '0;
	logic [AWIDTH-1:0] execute_target = '0;
	logic              execute_predict_taken = 1'b0;
	logic [AWIDTH-1:0] executeprediction_target = '0;
	logic [HL-1:0]     execute_ghist = '0;
	logic [HL-1:0]     execute_lhist = '0;
	logic              execute_pred_local = 1'b0;
	logic              execute_pred_global = 1'b0;

	logic              redirect;
	logic [AWIDTH-1:0] redirect_target;

	branch_logic_control #(
		.AWIDTH       (AWIDTH),
		.DWIDTH       (DWIDTH),
		.BHT_ENTRIES  (BHT),
		.LHT_ENTRIES  (32),
		.BTB_SETS     (BTB_SETS),
		.BTB_WAYS     (8),
		.RAS_ENTRIES  (64)
	) dut (
		.clk                    (clk),
		.rst                    (rst),
		.fetch_PC               (fetch_PC),
		.fetch_instruct         (fetch_instruct),
		.fetch_accept           (fetch_accept),
		.predict_taken          (predict_taken),
		.prediction_target      (prediction_target),
		.fetch_ghist            (fetch_ghist),
		.fetch_lhist            (fetch_lhist),
		.fetch_pred_local       (fetch_pred_local),
		.fetch_pred_global      (fetch_pred_global),
		.execute_PC             (execute_PC),
		.execute_opcode         (execute_opcode),
		.executeFunct3          (executeFunct3),
		.execute_RD             (execute_RD),
		.execute_RS1            (execute_RS1),
		.execute_op1            (execute_op1),
		.execute_op2            (execute_op2),
		.execute_target         (execute_target),
		.execute_predict_taken  (execute_predict_taken),
		.executeprediction_target(executeprediction_target),
		.execute_ghist          (execute_ghist),
		.execute_lhist          (execute_lhist),
		.execute_pred_local     (execute_pred_local),
		.execute_pred_global    (execute_pred_global),
		.redirect               (redirect),
		.redirect_target        (redirect_target)
	);

	// ------------------------------------------------------------------------
	// Instruction encoders
	// ------------------------------------------------------------------------
	function automatic logic [31:0] enc_b(input logic [2:0] f3, input logic [4:0] rs1,
	                                      input logic [4:0] rs2, input int imm);
		logic [12:0] i;
		i = imm[12:0];
		return {i[12], i[10:5], rs2, rs1, f3, i[4:1], i[11], `B_TYPE};
	endfunction

	function automatic logic [31:0] enc_j(input logic [4:0] rd, input int imm);
		logic [20:0] i;
		i = imm[20:0];
		return {i[20], i[10:1], i[11], i[19:12], rd, `J_TYPE};
	endfunction

	function automatic logic [31:0] enc_jalr(input logic [4:0] rd, input logic [4:0] rs1,
	                                         input int imm);
		logic [11:0] i;
		i = imm[11:0];
		return {i, rs1, 3'b000, rd, `I_TYPE_JALR};
	endfunction

	// Reference branch decision
	function automatic logic branch_taken(input logic [2:0] f3, input logic [31:0] a,
	                                      input logic [31:0] b);
		case (f3)
			`F3_BEQ:  return (a == b);
			`F3_BNE:  return (a != b);
			`F3_BLT:  return ($signed(a) <  $signed(b));
			`F3_BGE:  return ($signed(a) >= $signed(b));
			`F3_BLTU: return (a <  b);
			`F3_BGEU: return (a >= b);
			default:  return 1'b0;
		endcase
	endfunction

	// Redirect expected from the execute-stage rule
	function automatic logic exp_redirect(input logic pred, input logic [31:0] pred_tgt,
	                                      input logic actual, input logic [31:0] tgt);
		return (pred != actual) || (actual && pred && (pred_tgt != tgt));
	endfunction

	// ------------------------------------------------------------------------
	// Driver tasks: one instruction in flight at a time
	// ------------------------------------------------------------------------
	logic        f_pred, f_pl, f_pg;
	logic [31:0] f_tgt;
	logic [HL-1:0] f_gh, f_lh;
	logic        x_redirect;
	logic [31:0] x_rtarget;

	int errors = 0;
	int checks = 0;

	task automatic chk1(input logic got, input logic exp, input string name);
		checks++;
		if (got !== exp) begin
			errors++;
			$display("[FAIL] %s (got %b, expected %b)", name, got, exp);
		end
	endtask

	task automatic chk32(input logic [31:0] got, input logic [31:0] exp, input string name);
		checks++;
		if (got !== exp) begin
			errors++;
			$display("[FAIL] %s (got %h, expected %h)", name, got, exp);
		end
	endtask

	task automatic chkh(input logic [HL-1:0] got, input logic [HL-1:0] exp, input string name);
		checks++;
		if (got !== exp) begin
			errors++;
			$display("[FAIL] %s (got %b, expected %b)", name, got, exp);
		end
	endtask

	task automatic exec_idle();
		execute_opcode = '0;
		execute_predict_taken = 1'b0;
		execute_ghist = '0;
		execute_lhist = '0;
		execute_pred_local = 1'b0;
		execute_pred_global = 1'b0;
	endtask

	// Fetch cycle:
	task automatic do_fetch(input logic [31:0] pc, input logic [31:0] insn, input logic accept);
		@(negedge clk);
		exec_idle();
		fetch_PC = pc;
		fetch_instruct = insn;
		fetch_accept = accept;
		#0.4;
		f_pred = predict_taken;
		f_tgt  = prediction_target;
		f_gh   = fetch_ghist;
		f_lh   = fetch_lhist;
		f_pl   = fetch_pred_local;
		f_pg   = fetch_pred_global;
		@(posedge clk);
		@(negedge clk);
		fetch_accept = 1'b0;
	endtask

	// Execute cycle:
	task automatic do_exec(input logic [31:0] pc, input logic [6:0] op, input logic [2:0] f3,
	                       input logic [4:0] rd, input logic [4:0] rs1,
	                       input logic [31:0] a, input logic [31:0] b, input logic [31:0] tgt,
	                       input logic pred, input logic [31:0] pred_tgt,
	                       input logic [HL-1:0] gh, input logic [HL-1:0] lh,
	                       input logic pl, input logic pg);
		@(negedge clk);
		fetch_accept = 1'b0;
		execute_PC = pc;
		execute_opcode = op;
		executeFunct3 = f3;
		execute_RD = rd;
		execute_RS1 = rs1;
		execute_op1 = a;
		execute_op2 = b;
		execute_target = tgt;
		execute_predict_taken = pred;
		executeprediction_target = pred_tgt;
		execute_ghist = gh;
		execute_lhist = lh;
		execute_pred_local = pl;
		execute_pred_global = pg;
		#0.4;
		x_redirect = redirect;
		x_rtarget  = redirect_target;
		@(posedge clk);
		@(negedge clk);
		exec_idle();
	endtask

	// Shortcut: execute the instruction that was just fetched (f_* values)
	task automatic exec_last(input logic [31:0] pc, input logic [6:0] op, input logic [2:0] f3,
	                         input logic [4:0] rd, input logic [4:0] rs1,
	                         input logic [31:0] a, input logic [31:0] b, input logic [31:0] tgt);
		do_exec(pc, op, f3, rd, rs1, a, b, tgt, f_pred, f_tgt, f_gh, f_lh, f_pl, f_pg);
	endtask

	// Full conditional-branch round trip at PC pc, target pc+16, fixed registers.
	// Records the mispredict flag
	logic run_mis;
	task automatic run_branch(input logic [31:0] pc, input logic [2:0] f3,
	                          input logic [31:0] a, input logic [31:0] b);
		logic taken;
		logic [31:0] tgt;
		tgt = pc + 32'd16;
		do_fetch(pc, enc_b(f3, 5'd1, 5'd2, 16), 1'b1);
		taken = branch_taken(f3, a, b);
		exec_last(pc, `B_TYPE, f3, 5'd0, 5'd1, a, b, tgt);
		run_mis = x_redirect;
		chk1(x_redirect, exp_redirect(f_pred, f_tgt, taken, tgt), $sformatf("branch @%h redirect", pc));
		if (x_redirect && taken)
			chk32(x_rtarget, tgt, $sformatf("branch @%h redirect target", pc));
	endtask

	task automatic do_reset();
		@(negedge clk);
		rst = 1'b1;
		repeat (`RESET_CYCLES) @(posedge clk);
		@(negedge clk);
		rst = 1'b0;
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	logic mis [0:199];
	int k;
	logic [8:0] snap_gh;

	initial begin
		do_reset();

		// S1: after reset, a non-branch predicts nothing and history is empty
		do_fetch(32'h0100_0000, `NOP, 1'b1);
		chk1(f_pred, 1'b0, "S1 NOP not predicted taken");
		chk32(f_tgt, 32'h0100_0004, "S1 NOP next PC is pc+4");
		chkh(f_gh, '0, "S1 global history zero after reset");
		chkh(f_lh, '0, "S1 local history zero after reset");

		// S2: a non-branch in Execute never redirects, even with a wrong prediction
		do_fetch(32'h0100_0004, `NOP, 1'b1);
		exec_last(32'h0100_0004, 7'b0010011, 3'b000, 5'd5, 5'd0, 32'h1, 32'h2, 32'h0200_0000);
		chk1(x_redirect, 1'b0, "S2 ADDI in execute does not redirect");
		chkh(fetch_ghist, '0, "S2 non-branch did not shift global history");

		// S3: forward JAL predicted taken via its immediate; no history shift
		do_fetch(32'h0000_1000, enc_j(5'd0, 32'h100), 1'b1);
		chk1(f_pred, 1'b1, "S3 JAL predicted taken");
		chk32(f_tgt, 32'h0000_1100, "S3 JAL target = pc + imm");
		chkh(fetch_ghist, '0, "S3 JAL fetch did not shift history");
		exec_last(32'h0000_1000, `J_TYPE, 3'b000, 5'd0, 5'd0, 32'h0, 32'h0, 32'h0000_1100);
		chk1(x_redirect, 1'b0, "S3 correct JAL prediction: no redirect");

		// S3b: backward JAL with negative immediate (-8)
		do_fetch(32'h0000_2000, enc_j(5'd0, -8), 1'b1);
		chk32(f_tgt, 32'h0000_1FF8, "S3b JAL negative offset target");
		exec_last(32'h0000_2000, `J_TYPE, 3'b000, 5'd0, 5'd0, 32'h0, 32'h0, 32'h0000_1FF8);
		chk1(x_redirect, 1'b0, "S3b correct backward JAL: no redirect");

		// S3c: JAL with a wrong predicted target redirects to the real target
		exec_last(32'h0000_1000, `J_TYPE, 3'b000, 5'd0, 5'd0, 32'h0, 32'h0, 32'h0000_1100);
		do_exec(32'h0000_1000, `J_TYPE, 3'b000, 5'd0, 5'd0, 32'h0, 32'h0, 32'h0000_1100,
		        1'b1, 32'h0000_1234, '0, '0, 1'b0, 1'b0);
		chk1(x_redirect, 1'b1, "S3c JAL mispredicted target redirects");
		chk32(x_rtarget, 32'h0000_1100, "S3c redirect goes to actual target");

		// S4: indirect JALR (rs1 = x6, not a return hint register) uses the BTB
		do_fetch(32'h0000_4000, enc_jalr(5'd0, 5'd6, 0), 1'b1);
		chk1(f_pred, 1'b0, "S4 indirect jump misses BTB: not predicted");
		chk32(f_tgt, 32'h0000_4004, "S4 miss falls through to pc+4");
		// Target has bit 0 set; the ISA requires it to be cleared
		do_exec(32'h0000_4000, `I_TYPE_JALR, 3'b000, 5'd0, 5'd6, 32'h0, 32'h0,
		        32'h0000_4801, 1'b0, 32'h0000_4004, f_gh, f_lh, f_pl, f_pg);
		chk1(x_redirect, 1'b1, "S4 mispredicted indirect jump redirects");
		chk32(x_rtarget, 32'h0000_4800, "S4 redirect target has bit 0 cleared");
		do_fetch(32'h0000_4000, enc_jalr(5'd0, 5'd6, 0), 1'b1);
		chk1(f_pred, 1'b1, "S4 BTB now predicts indirect jump");
		chk32(f_tgt, 32'h0000_4800, "S4 BTB target stored with bit 0 cleared");
		do_exec(32'h0000_4000, `I_TYPE_JALR, 3'b000, 5'd0, 5'd6, 32'h0, 32'h0,
		        32'h0000_4800, 1'b1, 32'h0000_4800, f_gh, f_lh, f_pl, f_pg);
		chk1(x_redirect, 1'b0, "S4 correct BTB prediction: no redirect");

		// S5: calls and returns through the RAS
		// Call at 0x3000 pushes 0x3004
		do_fetch(32'h0000_3000, enc_j(5'd1, 32'h40), 1'b1);
		exec_last(32'h0000_3000, `J_TYPE, 3'b000, 5'd1, 5'd0, 32'h0, 32'h0, 32'h0000_3040);
		// Return at 0x3100 predicts 0x3004 from the stack
		do_fetch(32'h0000_3100, enc_jalr(5'd0, 5'd1, 0), 1'b1);
		chk1(f_pred, 1'b1, "S5 return predicted taken from RAS");
		chk32(f_tgt, 32'h0000_3004, "S5 return target from RAS");
		do_exec(32'h0000_3100, `I_TYPE_JALR, 3'b000, 5'd0, 5'd1, 32'h0, 32'h0,
		        32'h0000_3004, 1'b1, 32'h0000_3004, f_gh, f_lh, f_pl, f_pg);
		chk1(x_redirect, 1'b0, "S5 correct return: no redirect");

		// S5b: stack is empty again, and a BTB-less return falls through
		do_fetch(32'h0000_3200, enc_jalr(5'd0, 5'd1, 0), 1'b1);
		chk1(f_pred, 1'b0, "S5b empty RAS and no BTB entry: return not predicted");
		chk32(f_tgt, 32'h0000_3204, "S5b fall-through target");

		// S5c: nested calls return in LIFO order
		do_fetch(32'h0000_3300, enc_j(5'd1, 32'h100), 1'b1);
		exec_last(32'h0000_3300, `J_TYPE, 3'b000, 5'd1, 5'd0, 32'h0, 32'h0, 32'h0000_3400);   // push 0x3304
		do_fetch(32'h0000_3400, enc_j(5'd1, 32'h100), 1'b1);
		exec_last(32'h0000_3400, `J_TYPE, 3'b000, 5'd1, 5'd0, 32'h0, 32'h0, 32'h0000_3500);   // push 0x3404
		do_fetch(32'h0000_3500, enc_jalr(5'd0, 5'd1, 0), 1'b1);
		chk32(f_tgt, 32'h0000_3404, "S5c inner return predicts inner call's return address");
		exec_last(32'h0000_3500, `I_TYPE_JALR, 3'b000, 5'd0, 5'd1, 32'h0, 32'h0, 32'h0000_3404);
		do_fetch(32'h0000_3600, enc_jalr(5'd0, 5'd1, 0), 1'b1);
		chk32(f_tgt, 32'h0000_3304, "S5c outer return predicts outer call's return address");
		exec_last(32'h0000_3600, `I_TYPE_JALR, 3'b000, 5'd0, 5'd1, 32'h0, 32'h0, 32'h0000_3304);

		// S5d: a return to the wrong address is caught at execute
		do_fetch(32'h0000_3700, enc_j(5'd1, 32'h40), 1'b1);
		exec_last(32'h0000_3700, `J_TYPE, 3'b000, 5'd1, 5'd0, 32'h0, 32'h0, 32'h0000_3740);   // push 0x3704
		do_fetch(32'h0000_3800, enc_jalr(5'd0, 5'd1, 0), 1'b1);
		do_exec(32'h0000_3800, `I_TYPE_JALR, 3'b000, 5'd0, 5'd1, 32'h0, 32'h0,
		        32'h0000_5000, f_pred, f_tgt, f_gh, f_lh, f_pl, f_pg);
		chk1(x_redirect, 1'b1, "S5d return to wrong address redirects");
		chk32(x_rtarget, 32'h0000_5000, "S5d redirect to actual return address");

		// S6: a conditional branch that is never taken is never predicted taken.
		// PCs in S6/S8 are chosen so their LHT slots (pc[6:2]) differ from S7/S10's.
		begin
			int bad;
			bad = 0;
			for (k = 0; k < 30; k++) begin
				run_branch(32'h0000_5204, `F3_BEQ, 32'd7, 32'd8);   // 7 != 8: not taken
				if (f_pred) bad++;
				if (run_mis) bad++;
			end
			chk1(bad != 0, 1'b0, "S6 never-taken branch: never predicted taken, no redirect");
		end

		// S7: an always-taken branch is learned; the last iterations are clean
		for (k = 0; k < 30; k++) begin
			run_branch(32'h0000_5100, `F3_BEQ, 32'd7, 32'd7);   // 7 == 7: taken
			mis[k] = run_mis;
		end
		begin
			int late;
			late = 0;
			for (k = 20; k < 30; k++) late += mis[k];
			chk1(late != 0, 1'b0, "S7 always-taken branch: no mispredicts in last 10 iterations");
		end
		// S7b: a PC that aliases the learned branch (same LPT/GPT/CPT indices and
		// same BTB set, differing only in tag bits) must NOT be predicted taken
		// without a BTB hit. Fetches here do not shift history, so the indices
		// seen match the ones the trained branch just used.
		do_fetch(32'h0000_5100, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b0);
		chk1(f_pred, 1'b1, "S7 learned branch predicted taken");
		chk32(f_tgt, 32'h0000_5110, "S7 learned branch target from BTB");
		do_fetch(32'h0000_5900, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b0);
		chk1(dut.bht_guess, 1'b1, "S7b precondition: direction tables say taken for aliased PC");
		chk1(f_pred, 1'b0, "S7b aliased PC without BTB entry is not predicted taken");
		chk32(f_tgt, 32'h0000_5904, "S7b aliased PC falls through");
		// Re-fetch the learned branch with history shifting, as the pipeline does
		do_fetch(32'h0000_5100, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b1);

		// S8: an alternating branch is learned through local history
		for (k = 0; k < 60; k++) begin
			run_branch(32'h0000_5308, `F3_BEQ, (k % 2 == 0) ? 32'd7 : 32'd8, 32'd7);
			mis[k] = run_mis;
		end
		begin
			int late;
			late = 0;
			for (k = 40; k < 60; k++) late += mis[k];
			chk1(late != 0, 1'b0, "S8 alternating branch: no mispredicts in last 20 iterations");
		end

		// S9: global history is not shifted when the fetch is not accepted (stall/flush)
		do_fetch(32'h0000_5400, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b0);
		snap_gh = fetch_ghist;
		do_fetch(32'h0000_5404, `NOP, 1'b1);
		chkh(fetch_ghist, snap_gh[HL-1:0], "S9 unaccepted branch leaves history unchanged");

		// S10: after a mispredict, history is repaired to {snapshot, actual outcome}.
		// Yhe branch is trained (always taken) until it is predicted taken
		begin : s10
			int n;
			n = 0;
			do_fetch(32'h0000_5100, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b0);
			while (!f_pred && n < 64) begin
				run_branch(32'h0000_5100, `F3_BEQ, 32'd7, 32'd7);
				n++;
				do_fetch(32'h0000_5100, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b0);
			end
			chk1(f_pred, 1'b1, "S10 precondition: branch predicted taken after retraining");
			// Fetch with history shifting, as the pipeline does; this is the snapshot
			do_fetch(32'h0000_5100, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b1);
			chk1(f_pred, 1'b1, "S10 predicted taken on the accepted fetch");
			snap_gh = f_gh;
			exec_last(32'h0000_5100, `B_TYPE, `F3_BEQ, 5'd0, 5'd1, 32'd1, 32'd2, 32'h0000_5110);
			chk1(x_redirect, 1'b1, "S10 not-taken outcome mispredicts a taken prediction");
			chk32(x_rtarget, 32'h0000_5104, "S10 redirect goes to fall-through");
		   do_fetch(32'h0000_5104, `NOP, 1'b1);
			chkh(fetch_ghist, {snap_gh[HL-2:0], 1'b0}, "S10 history repaired to {snapshot, actual=0}");
		end

		// S11: reset clears the predictor (BTB, counters, histories)
		do_reset();
		do_fetch(32'h0000_5100, enc_b(`F3_BEQ, 5'd1, 5'd2, 16), 1'b1);
		chk1(f_pred, 1'b0, "S11 reset: trained branch no longer predicted taken");
		chk32(f_tgt, 32'h0000_5104, "S11 reset: BTB empty, next PC is pc+4");
		chkh(f_gh, '0, "S11 reset: global history cleared");

		// S12: a JAL executed as taken must not allocate a BTB entry.
		// Only JALR and taken conditionals should write the BTB.
		begin
			logic [31:0] jal_pc;
			int set_idx;
			logic found;
			jal_pc  = 32'h0000_6000;
			set_idx = int'((jal_pc >> 2) % BTB_SETS);
			do_fetch(jal_pc, enc_j(5'd0, 32'h40), 1'b1);
			exec_last(jal_pc, `J_TYPE, 3'b000, 5'd0, 5'd0, 32'h0, 32'h0, jal_pc + 32'h40);
			found = 1'b0;
			for (int w = 0; w < 8; w++)
				if (dut.targetBuffer.mem[set_idx][w].valid) found = 1'b1;
			chk1(found, 1'b0, "S12 executed JAL does not allocate a BTB entry");
		end

		// ---------------- summary ----------------
		$display("=========================================");
		$display("BLC testbench: %0d checks, %0d errors", checks, errors);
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
		$dumpfile("branch_logic_control_tb.vcd");
		$dumpvars(0, branch_logic_control_tb);
		$system("date");
	end

endmodule : branch_logic_control_tb
