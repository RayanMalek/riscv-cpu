module hazard_unit (
    input      [4:0] rs1_d, rs2_d,
    input      [4:0] rs1_e, rs2_e, rd_e,
    input      [4:0] rd_m, rd_w,
    input            reg_write_m, reg_write_w,
    input            is_load_e,
    input            pc_src_e,
    output     [1:0] forward_a_e,
    output     [1:0] forward_b_e,
    output           stall_f, stall_d,
    output           flush_d, flush_e
);
    function [1:0] forward_sel(input [4:0] rs);
        if (reg_write_m && rd_m != 5'd0 && rd_m == rs)
            forward_sel = 2'b10;
        else if (reg_write_w && rd_w != 5'd0 && rd_w == rs)
            forward_sel = 2'b01;
        else
            forward_sel = 2'b00;
    endfunction

    assign forward_a_e = forward_sel(rs1_e);
    assign forward_b_e = forward_sel(rs2_e);

    wire load_use = is_load_e && rd_e != 5'd0 &&
                    (rd_e == rs1_d || rd_e == rs2_d);

    assign stall_f = load_use;
    assign stall_d = load_use;
    assign flush_d = pc_src_e;
    assign flush_e = load_use || pc_src_e;
endmodule
