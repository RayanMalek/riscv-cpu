`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// pc_tb -- self-checking testbench for the program counter.
// Clocked, so it uses the same scaffolding as regfile_tb.v:
//   * a clock generator
//   * drive inputs on the falling edge, check after the rising edge (+#1 settle)
//
// Run:  iverilog -o sim/pc_tb rtl/pc.v tb/pc_tb.v && vvp sim/pc_tb
// -----------------------------------------------------------------------------
module pc_tb;

  reg         clk;
  reg         reset;
  reg         pc_src;
  reg  [31:0] pc_target;
  wire [31:0] pc;
  wire [31:0] pc_plus4;

  integer errors = 0;

  pc dut (
      .clk      (clk),
      .reset    (reset),
      .pc_src   (pc_src),
      .pc_target(pc_target),
      .pc       (pc),
      .pc_plus4 (pc_plus4)
  );

  // 10 ns clock
  initial clk = 0;
  always #5 clk = ~clk;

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

  initial begin
    $dumpfile("sim/pc.vcd");
    $dumpvars(0, pc_tb);

    $display("---- pc tests ----");

    // Test 1: reset forces PC to 0 (and pc_plus4 to 4).
    reset = 1; pc_src = 0; pc_target = 32'h0;
    @(posedge clk); #1;
    check("reset pc",   pc,       32'h00000000);
    check("reset +4",   pc_plus4, 32'h00000004);

    // Test 2: sequential counting -- PC walks by 4 each edge.
    @(negedge clk); reset = 0; pc_src = 0;
    @(posedge clk); #1;
    check("seq -> 4",   pc,       32'h00000004);
    check("seq +4 = 8", pc_plus4, 32'h00000008);
    @(posedge clk); #1; check("seq -> 8", pc, 32'h00000008);
    @(posedge clk); #1; check("seq -> C", pc, 32'h0000000C);

    // Test 3: take a target, then resume sequential from it.
    @(negedge clk); pc_src = 1; pc_target = 32'h00000100;
    @(posedge clk); #1; check("take target", pc, 32'h00000100);
    @(negedge clk); pc_src = 0;
    @(posedge clk); #1; check("target+4",  pc, 32'h00000104);
    @(posedge clk); #1; check("target+8",  pc, 32'h00000108);

    // Test 4: reset again mid-run.
    @(negedge clk); reset = 1;
    @(posedge clk); #1; check("re-reset",  pc, 32'h00000000);

    $display("------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
