/*
 * Module: bhsr (Branch History Shift Register)
 *
 * Holds the outcomes of the last N conditional branches
 * 
 *
 * Encoding: 1 = taken, 0 = not taken. 
 * Newest is bit Zero, oldest is bit N
 * If N is 5 and the past branches are (oldest to newest)
 * taken
 * not taken
 * taken
 * taken
 * taken
 * give hist_o = 5'b10111.
 *
 * Inputs:
 *   clk - clock
 *   rst - reset
 *   update_en -  update enable
 *   update_taken - update taken
 *
 * Outputs:
 *   hist_stor - history output storage
 *
 */

module bhsr #(
  parameter int N = 4                       // History length in branches (N >= 1)
)(
  input  logic         clk,                 // Clock Signal (updates on rising edge)
  input  logic         rst,                 // Reset: history returns to all zeros
  input  logic         update_en,         // "Shift now" switch
  input  logic         update_taken,      // Outcome to shift in (1 = taken)
  output logic [N-1:0] hist_o               // Stores the outcomes of the previous N conditional branches.
);

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      hist_stor <= '0;                                       // forget everything
    end else if (update_en) begin
      hist_stor <= (hist_stor << 1) | N'(update_taken);       // drop oldest, add newest in bit 0
    end
  end

endmodule : bhsr
