/*
 * Module: bht
 *
 * Description: Branch History Table. A direct-mapped array of 2-bit
 * saturating counters indexed by PC bits. No tags, no targets, no valid bits.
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
 * 5) update_taken_i  (actual outcome)
 *
 * Outputs:
 * 1) pred_taken_o    (prediction for pc_i)
 *
 */

// Start of the hardware block named "bht"; the #( ... ) part lists settings (parameters)
module bht #(
  parameter int AWIDTH    = 32,            // Width of an address in bits (32 for RV32)
  parameter int ENTRIES   = 32,            // Number of counters in the table (must be a power of 2)
  parameter logic [1:0] RESET_VAL = 2'b01  // Starting value of every counter: 01 = weakly not taken
)(
  input  logic              clk,             // Clock: clocked logic updates on its rising edge
  input  logic              rst,             // Reset: when 1, every counter returns to RESET_VAL
  // lookup (prediction)
  input  logic [AWIDTH-1:0] pc_i,            // PC of the instruction we want a prediction for
  output logic              pred_taken_o,    // Prediction result: 1 = taken, 0 = not taken
  // update (learning, from Execute)
  input  logic              update_en_i,     // "Learn now" switch: counters only change when this is 1
  input  logic [AWIDTH-1:0] update_pc_i,     // PC of the branch that just resolved
  input  logic              update_taken_i   // What that branch actually did: 1 = taken, 0 = not taken
);

  // Number of index bits needed to number all entries (32 entries -> 5 bits)
  localparam int IDXW = $clog2(ENTRIES);

  // ------------------------------------
  // Storage: ENTRIES x 2-bit counters
  // ------------------------------------
  // The table itself: ENTRIES separate 2-bit values (the _q suffix means "stored state")
  logic [1:0] ctr_q [ENTRIES];

  // ------------------------------------
  // Index = PC[IDXW+1:2] (low 2 bits are always 0)
  // ------------------------------------
  // Two wires holding entry numbers: one for the lookup, one for the update
  logic [IDXW-1:0] rd_idx, wr_idx;
  // Lookup index = PC bits [6:2] (skips bits [1:0], which are always 00 for 4-byte instructions)
  assign rd_idx = pc_i[IDXW+1:2];
  // Update index = same slice of the resolving branch's PC
  assign wr_idx = update_pc_i[IDXW+1:2];

  // ------------------------------------
  // Prediction: top bit of the counter
  // ------------------------------------
  // Read the counter at rd_idx and output its top bit (1x = taken, 0x = not taken)
  assign pred_taken_o = ctr_q[rd_idx][1];

  // ------------------------------------
  // Update: saturating +1 / -1
  // ------------------------------------
  // The value the counter WOULD get if we update it this cycle (computed, not yet stored)
  logic [1:0] ctr_next;

  // Combinational block: recomputed whenever any of its inputs change; no clock involved
  always_comb begin
    // Default: keep the current value (this also guarantees ctr_next is always assigned)
    ctr_next = ctr_q[wr_idx];
    // The branch was taken, so move the counter toward "taken"
    if (update_taken_i) begin
      // Add 1, but only if not already at the maximum 11 (saturate at the top)
      if (ctr_q[wr_idx] != 2'b11) ctr_next = ctr_q[wr_idx] + 2'b01;
    // The branch was not taken, so move the counter toward "not taken"
    end else begin
      // Subtract 1, but only if not already at the minimum 00 (saturate at the bottom)
      if (ctr_q[wr_idx] != 2'b00) ctr_next = ctr_q[wr_idx] - 2'b01;
    end
  end

  // Clocked block: runs on each rising clock edge, or immediately when rst goes high
  always_ff @(posedge clk or posedge rst) begin
    // Reset is active: initialize the whole table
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
