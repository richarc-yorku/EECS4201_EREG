

/*
 * Module: branch_logic_control
 *
 * Central branch prediction and resolution unit for rv_core.
 * Contains the branch comparator, the tournament direction predictor
 * (tournament_predictor.sv), BTB and RAS.
 *
 * Direction (conditional branches): tournament_predictor combines a local
 * predictor (LHT + LPT) and a global predictor (GHR + GPT); the choice
 * table (CPT) picks between them when they disagree.
 *
 * Fetch lookup:
 *   - Conditional branches use the tournament direction and BTB target.
 *   - JAL uses its immediate target directly.
 *   - JALR returns prefer the RAS, then fall back to the BTB.
 *   - Other JALR instructions use the BTB.
 *
 * Execute resolution:
 *   - Fetch: an accepted conditional branch shifts the global history
 *     and local history speculatively with its predicted direction. 
 *   - Execute: a redirect restores it from the checkpoint. Conditional 
 *     branches train the counters they were predicted from 
 *     (PC XOR the history snapshot).
 *   - Taken branches and jumps update the BTB.
 *   - Calls/returns update the RAS.
 *   - A redirect is generated only when the execute-stage result differs
 *     from the prediction carried alongside that instruction.
 */
`include "constants.svh"
/*
// =======================----------===========================================----------====================
// Branch Logic Control Head
// =======================----------===========================================----------====================
module branch_logic_control_head #(
    parameter int DWIDTH = 32
)(
    input  logic [6:0] opcode_in,
    input  logic [2:0] funct3_in,
    input  logic [DWIDTH-1:0] rs1_in,
    input  logic [DWIDTH-1:0] rs2_in,
    output logic branch_equal_to_out,
    output logic branch_less_than_out
);
    always_comb begin
        branch_equal_to_out = 1'b0;
        branch_less_than_out = 1'b0;
        if (opcode_in == `B_TYPE) begin
            branch_equal_to_out = (rs1_in == rs2_in);
            if (funct3_in == `F3_BLTU || funct3_in == `F3_BGEU)
                branch_less_than_out = (rs1_in < rs2_in);
            else
                branch_less_than_out = ($signed(rs1_in) < $signed(rs2_in));
        end
    end
endmodule : branch_logic_control_head
*/


// =======================----------===========================================----------====================
// Branch Target Buffer
// =======================----------===========================================----------====================
module btb #(
    parameter AWIDTH = 32,
    parameter ENTRIES = 64,
    parameter SETS = 16,
    parameter WAYS = 4
)(
    input logic clk,
    input logic rst,
    input logic [AWIDTH-1:0] f_pc,
    input logic [AWIDTH-1:0] x_pc,
    input logic [AWIDTH-1:0] x_brtarget,
    input logic x_brtaken,
    output logic f_hit,
    output logic [AWIDTH-1:0] f_target
);
    localparam SET_W = $clog2(SETS);
    localparam WAY_W = $clog2(WAYS);
    localparam TAG_W = AWIDTH - SET_W - 2;

    initial begin
        assert (ENTRIES == SETS*WAYS) else $fatal(0, "BTB: ENTRIES != SETS*WAYS");
        assert (2**SET_W == SETS) else $fatal(0, "BTB: SETS must be a power of 2");
        assert (WAYS >= 2) else $fatal(0, "BTB: WAYS must be >= 2");
    end

    typedef struct packed {
        logic valid;
        logic age;
        logic [TAG_W-1:0] tag;
        logic [AWIDTH-1:0] target;
    } entry_t;

    entry_t mem [SETS][WAYS];

    logic [SET_W-1:0] f_set;
    logic [TAG_W-1:0] f_tag;
    assign f_set = f_pc[2 +: SET_W];
    assign f_tag = f_pc[AWIDTH-1 -: TAG_W];

    always_comb begin
        f_hit = 1'b0;
        f_target = '0;
        for (int way = 0; way < WAYS; way++) begin
            if (mem[f_set][way].valid && mem[f_set][way].tag == f_tag) begin
                f_hit = 1'b1;
                f_target = mem[f_set][way].target;
            end
        end
    end

    logic [SET_W-1:0] x_set;
    logic [TAG_W-1:0] x_tag;
    assign x_set = x_pc[2 +: SET_W];
    assign x_tag = x_pc[AWIDTH-1 -: TAG_W];

    logic refresh, replace, clear_others;
    logic [WAY_W-1:0] update_way;

    always_comb begin
        logic found_invalid, found_old;
        logic [WAY_W-1:0] invalid_way, old_way, refresh_way;
        logic [WAY_W-1:0] other_recent_count;
        found_invalid = 1'b0;
        found_old = 1'b0;
        invalid_way = '0;
        old_way = '0;
        refresh_way = '0;
        other_recent_count = '0;
        refresh = 1'b0;
        replace = 1'b0;
        clear_others = 1'b0;
        update_way = '0;

        if (x_brtaken) begin
            for (int way = 0; way < WAYS; way++) begin
                if (mem[x_set][way].valid && mem[x_set][way].tag == x_tag) begin
                    refresh = 1'b1;
                    refresh_way = way[WAY_W-1:0];
                end
                if (!mem[x_set][way].valid && !found_invalid) begin
                    found_invalid = 1'b1;
                    invalid_way = way[WAY_W-1:0];
                end
                if (!mem[x_set][way].age && !found_old) begin
                    found_old = 1'b1;
                    old_way = way[WAY_W-1:0];
                end
            end

            replace = !refresh;
            update_way = refresh ? refresh_way : (found_invalid ? invalid_way : old_way);

            for (int way = 0; way < WAYS; way++) begin
                if (way[WAY_W-1:0] != update_way && mem[x_set][way].age)
                    other_recent_count++;
            end
            clear_others = (other_recent_count == WAY_W'(WAYS-1));
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            for (int set_index = 0; set_index < SETS; set_index++) begin
                for (int way = 0; way < WAYS; way++) begin
                    mem[set_index][way].valid <= 1'b0;
                    mem[set_index][way].age <= 1'b0;
                end
            end
        end else if (refresh || replace) begin
            if (clear_others) begin
                for (int way = 0; way < WAYS; way++)
                    mem[x_set][way].age <= 1'b0;
            end
            mem[x_set][update_way].age <= 1'b1;
            mem[x_set][update_way].target <= x_brtarget;
            if (replace) begin
                mem[x_set][update_way].valid <= 1'b1;
                mem[x_set][update_way].tag <= x_tag;
            end
        end
    end
endmodule : btb

// =======================----------===========================================----------====================
// Return Address Stack
// =======================----------===========================================----------====================
module ras #(
    parameter AWIDTH = 32,
    parameter ENTRIES = 64
)(
    input logic clk,
    input logic rst,
    input logic [AWIDTH-1:0] f_pc,
    input logic f_push,
    input logic f_pop,
    output logic [AWIDTH-1:0] f_target,
    output logic f_valid
);
    localparam PTR_W = $clog2(ENTRIES);

    initial begin
        assert (2**PTR_W == ENTRIES) else $fatal(0, "RAS: ENTRIES must be a power of 2");
    end

    logic [AWIDTH-1:0] mem [0:ENTRIES-1];
    logic [PTR_W-1:0] mem_ptr;
    logic [PTR_W:0] count;

    wire [PTR_W-1:0] top_idx = mem_ptr - 1'b1;
    wire empty = (count == '0);
    wire full = (count == ENTRIES);

    assign f_target = mem[top_idx];
    assign f_valid = !empty;

    always_ff @(posedge clk) begin
        if (rst) begin
            mem_ptr <= '0;
            count <= '0;
        end else begin
            if (f_pop && f_push && !empty) begin
                mem[top_idx] <= f_pc + AWIDTH'(4);
            end else if (f_pop && !empty) begin
                mem_ptr <= top_idx;
                count <= count - 1'b1;
            end else if (f_push) begin
                mem[mem_ptr] <= f_pc + AWIDTH'(4);
                mem_ptr <= mem_ptr + 1'b1;
                if (!full)
                    count <= count + 1'b1;
            end
        end
    end
endmodule : ras

// =======================----------===========================================----------====================
// BLC - branch logic controller
// =======================----------===========================================----------====================
module branch_logic_control #(
    parameter int AWIDTH = 32,
    parameter int DWIDTH = 32,
    parameter int BHT_ENTRIES = 32,
	parameter int HISTORY_LENGTH = $clog2(BHT_ENTRIES),
    parameter int LHT_ENTRIES = 32,
    parameter int BTB_SETS = 8,
    parameter int BTB_WAYS = 8,
    parameter int BTB_ENTRIES = BTB_SETS * BTB_WAYS,
    parameter int RAS_ENTRIES = 64
)(
    input logic clk,
    input logic rst,

    // Fetch-stage lookup
    input logic [AWIDTH-1:0] fetch_PC,
    input logic [DWIDTH-1:0] fetch_instruct,
    // High when the fetched instruction moves into D this cycle (!stall && !flush).
    input  logic fetch_accept,
    output logic predict_taken,
    output logic [AWIDTH-1:0] prediction_target,
	// GHSR & LHT snapshot for this fetch lookup
    output logic [HISTORY_LENGTH-1:0] fetch_ghist,
    output logic [HISTORY_LENGTH-1:0] fetch_lhist,
    // The local and global predictors' separate guesses for this fetch.
    // The pipeline carries them to Execute for chooser training.
    output logic fetch_pred_local,
    output logic fetch_pred_global,

    // Execute-stage resolution
    input logic [AWIDTH-1:0] execute_PC,
    input logic [6:0] execute_opcode,
    input logic [2:0] executeFunct3,
    input logic [4:0] execute_RD,
    input logic [4:0] execute_RS1,
    input logic [DWIDTH-1:0] execute_op1,
    input logic [DWIDTH-1:0] execute_op2,
    input logic [AWIDTH-1:0] execute_target,
    input logic execute_predict_taken,
    input logic [AWIDTH-1:0] executeprediction_target,
    // GHSR & LHT snapshot that was live when the executing branch was fetched
    input logic [HISTORY_LENGTH-1:0] execute_ghist,
    input logic [HISTORY_LENGTH-1:0] execute_lhist,
    // The guesses made at Fetch for the branch now in Execute.
    // Used to decide whether the predictors disagreed and who was right.
    input logic execute_pred_local,
    input logic execute_pred_global,

    output logic redirect,
    output logic [AWIDTH-1:0] redirect_target
);
    logic actual_taken;
    logic branch_eq;
    logic branch_less;
    logic bht_guess;
    logic btb_hit;
    logic [AWIDTH-1:0] btb_targ;
    logic [AWIDTH-1:0] ras_targ;
    logic ras_valid;
    logic [AWIDTH-1:0] actual_target;
    logic conditional_branch_yn;
    logic jal_yn;
    logic jalr_yn;
    logic execute_val;
    logic update_his;
    logic update_btb;
    logic ras_push;
    logic ras_pop;
    logic fetch_return_yn;
    logic execute_link_RD_yn;
    logic execute_link_RS1_yn;
    logic [AWIDTH-1:0] jal_immediate;

    // BHT index width must equal the GHSR width.
    initial begin
        assert (HISTORY_LENGTH == $clog2(BHT_ENTRIES)) else
            $fatal(0, "BLC: HISTORY_LENGTH must equal $clog2(BHT_ENTRIES)");
    end

    function automatic logic link_register_yn(input logic [4:0] reg_no);
        return (reg_no == 5'd1) || (reg_no == 5'd5);
    endfunction

    assign conditional_branch_yn = (execute_opcode == `B_TYPE);
    assign jal_yn = (execute_opcode == `J_TYPE);
    assign jalr_yn = (execute_opcode == `I_TYPE_JALR);
    assign execute_val = conditional_branch_yn || jal_yn || jalr_yn;
/*
    branch_logic_control_head #(.DWIDTH(DWIDTH)) branchComparator (
        .opcode_in(execute_opcode),
        .funct3_in(executeFunct3),
        .rs1_in(execute_op1),
        .rs2_in(execute_op2),
        .branch_equal_to_out(branch_eq),
        .branch_less_than_out(branch_less)
    );
*/

branch_control #(.DWIDTH(DWIDTH))
)(
    // inputs
	.opcode_i(execute_opcode),
	.funct3_i(executeFunct3)
	.rs1_i(execute_opcode),
	.rs2_i(execute_op2),
    // outputs
	.breq_o(branch_eq),
	.brlt_o(branch_less)
);

    always_comb begin
        actual_taken = 1'b0;
        if (conditional_branch_yn) begin
            case (executeFunct3)
                `F3_BEQ: actual_taken = branch_eq;
                `F3_BNE: actual_taken = !branch_eq;
                `F3_BLT, `F3_BLTU: actual_taken = branch_less;
                `F3_BGE, `F3_BGEU: actual_taken = !branch_less;
                default: actual_taken = 1'b0;
            endcase
        end else if (jal_yn || jalr_yn) begin
            actual_taken = 1'b1;
        end
    end

    // JALR targets must have bit zero cleared by the ISA.
    always_comb begin
        actual_target = execute_target;
        if (jalr_yn)
            actual_target[0] = 1'b0;
    end

    assign update_his = execute_val && conditional_branch_yn;
    assign update_btb = execute_val && (jalr_yn || (conditional_branch_yn && actual_taken));

    // All direction-prediction logic lives in tournament_predictor:
    // the local and global histories, both counter tables and the chooser.
    // This module only turns its answer into a final fetch decision.

    // High when the instruction being fetched is a conditional branch.
    // Only conditional branches shift the global history.
    logic fetch_cond_branch;
    assign fetch_cond_branch = (fetch_instruct[6:0] == `B_TYPE);

    // The tournament predictor's final taken / not-taken guess.
    logic tournament_guess;

    tournament_predictor #(
        .ADDRESS_WIDTH(AWIDTH),
        .COUNTER_TABLE_ENTRIES(BHT_ENTRIES),      // size of the LPT, GPT and chooser
        .HISTORY_LENGTH(HISTORY_LENGTH),          // history bits (log2 of table size)
        .LOCAL_HISTORY_ENTRIES(LHT_ENTRIES)       // slots in the local history table
    ) tournament (
        .clock(clk), .reset(rst),

        // ---- Fetch: look up a prediction ----
        .fetch_pc(fetch_PC),                      // which branch is being fetched
        .final_prediction(tournament_guess),      // the verdict: taken or not taken

        // History snapshots taken now, trained against later at Execute.
        .fetch_global_history(fetch_ghist),
        .fetch_local_history(fetch_lhist),

        // Each predictor's own guess, carried for the chooser.
        .fetch_local_prediction(fetch_pred_local),
        .fetch_global_prediction(fetch_pred_global),

        // Shift the global history only for a conditional branch that really
        // enters Decode. A redirect means this fetch is on the wrong path.
        .fetch_shift_history_enable(fetch_accept && !redirect && fetch_cond_branch),
        // Shift in the direction the pipeline actually predicted (after the BTB check).
        .fetch_shift_history_value(predict_taken),

        // ---- Execute: learn from the real outcome ----
        .execute_conditional_branch_resolved(update_his),  // a real conditional branch is resolving
        .execute_pc(execute_PC),                  // which branch it was
        .execute_actual_taken(actual_taken),      // what it really did

        // Snapshots from Fetch, so training hits the counters that made the guess.
        .execute_global_history(execute_ghist),
        .execute_local_history(execute_lhist),

        // The guesses from Fetch, so the chooser can see who was right.
        .execute_local_prediction(execute_pred_local),
        .execute_global_prediction(execute_pred_global),

        // On a misprediction, rewind the global history to its snapshot.
        .execute_redirect(redirect),
        .execute_is_conditional_branch(conditional_branch_yn)  // re-apply real outcome only for branches
    );

    // Feed the tournament's answer into the signal the fetch logic already uses
    // (predict_taken = bht_guess && btb_hit below).
    assign bht_guess = tournament_guess;

    btb #(
        .AWIDTH(AWIDTH),
        .ENTRIES(BTB_ENTRIES),
        .SETS(BTB_SETS),
        .WAYS(BTB_WAYS)
    ) targetBuffer (
        .clk(clk),
        .rst(rst),
        .f_pc(fetch_PC),
        .x_pc(execute_PC),
        .x_brtarget(actual_target),
        .x_brtaken(update_btb),
        .f_hit(btb_hit),
        .f_target(btb_targ)
    );

    assign execute_link_RD_yn = link_register_yn(execute_RD);
    assign execute_link_RS1_yn = link_register_yn(execute_RS1);
    assign ras_push = execute_val && (jal_yn || jalr_yn) && execute_link_RD_yn;
    assign ras_pop = execute_val && jalr_yn && execute_link_RS1_yn &&
                    (!execute_link_RD_yn || (execute_RD != execute_RS1));

    ras #(.AWIDTH(AWIDTH), .ENTRIES(RAS_ENTRIES)) returnStack (
        .clk(clk),
        .rst(rst),
        .f_pc(execute_PC),
        .f_push(ras_push),
        .f_pop(ras_pop),
        .f_target(ras_targ),
        .f_valid(ras_valid)
    );

    assign fetch_return_yn = (fetch_instruct[6:0] == `I_TYPE_JALR) &&
                           link_register_yn(fetch_instruct[19:15]) &&
                           (!link_register_yn(fetch_instruct[11:7]) ||
                            (fetch_instruct[11:7] != fetch_instruct[19:15]));

    assign jal_immediate = {{(AWIDTH-21){fetch_instruct[31]}},
                            fetch_instruct[31], fetch_instruct[19:12],
                            fetch_instruct[20], fetch_instruct[30:21], 1'b0};

    always_comb begin
        predict_taken = 1'b0;
        prediction_target = fetch_PC + AWIDTH'(4);

        case (fetch_instruct[6:0])
            `B_TYPE: begin
                predict_taken = bht_guess && btb_hit;
                if (btb_hit)
                    prediction_target = btb_targ;
            end
            `J_TYPE: begin
                predict_taken = 1'b1;
                prediction_target = fetch_PC + jal_immediate;
            end
            `I_TYPE_JALR: begin
                if (fetch_return_yn && ras_valid) begin
                    predict_taken = 1'b1;
                    prediction_target = ras_targ;
                end else if (btb_hit) begin
                    predict_taken = 1'b1;
                    prediction_target = btb_targ;
                end
            end
            default: begin
                predict_taken = 1'b0;
                prediction_target = fetch_PC + AWIDTH'(4);
            end
        endcase
    end

    always_comb begin
        redirect = 1'b0;
        redirect_target = actual_taken ? actual_target : (execute_PC + AWIDTH'(4));
        if (execute_val) begin
            if (execute_predict_taken != actual_taken)
                redirect = 1'b1;
            else if (actual_taken && execute_predict_taken &&
                     (executeprediction_target != actual_target))
                redirect = 1'b1;
        end
    end
endmodule : branch_logic_control
