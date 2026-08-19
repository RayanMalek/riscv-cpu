`timescale 1ns / 1ps
`include "defines.vh"

// -----------------------------------------------------------------------------
// imm_gen_tb -- self-checking testbench for the immediate generator.
// Combinational (no clock), so it mirrors alu_tb.v: drive inputs, #1, check.
// Vectors were generated from an independent reference model.
//
// Run:  iverilog -I rtl -o sim/imm_gen_tb rtl/imm_gen.v tb/imm_gen_tb.v && vvp sim/imm_gen_tb
// -----------------------------------------------------------------------------
module imm_gen_tb;

  reg  [31:0] inst;
  reg  [2:0]  imm_src;
  wire [31:0] imm;

  integer errors = 0;

  imm_gen dut (.inst(inst), .imm_src(imm_src), .imm(imm));

  task check(input [127:0] name, input [31:0] got, input [31:0] exp);
    begin
      if (got === exp)
        $display("PASS  %-16s got=%h", name, got);
      else begin
        $display("FAIL  %-16s got=%h  exp=%h", name, got, exp);
        errors = errors + 1;
      end
    end
  endtask

  // drive one instruction + format, let it settle, then check the immediate
  task do_imm(input [127:0] name, input [31:0] i, input [2:0] src, input [31:0] exp);
    begin
      inst = i; imm_src = src; #1;
      check(name, imm, exp);
    end
  endtask

  initial begin
    $dumpfile("sim/imm_gen.vcd");
    $dumpvars(0, imm_gen_tb);

    $display("---- imm_gen tests ----");

    do_imm("I addi +5",   32'h00500093, `IMM_I, 32'h00000005);
    do_imm("I addi -1",   32'hFFF00093, `IMM_I, 32'hFFFFFFFF);
    do_imm("S sw +8",     32'h00102423, `IMM_S, 32'h00000008);
    do_imm("S sw -4",     32'hFE112E23, `IMM_S, 32'hFFFFFFFC);
    do_imm("B beq +16",   32'h00000863, `IMM_B, 32'h00000010);
    do_imm("B bne -8",    32'hFE209CE3, `IMM_B, 32'hFFFFFFF8);
    do_imm("U lui",       32'h123450B7, `IMM_U, 32'h12345000);
    do_imm("J jal +2048", 32'h001000EF, `IMM_J, 32'h00000800);
    do_imm("J jal -4",    32'hFFDFF0EF, `IMM_J, 32'hFFFFFFFC);

    $display("-----------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
