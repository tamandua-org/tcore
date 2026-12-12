import isa_pkg::*;

module imem #(
    parameter int    DEPTH_WORDS = 16384,  // 64 KB
    parameter string INIT_FILE   = ""
) (
    input  logic [XLEN-1:0] addr,
    output logic [XLEN-1:0] instr
);

    localparam int IDX_BITS = $clog2(DEPTH_WORDS);

    logic [XLEN-1:0] mem [DEPTH_WORDS] = '{default: '0};

    // the hex file can use @<word index> to place the code at BOOT_ADDR (@00000400 for 0x1000)
    initial begin
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    // asynchronous read, addr[1:0] ignored (instructions are aligned)
    assign instr = mem[addr[IDX_BITS+1:2]];

endmodule
