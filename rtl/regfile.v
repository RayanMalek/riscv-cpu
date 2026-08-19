module regfile (
    input         clk,        // write happens on the rising edge
    input         we,         // write enable (this is the RegWrite control signal, later)
    input  [4:0]  ra1,        // read address 1  (the rs1 instruction field)
    input  [4:0]  ra2,        // read address 2  (the rs2 field)
    input  [4:0]  wa,         // write address   (the rd field)
    input  [31:0] wd,         // write data
    output [31:0] rd1,        // read data 1  -> value of register ra1
    output [31:0] rd2         // read data 2  -> value of register ra2
);
    reg [31:0] regs [0:31];

    // --- Combinational reads (continuous assigns, module level) ---
    // x0 always reads 0. Otherwise, if this register is being written this same
    // cycle, return the incoming write data (write-first) so a WB in one stage is
    // visible to an ID read in the same cycle. Then fall back to the stored value.
    assign rd1 = (ra1 == 5'd0)     ? 32'b0 :
                 (we && ra1 == wa) ? wd    : regs[ra1];
    assign rd2 = (ra2 == 5'd0)     ? 32'b0 :
                 (we && ra2 == wa) ? wd    : regs[ra2];

    // --- Synchronous write ---
    // Write on the rising edge, only when enabled AND the target isn't x0.
    // regs[0] is never written; combined with the read mux, x0 stays 0 forever.
    always @(posedge clk) begin
        if (we && wa != 5'd0) begin
            regs[wa] <= wd;
        end
    end

endmodule
