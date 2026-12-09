/*
 * Module: bht
 *
 * Branch History Table. 
 * 
 *
 * Counter encoding:
 * 2-bit 
 * Goes up with good prediction
 * Goes down with bad prediction
 *
 * 11 hard yes
 * 10 soft yes
 * 01 soft no
 * 00 hard no
 *
 *
 *
 * Inputs:
 * 1) clk, rst
 * 2) pc_i            (lookup key)
 * 3) update_en_i     (1 only for a real conditional branch resolving in X)
 * 4) update_pc_i     (PC of the resolving branch)
 * 5) update_taken_i  (update outcome)
 * 6) pred_hist_i	  (bhsr prediction for reading)
 * 7) update_hist_i	  (old bhsr prediction for writing, from pipeline in X)
 *
 * Outputs:
 * 1) pred_taken_o    (prediction for pc_i)
 *
 */

// Start of the hardware block named "bht"; the #( ... ) part lists settings (parameters)
module bht #(
  parameter int AWIDTH    = 32,            // Width of an address in bits (32 for RV32)
  parameter int ENTRIES   = 32,            // Number of counters in table (power of 2)
  parameter logic [1:0] RESET_VAL = 2'b01  // Starting value of every counter: 01 = weakly not taken
)(
  input  logic              		 clk,             // Clock: clocked logic updates on its rising edge
  input  logic              		 rst,             // Reset: when 1, every counter returns to RESET_VAL
  
  input  logic [AWIDTH-1:0] 		 pc_i,            // PC of the instruction for prediction
  input  logic [$clog2(ENTRIES)-1:0] pred_hist_i,	  // 0 for PC-only use
  output logic              		 pred_taken_o,    // Result of Prediction 1 = taken 0 = not taken
  
  input  logic              		 update_en_i,     // Write enable 
  input  logic [AWIDTH-1:0] 		 update_pc_i,     // PC of the branch that just resolved
  input  logic [$clog2(ENTRIES)-1:0] update_hist_i,	  // history snapshot from prediction, 0 for PC-only
  input  logic              		 update_taken_i   // Result of just resolved branch 1 = taken, 0 = not taken
);

  // Number of index bits needed to number all entries (32 entries -> 5 bits)
  localparam int IDXW = $clog2(ENTRIES);

  // ------------------------------------
  // Storage
  // ------------------------------------
  logic [1:0] ctr_q [ENTRIES];

  // ------------------------------------
  // Index 
  // ------------------------------------
  
  logic [IDXW-1:0] rd_idx;   // lookup index
  logic [IDXW-1:0] wr_idx;   // update index
  // Lookup index = PC bits [6:2] (skips bits [1:0], which are always 00 for 4-byte instructions)
  assign rd_idx = pc_i[IDXW+1:2] ^ pred_hist_i;
  // Update index = same slice of the resolving branch's PC
  assign wr_idx = update_pc_i[IDXW+1:2] ^ update_hist_i;

  // ------------------------------------
  // Prediction
  // ------------------------------------
  assign pred_taken_o = ctr_q[rd_idx][1];

  // ------------------------------------
  // Update
  // ------------------------------------
  logic [1:0] ctr_next;

  always_comb begin
    // Default: keep current val
    // This guarantees ctr_next is always assigned
    ctr_next = ctr_q[wr_idx];
    // Branch was taken, so move the counter toward "taken"
    if (update_taken_i) begin
      // Add 1 only if not already at maximum 11 
      if (ctr_q[wr_idx] != 2'b11) ctr_next = ctr_q[wr_idx] + 2'b01;
    // Branch was not taken so move toward not taken
    end else begin
      // Subtract 1 only if not already at minimum 00 
      if (ctr_q[wr_idx] != 2'b00) ctr_next = ctr_q[wr_idx] - 2'b01;
    end
  end

  // Timed code block runs at rising clock edge or rst high
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      // Loop over every entry and set it to the starting value
      for (int i = 0; i < ENTRIES; i++) ctr_q[i] <= RESET_VAL;
    // Not in reset, and the learn switch is on
    end else if (update_en_i) begin
      // Store the new counter value into only the one entry being updated
      ctr_q[wr_idx] <= ctr_next;
    end
  end

endmodule : bht  // End of module (the ": bht" label is optional, for readability)
