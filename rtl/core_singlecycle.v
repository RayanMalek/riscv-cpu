// core_singlecycle.v -- BACKUP of the working Phase-1 single-cycle core.
// Kept for reference; the pipelined version now lives in core.v.
// (Module renamed so both files can coexist without a name clash.)
module core_singlecycle (
    input clk,
    input reset
);
    wire [31:0] pc, pc_plus4, pc_target, instr;
    wire        pc_src;
    wire        reg_write, alu_src, mem_write, branch, jump;
    wire [2:0]  imm_src;
    wire [1:0]  result_src;
    wire [3:0]  alu_control;
    wire [31:0] rs1_data, rs2_data, imm_ext;
    wire [31:0] alu_b, alu_result, mem_rdata, result;
    wire        zero;

    wire [6:0]  opcode   = instr[6:0];
    wire [2:0]  funct3   = instr[14:12];
    wire        funct7b5 = instr[30];

    pc pc0 (
        .clk(clk), .reset(reset),
        .pc_src(pc_src), .pc_target(pc_target),
        .pc(pc), .pc_plus4(pc_plus4)
    );
    imem #(.MEMFILE("programs/core_test.hex")) imem0 ( .addr(pc), .instr(instr) );
    control control0 (
        .opcode(opcode), .funct3(funct3), .funct7b5(funct7b5),
        .reg_write(reg_write), .imm_src(imm_src), .alu_src(alu_src),
        .mem_write(mem_write), .result_src(result_src),
        .branch(branch), .jump(jump), .alu_control(alu_control)
    );
    regfile rf0 (
        .clk(clk), .we(reg_write),
        .ra1(instr[19:15]), .ra2(instr[24:20]), .wa(instr[11:7]),
        .wd(result), .rd1(rs1_data), .rd2(rs2_data)
    );
    imm_gen imm0 ( .inst(instr), .imm_src(imm_src), .imm(imm_ext) );
    assign alu_b = alu_src ? imm_ext : rs2_data;
    alu alu0 ( .A(rs1_data), .B(alu_b), .opcode(alu_control),
               .R(alu_result), .CarryOut(), .zero(zero) );
    dmem dm0 ( .clk(clk), .we(mem_write),
               .addr(alu_result), .wdata(rs2_data), .rdata(mem_rdata) );
    assign result = (result_src == 2'b00) ? alu_result :
                    (result_src == 2'b01) ? mem_rdata  : pc_plus4;
    wire is_jalr = (opcode == 7'b1100111);
    wire branch_taken = branch & ((funct3 == 3'b000 &  zero) |
                                  (funct3 == 3'b001 & ~zero));
    assign pc_src = branch_taken | jump;
    assign pc_target = is_jalr ? (alu_result & ~32'h1) : (pc + imm_ext);
endmodule
