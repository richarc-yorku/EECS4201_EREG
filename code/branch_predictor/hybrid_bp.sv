module hybrid_bp #(
  parameter int AWIDTH  = 32,
  parameter int CORR_ENTRIES = 32,
  parameter int SIMP_ENTRIES = 32,
  parameter int CHSR_ENTRIES = 32
)(
  input  logic                       clk,
  input  logic                       rst,

  // Prediction (fetch)
  input  logic [AWIDTH-1:0]          	  fetch_pc_i,
  output logic                       	  pred_taken_o,     // final prediction
  output logic [$clog2(CORR_ENTRIES)-1:0] pred_hist_o,      // history snapshot to store
  output logic                       	  pred_corr_o,      // correlated prediction (testing)
  output logic                       	  pred_simp_o,      // simple prediction (testing)

  // Resolution (execute)
  input  logic                       	  resolve_en_i,     // real conditional branch
  input  logic [AWIDTH-1:0]          	  resolve_pc_i,
  input  logic                       	  resolve_taken_i,  // actual outcome
  input  logic [$clog2(CORR_ENTRIES)-1:0] resolve_hist_i,   // stored snapshot
  input  logic                       	  resolve_corr_i,   // stored correlated prediction
  input  logic                       	  resolve_simp_i    // stored simple prediction
);

  localparam int CORR_IDXW = $clog2(CORR_ENTRIES);

  // ---------------- Global history ----------------
  logic [CORR_IDXW-1:0] ghist;
  
  bhsr #(.N(CORR_IDXW)) u_bhsr (
    .clk            (clk),
    .rst            (rst),
    .update_en_i    (resolve_en_i),
    .update_taken_i (resolve_taken_i),
    .hist_o         (ghist)
  );

  // ---------------- Correlated predictor (PC ^ history) ----------------
  logic corr_now;
  bht #(.AWIDTH(AWIDTH), .ENTRIES(CORR_ENTRIES)) u_corr (
    .clk            (clk),
    .rst            (rst),
    .pc_i           (fetch_pc_i),
    .pred_hist_i    (ghist),
    .pred_taken_o   (corr_now),
    .update_en_i    (resolve_en_i),
    .update_pc_i    (resolve_pc_i),
    .update_hist_i  (resolve_hist_i),
    .update_taken_i (resolve_taken_i)
  );

  // ---------------- Simple predictor (PC only) ----------------
  logic simp_now;
  bht #(.AWIDTH(AWIDTH), .ENTRIES(SIMP_ENTRIES)) u_simp (
    .clk            (clk),
    .rst            (rst),
    .pc_i           (fetch_pc_i),
    .pred_hist_i    ('0),
    .pred_taken_o   (simp_now),
    .update_en_i    (resolve_en_i),
    .update_pc_i    (resolve_pc_i),
    .update_hist_i  ('0),
    .update_taken_i (resolve_taken_i)
  );

  // ---------------- Chooser (PC only) ----------------
  // Counter MSB = 1 means "use correlated". Starts at 01, so it favors simple.
  logic chsr_now;
  logic corr_ok, simp_ok;
  assign corr_ok = (resolve_corr_i == resolve_taken_i);
  assign simp_ok = (resolve_simp_i == resolve_taken_i);

  bht #(.AWIDTH(AWIDTH), .ENTRIES(CHSR_ENTRIES), .RESET_VAL(2'b01)) u_chsr (
    .clk            (clk),
    .rst            (rst),
    .pc_i           (fetch_pc_i),
    .pred_hist_i    ('0),
    .pred_taken_o   (chsr_now),
    // Train only when exactly one predictor was right.
    // Taken = correlated was right, so the counter moves toward correlated.
    .update_en_i    (resolve_en_i && (corr_ok ^ simp_ok)),
    .update_pc_i    (resolve_pc_i),
    .update_hist_i  ('0),
    .update_taken_i (corr_ok)
  );

  // ---------------- Outputs ----------------
  assign pred_corr_o     = corr_now;
  assign pred_simp_o     = simp_now;
  assign pred_taken_o    = chsr_now ? corr_now : simp_now;
  assign pred_hist_o     = ghist;

endmodule : hybrid_bp