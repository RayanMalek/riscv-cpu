`include "defines.vh"

module alu (
    input [31:0] A,B,
    input [3:0] opcode,
    output [31:0] R,
    output CarryOut,
    output zero
);
    reg [31:0] ALU_Result;
    wire [32:0] tmp;
    assign R = ALU_Result; // ALU out
    assign tmp = {1'b0,A} + {1'b0,B};
    assign CarryOut = tmp[32]; // Carryout flag
    assign zero = (R == 32'b0); // 1 when result == 0 (used by branches)
    always @(*)
    begin
        case(opcode)
        `ALU_ADD: // Addition
           ALU_Result = A + B ;
        `ALU_SUB: // Subtraction
           ALU_Result = A - B ;
        `ALU_AND: //  Logical and
           ALU_Result = A & B;
        `ALU_OR: //  Logical or
           ALU_Result = A | B;
        `ALU_XOR: //  Logical xor
           ALU_Result = A ^ B;
        `ALU_SLL: // Logical shift left
           ALU_Result = A<<B[4:0];
        `ALU_SRL: // Logical shift right
           ALU_Result = A>>B[4:0];
        `ALU_SRA:
          ALU_Result = $signed(A)>>>B[4:0];
        `ALU_SLTU:
          ALU_Result= (A < B);
        `ALU_SLT:
          ALU_Result= ($signed(A)< $signed(B));




          default: ALU_Result = A + B ;
        endcase
    end

endmodule
