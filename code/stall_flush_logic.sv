/*
 * Module: stall_flush_logic
 *
 * Description: Stall and flush logic
 *
 * Inputs:
 * 1) hazard_i
 * 2) br_jump_i
 * Outputs:
 * 1) pc_en_o -- Signal to determine whether to stall fetch
 * 2) stall_o -- Signal to determine whether to stall pipeline
 * 3) flush_o -- Signal to determine whether to flush pipeline
 */


// Stall Logic Module
module stall_flush_logic (
   input logic hazard_i,
   input logic br_jump_i,
   output logic pc_en_o,
   output logic stall_o,
   output logic flush_o
);
	
	// flush wrong-fetched instructions on branch/jump
	assign flush_o = br_jump_i;
	
	// stalll pipeline when hazard
	assign stall_o = hazard_i && !br_jump_i;
	
	// enable fetch when no hazard or we just flushed
	assign pc_en_o = !stall_o;

endmodule: stall_flush_logic
