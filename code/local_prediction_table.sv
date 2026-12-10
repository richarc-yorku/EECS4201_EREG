module local_prediction_table #(
    parameter int ADDRESS_WIDTH = 32,
    parameter int ENTRIES       = 512   
)(
    input  logic clock,
    input  logic reset,

    input  logic [ADDRESS_WIDTH-1:0]   fetch_pc,
    input  logic [$clog2(ENTRIES)-1:0] local_history,
    output logic                       local_prediction,

    input  logic                       update_enable,
    input  logic [ADDRESS_WIDTH-1:0]   update_pc,
    input  logic [$clog2(ENTRIES)-1:0] update_local_history,
    input  logic                       update_taken
);
    localparam int INDEX_WIDTH = $clog2(ENTRIES);

    logic [1:0] counters [0:ENTRIES-1];
    logic [INDEX_WIDTH-1:0] read_index;
    logic [INDEX_WIDTH-1:0] update_index;

    assign read_index       = fetch_pc [INDEX_WIDTH+1:2] ^ local_history;
    assign update_index     = update_pc[INDEX_WIDTH+1:2] ^ update_local_history;
    assign local_prediction = counters[read_index][1];

    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            for (int entry = 0; entry < ENTRIES; entry++)
                counters[entry] <= 2'b01;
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
endmodule : local_prediction_table
