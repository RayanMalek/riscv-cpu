module pc (
    input             clk,
    input             reset,        // synchronous reset -> PC goes back to 0
    input             pc_src,       // 0 = sequential (PC+4), 1 = take pc_target
    input      [31:0] pc_target,    // branch/jump target address (datapath computes it)
    output reg [31:0] pc,           // current instruction address
    output     [31:0] pc_plus4      // PC+4, also the return address for JAL/JALR
);
wire [31:0] pc_next;

assign pc_plus4 = pc + 4;


assign pc_next =  pc_src ? pc_target : pc_plus4;

always @(posedge clk) begin
    if (reset) begin
        pc <=0 ;
    end
    else begin
        pc <= pc_next;
    end
end

endmodule
