/*
 * Module: rv_core
 *
 * Description: Top level module that will contain sub-module instantiations.
 *
 * Inputs:
 * 1) clk
 * 2) reset signal
 */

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
	
    // ---------- FETCH STAGE ----------- //
    // fetch signals
    logic [AWIDTH-1:0] f_pc, pc;
    logic [DWIDTH-1:0] f_insn;
    logic pc_en;
    logic stall, flush;
	
	// branch predictor (fetch side)
    logic [AWIDTH-1:0] bp_next_pc;
    logic              bp_taken;
    logic [AWIDTH-1:0] f_pred_next;
    assign f_pred_next = bp_next_pc;

    // execute side redirect
    logic              e_valid;      // X holds a real instruction (not a bubble)
    logic              e_cf_taken;   // actual control flow change: taken branch or jump
    logic [AWIDTH-1:0] e_actual_next;// actual next PC of the instruction in X
    logic [AWIDTH-1:0] e_pred_next;  // predicted next PC of the instruction in X
    logic              x_redirect;   // mispredict: flush and redirect
    logic              fetch_redirect;

    assign x_redirect     = e_valid && (e_actual_next != e_pred_next);
    assign fetch_redirect = x_redirect || bp_taken;
    assign f_pc           = x_redirect ? e_actual_next : (bp_taken ? bp_next_pc : pc);

    stall_flush_logic stall_flush (
		.hazard_i(load_use_hazard),
        .br_jump_i(x_redirect),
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
        .jump_branch_i(fetch_redirect),
        .pc_o(pc),
        .insn_o()
    );

	// ----- F/D PIPELINE REGISTER ------ //
    logic [DWIDTH-1:0] d_insn;
    logic [AWIDTH-1:0] d_pc;
	logic [AWIDTH-1:0] d_pred_next;
    logic              d_valid;
	
	always_ff @(posedge clk) begin
        if (reset || flush) begin
            d_insn <= `NOP;
            d_pc   <= '0;
			d_pred_next <= '0;
            d_valid     <= 1'b0;
        end
        else if (!stall) begin
            d_insn      <= f_insn;
            d_pc        <= pc;
            d_pred_next <= f_pred_next;
            d_valid     <= 1'b1;
        end
    end

    // ---------- DECODE STAGE ---------- //
    // decode signals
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

    // immediate generator signals
    logic [DWIDTH - 1:0] igen_imm;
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
    assign d_ctrl_bus[`PCSEL]	= c_pcsel;
    assign d_ctrl_bus[`IMMSEL]	= c_immsel;
    assign d_ctrl_bus[`REGWREN]	= c_regwren;
    assign d_ctrl_bus[`RS1SEL]	= c_rs1sel;
    assign d_ctrl_bus[`RS2SEL]	= c_rs2sel;
    assign d_ctrl_bus[`MEMREN]	= c_memren;
    assign d_ctrl_bus[`MEMWREN]	= c_memwren;
    assign d_ctrl_bus[`WBSEL]	= c_wbsel;
    assign d_ctrl_bus[`ALUSEL]	= c_alusel;
	
	// ---------- REGISTER FILE ------- //
	// register file signals
    logic [DWIDTH - 1:0] r_rs1data, r_rs2data;
	
    // Register file instantiation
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
	logic [AWIDTH-1:0]	e_pc;
	logic [4:0]			e_rd;
	logic [4:0]			e_rs1;
	logic [4:0]			e_rs2;
    logic [DWIDTH-1:0]	e_rs1data;
    logic [DWIDTH-1:0]	e_rs2data;
    logic [DWIDTH-1:0]	e_imm;
    logic [2:0]			e_funct3;
    logic [6:0]			e_funct7;
    logic [6:0]			e_opcode;
	// testing var
	logic [DWIDTH-1:0]	e_insn;
	
	always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[0]	<= '0;
			e_rd		<= '0;
            e_pc		<= '0;
            e_rs1		<= '0;
            e_rs2		<= '0;
            e_rs1data	<= '0;
            e_rs2data	<= '0;
            e_imm		<= '0;
            e_funct3	<= '0;
            e_funct7	<= '0;
            e_opcode    <= '0;
            e_pred_next <= '0;
            e_valid     <= 1'b0;
        end
        else begin
            // Squash the instruction currently in D as it moves into X.
            ctrl_reg[0]	<= (flush || stall) ? '0 : d_ctrl_bus;
            e_pc		<= d_pc;
			e_rd		<= d_rd;
			e_rs1		<= d_rs1;
			e_rs2		<= d_rs2;
            e_rs1data	<= r_rs1data;
            e_rs2data	<= r_rs2data;
            e_imm		<= d_imm;
            e_funct3	<= d_funct3;
            e_funct7	<= d_funct7;
            e_opcode	<= (flush || stall) ? '0 : d_opcode;
			e_pred_next <= d_pred_next;
            // A bubble (flush or stall) must never redirect fetch.
            e_valid     <= d_valid && !(flush || stall);
            // testing var
            e_insn       <= (flush || stall) ? '0 : d_insn;
        end
    end
	
	// control bits for the instruction currently in X
    wire e_pcsel		= `D_X[`PCSEL];
    wire e_rs1sel		= `D_X[`RS1SEL];
    wire e_rs2sel		= `D_X[`RS2SEL];
    wire [3:0] e_alusel = `D_X[`ALUSEL];

	//New wires for stall signal
    wire [1:0] e_wbsel  = `D_X[`WBSEL];
	wire e_regwren      = `D_X[`REGWREN];
	
    // ----------- Stall signal logic ------------ //
	wire e_is_load       = e_regwren && (e_wbsel == `WB_MEM);
	wire e_writes_nonzero = (e_rd != 5'd0);
	wire d_needs_e_rd    = (e_rd == d_rs1) || (e_rd == d_rs2 && d_opcode != `S_TYPE);
	wire load_use_hazard = e_is_load && e_writes_nonzero && d_needs_e_rd;
	
	// ----------- MX BYPASS ------------ //
    wire m_regwren_mx        = `X_M[`REGWREN];
    wire [1:0] m_wbsel_mx    = `X_M[`WBSEL];
    logic [DWIDTH-1:0] m_fwd_val;
	
    always_comb begin
        case (m_wbsel_mx)
            `WB_PC4: m_fwd_val = m_pc + 32'd4;
            `WB_IMM: m_fwd_val = m_imm;
            default: m_fwd_val = m_res;
        endcase
    end
	
    wire m_fwd_valid = m_regwren_mx && (m_rd != 5'd0) && (m_wbsel_mx != `WB_MEM);
    wire mx_fwd_rs1  = m_fwd_valid && (m_rd == e_rs1);
    wire mx_fwd_rs2  = m_fwd_valid && (m_rd == e_rs2);
 
    // ----------- WX BYPASS ------------ //
    wire wb_fwd_valid = wb_regwren && (wb_rd != 5'd0);
    wire wx_fwd_rs1   = wb_fwd_valid && (wb_rd == e_rs1);
    wire wx_fwd_rs2   = wb_fwd_valid && (wb_rd == e_rs2);
 
	// ---------- COMMON FWD ------------ //
    logic [DWIDTH-1:0] e_rs1data_fwd, e_rs2data_fwd;
    assign e_rs1data_fwd = mx_fwd_rs1 ? m_fwd_val : (wx_fwd_rs1 ? wb_data : e_rs1data);
    assign e_rs2data_fwd = mx_fwd_rs2 ? m_fwd_val : (wx_fwd_rs2 ? wb_data : e_rs2data);

    // ---------- EXECUTE STAGE --------- //
    logic [DWIDTH - 1:0] e_alu_A, e_alu_B, e_mux_B, e_res;
    logic e_brtaken;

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
      .funct3_i(e_funct3),
      .funct7_i(e_funct7),
      .opcode_i(e_opcode),
      .imm_i(e_imm),
      .alusel_i(e_alusel),
      .res_o(e_res),
      .brtaken_o(e_brtaken)
    );

    // Actual next PC of the instruction in X. For a taken branch or a jump
    // this is the target in e_res. Otherwise it is sequential.
    assign e_cf_taken    = e_pcsel || e_brtaken;
    assign e_actual_next = e_cf_taken ? {e_res[AWIDTH-1:1], 1'b0} : (e_pc + AWIDTH'(4));
	
	// ----- X/M PIPELINE REGISTER ------ //
    logic [AWIDTH-1:0]	m_pc;
    logic [4:0]			m_rd;
	logic [4:0]			m_rs2;
    logic [DWIDTH-1:0]	m_imm;
    logic [DWIDTH-1:0]	m_res;
    logic [DWIDTH-1:0]	m_storedata;
    logic [2:0]			m_funct3;
	// testing var
	logic [DWIDTH-1:0]	m_insn;
 
    always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[1]	<= '0;
            m_pc		<= '0;
            m_rd		<= '0;
			m_rs2		<= '0;
            m_imm		<= '0;
            m_res		<= '0;
            m_storedata	<= '0;
            m_funct3	<= '0;
        end
        else begin
            // No flush/stall here: this instruction is older than / is branch
            ctrl_reg[1]	<= `D_X;
            m_pc		<= e_pc;
            m_rd		<= e_rd;
			m_rs2		<= e_rs2;
            m_imm		<= e_imm;
            m_res		<= e_res;
            m_storedata	<= e_mux_B;
            m_funct3	<= e_funct3;
			// testing var
			m_insn		<= e_insn;
        end
    end
	
	// control bits for the instruction currently in M
    wire m_memren  = `X_M[`MEMREN];
    wire m_memwren = `X_M[`MEMWREN];
	
	// ----------- WM BYPASS ------------ //
    wire wm_fwd_rs2 = wb_fwd_valid && (wb_rd == m_rs2);
 
    logic [DWIDTH-1:0] m_storedata_fwd;
    assign m_storedata_fwd = wm_fwd_rs2 ? wb_data : m_storedata;

    // ---------- MEMORY STAGE ---------- //
    logic insn_en;
    logic [DWIDTH-1:0] m_data_o;

    // Read instruction from memory only if no reset.
    assign insn_en = !reset;

    // Memory instantiation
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
    logic [AWIDTH-1:0]	wb_pc;
    logic [4:0]			wb_rd;
    logic [DWIDTH-1:0]	wb_imm;
    logic [DWIDTH-1:0]	wb_res;
    logic [DWIDTH-1:0]	wb_memdata;
	// testing var
	logic [DWIDTH-1:0]	wb_insn;
 
    always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[2]	<= '0;
            wb_pc		<= '0;
            wb_rd		<= '0;
            wb_imm		<= '0;
            wb_res		<= '0;
            wb_memdata	<= '0;
        end
        else begin
            ctrl_reg[2]	<= `X_M;
            wb_pc		<= m_pc;
            wb_rd		<= m_rd;
            wb_imm		<= m_imm;
            wb_res		<= m_res;
            wb_memdata	<= m_data_o;
			// testing var
			wb_insn		<= m_insn;
        end
    end
 
    // control bits for the instruction currently in WB
    wire wb_regwren     = `M_W[`REGWREN];
    wire [1:0] wb_wbsel = `M_W[`WBSEL];

    // ---------- WRITEBACK STAGE ------- //
    // write back signals
    logic [DWIDTH-1:0] wb_data;
    // write back instantiation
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
	
	// -------- BRANCH PREDICTOR -------- //
	localparam int CORR_ENTRIES = 32;
	localparam int SIMP_ENTRIES = 32;
	localparam int CHSR_ENTRIES = 32;
	localparam int BP_HW        = $clog2(CORR_ENTRIES);
	
	typedef struct packed {
		logic 			  taken;
		logic 			  corr;
		logic 			  simp;
		logic [BP_HW-1:0] hist;
	} bp_meta_t;
	
	bp_meta_t bp_f;
	bp_meta_t bp_d;
	bp_meta_t bp_x;
	
	logic			  bp_corr, bp_simp;
	logic [BP_HW-1:0] bp_hist;
	
	// BTB + hybrid direction predictor
    bp_frontend #(
        .AWIDTH(AWIDTH),
        .CORR_ENTRIES(CORR_ENTRIES),
        .SIMP_ENTRIES(SIMP_ENTRIES),
        .CHSR_ENTRIES(CHSR_ENTRIES)
    ) u_bp_frontend (
        .clk(clk),
        .rst(reset),
        // prediction at fetch
        .fetch_pc_i(pc),
        .next_pc_o(bp_next_pc),
        .pred_taken_o(bp_taken),
        .btb_hit_o(),
        .pred_hist_o(bp_hist),
        .pred_corr_o(bp_corr),
        .pred_simp_o(bp_simp),
        // resolution at execute
        .resolve_en_i(e_opcode == `B_TYPE),
        .resolve_pc_i(e_pc),
        .resolve_target_i(e_res),        // branch target from the ALU
        .resolve_taken_i(e_brtaken),
        .resolve_hist_i(bp_x.hist),
        .resolve_corr_i(bp_x.corr),
        .resolve_simp_i(bp_x.simp)
    );
	
	assign bp_f = {bp_taken, bp_corr, bp_simp, bp_hist};
	
	// same rules as d_pc: zero on flush, hold on stall
	always_ff @(posedge clk) begin
		if (reset || flush) bp_d <= '0;
		else if (!stall)	bp_d <= bp_f;
	end
	// same rules as e_pc: always pass
	always_ff @(posedge clk) begin
		if (reset) bp_x <= '0;
		else	   bp_x <= bp_d;
	end

    // This is to get yosys to synthesize the design
    assign busy = (c_regwren || c_memren || c_memwren);

endmodule : rv_core
