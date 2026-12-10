/*
 * Module: rv_core
 *
 * Description: Top level module that will contain sub-module instantiations.
 *
 * Inputs:
 * 1) clk
 * 2) reset signal
 */
//==

`include "constants.svh"

module rv_core #(
    parameter int AWIDTH = 32,
    parameter int DWIDTH = 32
)(
    input logic clk,
    input logic reset,
    output logic busy
);

    logic [12:0] ctrl_reg [3];

    // Global history width must equal the BHT index width (see branch_logic_control).
    localparam int BHT_ENTRIES = 512;
    localparam int GHIST_W = $clog2(BHT_ENTRIES);
    localparam int LHT_ENTRIES = 32;
    // No longer used: direction prediction is now done by tournament_predictor
    // (local + global + chooser). Kept so the branch_logic port connection still compiles.
    localparam bit USE_LOCAL_HISTORY = 1'b0;

    // ---------- FETCH STAGE ----------- //
    logic [AWIDTH-1:0] f_pc, pc;
    logic [DWIDTH-1:0] f_insn;
    logic pc_en;
    logic stall, flush;
    logic jump_branch;
    logic execute_redirect;
    logic [AWIDTH-1:0] execute_redirect_target;
    logic fetch_prediction_taken;
    logic [AWIDTH-1:0] fetch_prediction_target;
    logic [GHIST_W-1:0] fetch_ghist;
    logic [GHIST_W-1:0] fetch_lhist;
    // Each predictor's own guess for the branch being fetched (1 = taken).
    // Carried down the pipeline so the chooser can later check who was right.
    logic fetch_pred_local, fetch_pred_global;

    // Predicted redirects happen in Fetch without flushing.
    // Execute redirects correct mispredictions and flush younger instructions.
    assign jump_branch = execute_redirect || fetch_prediction_taken;
    assign f_pc = execute_redirect ? execute_redirect_target :
                  (fetch_prediction_taken ? fetch_prediction_target : pc);

    stall_flush_logic stall_flush (
        .hazard_i(load_use_hazard),
        .br_jump_i(execute_redirect),
        .pc_en_o(pc_en),
        .stall_o(stall),
        .flush_o(flush)
    );

    fetch #(
        .AWIDTH(32),
        .DWIDTH(32),
        .BASEADDR(32'h01000000)
    ) fetch1 (
        .clk(clk),
        .rst(reset),
        .next_pc_i(f_pc),
        .pc_en_i(pc_en),
        .jump_branch_i(jump_branch),
        .pc_o(pc),
        .insn_o()
    );

    // ----- F/D PIPELINE REGISTER ------ //
    logic [DWIDTH-1:0] d_insn;
    logic [AWIDTH-1:0] d_pc;
    logic d_prediction_taken;
    logic [AWIDTH-1:0] d_prediction_target;
    logic [GHIST_W-1:0] d_ghist;
    logic [GHIST_W-1:0] d_lhist;
    // Fetch/Decode copies of the two guesses (the "note" travelling with the branch).
    logic d_pred_local, d_pred_global;

    always_ff @(posedge clk) begin
        if (reset || flush) begin
            d_insn <= `NOP;
            d_pc <= '0;
            d_prediction_taken <= 1'b0;
            d_prediction_target <= '0;
            d_ghist <= '0;
            d_lhist <= '0;
            // Bubble in Decode: clear the note so a discarded branch's guesses
            // can never reach Execute and train the chooser.
            d_pred_local <= 1'b0;
            d_pred_global <= 1'b0;
        end
        else if (!stall) begin
            d_insn <= f_insn;
            d_pc <= pc;
            d_prediction_taken <= fetch_prediction_taken;
            d_prediction_target <= fetch_prediction_target;
            d_ghist <= fetch_ghist;
            d_lhist <= fetch_lhist;
            // Capture both guesses when the instruction moves into Decode.
            // Inside !stall, so a stalled branch keeps its own note.
            d_pred_local <= fetch_pred_local;
            d_pred_global <= fetch_pred_global;
        end
    end

    // ---------- DECODE STAGE ---------- //
    logic [6:0] d_opcode;
    logic [4:0] d_rd;
    logic [4:0] d_rs1;
    logic [4:0] d_rs2;
    logic [6:0] d_funct7;
    logic [2:0] d_funct3;
    logic [4:0] d_shamt;
    logic [DWIDTH-1:0] d_imm;

    decode #(
        .AWIDTH(32),
        .DWIDTH(32)
    ) decode1 (
        .clk(clk),
        .rst(reset),
        .insn_i(d_insn),
        .pc_i(d_pc),
        .pc_o(),
        .insn_o(),
        .opcode_o(d_opcode),
        .rd_o(d_rd),
        .rs1_o(d_rs1),
        .rs2_o(d_rs2),
        .funct7_o(d_funct7),
        .funct3_o(d_funct3),
        .shamt_o(d_shamt),
        .imm_o(d_imm)
    );

    // Immediate generator signals
    logic [DWIDTH-1:0] igen_imm;
    assign d_imm = igen_imm;
    assign d_shamt = igen_imm[4:0];

    igen #(
        .DWIDTH(32)
    ) igen1 (
        .opcode_i(d_opcode),
        .insn_i(d_insn),
        .imm_o(igen_imm)
    );

    // ---------- CONTROL --------------- //
    wire c_pcsel;
    wire c_immsel;
    wire c_regwren;
    wire c_rs1sel;
    wire c_rs2sel;
    wire c_memren;
    wire c_memwren;
    wire [1:0] c_wbsel;
    wire [3:0] c_alusel;

    control #(
        .DWIDTH(32)
    ) control1 (
        .insn_i(d_insn),
        .opcode_i(d_opcode),
        .funct7_i(d_funct7),
        .funct3_i(d_funct3),
        .pcsel_o(c_pcsel),
        .immsel_o(c_immsel),
        .regwren_o(c_regwren),
        .rs1sel_o(c_rs1sel),
        .rs2sel_o(c_rs2sel),
        .memren_o(c_memren),
        .memwren_o(c_memwren),
        .wbsel_o(c_wbsel),
        .alusel_o(c_alusel)
    );

    logic [12:0] d_ctrl_bus;

    assign d_ctrl_bus[`PCSEL] = c_pcsel;
    assign d_ctrl_bus[`IMMSEL] = c_immsel;
    assign d_ctrl_bus[`REGWREN] = c_regwren;
    assign d_ctrl_bus[`RS1SEL] = c_rs1sel;
    assign d_ctrl_bus[`RS2SEL] = c_rs2sel;
    assign d_ctrl_bus[`MEMREN] = c_memren;
    assign d_ctrl_bus[`MEMWREN] = c_memwren;
    assign d_ctrl_bus[`WBSEL] = c_wbsel;
    assign d_ctrl_bus[`ALUSEL] = c_alusel;

    // ---------- REGISTER FILE ------- //
    logic [DWIDTH-1:0] r_rs1data, r_rs2data;

    register_file #(
        .DWIDTH(DWIDTH)
    ) register_file1 (
        .clk(clk),
        .rst(reset),
        .rs1_i(d_rs1),
        .rs2_i(d_rs2),
        .rd_i(wb_rd),
        .datawb_i(wb_data),
        .regwren_i(wb_regwren),
        .rs1data_o(r_rs1data),
        .rs2data_o(r_rs2data)
    );

    // ----- D/X PIPELINE REGISTER ------ //
    logic [AWIDTH-1:0] e_pc;
    logic [4:0] e_rd;
    logic [4:0] e_rs1;
    logic [4:0] e_rs2;
    logic [DWIDTH-1:0] e_rs1data;
    logic [DWIDTH-1:0] e_rs2data;
    logic [DWIDTH-1:0] e_imm;
    logic e_prediction_taken;
    logic [AWIDTH-1:0] e_prediction_target;
    logic [GHIST_W-1:0] e_ghist;
    logic [GHIST_W-1:0] e_lhist;
    // Decode/Execute copies of the two guesses. Used at Execute to train the chooser.
    logic e_pred_local, e_pred_global;
    logic [2:0] e_funct3;
    logic [6:0] e_opcode;
    logic [DWIDTH-1:0] e_insn;

    always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[0] <= '0;
            e_rd <= '0;
            e_pc <= '0;
            e_rs1 <= '0;
            e_rs2 <= '0;
            e_rs1data <= '0;
            e_rs2data <= '0;
            e_imm <= '0;
            e_prediction_taken <= 1'b0;
            e_prediction_target <= '0;
            e_ghist <= '0;
            e_lhist <= '0;
            // Start with no recorded guesses after reset.
            e_pred_local <= 1'b0;
            e_pred_global <= 1'b0;
            e_funct3 <= '0;
            e_opcode <= '0;
        end
        else begin
            ctrl_reg[0] <= (flush || stall) ? '0 : d_ctrl_bus;
            e_pc <= d_pc;
            e_rd <= d_rd;
            e_rs1 <= d_rs1;
            e_rs2 <= d_rs2;
            e_rs1data <= r_rs1data;
            e_rs2data <= r_rs2data;
            e_imm <= d_imm;
            e_prediction_taken <= (flush || stall) ? 1'b0 : d_prediction_taken;
            e_prediction_target <= (flush || stall) ? '0 : d_prediction_target;
            e_ghist <= d_ghist;
            e_lhist <= d_lhist;
            // Move the note forward one stage, alongside the history snapshots.
            e_pred_local <= d_pred_local;
            e_pred_global <= d_pred_global;
            e_funct3 <= d_funct3;
            e_opcode <= (flush || stall) ? '0 : d_opcode;
            e_insn <= (flush || stall) ? '0 : d_insn;
        end
    end

    // Control bits for the instruction currently in X
    wire e_rs1sel = `D_X[`RS1SEL];
    wire e_rs2sel = `D_X[`RS2SEL];
    wire [3:0] e_alusel = `D_X[`ALUSEL];

    wire [1:0] e_wbsel = `D_X[`WBSEL];
    wire e_regwren = `D_X[`REGWREN];

    // ----------- STALL SIGNAL LOGIC ------------ //
    wire e_is_load = e_regwren && (e_wbsel == `WB_MEM);
    wire e_writes_nonzero = (e_rd != 5'd0);
    wire d_needs_e_rd = (e_rd == d_rs1) ||
                        (e_rd == d_rs2 && d_opcode != `S_TYPE);
    wire load_use_hazard = e_is_load && e_writes_nonzero && d_needs_e_rd;

    // ----------- MX BYPASS ------------ //
    wire m_regwren_mx = `X_M[`REGWREN];
    wire [1:0] m_wbsel_mx = `X_M[`WBSEL];
    logic [DWIDTH-1:0] m_fwd_val;

    always_comb begin
        case (m_wbsel_mx)
            `WB_PC4: m_fwd_val = m_pc + 32'd4;
            `WB_IMM: m_fwd_val = m_imm;
            default: m_fwd_val = m_res;
        endcase
    end

    wire m_fwd_valid = m_regwren_mx && (m_rd != 5'd0) &&
                       (m_wbsel_mx != `WB_MEM);
    wire mx_fwd_rs1 = m_fwd_valid && (m_rd == e_rs1);
    wire mx_fwd_rs2 = m_fwd_valid && (m_rd == e_rs2);

    // ----------- WX BYPASS ------------ //
    wire wb_fwd_valid = wb_regwren && (wb_rd != 5'd0);
    wire wx_fwd_rs1 = wb_fwd_valid && (wb_rd == e_rs1);
    wire wx_fwd_rs2 = wb_fwd_valid && (wb_rd == e_rs2);

    // ---------- COMMON FWD ------------ //
    logic [DWIDTH-1:0] e_rs1data_fwd, e_rs2data_fwd;

    assign e_rs1data_fwd = mx_fwd_rs1 ? m_fwd_val :
                           (wx_fwd_rs1 ? wb_data : e_rs1data);

    assign e_rs2data_fwd = mx_fwd_rs2 ? m_fwd_val :
                           (wx_fwd_rs2 ? wb_data : e_rs2data);

    // ---------- EXECUTE STAGE --------- //
    logic [DWIDTH-1:0] e_alu_A, e_alu_B, e_mux_B, e_res;

    assign e_alu_A = e_rs1sel ? e_rs1data_fwd : e_pc;
    assign e_mux_B = e_rs2data_fwd;
    assign e_alu_B = e_rs2sel ? e_mux_B : e_imm;

    alu #(
        .DWIDTH(DWIDTH),
        .AWIDTH(AWIDTH)
    ) e_alu1 (
        .pc_i(e_pc),
        .rs1_i(e_alu_A),
        .rs2_i(e_alu_B),
        .opcode_i(e_opcode),
        .imm_i(e_imm),
        .alusel_i(e_alusel),
        .res_o(e_res)
    );

    // Central branch prediction, history, target and return-address logic.
    branch_logic_control #(
        .AWIDTH(AWIDTH),
        .DWIDTH(DWIDTH),
        .BHT_ENTRIES(BHT_ENTRIES),
        .LHT_ENTRIES(LHT_ENTRIES),
        .USE_LOCAL_HISTORY(USE_LOCAL_HISTORY)
    ) branch_logic (
        .clk(clk),
        .rst(reset),
        .fetch_PC(pc),
        .fetch_instruct(f_insn),
        .predict_taken(fetch_prediction_taken),
        .prediction_target(fetch_prediction_target),
        .fetch_ghist(fetch_ghist),
        .fetch_lhist(fetch_lhist),
        // New outputs: what the local and global predictors each guessed at Fetch.
        .fetch_pred_local(fetch_pred_local),
        .fetch_pred_global(fetch_pred_global),
        .fetch_accept(!stall && !flush),
        .execute_PC(e_pc),
        .execute_opcode(e_opcode),
        .executeFunct3(e_funct3),
        .execute_RD(e_rd),
        .execute_RS1(e_rs1),
        .execute_op1(e_alu_A),
        .execute_op2(e_alu_B),
        .execute_target(e_res),
        .execute_predict_taken(e_prediction_taken),
        .executeprediction_target(e_prediction_target),
        .execute_ghist(e_ghist),
        .execute_lhist(e_lhist),
        // New inputs: the same two guesses, returned at Execute so the
        // chooser can see who was right.
        .execute_pred_local(e_pred_local),
        .execute_pred_global(e_pred_global),
        .redirect(execute_redirect),
        .redirect_target(execute_redirect_target)
    );

    // ----- X/M PIPELINE REGISTER ------ //
    logic [AWIDTH-1:0] m_pc;
    logic [4:0] m_rd;
    logic [4:0] m_rs2;
    logic [DWIDTH-1:0] m_imm;
    logic [DWIDTH-1:0] m_res;
    logic [DWIDTH-1:0] m_storedata;
    logic [2:0] m_funct3;
    logic [DWIDTH-1:0] m_insn;

    always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[1] <= '0;
            m_pc <= '0;
            m_rd <= '0;
            m_rs2 <= '0;
            m_imm <= '0;
            m_res <= '0;
            m_storedata <= '0;
            m_funct3 <= '0;
        end
        else begin
            ctrl_reg[1] <= `D_X;
            m_pc <= e_pc;
            m_rd <= e_rd;
            m_rs2 <= e_rs2;
            m_imm <= e_imm;
            m_res <= e_res;
            m_storedata <= e_mux_B;
            m_funct3 <= e_funct3;
            m_insn <= e_insn;
        end
    end

    // Control bits for the instruction currently in M
    wire m_memren = `X_M[`MEMREN];
    wire m_memwren = `X_M[`MEMWREN];

    // ----------- WM BYPASS ------------ //
    wire wm_fwd_rs2 = wb_fwd_valid && (wb_rd == m_rs2);

    logic [DWIDTH-1:0] m_storedata_fwd;
    assign m_storedata_fwd = wm_fwd_rs2 ? wb_data : m_storedata;

    // ---------- MEMORY STAGE ---------- //
    logic insn_en;
    logic [DWIDTH-1:0] m_data_o;

    assign insn_en = !reset;

    memory #(
        .AWIDTH(32),
        .DWIDTH(32),
        .OWIDTH(2),
        .BASE_ADDR(32'h01000000)
    ) memory1 (
        .clk(clk),
        .rst(reset),
        .pc_i(pc),
        .addr_i(m_res),
        .data_i(m_storedata_fwd),
        .funct3_i(m_funct3),
        .memren_i(m_memren),
        .memwren_i(m_memwren),
        .insnen_i(insn_en),
        .insn_o(f_insn),
        .data_o(m_data_o)
    );

    // ---------- M/WB PIPELINE REGISTER ---------- //
    logic [AWIDTH-1:0] wb_pc;
    logic [4:0] wb_rd;
    logic [DWIDTH-1:0] wb_imm;
    logic [DWIDTH-1:0] wb_res;
    logic [DWIDTH-1:0] wb_memdata;
    logic [DWIDTH-1:0] wb_insn;

    always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[2] <= '0;
            wb_pc <= '0;
            wb_rd <= '0;
            wb_imm <= '0;
            wb_res <= '0;
            wb_memdata <= '0;
        end
        else begin
            ctrl_reg[2] <= `X_M;
            wb_pc <= m_pc;
            wb_rd <= m_rd;
            wb_imm <= m_imm;
            wb_res <= m_res;
            wb_memdata <= m_data_o;
            wb_insn <= m_insn;
        end
    end

    // Control bits for the instruction currently in WB
    wire wb_regwren = `M_W[`REGWREN];
    wire [1:0] wb_wbsel = `M_W[`WBSEL];

    // ---------- WRITEBACK STAGE ------- //
    logic [DWIDTH-1:0] wb_data;

    writeback #(
        .DWIDTH(DWIDTH),
        .AWIDTH(AWIDTH)
    ) wb_wb1 (
        .pc_i(wb_pc),
        .alu_res_i(wb_res),
        .memory_data_i(wb_memdata),
        .wbsel_i(wb_wbsel),
        .imm_i(wb_imm),
        .writeback_data_o(wb_data)
    );

    assign busy = (c_regwren || c_memren || c_memwren);

endmodule : rv_core

//==
