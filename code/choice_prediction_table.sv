
module choice_prediction_table #(
    parameter int ENTRIES = 512,
    parameter logic [1:0] RESET_VALUE = 2'b10
)(
    input  logic clock,
    input  logic reset,
    input  logic [$clog2(ENTRIES)-1:0] read_index,
    input  logic learn_enable,
    input  logic [$clog2(ENTRIES)-1:0] learn_index,
    input  logic global_predictor_was_right,
    output logic trust_global_predictor,
);
  
    logic [1:0] trust_counters [0:ENTRIES-1];

    assign trust_global_predictor = trust_counters[read_index][1];

    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            for (int entry = 0; entry < ENTRIES; entry++)
                trust_counters[entry] <= RESET_VALUE;
        end else if (learn_enable) begin
            if (global_predictor_was_right) begin
                if (trust_counters[learn_index] != 2'b11)
                    trust_counters[learn_index] <= trust_counters[learn_index] + 2'b01;
            end else begin
                if (trust_counters[learn_index] != 2'b00)
                    trust_counters[learn_index] <= trust_counters[learn_index] - 2'b01;
            end
        end
    end
  
endmodule : choice_prediction_table
