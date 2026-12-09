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
 * clk - clock
 * rst - reset
 * pc_input - program counter input
 * update_ena - update enable
 * update_pc_input - update program counter input
 * update_tak - update taken
 *
 * Outputs:
 * pred_taken_out - Prediction Taken Output  
 *
 */


module bht #(
  parameter int AWIDTH    = 32,            // Adress width (32)
  parameter int ENTRIES   = 32,            // Number of Entries in the table 
  parameter logic [1:0] RESET_VAL = 2'b01  // Default counter value (01 = weakly not taken) (counter resets to this)
)(
  input  logic              clk,             // Clock controls when the counters are updated (rising edge)
  input  logic              rst,             // Resets every counter in the BHT to RESET_VAL (currently 01).
  
  input  logic [AWIDTH-1:0] pc_input,            // PC of the instruction for prediction
  output logic              pred_taken_out,    // Prediction taken output (result) 1 = taken 0 = not taken
  
  input  logic              update_ena,     // Write enable 
  input  logic [AWIDTH-1:0] update_pc_input,     // PC of the branch that just resolved
  input  logic              update_tak   // Result of just resolved branch 1 = taken, 0 = not taken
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
  assign rd_idx = pc_input[IDXW+1:2];
  // Update index = same slice of the resolving branch's PC
  assign wr_idx = update_pc_input[IDXW+1:2];

  // ------------------------------------
  // Prediction
  // ------------------------------------
  assign pred_taken_out = ctr_q[rd_idx][1];

  // ------------------------------------
  // Update
  // ------------------------------------
  logic [1:0] ctr_next;

  always_comb begin
    // Default: keep current val
    // This guarantees ctr_next is always assigned
    ctr_next = ctr_q[wr_idx];
    // Branch was taken, so move the counter toward "taken"
    if (update_tak) begin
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
    end else if (update_tak) begin
      // Store the new counter value into only the one entry being updated
      ctr_q[wr_idx] <= ctr_next;
    end
  end

endmodule : bht  // End of module (the ": bht" label is optional, for readability)
