`timescale 1ns / 1ps

// core_tb -- runs a real 12-instruction program through the whole CPU and checks
// the final register/memory state against a reference model.
//
// It peeks inside the design with hierarchical names (dut.rf0.regs[i],
// dut.dm0.mem[i]) -- a testbench-only trick to inspect internal state.
//
// Run: iverilog -I rtl -o sim/core_tb \
//         rtl/core.v rtl/alu.v rtl/regfile.v rtl/imm_gen.v rtl/pc.v \
//         rtl/imem.v rtl/dmem.v rtl/control.v tb/core_tb.v && vvp sim/core_tb
module core_tb;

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
    $dumpfile("sim/core.vcd");
    $dumpvars(0, core_tb);

    // Hold reset for two edges, then let it run.
    reset = 1;
    repeat (2) @(posedge clk);
    @(negedge clk); reset = 0;

    // Plenty of cycles for a 12-instruction program that ends in a self-loop.
    repeat (40) @(posedge clk);
    #1;

    $display("---- core: final state ----");
    check("x1",  dut.rf0.regs[1], 32'd5);    // addi
    check("x2",  dut.rf0.regs[2], 32'd10);   // addi
    check("x3",  dut.rf0.regs[3], 32'd15);   // add
    check("x4",  dut.rf0.regs[4], 32'd5);    // sub
    check("x5",  dut.rf0.regs[5], 32'd5);    // and
    check("x6",  dut.rf0.regs[6], 32'd15);   // or
    check("x7",  dut.rf0.regs[7], 32'd15);   // lw  (from memory)
    check("x9",  dut.rf0.regs[9], 32'd7);    // executed after a taken beq
    check("mem3",dut.dm0.mem[3],  32'd15);   // sw  (into memory)

    // The beq should have SKIPPED "addi x8,x0,99".
    if (dut.rf0.regs[8] === 32'd99) begin
      $display("FAIL  x8 = 99  (beq did NOT skip it!)");
      errors = errors + 1;
    end else
      $display("PASS  x8 skipped by beq (x8=%0d)", dut.rf0.regs[8]);

    $display("---------------------------");
    if (errors == 0) $display("ALL TESTS PASSED -- YOUR CPU RUNS A PROGRAM!");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
