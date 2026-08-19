`include "defines.vh"

module imm_gen (
    input      [31:0] inst,      // the full 32-bit instruction
    input      [2:0]  imm_src,   // which format to build (the control unit drives this later)
    output reg [31:0] imm        // the sign-extended 32-bit immediate
);

    // Combinational: pick a format, assemble its immediate as ONE concatenation.
    // Because each arm is a single statement, no begin/end is needed.
    always @(*) begin
        case (imm_src)

            // I-type: imm[11:0] = inst[31:20], sign-extended from inst[31].
            //   {20 copies of sign} ++ 12-bit field  = 32 bits
            `IMM_I:
                imm = {{20{inst[31]}}, inst[31:20]};

            // S-type: imm[11:5]=inst[31:25], imm[4:0]=inst[11:7], sign-extended.
            //   {20 sign} ++ inst[31:25](7) ++ inst[11:7](5) = 32 bits
            `IMM_S:
                imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};

            // B-type: 13-bit branch offset (bit0 always 0), bits scrambled:
            //   imm[12]=inst[31], imm[11]=inst[7], imm[10:5]=inst[30:25],
            //   imm[4:1]=inst[11:8], imm[0]=0.
            //   {19 sign} ++ [31] ++ [7] ++ [30:25](6) ++ [11:8](4) ++ 0 = 32 bits
            `IMM_B:
                imm = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};

            // U-type: imm[31:12]=inst[31:12], low 12 bits zero. NO sign extension.
            `IMM_U:
                imm = {inst[31:12], 12'b0};

            // J-type: 21-bit jump offset (bit0 always 0), bits scrambled:
            //   imm[20]=inst[31], imm[19:12]=inst[19:12], imm[11]=inst[20],
            //   imm[10:1]=inst[30:21], imm[0]=0.
            //   {11 sign} ++ [31] ++ [19:12](8) ++ [20] ++ [30:21](10) ++ 0 = 32 bits
            `IMM_J:
                imm = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};

            // Any unused selector -> 0. This default prevents an inferred latch:
            // in a combinational always block, every path must assign `imm`.
            default:
                imm = 32'b0;
        endcase
    end

endmodule
