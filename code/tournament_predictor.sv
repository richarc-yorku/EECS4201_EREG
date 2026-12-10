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
 *   LPT - local_prediction_table.sv    
 *   GHR - global_history_register.sv   
 *   GPT - global_prediction_table.sv   
 *   CPT - choice_prediction_table.sv   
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

    local_prediction_table #(.ADDRESS_WIDTH(ADDRESS_WIDTH), .ENTRIES(COUNTER_TABLE_ENTRIES)) lpt (
        .clock(clock), .reset(reset),
        .fetch_pc(fetch_pc), .local_history(local_history_now), .local_prediction(local_prediction),
        .update_enable(execute_conditional_branch_resolved), .update_pc(execute_pc),
        .update_local_history(execute_local_history), .update_taken(execute_actual_taken)
    );

    global_prediction_table #(.ADDRESS_WIDTH(ADDRESS_WIDTH), .ENTRIES(COUNTER_TABLE_ENTRIES)) gpt (
        .clock(clock), .reset(reset),
        .fetch_pc(fetch_pc), .global_history(global_history_now), .global_prediction(global_prediction),
        .update_enable(execute_conditional_branch_resolved), .update_pc(execute_pc),
        .update_global_history(execute_global_history), .update_taken(execute_actual_taken)
    );

    choice_prediction_table #(.ENTRIES(COUNTER_TABLE_ENTRIES)) cpt (
        .clock(clock), .reset(reset),
        .read_index(global_history_now), .trust_global_predictor(trust_global_predictor),
        .learn_enable(execute_conditional_branch_resolved &&
                      (execute_local_prediction != execute_global_prediction)),
        .learn_index(execute_global_history),
        .global_predictor_was_right(execute_global_prediction == execute_actual_taken)
    );

    assign final_prediction = (local_prediction == global_prediction) ? global_prediction
                            : (trust_global_predictor ? global_prediction : local_prediction);

    assign fetch_global_history    = global_history_now;
    assign fetch_local_history     = local_history_now;
    assign fetch_local_prediction  = local_prediction;
    assign fetch_global_prediction = global_prediction;
  
endmodule : tournament_predictor
