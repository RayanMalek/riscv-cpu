module core #(parameter MEMFILE = "programs/core_test.hex") (
    input clk,
    input reset
);
    wire [1:0]  forward_a_e, forward_b_e;
    wire        stall_f, stall_d, flush_d, flush_e;

    reg  [31:0] pc;
    wire [31:0] pc_plus4_f, pc_next_f, instr_f;

    reg  [31:0] instr_d, pc_d, pc_plus4_d;

    wire [4:0]  rs1_d, rs2_d, rd_d;
    wire [2:0]  funct3_d;
    wire        reg_write_d, alu_src_d, mem_write_d, branch_d, jump_d;
    wire [2:0]  imm_src_d;
    wire [1:0]  result_src_d;
    wire [3:0]  alu_control_d;
    wire [31:0] rs1_data_d, rs2_data_d, imm_ext_d;

    reg         reg_write_e, alu_src_e, mem_write_e, branch_e, jump_e;
    reg  [1:0]  result_src_e;
    reg  [3:0]  alu_control_e;
    reg  [31:0] rs1_data_e, rs2_data_e, imm_ext_e, pc_e, pc_plus4_e;
    reg  [4:0]  rs1_e, rs2_e, rd_e;
    reg  [2:0]  funct3_e;

    wire [31:0] src_a_e, write_data_e, alu_b_e, alu_result_e, pc_target_e;
    wire        zero_e, pc_src_e;

    reg         reg_write_m, mem_write_m;
    reg  [1:0]  result_src_m;
    reg  [31:0] alu_result_m, write_data_m, pc_plus4_m;
    reg  [4:0]  rd_m;

    wire [31:0] mem_rdata_m;

    reg         reg_write_w;
    reg  [1:0]  result_src_w;
    reg  [31:0] alu_result_w, mem_rdata_w, pc_plus4_w;
    reg  [4:0]  rd_w;

    wire [31:0] result_w;

    // IF
    assign pc_plus4_f = pc + 32'd4;
    assign pc_next_f  = pc_src_e ? pc_target_e : pc_plus4_f;

    always @(posedge clk) begin
        if (reset)         pc <= 32'd0;
        else if (!stall_f) pc <= pc_next_f;
    end

    imem #(.MEMFILE(MEMFILE)) imem0 (.addr(pc), .instr(instr_f));

    always @(posedge clk) begin
        if (reset || flush_d) begin
            instr_d    <= 32'd0;
            pc_d       <= 32'd0;
            pc_plus4_d <= 32'd0;
        end else if (!stall_d) begin
            instr_d    <= instr_f;
            pc_d       <= pc;
            pc_plus4_d <= pc_plus4_f;
        end
    end

    // ID
    assign rs1_d    = instr_d[19:15];
    assign rs2_d    = instr_d[24:20];
    assign rd_d     = instr_d[11:7];
    assign funct3_d = instr_d[14:12];

    control control0 (
        .opcode(instr_d[6:0]), .funct3(funct3_d), .funct7b5(instr_d[30]),
        .reg_write(reg_write_d), .imm_src(imm_src_d), .alu_src(alu_src_d),
        .mem_write(mem_write_d), .result_src(result_src_d),
        .branch(branch_d), .jump(jump_d), .alu_control(alu_control_d)
    );
    regfile rf0 (
        .clk(clk), .we(reg_write_w),
        .ra1(rs1_d), .ra2(rs2_d), .wa(rd_w), .wd(result_w),
        .rd1(rs1_data_d), .rd2(rs2_data_d)
    );
    imm_gen imm0 (.inst(instr_d), .imm_src(imm_src_d), .imm(imm_ext_d));

    always @(posedge clk) begin
        if (reset || flush_e) begin
            reg_write_e   <= 1'b0;
            mem_write_e   <= 1'b0;
            branch_e      <= 1'b0;
            jump_e        <= 1'b0;
            result_src_e  <= 2'b00;
            alu_src_e     <= 1'b0;
            alu_control_e <= 4'b0000;
            rs1_data_e    <= 32'd0;
            rs2_data_e    <= 32'd0;
            imm_ext_e     <= 32'd0;
            pc_e          <= 32'd0;
            pc_plus4_e    <= 32'd0;
            rs1_e         <= 5'd0;
            rs2_e         <= 5'd0;
            rd_e          <= 5'd0;
            funct3_e      <= 3'd0;
        end else begin
            reg_write_e   <= reg_write_d;
            mem_write_e   <= mem_write_d;
            branch_e      <= branch_d;
            jump_e        <= jump_d;
            result_src_e  <= result_src_d;
            alu_src_e     <= alu_src_d;
            alu_control_e <= alu_control_d;
            rs1_data_e    <= rs1_data_d;
            rs2_data_e    <= rs2_data_d;
            imm_ext_e     <= imm_ext_d;
            pc_e          <= pc_d;
            pc_plus4_e    <= pc_plus4_d;
            rs1_e         <= rs1_d;
            rs2_e         <= rs2_d;
            rd_e          <= rd_d;
            funct3_e      <= funct3_d;
        end
    end

    // EX
    assign src_a_e      = (forward_a_e == 2'b10) ? alu_result_m :
                          (forward_a_e == 2'b01) ? result_w      : rs1_data_e;
    assign write_data_e = (forward_b_e == 2'b10) ? alu_result_m :
                          (forward_b_e == 2'b01) ? result_w      : rs2_data_e;
    assign alu_b_e = alu_src_e ? imm_ext_e : write_data_e;

    alu alu0 (
        .A(src_a_e), .B(alu_b_e), .opcode(alu_control_e),
        .R(alu_result_e), .CarryOut(), .zero(zero_e)
    );

    assign pc_src_e = jump_e |
                      (branch_e & ((funct3_e == 3'b000 &  zero_e) |
                                   (funct3_e == 3'b001 & ~zero_e)));
    assign pc_target_e = pc_e + imm_ext_e;

    always @(posedge clk) begin
        reg_write_m  <= reg_write_e;
        mem_write_m  <= mem_write_e;
        result_src_m <= result_src_e;
        alu_result_m <= alu_result_e;
        write_data_m <= write_data_e;
        pc_plus4_m   <= pc_plus4_e;
        rd_m         <= rd_e;
    end

    // MEM
    dmem dm0 (
        .clk(clk), .we(mem_write_m),
        .addr(alu_result_m), .wdata(write_data_m), .rdata(mem_rdata_m)
    );

    always @(posedge clk) begin
        reg_write_w  <= reg_write_m;
        result_src_w <= result_src_m;
        alu_result_w <= alu_result_m;
        mem_rdata_w  <= mem_rdata_m;
        pc_plus4_w   <= pc_plus4_m;
        rd_w         <= rd_m;
    end

    // WB
    assign result_w = (result_src_w == 2'b00) ? alu_result_w :
                      (result_src_w == 2'b01) ? mem_rdata_w   : pc_plus4_w;

    hazard_unit hz (
        .rs1_d(rs1_d), .rs2_d(rs2_d),
        .rs1_e(rs1_e), .rs2_e(rs2_e), .rd_e(rd_e),
        .rd_m(rd_m), .rd_w(rd_w),
        .reg_write_m(reg_write_m), .reg_write_w(reg_write_w),
        .is_load_e(result_src_e == 2'b01),
        .pc_src_e(pc_src_e),
        .forward_a_e(forward_a_e), .forward_b_e(forward_b_e),
        .stall_f(stall_f), .stall_d(stall_d),
        .flush_d(flush_d), .flush_e(flush_e)
    );

endmodule
