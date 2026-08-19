`timescale 1ns / 1ps

// -----------------------------------------------------------------------------
// regfile_tb -- self-checking testbench for the 32x32 register file.
//
// This is your first CLOCKED testbench. What's new vs alu_tb.v:
//   * a clock generator (the ALU had no clock at all)
//   * writes must be sequenced around the rising edge, because the write port is
//     SYNCHRONOUS while the read ports are COMBINATIONAL.
//
// Timing convention used here: we CHANGE stimulus on the falling (neg) edge and
// let the DUT SAMPLE it on the rising (pos) edge. Driving inputs a half-cycle
// away from the active edge keeps things clean and avoids posedge races.
//
// Run:
//   iverilog -o sim/regfile_tb rtl/regfile.v tb/regfile_tb.v && vvp sim/regfile_tb
// -----------------------------------------------------------------------------
module regfile_tb;

  // --- DUT connections ---
  reg         clk;
  reg         we;
  reg  [4:0]  ra1, ra2, wa;
  reg  [31:0] wd;
  wire [31:0] rd1, rd2;

  integer errors = 0;

  // Instantiate the register file (named connection -- order-proof)
  regfile dut (
      .clk(clk),
      .we (we),
      .ra1(ra1),
      .ra2(ra2),
      .wa (wa),
      .wd (wd),
      .rd1(rd1),
      .rd2(rd2)
  );

  // --- Clock generator: 10 ns period (toggles every 5 ns) ---
  initial clk = 0;
  always #5 clk = ~clk;

  // --- check: same helper as alu_tb.v (compare actual vs expected) ---
  task check(input [127:0] name, input [31:0] got, input [31:0] exp);
    begin
      if (got === exp)
        $display("PASS  %-14s got=%h", name, got);
      else begin
        $display("FAIL  %-14s got=%h  exp=%h", name, got, exp);
        errors = errors + 1;
      end
    end
  endtask

  // --- write_reg: perform ONE synchronous write ---
  // Drives the write signals on the falling edge, holds them through the rising
  // edge (where the DUT captures them), then clears write-enable.
  task write_reg(input [4:0] a, input [31:0] d);
    begin
      @(negedge clk);
      wa = a; wd = d; we = 1;
      @(posedge clk);        // <-- the write happens on THIS edge
      @(negedge clk);
      we = 0;
    end
  endtask

  // --- Test sequence ---
  initial begin
    $dumpfile("sim/regfile.vcd");
    $dumpvars(0, regfile_tb);

    // Safe initial values for every input
    we = 0; ra1 = 0; ra2 = 0; wa = 0; wd = 0;

    $display("---- regfile tests ----");

    // Test 1: basic write, then read it back.
    write_reg(5'd5, 32'hDEADBEEF);
    ra1 = 5'd5; #1;                      // async read: nudge time so rd1 settles
    check("x5 basic", rd1, 32'hDEADBEEF);

    // Test 2: the two read ports are independent -- read two regs at once.
    write_reg(5'd6, 32'h11112222);
    write_reg(5'd7, 32'h33334444);
    ra1 = 5'd6; ra2 = 5'd7; #1;
    check("x6 (port1)", rd1, 32'h11112222);
    check("x7 (port2)", rd2, 32'h33334444);

    // Test 3: x0 is hardwired to 0 -- even after we try to write it.
    write_reg(5'd0, 32'hAAAAAAAA);       // attempt to clobber x0
    ra1 = 5'd0; #1;
    check("x0 stays 0", rd1, 32'h00000000);

    // Test 4: write-enable is respected -- with we=0, the register must NOT change.
    write_reg(5'd8, 32'h0000CAFE);       // first put a known value in x8
    @(negedge clk);
    wa = 5'd8; wd = 32'hFFFFFFFF; we = 0; // attempt a write, but we is held LOW
    @(posedge clk);                       // this edge must NOT write
    @(negedge clk);
    ra1 = 5'd8; #1;
    check("x8 unchanged", rd1, 32'h0000CAFE);

    // Summary
    $display("------------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
