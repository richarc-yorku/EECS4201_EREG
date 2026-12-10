

/*
 * Tournament branch direction predictor 
 * Implemented design of Alpha 21264 as described in Madhu Mutyam's lectures on Advanced Branch Prediction Techniques
 *
 * Two predictors (local and global) run side by side.
 *  
 *
 *  The better one is chosen
 *  The sub modules:

 *   LHT - local_history_table.sv        
 *   LPT - prediction_table.sv    
 *   GHR - global_history_register.sv   
 *   GPT - prediction_table.sv   
 *   CPT - prediction_table.sv   
 * If local and global agree - common answer
 * Else CPT decides
 */
 
`include "constants.svh"

// =======================----------===========================================----------====================
// Global History Shift Register (GSHARE)
// =======================----------===========================================----------====================
module global_history_register #(
    parameter int HISTORY_LENGTH = 9
)(
    input  logic clock,
    input  logic reset,
    input  logic shift_enable,
    input  logic shift_taken,
    input  logic repair_enable,
    input  logic repair_was_conditional_branch,   
    input  logic repair_actual_taken,
    input  logic [HISTORY_LENGTH-1:0] repair_snapshot,
    output logic [HISTORY_LENGTH-1:0] global_history
);
  
    logic [HISTORY_LENGTH-1:0] repaired_history;

    assign repaired_history = repair_was_conditional_branch
        ? {repair_snapshot[HISTORY_LENGTH-2:0], repair_actual_taken}
        : repair_snapshot;

    always_ff @(posedge clock or posedge reset) begin
        if (reset)
            global_history <= '0;
        else if (repair_enable)                 
            global_history <= repaired_history;
        else if (shift_enable)
            global_history <= {global_history[HISTORY_LENGTH-2:0], shift_taken};
    end
  
endmodule : global_history_register

// =======================----------===========================================----------====================
// Local History Table
// =======================----------===========================================----------====================
module local_history_table #(
    parameter int ADDRESS_WIDTH  = 32,
    parameter int ENTRIES        = 32,   // power of 2
    parameter int HISTORY_LENGTH = 9
)(
    input  logic clock,
    input  logic reset,

    input  logic [ADDRESS_WIDTH-1:0]  read_pc,
    output logic [HISTORY_LENGTH-1:0] local_history,
    // Speculative fetch-stage update
    input  logic                      update_enable,
    input  logic [ADDRESS_WIDTH-1:0]  update_pc,
    input  logic                      update_taken,
    // Recovery for the resolving branch
    input  logic                      repair_enable,
    input  logic [ADDRESS_WIDTH-1:0]  repair_pc,
    input  logic [HISTORY_LENGTH-1:0] repair_snapshot,
    input  logic                      repair_was_conditional_branch,
    input  logic                      repair_actual_taken
);
    localparam int INDEX_WIDTH = $clog2(ENTRIES);

    logic [HISTORY_LENGTH-1:0] history_per_slot [0:ENTRIES-1];
    logic [INDEX_WIDTH-1:0]    read_slot;
    logic [INDEX_WIDTH-1:0]    update_slot;
    logic [INDEX_WIDTH-1:0]    repair_slot;
    logic [HISTORY_LENGTH-1:0] repaired_history;

    assign read_slot     = read_pc  [INDEX_WIDTH+1:2];
    assign update_slot   = update_pc[INDEX_WIDTH+1:2];
    assign repair_slot   = repair_pc[INDEX_WIDTH+1:2];
    assign local_history = history_per_slot[read_slot];

    assign repaired_history = repair_was_conditional_branch
        ? {repair_snapshot[HISTORY_LENGTH-2:0], repair_actual_taken}
        : repair_snapshot;

    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            for (int slot = 0; slot < ENTRIES; slot++)
                history_per_slot[slot] <= '0;
        end else if (repair_enable) begin
            history_per_slot[repair_slot] <= repaired_history;
        end else if (update_enable) begin
            history_per_slot[update_slot] <=
                {history_per_slot[update_slot][HISTORY_LENGTH-2:0], update_taken};
        end
    end
endmodule : local_history_table

// =======================----------===========================================----------====================
// Prediction Table
// =======================----------===========================================----------====================
module prediction_table #(
    parameter int         ENTRIES       = 512,
	parameter logic [1:0] RESET_VALUE   = 2'b01
)(
    input  logic clock,
    input  logic reset,
	// fetch
    input  logic [$clog2(ENTRIES)-1:0] lookup_index,
    output logic                       prediction_o,
	// execute
    input  logic                       update_enable,
    input  logic [$clog2(ENTRIES)-1:0] update_index,
    input  logic                       update_taken
);
    logic [1:0] counters [0:ENTRIES-1];
						
    assign prediction_o = counters[lookup_index][1];

    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            for (int entry = 0; entry < ENTRIES; entry++)
                counters[entry] <= RESET_VALUE;
        end else if (update_enable) begin
            if (update_taken) begin
                if (counters[update_index] != 2'b11)
                    counters[update_index] <= counters[update_index] + 2'b01;
            end else begin
                if (counters[update_index] != 2'b00)
                    counters[update_index] <= counters[update_index] - 2'b01;
            end
        end
    end
endmodule : prediction_table

// =======================----------===========================================----------====================
// Tournament Predictor
// =======================----------===========================================----------====================
module tournament_predictor #(
    parameter int ADDRESS_WIDTH          = 32,
    parameter int COUNTER_TABLE_ENTRIES  = 512,   
    parameter int HISTORY_LENGTH         = $clog2(COUNTER_TABLE_ENTRIES),
    parameter int LOCAL_HISTORY_ENTRIES  = 32
)(
    input  logic clock,
    input  logic reset,

    input  logic [ADDRESS_WIDTH-1:0] fetch_pc,
    output logic final_prediction,                         

    output logic [HISTORY_LENGTH-1:0] fetch_global_history,
    output logic [HISTORY_LENGTH-1:0] fetch_local_history,
    output logic                      fetch_local_prediction,
    output logic                      fetch_global_prediction,

    input  logic fetch_shift_history_enable,                
    input  logic fetch_shift_history_value,                 

    input  logic execute_conditional_branch_resolved,
    input  logic [ADDRESS_WIDTH-1:0] execute_pc,
    input  logic execute_actual_taken,
    input  logic [HISTORY_LENGTH-1:0] execute_global_history,
    input  logic [HISTORY_LENGTH-1:0] execute_local_history,
    input  logic execute_local_prediction,
    input  logic execute_global_prediction,
    input  logic execute_redirect,
    input  logic execute_is_conditional_branch
);
    logic [HISTORY_LENGTH-1:0] global_history_now, local_history_now;
    logic local_prediction, global_prediction, trust_global_predictor;
	
	localparam int INDEX_WIDTH = $clog2(COUNTER_TABLE_ENTRIES);
	logic [INDEX_WIDTH-1:0] local_lookup_index, local_update_index;
	logic [INDEX_WIDTH-1:0] global_lookup_index, global_update_index;

	assign local_lookup_index  = fetch_pc[INDEX_WIDTH+1:2]   ^ local_history_now;
	assign local_update_index  = execute_pc[INDEX_WIDTH+1:2] ^ execute_local_history;

	assign global_lookup_index = fetch_pc[INDEX_WIDTH+1:2]   ^ global_history_now;
	assign global_update_index = execute_pc[INDEX_WIDTH+1:2] ^ execute_global_history;
	
	logic [INDEX_WIDTH-1:0] choice_lookup_index;
	logic [INDEX_WIDTH-1:0] choice_update_index;

	assign choice_lookup_index = fetch_pc[INDEX_WIDTH+1:2]   ^ global_history_now;
	assign choice_update_index = execute_pc[INDEX_WIDTH+1:2] ^ execute_global_history;

    local_history_table #(
        .ADDRESS_WIDTH(ADDRESS_WIDTH), .ENTRIES(LOCAL_HISTORY_ENTRIES), .HISTORY_LENGTH(HISTORY_LENGTH)
    ) lht (
        .clock(clock), .reset(reset),
        .read_pc(fetch_pc), .local_history(local_history_now),
        .update_enable(fetch_shift_history_enable),
        .update_pc(fetch_pc), .update_taken(fetch_shift_history_value),
        .repair_enable(execute_redirect),
        .repair_pc(execute_pc),
        .repair_snapshot(execute_local_history),
        .repair_was_conditional_branch(execute_is_conditional_branch),
        .repair_actual_taken(execute_actual_taken)
    );

    global_history_register #(.HISTORY_LENGTH(HISTORY_LENGTH)) ghr (
        .clock(clock), .reset(reset),
        .shift_enable(fetch_shift_history_enable), .shift_taken(fetch_shift_history_value),
        .repair_enable(execute_redirect),
        .repair_was_conditional_branch(execute_is_conditional_branch),
        .repair_actual_taken(execute_actual_taken),
        .repair_snapshot(execute_global_history),
        .global_history(global_history_now)
    );

    prediction_table #(.ENTRIES(COUNTER_TABLE_ENTRIES), .RESET_VALUE(2'b01)) lpt (
        .clock(clock), .reset(reset),
        .lookup_index(local_lookup_index), .prediction_o(local_prediction),
		.update_enable(execute_conditional_branch_resolved), .update_index(local_update_index),
		.update_taken(execute_actual_taken)
    );

    prediction_table #(.ENTRIES(COUNTER_TABLE_ENTRIES), .RESET_VALUE(2'b01)) gpt (
        .clock(clock), .reset(reset),
        .lookup_index(global_lookup_index), .prediction_o(global_prediction),
		.update_enable(execute_conditional_branch_resolved), .update_index(global_update_index),
		.update_taken(execute_actual_taken)
    );

    prediction_table #(.ENTRIES(COUNTER_TABLE_ENTRIES), .RESET_VALUE(2'b10)) cpt (
        .clock(clock), .reset(reset),
		.lookup_index(choice_lookup_index), .prediction_o(trust_global_predictor),
        .update_enable(execute_conditional_branch_resolved &&
                      (execute_local_prediction != execute_global_prediction)),
        .update_index(choice_update_index), .update_taken(execute_global_prediction == execute_actual_taken)
    );

    assign final_prediction = (local_prediction == global_prediction) ? global_prediction
                            : (trust_global_predictor ? global_prediction : local_prediction);

    assign fetch_global_history    = global_history_now;
    assign fetch_local_history     = local_history_now;
    assign fetch_local_prediction  = local_prediction;
    assign fetch_global_prediction = global_prediction;
  
endmodule : tournament_predictor
