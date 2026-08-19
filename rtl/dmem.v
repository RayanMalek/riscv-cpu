// Data memory: where load/store instructions read and write.
// This is literally your register file with a bigger array and a byte address:
//   * combinational (async) read  -- like the regfile read ports
//   * synchronous write on the clock edge, guarded by write-enable -- like the
//     regfile write port
// The only new idea is addr[9:2]: convert the byte address to a word index.
module dmem (
    input         clk,
    input         we,          // write enable (MemWrite, from control)
    input  [31:0] addr,        // byte address (from the ALU result)
    input  [31:0] wdata,       // data to store (from rs2)  -- for sw
    output [31:0] rdata        // data loaded               -- for lw
);

    // 256 words x 32 bits = 1 KB of data storage.
    reg [31:0] mem [0:255];

    // Combinational read (lw): drop the low 2 address bits to get the word index.
    assign rdata = mem[addr[9:2]];

    // Synchronous write (sw): on the rising edge, only when we is high.
    always @(posedge clk) begin
        if (we) begin
            mem[addr[9:2]] <= wdata;
        end
    end

endmodule
