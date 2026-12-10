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
