/*
 * Module: alu
 *
 * Description: ALU implementation for execute stage.
 *
 * Inputs:
 * 1) 32-bit PC pc_i
 * 2) 32-bit rs1 data rs1_i
 * 3) 32-bit rs2 data rs2_i
 * 4) 3-bit funct3 funct3_i
 * 5) 7-bit funct7 funct7_i
 *
 * Outputs:
 * 1) 32-bit result of ALU res_o
 * 2) 1-bit branch taken signal brtaken_o
 */
//====


`include "constants.svh"

module alu #(
    parameter int DWIDTH = 32,
    parameter int AWIDTH = 32
)(
    input logic [AWIDTH-1:0] pc_i,
    input logic [DWIDTH-1:0] rs1_i,
    input logic [DWIDTH-1:0] rs2_i,
    input logic [6:0] opcode_i,
    input logic [DWIDTH-1:0] imm_i,
    input logic [3:0] alusel_i,
    output logic [DWIDTH-1:0] res_o
);

    /*
     * Combinational procedural block for ALU operations
     */
    always_comb begin
        case (alusel_i)

            // For branch, jal, and jalr instructions calculate new PC.
            // ALU_ADD has two different cases depending on a branch or not.
            `ALU_ADD: begin
                if (opcode_i == `B_TYPE) begin
                    res_o = pc_i + imm_i;
                end
                else begin
                    res_o = rs1_i + rs2_i;
                end
            end

            `ALU_SUB:  res_o = rs1_i - rs2_i;
            `ALU_AND:  res_o = rs1_i & rs2_i;
            `ALU_OR:   res_o = rs1_i | rs2_i;
            `ALU_XOR:  res_o = rs1_i ^ rs2_i;
            `ALU_SLL:  res_o = rs1_i << rs2_i[4:0];
            `ALU_SRL:  res_o = rs1_i >> rs2_i[4:0];
            `ALU_SRA:  res_o = $signed(rs1_i) >>> rs2_i[4:0];
            `ALU_SLT:  res_o = ($signed(rs1_i) < $signed(rs2_i)) ? 32'd1 : 32'd0;
            `ALU_SLTU: res_o = (rs1_i < rs2_i) ? 32'd1 : 32'd0;

            default: res_o = ZERO;

        endcase
    end

endmodule : alu

//===

