// File: tournament_predictor.sv
// Top module for tournament predictor. 
//Wires LHT, LPT, GHR, GPT and CPT together and produces final_prediction.

/*
 * Tournament branch direction predictor 
 * Implemented design of https://www.scribd.com/document/492358335/lec22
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
        .update_enable(execute_conditional_branch_resolved),
        .update_pc(execute_pc), .update_taken(execute_actual_taken)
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
