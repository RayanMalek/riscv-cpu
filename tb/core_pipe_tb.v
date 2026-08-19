`timescale 1ns / 1ps

// core_pipe_tb -- runs a HAZARD-FREE program (dependent instrs spaced by NOPs)
// through the 5-stage pipeline and checks the final state. This validates the
// Step-1 pipeline *shell*; real back-to-back programs need Step-2 forwarding.
module core_pipe_tb;

  reg clk, reset;
  integer errors = 0;

  core dut ( .clk(clk), .reset(reset) );

  initial clk = 0;
  always #5 clk = ~clk;

  task check(input [95:0] name, input [31:0] got, input [31:0] exp);
    begin
      if (got === exp)
        $display("PASS  %-5s = %0d", name, got);
      else begin
        $display("FAIL  %-5s got=%0d exp=%0d", name, got, exp);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    $dumpfile("sim/core_pipe.vcd");
    $dumpvars(0, core_pipe_tb);

    reset = 1;
    repeat (3) @(posedge clk);
    @(negedge clk); reset = 0;

    repeat (50) @(posedge clk);      // plenty for 23 instrs + pipeline fill
    #1;

    $display("---- pipelined core: final state ----");
    check("x1",   dut.rf0.regs[1], 32'd5);
    check("x2",   dut.rf0.regs[2], 32'd10);
    check("x3",   dut.rf0.regs[3], 32'd7);
    check("x4",   dut.rf0.regs[4], 32'd15);   // add  x4,x1,x2
    check("x5",   dut.rf0.regs[5], 32'd7);    // or   x5,x1,x3
    check("x6",   dut.rf0.regs[6], 32'd15);   // lw   x6,0(x0)
    check("mem0", dut.dm0.mem[0],  32'd15);   // sw   x4,0(x0)

    $display("-------------------------------------");
    if (errors == 0) $display("ALL TESTS PASSED -- STEP 1 PIPELINE SHELL WORKS!");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
