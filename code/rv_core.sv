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
    // Logic hole 1 (LH1) : In fetch, determining next PC on a jump/branch
    //               that will feed into jump_branch_i port in fetch module.
    //               No changes are necessary in fetch logic (fetch.sv)
	// RESOLVED
    // fetch signals
    logic [AWIDTH-1:0] f_pc, pc;
    logic [DWIDTH-1:0] f_insn;
    logic pc_en;
    logic stall, flush;
	logic jump_branch;
	
	assign jump_branch = c_pcsel || e_brtaken;
	assign f_pc = jump_branch ? {e_res[AWIDTH-1:1], 1'b0} : pc;

    // stall and flush logic instantiation
    // For stage 1, you do not need to modify this
    stall_flush_logic stall_flush (
        .hazard_i(1'b0),
        .br_jump_i(jump_branch),
        .pc_en_o(pc_en),
        .stall_o(stall),
        .flush_o(flush)
    );

    // fetch instantiation
    fetch #(
        .AWIDTH(32),
        .DWIDTH(32),
        .BASEADDR(32'h01000000)
    ) fetch1 (
        .clk(clk),
        .rst(reset),
        .next_pc_i(f_pc),
        .pc_en_i(1'b1),
        .jump_branch_i(jump_branch),
        .pc_o(pc),
        .insn_o(f_insn)
    );

	// ----- F/D PIPELINE REGISTER ------ //
    logic [DWIDTH-1:0] d_insn;
    logic [AWIDTH-1:0] d_pc;
	
	always_ff @(posedge clk && posedge reset) begin
        if (reset) begin
            d_insn <= `NOP;
            d_pc   <= '0;
        end
        else if (flush) begin
            d_insn <= `NOP;
            d_pc   <= pc;
        end
        else if (!stall) begin
            d_insn <= f_insn;
            d_pc   <= pc;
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
    logic [DWIDTH-1:0] d_insn;
    logic [AWIDTH-1:0] d_pc;

    // Logic hole 2 (LH2): Please see decode.sv for details on LH2
    // decode instantiation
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

    // Logic hole 3 (LH3): Please see igen.sv for details on LH3
    // immediate generator instantiation
	// RESOLVED
    igen #(
        .DWIDTH(32)
    ) igen1 (
        .opcode_i(d_opcode),
        .insn_i(d_insn),
        .imm_o(igen_imm)
    );

    // ---------- CONTROL --------------- //
    // Logic hole 4 (LH4): Please see control.sv for details on LH4
    // control signals
	// RESOLVED
    wire c_pcsel;
    wire c_immsel;
    wire c_regwren;
    wire c_rs1sel;
    wire c_rs2sel;
    wire c_memren;
    wire c_memwren;
    wire [1:0] c_wbsel;
    wire [3:0] c_alusel;
    // control instantiation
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
      .rd_i(d_rd),
      .datawb_i(wb_data),
      .regwren_i(c_regwren),
      .rs1data_o(r_rs1data),
      .rs2data_o(r_rs2data)
    );
	
	// ----- D/X PIPELINE REGISTER ------ //
	logic [AWIDTH-1:0]	e_pc;
	logic [4:0]			e_rd;
    logic [DWIDTH-1:0]	e_rs1data;
    logic [DWIDTH-1:0]	e_rs2data;
    logic [DWIDTH-1:0]	e_imm;
    logic [2:0]			e_funct3;
    logic [6:0]			e_funct7;
    logic [6:0]			e_opcode;
	
	always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[0]	<= '0;
			e_rd		<= '0;
            e_pc		<= '0;
            e_rs1data	<= '0;
            e_rs2data	<= '0;
            e_imm		<= '0;
            e_funct3	<= '0;
            e_funct7	<= '0;
            e_opcode	<= '0;
        end
        else begin
            // Squash the instruction currently in D as it moves into X.
            ctrl_reg[0]	<= flush ? '0 : d_ctrl_bus;
            e_pc		<= d_pc;
			e_rd		<= d_rd;
            e_rs1data	<= r_rs1data;
            e_rs2data	<= r_rs2data;
            e_imm		<= d_imm;
            e_funct3	<= d_funct3;
            e_funct7	<= d_funct7;
            e_opcode	<= d_opcode;
        end
    end
	
	// control bits for the instruction currently in X
    wire e_pcsel		= `D_X[`PCSEL];
    wire e_rs1sel		= `D_X[`RS1SEL];
    wire e_rs2sel		= `D_X[`RS2SEL];
    wire [3:0] e_alusel = `D_X[`ALUSEL];

    // ---------- EXECUTE STAGE --------- //
    // execute signals
    logic [DWIDTH - 1:0] e_alu_A, e_alu_B, e_mux_B, e_res;
    logic e_brtaken;
	

    // Logic hole 5 (LH5): Complete the logic to determine the inputs to the ALU
    //                     alu_A, mux_B, alu_B
	// RESOLVED

    assign e_alu_A = e_rs1sel ? e_rs1data : e_pc;
	assign e_mux_B = e_rs2data;
	assign e_alu_B = e_rs2sel ? e_mux_B : e_imm;

    // Logic hole 6 (LH6): Please see execute.sv for details on LH6
    // Execute instantiation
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
	
	// ----- X/M PIPELINE REGISTER ------ //
    logic [AWIDTH-1:0]	m_pc;
    logic [4:0]			m_rd;
    logic [DWIDTH-1:0]	m_imm;
    logic [DWIDTH-1:0]	m_res;
    logic [DWIDTH-1:0]	m_storedata;
    logic [2:0]			m_funct3;
 
    always_ff @(posedge clk) begin
        if (reset) begin
            ctrl_reg[1]	<= '0;
            m_pc		<= '0;
            m_rd		<= '0;
            m_imm		<= '0;
            m_res		<= '0;
            m_storedata	<= '0;
            m_funct3	<= '0;
        end
        else begin
            // No flush here: this instruction is older than / is branch
            ctrl_reg[1]	<= `D_X;
            m_pc		<= x_pc;
            m_rd		<= x_rd;
            m_imm		<= x_imm;
            m_res		<= x_res;
            m_storedata	<= x_mux_b;
            m_funct3	<= x_funct3;
        end
    end
	
	// control bits for the instruction currently in M
    wire m_memren  = `X_M[`MEMREN];
    wire m_memwren = `X_M[`MEMWREN];

    // ---------- MEMORY STAGE ---------- //
    logic insn_en;
    logic [DWIDTH-1:0] m_data_o;

    // Read instruction from memory only if no reset.
    assign insn_en = 1'b1;

    // Memory instantiation
    memory #(
        .AWIDTH(32),
        .DWIDTH(32),
        .OWIDTH(2),
        .BASE_ADDR(32'h01000000)
        ) memory1 (
        .clk(clk),
        .rst(reset),
        .pc_i(m_pc),
        .addr_i(m_res),
        .data_i(m_storedata),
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
        end
    end
 
    // control bits for the instruction currently in WB
    wire wb_regwren    = `M_W[`REGWREN];
    wire [1:0] wb_wbsel = `M_W[`WBSEL];

    // ---------- WRITEBACK STAGE ------- //
    // Logic hole 7 (LH7): Please see writeback.sv for details on LH7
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

    // This is to get yosys to synthesize the design
    assign busy = (c_regwren || c_memren || c_memwren);

endmodule : rv_core
