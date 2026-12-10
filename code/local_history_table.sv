
module local_history_table #(
    parameter int ADDRESS_WIDTH  = 32,
    parameter int ENTRIES        = 32,   // power of 2
    parameter int HISTORY_LENGTH = 9
)(
    input  logic clock,
    input  logic reset,

    input  logic [ADDRESS_WIDTH-1:0]  read_pc,
    output logic [HISTORY_LENGTH-1:0] local_history,

    input  logic                      update_enable,
    input  logic [ADDRESS_WIDTH-1:0]  update_pc,
    input  logic                      update_taken
);
    localparam int INDEX_WIDTH = $clog2(ENTRIES);

    logic [HISTORY_LENGTH-1:0] history_per_slot [0:ENTRIES-1];
    logic [INDEX_WIDTH-1:0]    read_slot;
    logic [INDEX_WIDTH-1:0]    update_slot;

    assign read_slot     = read_pc  [INDEX_WIDTH+1:2];
    assign update_slot   = update_pc[INDEX_WIDTH+1:2];
    assign local_history = history_per_slot[read_slot];

    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            for (int slot = 0; slot < ENTRIES; slot++)
                history_per_slot[slot] <= '0;
        end else if (update_enable) begin
            history_per_slot[update_slot] <=
                {history_per_slot[update_slot][HISTORY_LENGTH-2:0], update_taken};
        end
    end
endmodule : local_history_table
