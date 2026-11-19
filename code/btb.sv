/*
 * Module: btb
 *
 * Description: Direct-mapped branch target buffer. Predicts taken branches
 * and jumps (branch, jal, jalr) and their targets from the fetch PC.
 *
 * Policy:
 *  - An entry that hits always predicts TAKEN. Not-taken branches are
 *    not recorded.
 *  - Each entry has one hysteresis bit ("strong"):
 *      miss + taken       : allocate entry, strong = 0
 *      hit  + taken       : strengthen entry, strong = 1, refresh target (jalr)
 *      hit  + not taken   : weaken entry, strong ? strong = 0 : invalidate entry
 *      miss + not taken   : no change
 *  - Full tags and a valid bit per entry.
 *
 * Inputs:
 * 1) clk
 * 2) rst
 * 3) f_pc (key for lookup)	(F)
 * 4) x_pc (key for update)	(X)
 * 5) x_brtarget (value)	(X)
 * 6) x_brtaken (X outcome)	(X)
 *
 * Outputs:
 * 1) f_pred_taken			(F)
 * 2) f_pred_target			(F)
 * 
 * Notes:
 *  - x_brtaken = 0 on a non-branch or a bubble is harmless as long as
 *    x_pc cannot match a stored branch PC (full tags, and bubbles must
 *    not carry the PC of a real branch).
 *  - TODO: test hysteresis.
 *			testbench.
 *			integrate into rv_core.
 */
 
 `include "constants.svh"
 
 module btb #(
  parameter int AWIDTH = 32,
  parameter int ENTRIES = 16
)(
  input logic 				  clk,
  input logic 				  rst,
  input logic 	[AWIDTH-1:0]  f_pc,
  input logic 	[AWIDTH-1:0]  x_pc,
  input logic   [AWIDTH-1:0]  x_brtarget,
  input logic 				  x_brtaken,
  output logic 				  f_pred_taken,
  output logic 	[AWIDTH-1:0]  f_pred_target
);

  localparam int IDXW = $clog2(ENTRIES);
  localparam int TAGW = AWIDTH - IDXW - 2;	// Direct address means IDXW is implied
											// low 2 PC bits are always 0
  
  // ------------------------------------
  // Storage
  // ------------------------------------
  logic [ENTRIES-1:0]	valid_q;
  logic [ENTRIES-1:0]	strong_q;
  logic	[TAGW-1:0]		tag_q		[ENTRIES];
  logic [AWIDTH-1:0]	target_q	[ENTRIES];
  
  // ------------------------------------
  // Fetch Lookup
  // ------------------------------------
  logic [IDXW-1:0]	f_idx;
  logic	[TAGW-1:0]	f_tag;
  logic				f_hit;
  
  assign f_idx = f_pc[IDXW+1:2];
  assign f_tag = f_pc[AWIDTH-1:IDXW+2];
  assign f_hit = valid_q[f_idx] && (tag_q[f_idx] == f_tag);
  
  assign f_pred_taken  = f_hit;
  assign f_pred_target = f_hit ? target_q[f_idx] : '0;
  
  // ------------------------------------
  // Execute Lookup (Combinatorial)
  // ------------------------------------
  logic [IDXW-1:0]	x_idx;
  logic	[TAGW-1:0]	x_tag;
  logic				x_hit;
  
  assign x_idx = x_pc[IDXW+1:2];
  assign x_tag = x_pc[AWIDTH-1:IDXW+2];
  assign x_hit = valid_q[x_idx] && (tag_q[x_idx] == x_tag);
  
  wire do_alloc	  =  x_brtaken && !x_hit;
  wire do_refresh =  x_brtaken &&  x_hit;
  wire do_weaken  = !x_brtaken &&  x_hit;
  
  // ------------------------------------
  // Update (clocked)
  // ------------------------------------
  always_ff @(posedge clk or posedge rst) begin
	if (rst) begin
	  valid_q	<= '0;
	  strong_q	<= '0;
	end else begin
	  if (do_alloc) begin
		valid_q[x_idx]  <= 1'b1;
		strong_q[x_idx] <= 1'b0;
		tag_q[x_idx]	<= x_tag;
		target_q[x_idx] <= x_brtarget;
	  end else if (do_refresh) begin
		strong_q[x_idx] <= 1'b1;
		target_q[x_idx] <= x_brtarget;
	  end else if (do_weaken) begin
		if (strong_q[x_idx])  strong_q[x_idx] <= 0;
		else 				  valid_q[x_idx]  <= 0;
	  end
	end
  end

endmodule : btb