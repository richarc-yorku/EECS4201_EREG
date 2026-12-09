/*
 * Module: bp_frontend
 *
 * Description: Fetch-stage branch prediction. Combines the BTB
 * with the hybrid direction predictor (taken or not)
 */

module bp_frontend #(
  parameter int AWIDTH       = 32,
  parameter int CORR_ENTRIES = 32,
  parameter int SIMP_ENTRIES = 32,
  parameter int CHSR_ENTRIES = 32,
  parameter int BTB_ENTRIES  = 64,
  parameter int BTB_SETS     = 16,
  parameter int BTB_WAYS     = 4
)(
  input  logic                            clk,
  input  logic                            rst,

  // Prediction (fetch)
  input  logic [AWIDTH-1:0]               fetch_pc_i,
  output logic [AWIDTH-1:0]               next_pc_o,        // next fetch address
  output logic                            pred_taken_o,     // predicted taken (BTB hit AND direction taken)
  output logic                            btb_hit_o,
  output logic [$clog2(CORR_ENTRIES)-1:0] pred_hist_o,      // history snapshot to store with the branch
  output logic                            pred_corr_o,
  output logic                            pred_simp_o,

  // Resolution (execute)
  input  logic                            resolve_en_i,     // real conditional branch
  input  logic [AWIDTH-1:0]               resolve_pc_i,
  input  logic [AWIDTH-1:0]               resolve_target_i, // actual branch target
  input  logic                            resolve_taken_i,  // actual outcome
  input  logic [$clog2(CORR_ENTRIES)-1:0] resolve_hist_i,   // stored snapshot
  input  logic                            resolve_corr_i,   // stored correlated prediction
  input  logic                            resolve_simp_i    // stored simple prediction
);

  // ---------------- Branch Target Buffer ----------------
  logic                btb_hit;
  logic [AWIDTH-1:0]   btb_target;

  btb #(
    .AWIDTH  	(AWIDTH),
    .ENTRIES 	(BTB_ENTRIES),
    .SETS    	(BTB_SETS),
    .WAYS    	(BTB_WAYS)
  ) u_btb (
    .clk        (clk),
    .rst        (rst),
    .f_pc       (fetch_pc_i),
    .x_pc       (resolve_pc_i),
    .x_brtarget (resolve_target_i),
    .x_brtaken  (resolve_en_i && resolve_taken_i), // does not have an enable gate to prevent bad writes
    .f_hit      (btb_hit),
    .f_target   (btb_target)
  );

  // ---------------- Direction predictor ----------------
  logic dir_taken;

  hybrid_bp #(
    .AWIDTH       	(AWIDTH),
    .CORR_ENTRIES 	(CORR_ENTRIES),
    .SIMP_ENTRIES 	(SIMP_ENTRIES),
    .CHSR_ENTRIES 	(CHSR_ENTRIES)
  ) u_bp (
    .clk            (clk),
    .rst            (rst),
    .fetch_pc_i     (fetch_pc_i),
    .pred_taken_o   (dir_taken),
    .pred_hist_o    (pred_hist_o),
    .pred_corr_o    (pred_corr_o),
    .pred_simp_o    (pred_simp_o),
    .resolve_en_i   (resolve_en_i),
    .resolve_pc_i   (resolve_pc_i),
    .resolve_taken_i(resolve_taken_i),
    .resolve_hist_i (resolve_hist_i),
    .resolve_corr_i (resolve_corr_i),
    .resolve_simp_i (resolve_simp_i)
  );

  // ---------------- Combinatorial ----------------
  assign btb_hit_o    = btb_hit;
  assign pred_taken_o = btb_hit && dir_taken;
  assign next_pc_o    = pred_taken_o ? btb_target : (fetch_pc_i + AWIDTH'(4));

endmodule : bp_frontend