import isa_pkg::*;

module dmem #(
    parameter int    DEPTH_WORDS = 262144, // 1 MiB
    parameter string INIT_FILE   = ""
) (
    input  logic                clk,
    input  logic                req,
    input  logic [ARCHSIZE-1:0] addr,
    input  logic [ARCHSIZE-1:0] wdata,
    input  logic [         3:0] wstrb,
    output logic [ARCHSIZE-1:0] rdata,
    output logic                fault
);

    logic [ARCHSIZE-1:0] mem[DEPTH_WORDS];
    logic [ARCHSIZE-1:0] word_idx;

    initial begin
        mem = '{default: '0};
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    // Keep the high address bits so an invalid access cannot wrap around.
    assign word_idx = addr >> 2;
    assign fault    = req && word_idx >= unsigned'(DEPTH_WORDS);
    assign rdata    = (req && !fault) ? mem[word_idx] : '0;

    // The LSU selects the byte lanes. A read has no active strobes.
    always @(posedge clk) begin
        if (req && !fault) begin
            for (int i = 0; i < 4; i++) begin
                if (wstrb[i]) mem[word_idx][8*i+:8] <= wdata[8*i+:8];
            end
        end
    end

endmodule
