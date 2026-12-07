/*
 * Module: ras
 *
 * Description: Return address stack for jump instructions, circular
 *				stack with oldest values overwritten.
 *
 * Inputs:
 * 1) clk
 * 2) rst
 * 3) f_pc (for pc+4)	(F)
 * 4) f_push			(F)
 * 5) f_pop 			(F)
 *
 * Outputs:
 * 1) f_target			(F)
 * 2) f_valid (flag bit)(F)
 * 
 * Notes: 
 *  - mispredicted branches + jump explode the stack
 *	- TODO: integrate into rv_core.
 *
 */
 
`include "constants.svh"
 
module ras #(
	parameter	AWIDTH  = 32,
	parameter	ENTRIES = 64
)(
	input logic 			  clk,
	input logic 			  rst,
	input logic	 [AWIDTH-1:0] f_pc,
	input logic 			  f_push,
	input logic				  f_pop,
	output logic [AWIDTH-1:0] f_target,
	output logic			  f_valid
);

	localparam PTR_W = $clog2(ENTRIES);
	
	initial begin
		assert (2**PTR_W == ENTRIES)	  else $fatal(0, "RAS: ENTRIES must be a power of 2");
	end

	// ------------------------------------
	// Storage
	// ------------------------------------
	logic [AWIDTH-1:0] mem [ENTRIES];
	logic [PTR_W-1:0]  mem_ptr; // next free entry
	logic [PTR_W:0]    count;   // number of valid entries
	
	wire [PTR_W-1:0] top_idx = mem_ptr - 1'b1;
	wire 			 empty   = (count == '0);
	wire 			 full    = (count == ENTRIES);
	
	// ------------------------------------
	// Output (comb)
	// ------------------------------------
	assign f_target = mem[top_idx];
	assign f_valid  = !empty;
	
	// ------------------------------------
	// push / pop (clocked)
	// ------------------------------------
	always_ff @(posedge clk) begin
		if (rst) begin
			mem_ptr <= '0;
			count   <= '0;
		end else begin
			if (f_pop && f_push && !empty) begin // pop & push
				mem[top_idx] <= f_pc + AWIDTH'(4);
				
			end else if (f_pop && !empty) begin // pop
				mem_ptr <= top_idx;
				count <= count - 1'b1;
				
			end else if (f_push) begin // push
				mem[mem_ptr] <= f_pc + AWIDTH'(4);
				mem_ptr <= mem_ptr + 1'b1;
				if (!full)
					count <= count + 1'b1;
			end

		end
	end
	
endmodule : ras