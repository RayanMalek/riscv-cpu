`timescale 1ns / 1ps

// dmem_tb -- clocked, mirrors regfile_tb. Exercises write/read round-trips and,
// crucially, shows that the low 2 address bits are ignored (a byte address and
// the ones just after it hit the SAME word).
module dmem_tb;

  reg         clk, we;
  reg  [31:0] addr, wdata;
  wire [31:0] rdata;
  integer errors = 0;

  dmem dut (.clk(clk), .we(we), .addr(addr), .wdata(wdata), .rdata(rdata));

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

  // one synchronous write (same shape as regfile_tb's write_reg)
  task write_mem(input [31:0] a, input [31:0] d);
    begin
      @(negedge clk); addr = a; wdata = d; we = 1;
      @(posedge clk); @(negedge clk); we = 0;
    end
  endtask

  initial begin
    $dumpfile("sim/dmem.vcd");
    $dumpvars(0, dmem_tb);
    we = 0; addr = 0; wdata = 0;

    $display("---- dmem tests ----");

    // Store two words at byte addresses 0 and 8 (-> words 0 and 2).
    write_mem(32'd0, 32'hCAFEF00D);
    write_mem(32'd8, 32'h12345678);

    // Read them back.
    addr = 32'd0; #1; check("read addr 0", rdata, 32'hCAFEF00D);
    addr = 32'd8; #1; check("read addr 8", rdata, 32'h12345678);

    // Byte addressing: addr 3 is byte 3 of word 0 -> SAME word as addr 0.
    addr = 32'd3;  #1; check("addr 3 = word0", rdata, 32'hCAFEF00D);
    // addr 11 is byte 3 of word 2 -> same word as addr 8.
    addr = 32'd11; #1; check("addr 11 = word2", rdata, 32'h12345678);

    // we=0 must block the write: try to clobber addr 0, then confirm unchanged.
    @(negedge clk); addr = 32'd0; wdata = 32'hFFFFFFFF; we = 0;
    @(posedge clk); @(negedge clk);
    addr = 32'd0; #1; check("we=0 no write", rdata, 32'hCAFEF00D);

    $display("--------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
