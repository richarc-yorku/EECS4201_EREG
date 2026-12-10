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
