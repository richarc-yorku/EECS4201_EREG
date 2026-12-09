/*
 * Module: btb
 *
 * Description: Set-associative branch target buffer. Predicts branches and 
 *				their targets from the fetch PC.
 *
 * Policy: Pseudo-LRU, currently victim is lowest old entry
 *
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
 * 1) f_hit					(F)
 * 2) f_target				(F)
 * 
 * Notes:
 *	- x_brtaken = 0 will prevent any modifications to the btb
 *	- TODO: jumps?
 *			integrate into rv_core.
 *			random number generator instead of first oldest
 *          input to gate a write
 */
 
`include "constants.svh"
 
module btb #(
	parameter	AWIDTH = 32,
	parameter	ENTRIES = 64,
	parameter	SETS = 16,
	parameter	WAYS = 4
)(
	input logic 					clk,
	input logic 					rst,
	input logic		[AWIDTH-1:0]	f_pc,
	input logic 	[AWIDTH-1:0]	x_pc,
	input logic		[AWIDTH-1:0]	x_brtarget,
	input logic 					x_brtaken,
	output logic 					f_hit,
	output logic 	[AWIDTH-1:0]	f_target
);

	localparam SET_W = $clog2(SETS);
	localparam WAY_W = $clog2(WAYS);
	localparam TAG_W = AWIDTH - SET_W - 2;
	
	initial begin
		assert (ENTRIES == SETS*WAYS) else $fatal(0, "BTB: ENTRIES != SETS*WAYS");
		assert (2**SET_W == SETS)	  else $fatal(0, "BTB: SETS must be a power of 2");
		assert (WAYS >= 2)			  else $fatal(0, "BTB: WAYS must be >= 2"); 
								// don't think this is strictly necessary but theres a
								// lot of overhead that direct association does not
								// make use of, should not be used for comparison
    end
	
	// ------------------------------------
	// Storage
	// ------------------------------------
	typedef struct packed {
	logic				valid;
	logic				age;
	logic [TAG_W-1:0]	tag;
	logic [AWIDTH-1:0]	target;
	} entry_t;
	
	entry_t mem [SETS][WAYS];
	
	// ------------------------------------
	// Fetch Lookup (Comb)
	// ------------------------------------
	logic [SET_W-1:0] f_set;
	logic [TAG_W-1:0] f_tag;
	assign f_set = f_pc[2 +: SET_W];
	assign f_tag = f_pc[AWIDTH-1 -:TAG_W];
	
	always_comb begin
		f_hit 	 = 1'b0;
		f_target = '0;
		for (int i = 0; i < WAYS; i++) begin
			if (mem[f_set][i].valid && mem[f_set][i].tag == f_tag) begin  // hit -> return target
				f_hit = 1'b1;
				f_target = mem[f_set][i].target;
			end
		end
	end
	
	// ------------------------------------
	// Execute Lookup (Comb)
	// ------------------------------------
	logic [SET_W-1:0] x_set;
	logic [TAG_W-1:0] x_tag;
	assign x_set = x_pc[2 +: SET_W];
	assign x_tag = x_pc[AWIDTH-1 -:TAG_W];
	
	logic refresh, replace, clear_others;
	logic [WAY_W-1:0] update_way;
	
	always_comb begin
		logic found_inv, found_old;
		logic [WAY_W-1:0] inv_way, old_way, refresh_way, ones_other;
		found_inv = 1'b0; found_old = 1'b0;
		inv_way = '0; old_way = '0; refresh_way = '0; ones_other = '0;
		
		refresh = 1'b0;
		replace = 1'b0;
		clear_others = 1'b0;
		update_way = '0;
		
		if (x_brtaken) begin
			for (int i = 0; i < WAYS; i++) begin
				if (mem[x_set][i].valid && mem[x_set][i].tag == x_tag) begin
					refresh     = 1'b1;
					refresh_way = i[WAY_W-1:0];
				end
				if (!mem[x_set][i].valid && !found_inv) begin // get invalid for replace
					found_inv = 1'b1;
					inv_way   = i[WAY_W-1:0];
				end
				if (!mem[x_set][i].age && !found_old) begin // get old for replace
					found_old = 1'b1;
					old_way   = i[WAY_W-1:0];
				end
			end
			
			replace = !refresh;
			update_way = refresh ? refresh_way : (found_inv ? inv_way : old_way);
			
			for (int i = 0; i < WAYS; i++) begin
				if (i[WAY_W-1:0] != update_way && mem[x_set][i].age)
					ones_other++;
			end
			clear_others = (ones_other == WAY_W'(WAYS-1));
		end
	end
	
	// ------------------------------------
	// replace or refresh (clocked)
	// ------------------------------------
	always_ff @(posedge clk) begin
		if (rst) begin
			for (int i = 0; i < SETS; i++)
				for (int j = 0; j < WAYS; j++) begin
					mem[i][j].valid <= 1'b0;
					mem[i][j].age   <= 1'b0;
				end
		end else if (refresh || replace) begin
			if (clear_others)
				for (int i = 0; i < WAYS; i++)
					mem[x_set][i].age <= 1'b0;
			mem[x_set][update_way].age <= 1'b1;
			
			mem[x_set][update_way].target <= x_brtarget; // tentative jalr support
			if (replace) begin
				mem[x_set][update_way].valid <= 1'b1;
				mem[x_set][update_way].tag <= x_tag;
			end
		end
	end

endmodule : btb