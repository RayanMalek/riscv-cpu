// Instruction memory: read-only, holds the program. The PC gives it a byte
// address; it returns the 32-bit instruction stored there (combinational read).
module imem #(parameter MEMFILE = "programs/imem_test.hex") (
    input  [31:0] addr,       // byte address (from the PC)
    output [31:0] instr       // the 32-bit instruction at that address
);

    // 256 words x 32 bits = 1 KB of program storage.
    // (Same array shape as the register file -- just 256 slots instead of 32.)
    reg [31:0] mem [0:255];

    // Load the program ONCE at simulation start. $readmemh reads a text file of
    // hex words (one per line) into mem, filling from mem[0] upward.
    initial $readmemh(MEMFILE, mem);

    // Combinational (asynchronous), read-only.
    //   addr        = byte address the CPU speaks in (0,4,8,...)
    //   addr[9:2]   = that byte address / 4 = the WORD index into mem[]
    //   addr[1:0]   = which byte inside the word -> ignored for a full fetch
    assign instr = mem[addr[9:2]];

endmodule
