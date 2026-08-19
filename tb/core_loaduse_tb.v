`timescale 1ns / 1ps

// Exercises the load-use stall: add uses x2 the cycle right after lw loads it.
// If the stall works, x3 = 84; without it, x3 would use a stale x2.
module core_loaduse_tb;

  reg clk, reset;
  integer errors = 0;

  core #(.MEMFILE("programs/loaduse_test.hex")) dut (.clk(clk), .reset(reset));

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
    $dumpfile("sim/core_loaduse.vcd");
    $dumpvars(0, core_loaduse_tb);

    reset = 1;
    repeat (3) @(posedge clk);
    @(negedge clk); reset = 0;

    repeat (30) @(posedge clk);
    #1;

    $display("---- load-use stall test ----");
    check("x1",   dut.rf0.regs[1], 32'd42);
    check("x2",   dut.rf0.regs[2], 32'd42);
    check("x3",   dut.rf0.regs[3], 32'd84);   // proves the stall + WB forward worked
    check("mem0", dut.dm0.mem[0],  32'd42);
    $display("-----------------------------");
    if (errors == 0) $display("ALL TESTS PASSED -- LOAD-USE STALL WORKS!");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
