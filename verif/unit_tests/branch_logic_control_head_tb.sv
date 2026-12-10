`timescale 1ns/1ps

`include "constants.svh"
`include "branch_logic_control.sv"

`ifndef TIMEOUT
  `define TIMEOUT 32'd200000   // in ns (no clock in this bench)
`endif

module branch_logic_control_head_tb;

	localparam int DW = 32;

	/*
	 * DUT
	 */
	logic [6:0]    opcode_in = '0;
	logic [2:0]    funct3_in = '0;
	logic [DW-1:0] rs1_in    = '0;
	logic [DW-1:0] rs2_in    = '0;
	logic          branch_equal_to_out;
	logic          branch_less_than_out;

	branch_logic_control_head #(
		.DWIDTH(DW)
	) dut (
		.opcode_in           (opcode_in),
		.funct3_in           (funct3_in),
		.rs1_in              (rs1_in),
		.rs2_in              (rs2_in),
		.branch_equal_to_out (branch_equal_to_out),
		.branch_less_than_out(branch_less_than_out)
	);

	int errors = 0;
	int checks = 0;

	// Reference: unsigned compare for BLTU/BGEU, signed otherwise
	function automatic logic ref_lt(input logic [2:0] f3, input logic [DW-1:0] a, input logic [DW-1:0] b);
		if (f3 == `F3_BLTU || f3 == `F3_BGEU) return (a < b);
		else                                   return ($signed(a) < $signed(b));
	endfunction

	task automatic apply_and_check(input logic [2:0] f3, input logic [DW-1:0] a,
	                               input logic [DW-1:0] b, input string name);
		opcode_in = `B_TYPE;
		funct3_in = f3;
		rs1_in    = a;
		rs2_in    = b;
		#1;
		checks++;
		if (branch_equal_to_out !== (a == b)) begin
			errors++;
			$display("[FAIL] %s eq (a=%h b=%h got %b)", name, a, b, branch_equal_to_out);
		end
		// less-than is only meaningful for the four ordering branches
		if (f3 == `F3_BLT || f3 == `F3_BGE || f3 == `F3_BLTU || f3 == `F3_BGEU) begin
			checks++;
			if (branch_less_than_out !== ref_lt(f3, a, b)) begin
				errors++;
				$display("[FAIL] %s lt (f3=%b a=%h b=%h got %b exp %b)", name, f3, a, b, branch_less_than_out, ref_lt(f3, a, b));
			end
		end
	endtask

	// ------------------------------------------------------------------------
	// Tests
	// ------------------------------------------------------------------------
	initial begin
		// T1: non-branch opcodes produce no compare results
		opcode_in = 7'b0010011;   // OP-IMM (ADDI)
		funct3_in = `F3_BEQ;
		rs1_in = 32'h5; rs2_in = 32'h5;
		#1;
		checks++;
		if (branch_equal_to_out !== 1'b0 || branch_less_than_out !== 1'b0) begin
			errors++;
			$display("[FAIL] T1 non-branch opcode should not assert outputs");
		end

		// T2: equality for every B-type funct3, equal and unequal operands
		for (int f = 0; f < 8; f++) begin
			apply_and_check(3'(f), 32'h1234_5678, 32'h1234_5678, $sformatf("T2 eq f3=%0d", f));
			apply_and_check(3'(f), 32'h1234_5678, 32'h1234_5679, $sformatf("T2 neq f3=%0d", f));
		end

		// T3: signed vs unsigned boundary cases
		apply_and_check(`F3_BLT,  32'hFFFF_FFFF, 32'h0000_0001, "T3 -1 < 1 signed");
		apply_and_check(`F3_BLTU, 32'hFFFF_FFFF, 32'h0000_0001, "T3 0xFFFFFFFF < 1 unsigned");
		apply_and_check(`F3_BGE,  32'hFFFF_FFFF, 32'h0000_0001, "T3 -1 >= 1 signed (false)");
		apply_and_check(`F3_BGEU, 32'hFFFF_FFFF, 32'h0000_0001, "T3 0xFFFFFFFF >= 1 unsigned (true)");
		apply_and_check(`F3_BLT,  32'h8000_0000, 32'h7FFF_FFFF, "T3 INT_MIN < INT_MAX signed");
		apply_and_check(`F3_BLTU, 32'h8000_0000, 32'h7FFF_FFFF, "T3 0x80000000 < 0x7FFFFFFF unsigned (false)");
		apply_and_check(`F3_BLT,  32'h0000_0000, 32'h0000_0000, "T3 equal operands not less-than");
		apply_and_check(`F3_BGE,  32'h0000_0000, 32'h0000_0000, "T3 equal operands are >=");
		apply_and_check(`F3_BLT,  32'h0000_0003, 32'h0000_0007, "T3 3 < 7");
		apply_and_check(`F3_BGE,  32'h0000_0007, 32'h0000_0003, "T3 7 >= 3");

		// ---------------- summary ----------------
		$display("=========================================");
		$display("BLC head testbench: %0d checks, %0d errors", checks, errors);
		if (errors == 0) $display("Test Passed");
		else             $display("Test Failed");
		$display("=========================================");
		$finish;
	end

	// Combinational bench: time-based watchdog only (no clock)
	initial begin
		#(`TIMEOUT);
		$display("========== Simulation TIMEOUT!!! ==========");
		$finish;
	end

	initial begin
		$dumpfile("branch_logic_control_head_tb.vcd");
		$dumpvars(0, branch_logic_control_head_tb);
		$system("date");
	end

endmodule : branch_logic_control_head_tb
