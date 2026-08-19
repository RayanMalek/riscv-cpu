`ifndef DEFINES_VH
`define DEFINES_VH

// ---- ALU operation codes (4 bits) ----
`define ALU_ADD   4'b0000
`define ALU_SUB   4'b0001
`define ALU_AND   4'b0010
`define ALU_OR    4'b0011
`define ALU_XOR   4'b0100
`define ALU_SLL   4'b0101   // shift left logical
`define ALU_SRL   4'b0110   // shift right logical
`define ALU_SRA   4'b0111   // shift right arithmetic
`define ALU_SLT   4'b1000   // set less than (signed)
`define ALU_SLTU  4'b1001   // set less than (unsigned)

`define IMM_I 3'b000
`define IMM_S 3'b001
`define IMM_B 3'b010
`define IMM_U 3'b011
`define IMM_J 3'b100



`endif
