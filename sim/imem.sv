import isa_pkg::*;

module imem #(
    parameter int    DEPTH_WORDS = 262144, // 1 MiB
    parameter string INIT_FILE   = ""
) (
    input  logic [ARCHSIZE-1:0] addr,
    output logic [ARCHSIZE-1:0] instr,
    output logic                fault
);

    logic [ARCHSIZE-1:0] mem[DEPTH_WORDS];
    logic [ARCHSIZE-1:0] word_idx;

    // Hex files use word indices. @00000400 corresponds to BOOT_ADDR (0x1000).
    initial begin
        mem = '{default: '0};
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    assign word_idx = addr >> 2;
    assign fault    = word_idx >= unsigned'(DEPTH_WORDS);
    assign instr    = fault ? '0 : mem[word_idx];

endmodule
