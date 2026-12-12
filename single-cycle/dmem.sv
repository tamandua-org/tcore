import isa_pkg::*;

module dmem #(
    parameter int    DEPTH_WORDS = 16384,  // 64 KB
    parameter string INIT_FILE   = ""
) (
    input  logic            clk,

    input  logic [XLEN-1:0] addr,
    input  logic [2:0]      funct3,     // F3_B (LB / SB) or F3_W (LW / SW)

    input  logic            mem_write,
    input  logic [XLEN-1:0] wdata,
    output logic [XLEN-1:0] rdata
);

    localparam int IDX_BITS = $clog2(DEPTH_WORDS);

    logic [XLEN-1:0] mem [DEPTH_WORDS] = '{default: '0};

    initial begin
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    logic [IDX_BITS-1:0] word_idx;
    logic [1:0]          byte_off;
    assign word_idx = addr[IDX_BITS+1:2];
    assign byte_off = addr[1:0];

    // --- Write (little endian, byte enables) ---
    logic [3:0]      wstrb;
    logic [XLEN-1:0] wdata_aligned;

    always_comb begin
        if (funct3 == F3_B) begin
            wstrb         = 4'b0001 << byte_off;
            wdata_aligned = {4{wdata[7:0]}}; // only the enabled lane is written
        end else begin
            wstrb         = 4'b1111;         // word, addr[1:0] ignored (no unaligned support)
            wdata_aligned = wdata;
        end
    end

    always_ff @(posedge clk) begin
        if (mem_write) begin
            for (int i = 0; i < 4; i++) begin
                if (wstrb[i]) mem[word_idx][8*i +: 8] <= wdata_aligned[8*i +: 8];
            end
        end
    end

    // --- Read (asynchronous) ---
    logic [XLEN-1:0] word;
    logic [7:0]      byte_sel;

    assign word     = mem[word_idx];
    assign byte_sel = word[8*byte_off +: 8];
    assign rdata    = (funct3 == F3_B) ? {{24{byte_sel[7]}}, byte_sel} : word; // LB sign extends

endmodule
