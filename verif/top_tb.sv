`include "constants.svh"

`timescale 1ns/1ps

`ifndef RESET_CYCLES
  `define RESET_CYCLES 2
`endif


module top_tb;

   logic clk = 0;
   logic rst = 1;
   always #1 clk = ~clk;

   rv_core #(
      .AWIDTH(`AWIDTH),
      .DWIDTH(`DWIDTH)
   ) hut (
      .clk(clk),
      .reset(rst),
	  .busy()
   );

   // ------------------------------------
   // Load data into memory (optional)
   // ------------------------------------
   string           data_path      = "";
   logic [31:0]     data_addr      = 32'h01010000;
   longint unsigned timeout_cycles = 2000;
   longint          word_idx;
   
   initial begin : setup
      logic [`DWIDTH-1:0] word_idx;
	  
      void'($value$plusargs("DATA_PATH=%s", data_path));
      void'($value$plusargs("DATA_ADDR=%h", data_addr));
      void'($value$plusargs("TIMEOUT=%d", timeout_cycles));
	  
      word_idx = ((data_addr - `MEM_BASE) >> 2);
   
      #0.5;

      if (data_path != "") begin
         if ((data_addr - `MEM_BASE) % 4 != 0)
            $fatal(1, "DATA_ADDR must be word-aligned");
		  
         if (data_addr < `MEM_BASE || word_idx >= `MEM_DEPTH/4)
            $fatal(1, "DATA_ADDR 0x%08h is outside memory", data_addr);
			
         $readmemh(data_path, hut.memory1.ram.main_memory, word_idx);
      end
      
      $display("perf_tb:data_path=%s data_addr=0x%08h",
            (data_path == "") ? "(none)" : data_path, data_addr);

      repeat (`RESET_CYCLES) @(posedge clk);
      @(negedge clk) rst = 0;
   end
   
   // ------------------------------------
   // Benchmark
   // ------------------------------------
   reg is_program = 0;
      
   logic [`DWIDTH-1:0] first_test_register, second_test_register;

   assign first_test_register  = hut.register_file1.x[1];
   assign second_test_register = hut.register_file1.x[10];

   // Latency counters to delay checks until instructions reach Writeback
   int ecall_delay_cnt    = 0;
   int program_delay_cnt  = 0;
   localparam int PIPELINE_CYCLES = 5; // Adjust based on your pipeline depth

   always_ff @(negedge clk) begin
      // --- ECALL TRIGGER & DELAY ---
      if (hut.wb_insn == 32'h00000073) begin
         $display("========== Simulation Completed! ==========");
         if (first_test_register == 1) begin
            $display("Test Passed");
            print_metrics(); // Call the function to print metrics
         end else begin
            $display("Test Failed");
         end
         $display("========== Terminating Simulation due to ecall ==========");
         $finish;
      end

      // --- RET PROGRAM TRIGGER & DELAY ---
      if (hut.wb_wb1.pc_i != '0 && hut.wb_insn == 32'h00008067 && first_test_register == 0) begin
		 $display("========== Simulation Completed! ==========");
         if (second_test_register != 0) begin
            $display("Test Passed with result = %d", second_test_register);
            print_metrics(); // Call the function to print metrics
         end else begin
            $display("Test Failed");
         end
         $display("========== Terminating Simulation due to program completion ==========");
         $finish;
      end
   end

   // Borrowed from clockgen.sv
   longint unsigned counter = 0;
   always_ff @(posedge clk) begin
      counter <= counter + 1;
      if (counter >= timeout_cycles) begin
         $display("========== Simulation TIMEOUT!!! ==========");
         $finish;
      end
   end

   int total_cycles = 0;
   int insn_exe = 0;
   int stalls = 0;
   int squashes = 0;
   real cpi = 0.0;
   
   int bp_corr_m = 0;
   int bp_simp_m = 0;
   int bp_act_m  = 0;
   int branches  = 0;

   `ifdef HAS_STALL_SIGNAL
      `define GET_STALL (hut.stall)
   `else
      `define GET_STALL (0)
   `endif  
   `ifdef HAS_FLUSH_SIGNAL
      `define GET_FLUSH (hut.flush)
   `else
      `define GET_FLUSH (0)
   `endif

initial begin
      //$dumpfile("top_tb.vcd");
      //$dumpvars(0, top_tb);
      $system("date");
      wait (!rst);
      forever begin
         @(posedge clk);
		 //$display("%h + %h", hut.f_pc, hut.f_insn);
         total_cycles++;
         if (hut.flush) begin
            squashes++;
         end
         else if (hut.stall) begin
            stalls++;
         end
         if (hut.wb_wb1.pc_i != '0 && hut.wb_insn != '0) begin
            insn_exe++;
         end
		 
		 if (hut.e_opcode == `B_TYPE) begin
			 branches++;
			 if (hut.bp_x.corr  != hut.e_brtaken) bp_corr_m++;
			 if (hut.bp_x.simp  != hut.e_brtaken) bp_simp_m++;
			 if (hut.bp_x.taken != hut.e_brtaken) bp_act_m++;
		 end
      end
   end

   function automatic void print_metrics();

      // Calculate CPI after cycle sync
      if (insn_exe > 0) begin
         cpi = real'(total_cycles) / real'(insn_exe);
      end else begin
         cpi = 0.0;
      end

      $display("\n===========================================");
      $display("       PIPELINE PERFORMANCE METRICS       ");
      $display("===========================================");
      $display("Total Cycles : %0d", total_cycles);
      $display("Stalls       : %0d", stalls);
      $display("Squashes     : %0d", squashes);
      $display("Final CPI    : %0.2f", cpi);
	  $display("Branch predictor: %0d conditional branches resolved", branches);
	  $display("  hybrid:     %0d mispredicts, %0.2f%% accuracy",
			         bp_act_m, 100.0 * (branches - bp_act_m) / branches);
	  $display("  correlated: %0d mispredicts, %0.2f%% accuracy",
			         bp_corr_m, 100.0 * (branches - bp_corr_m) / branches);
	  $display("  simple:     %0d mispredicts, %0.2f%% accuracy",
			         bp_simp_m, 100.0 * (branches - bp_simp_m) / branches);
      $display("===========================================\n");
   endfunction

endmodule: top_tb

