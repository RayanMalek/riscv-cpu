`include "defines.vh"

module control (
    input  [6:0]     opcode,      // inst[6:0]
    input  [2:0]     funct3,      // inst[14:12]
    input            funct7b5,    // inst[30] -- distinguishes add/sub and srl/sra
    output reg       reg_write,   // RegWrite  -> regfile.we
    output reg [2:0] imm_src,     // ImmSrc    -> imm_gen
    output reg       alu_src,     // ALUSrc: 0 = rs2 (register), 1 = immediate
    output reg       mem_write,   // MemWrite  -> dmem.we
    output reg [1:0] result_src,  // 0 = ALU, 1 = mem data, 2 = PC+4
    output reg       branch,      // 1 for branch instructions
    output reg       jump,        // 1 for jal/jalr
    output reg [3:0] alu_control  // -> alu.opcode (the 4-bit ALU op)
);

    reg [1:0] alu_op;             // internal hint: main decoder -> ALU decoder

    // ---- Main decoder: opcode -> control signals ----
    always @(*) begin
        case (opcode)
            7'b0000011: begin            // lw
                reg_write  = 1;
                imm_src    = `IMM_I;
                alu_src    = 1;
                mem_write  = 0;
                result_src = 2'b01;      // write-back = memory data
                branch     = 0;
                jump       = 0;
                alu_op     = 2'b00;      // add (address = rs1 + imm)
            end
            7'b0100011: begin            // sw
                reg_write  = 0;
                imm_src    = `IMM_S;
                alu_src    = 1;
                mem_write  = 1;
                result_src = 2'b00;      // don't-care (no reg write)
                branch     = 0;
                jump       = 0;
                alu_op     = 2'b00;      // add (address = rs1 + imm)
            end
            7'b0110011: begin            // R-type
                reg_write  = 1;
                imm_src    = 3'b000;     // don't-care (no immediate)
                alu_src    = 0;          // second operand = rs2
                mem_write  = 0;
                result_src = 2'b00;      // write-back = ALU result
                branch     = 0;
                jump       = 0;
                alu_op     = 2'b10;      // look at funct fields
            end
            7'b0010011: begin            // I-type ALU
                reg_write  = 1;
                imm_src    = `IMM_I;
                alu_src    = 1;
                mem_write  = 0;
                result_src = 2'b00;
                branch     = 0;
                jump       = 0;
                alu_op     = 2'b10;      // look at funct fields
            end
            7'b1100011: begin            // branch (beq/bne)
                reg_write  = 0;
                imm_src    = `IMM_B;
                alu_src    = 0;          // compare rs1 vs rs2
                mem_write  = 0;
                result_src = 2'b00;      // don't-care
                branch     = 1;
                jump       = 0;
                alu_op     = 2'b01;      // subtract (for the compare)
            end
            7'b1101111: begin            // jal
                reg_write  = 1;
                imm_src    = `IMM_J;
                alu_src    = 0;          // don't-care (ALU unused for jal)
                mem_write  = 0;
                result_src = 2'b10;      // write-back = PC+4 (return address)
                branch     = 0;
                jump       = 1;
                alu_op     = 2'b00;      // don't-care
            end
            7'b1100111: begin            // jalr
                reg_write  = 1;
                imm_src    = `IMM_I;
                alu_src    = 1;
                mem_write  = 0;
                result_src = 2'b10;      // write-back = PC+4
                branch     = 0;
                jump       = 1;
                alu_op     = 2'b00;      // add (target = rs1 + imm)
            end
            default: begin               // safe defaults -> no latch
                reg_write=0; imm_src=0; alu_src=0; mem_write=0;
                result_src=0; branch=0; jump=0; alu_op=0;
            end
        endcase
    end

    // ---- ALU decoder: alu_op (+funct) -> alu_control ----
    always @(*) begin
        case (alu_op)
            2'b00: alu_control = `ALU_ADD;   // loads/stores/jalr: address add
            2'b01: alu_control = `ALU_SUB;   // branches: compare by subtract
            2'b10: begin                     // R/I-type ALU: decode funct3
                case (funct3)
                    // add vs sub: subtract ONLY for R-type sub (opcode[5] & funct7b5),
                    // so add/addi stay ADD.
                    3'b000: alu_control = (opcode[5] & funct7b5) ? `ALU_SUB : `ALU_ADD;
                    3'b001: alu_control = `ALU_SLL;
                    3'b010: alu_control = `ALU_SLT;
                    3'b011: alu_control = `ALU_SLTU;
                    3'b100: alu_control = `ALU_XOR;
                    // srl vs sra: funct7b5 decides (works for both R and I-type shifts).
                    3'b101: alu_control = funct7b5 ? `ALU_SRA : `ALU_SRL;
                    3'b110: alu_control = `ALU_OR;
                    3'b111: alu_control = `ALU_AND;
                    default: alu_control = `ALU_ADD;
                endcase
            end
            default: alu_control = `ALU_ADD;
        endcase
    end

endmodule
