/*
 * Module: bhsr
 *
 * Description: Branch History Shift Register. Holds the outcomes of the last
 * N conditional branches, shared by ALL branches (global history).
 *
 * Encoding: 1 = taken, 0 = not taken. The NEWEST outcome is bit 0, the oldest
 * is bit N-1. Example (N = 4): outcomes taken, not taken, taken, taken
 * (oldest to newest) give hist_o = 4'b1011.
 *
 * Inputs:
 * 1) clk, rst
 * 2) update_en_i     (1 only for a real conditional branch resolving in X;
 *                     stall / flush bubbles must NOT shift the register)
 * 3) update_taken_i  (actual outcome of that branch)
 *
 * Outputs:
 * 1) hist_o          (the current history)
 *
 * Notes:
 *  - N must be >= 1 (not checked here; corr.sv checks it for the core).
 *  - Updated at RESOLUTION (Execute), so it only ever holds real, in-order
 *    outcomes. A mispredict therefore needs no repair of this register.
 *  - Reset value is all zeros (history of "not taken").
 */

module bhsr #(
  parameter int N = 4                       // History length in branches (N >= 1)
)(
  input  logic         clk,                 // Clock
  input  logic         rst,                 // Reset: history returns to all zeros
  input  logic         update_en_i,         // "Shift now" switch
  input  logic         update_taken_i,      // Outcome to shift in (1 = taken)
  output logic [N-1:0] hist_o               // Current history, newest outcome in bit 0
);

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      hist_o <= '0;                                       // forget everything
    end else if (update_en_i) begin
      hist_o <= (hist_o << 1) | N'(update_taken_i);       // drop oldest, add newest in bit 0
    end
  end

endmodule : bhsr
