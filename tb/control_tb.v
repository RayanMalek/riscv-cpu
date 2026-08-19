`timescale 1ns / 1ps
`include "defines.vh"

// control_tb -- combinational (like alu_tb). Drives opcode/funct3/funct7b5 and
// checks the full control bundle.
//
// Trick: pack every control output into one 14-bit bus, and build each EXPECTED
// value as a concatenation of the named signals -- so the expected reads exactly
// like a row of the truth table, no hand-computed magic numbers.
//
// Run: iverilog -I rtl -o sim/control_tb rtl/control.v tb/control_tb.v && vvp sim/control_tb
module control_tb;

  reg  [6:0] opcode;
  reg  [2:0] funct3;
  reg        funct7b5;

  wire       reg_write, alu_src, mem_write, branch, jump;
  wire [2:0] imm_src;
  wire [1:0] result_src;
  wire [3:0] alu_control;

  integer errors = 0;

  control dut (
      .opcode(opcode), .funct3(funct3), .funct7b5(funct7b5),
      .reg_write(reg_write), .imm_src(imm_src), .alu_src(alu_src),
      .mem_write(mem_write), .result_src(result_src), .branch(branch),
      .jump(jump), .alu_control(alu_control)
  );

  // Packed bundle: {reg_write, imm_src, alu_src, mem_write, result_src, branch, jump, alu_control}
  wire [13:0] ctrl = {reg_write, imm_src, alu_src, mem_write, result_src, branch, jump, alu_control};

  task check(input [95:0] name, input [13:0] exp);
    begin
      if (ctrl === exp)
        $display("PASS  %-8s ctrl=%b", name, ctrl);
      else begin
        $display("FAIL  %-8s got=%b exp=%b", name, ctrl, exp);
        errors = errors + 1;
      end
    end
  endtask

  // drive one instruction's fields, settle, and check the bundle
  task do_ctrl(input [95:0] name, input [6:0] op, input [2:0] f3, input fb5, input [13:0] exp);
    begin
      opcode = op; funct3 = f3; funct7b5 = fb5; #1;
      check(name, exp);
    end
  endtask

  initial begin
    $dumpfile("sim/control.vcd");
    $dumpvars(0, control_tb);
    $display("---- control tests ----");

    //                                                {rw, imm,      as, mw, rsrc,  br, jmp, alu}
    do_ctrl("lw",   7'b0000011, 3'b010, 1'b0, {1'b1, `IMM_I, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, `ALU_ADD });
    do_ctrl("sw",   7'b0100011, 3'b010, 1'b0, {1'b0, `IMM_S, 1'b1, 1'b1, 2'b00, 1'b0, 1'b0, `ALU_ADD });

    // R-type ALU ops (opcode[5]=1)
    do_ctrl("add",  7'b0110011, 3'b000, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_ADD });
    do_ctrl("sub",  7'b0110011, 3'b000, 1'b1, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SUB });
    do_ctrl("sll",  7'b0110011, 3'b001, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SLL });
    do_ctrl("slt",  7'b0110011, 3'b010, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SLT });
    do_ctrl("sltu", 7'b0110011, 3'b011, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SLTU});
    do_ctrl("xor",  7'b0110011, 3'b100, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_XOR });
    do_ctrl("srl",  7'b0110011, 3'b101, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SRL });
    do_ctrl("sra",  7'b0110011, 3'b101, 1'b1, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SRA });
    do_ctrl("or",   7'b0110011, 3'b110, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_OR  });
    do_ctrl("and",  7'b0110011, 3'b111, 1'b0, {1'b1, 3'b000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_AND });

    // I-type ALU: the critical one -- addi with funct7b5=1 must stay ADD (opcode[5]=0)
    do_ctrl("addi", 7'b0010011, 3'b000, 1'b1, {1'b1, `IMM_I, 1'b1, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_ADD });
    do_ctrl("srai", 7'b0010011, 3'b101, 1'b1, {1'b1, `IMM_I, 1'b1, 1'b0, 2'b00, 1'b0, 1'b0, `ALU_SRA });

    // control flow
    do_ctrl("beq",  7'b1100011, 3'b000, 1'b0, {1'b0, `IMM_B, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, `ALU_SUB });
    do_ctrl("jal",  7'b1101111, 3'b000, 1'b0, {1'b1, `IMM_J, 1'b0, 1'b0, 2'b10, 1'b0, 1'b1, `ALU_ADD });
    do_ctrl("jalr", 7'b1100111, 3'b000, 1'b0, {1'b1, `IMM_I, 1'b1, 1'b0, 2'b10, 1'b0, 1'b1, `ALU_ADD });

    $display("------------------------");
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
  end

endmodule
