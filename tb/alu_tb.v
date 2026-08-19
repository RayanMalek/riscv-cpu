`timescale 1ns / 1ps
`include "defines.vh"

// -----------------------------------------------------------------------------
// tb_alu -- self-checking testbench for the RV32I ALU (module `alu`).
//
// This is a WORKED EXAMPLE / TEMPLATE. The structure -- a `check` task, an
// error counter, and a "drive inputs -> wait -> compare" sequence -- is the
// same shape every module's testbench will take. Study it here, then write the
// next ones yourself.
//
// Run from the project root with:
//   iverilog -I rtl -o sim/alu_tb rtl/alu.v tb/alu_tb.v && vvp sim/alu_tb
// -----------------------------------------------------------------------------
module tb_alu;

  // --- Signals that connect to the DUT (device under test) -------------------
  // Rule of thumb: a signal is `reg` when the TESTBENCH drives it, and `wire`
  // when the DUT drives it.
  reg  [31:0] A, B;       // operands we push into the ALU
  reg  [3:0]  ALU_Sel;    // operation select (wired to the ALU's `opcode`)
  wire [31:0] ALU_Out;    // result the ALU produces
  wire        CarryOut;   // carry flag (RISC-V ignores it, but the port exists)

  integer errors = 0;     // count of failed checks; 0 at the end == success

  // --- Instantiate the ALU, connecting BY NAME -------------------------------
  // Named connection (.port(signal)) does not depend on argument order and
  // documents itself -- always prefer it over positional connection.
  alu dut (
      .A(A),
      .B(B),
      .opcode(ALU_Sel),
      .R(ALU_Out),
      .CarryOut(CarryOut)
  );

  // --- check: compare one actual value against its expected value ------------
  // Uses === (case equality) rather than == so that an X or Z on the result
  // counts as a FAIL instead of silently matching.
  task check(input [127:0] name, input [31:0] got, input [31:0] exp);
    begin
      if (got === exp)
        $display("PASS  %-6s got=%h", name, got);
      else begin
        $display("FAIL  %-6s got=%h  exp=%h", name, got, exp);
        errors = errors + 1;
      end
    end
  endtask

  // --- do_op: drive one operation, let it settle, then check -----------------
  // The ALU is purely combinational, so after changing the inputs we wait a
  // tiny #1 for the new result to propagate before sampling ALU_Out.
  task do_op(input [127:0] name,
             input [31:0] a, input [31:0] b, input [3:0] sel,
             input [31:0] exp);
    begin
      A = a; B = b; ALU_Sel = sel; #1;
      check(name, ALU_Out, exp);
    end
  endtask

  // --- Test sequence ---------------------------------------------------------
  initial begin
    // Dump a waveform so you can open sim/alu.vcd in GTKWave if a test puzzles
    // you: `gtkwave sim/alu.vcd`
    $dumpfile("sim/alu.vcd");
    $dumpvars(0, tb_alu);

    $display("---- ALU tests ----");

    // Arithmetic
    do_op("ADD",   32'd10,       32'd2,        `ALU_ADD,  32'd12);
    do_op("SUB",   32'd10,       32'd2,        `ALU_SUB,  32'd8);
    do_op("SUB0",  32'd5,        32'd5,        `ALU_SUB,  32'd0);        // equal -> 0

    // Bitwise
    do_op("AND",   32'h0F0F0F0F, 32'h00FF00FF, `ALU_AND,  32'h000F000F);
    do_op("OR",    32'h0F0F0F0F, 32'h00FF00FF, `ALU_OR,   32'h0FFF0FFF);
    do_op("XOR",   32'hFF00FF00, 32'h0F0F0F0F, `ALU_XOR,  32'hF00FF00F);

    // Shifts -- amount comes from B[4:0], not all of B
    do_op("SLL",   32'd1,        32'd4,        `ALU_SLL,  32'h00000010);
    do_op("SLLm",  32'd1,        32'd33,       `ALU_SLL,  32'h00000002); // 33 & 31 = 1
    do_op("SRL",   32'h80000000, 32'd4,        `ALU_SRL,  32'h08000000); // zero-fill
    do_op("SRA",   32'h80000000, 32'd4,        `ALU_SRA,  32'hF8000000); // sign-fill

    // Set-less-than -- signed vs unsigned must DISAGREE on (-1, 1)
    do_op("SLT",   32'hFFFFFFFF, 32'd1,        `ALU_SLT,  32'd1);        // -1 < 1 signed
    do_op("SLT2",  32'd5,        32'd2,        `ALU_SLT,  32'd0);        // 5 < 2 false
    do_op("SLTU",  32'hFFFFFFFF, 32'd1,        `ALU_SLTU, 32'd0);        // huge !< 1
    do_op("SLTU2", 32'd1,        32'd2,        `ALU_SLTU, 32'd1);

    // Summary
    $display("-------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
