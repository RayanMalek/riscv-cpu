`timescale 1ns / 1ps

// imem_tb -- combinational, mirrors alu_tb (no clock). Loads the 4-word program
// in programs/imem_test.hex and checks the byte->word addressing.
module imem_tb;

  reg  [31:0] addr;
  wire [31:0] instr;
  integer errors = 0;

  imem dut (.addr(addr), .instr(instr));   // uses default MEMFILE

  task check(input [127:0] name, input [31:0] got, input [31:0] exp);
    begin
      if (got === exp)
        $display("PASS  %-10s got=%h", name, got);
      else begin
        $display("FAIL  %-10s got=%h  exp=%h", name, got, exp);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    $dumpfile("sim/imem.vcd");
    $dumpvars(0, imem_tb);

    $display("---- imem tests ----");
    // Note the addresses jump by 4 and hit consecutive WORDS (0,1,2,3):
    addr = 32'd0;  #1; check("addr 0",  instr, 32'h00500093);  // word 0
    addr = 32'd4;  #1; check("addr 4",  instr, 32'h00a00113);  // word 1 (NOT word 4)
    addr = 32'd8;  #1; check("addr 8",  instr, 32'h002081b3);  // word 2
    addr = 32'd12; #1; check("addr 12", instr, 32'hdeadbeef);  // word 3

    $display("--------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
