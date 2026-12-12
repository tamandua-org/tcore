import isa_pkg::*;

module regFile (
    input  logic                     clk,
    input  logic                     rst,

    // read ports (combinational)
    input  logic [REG_ADDR_BITS-1:0] rs1_addr,
    input  logic [REG_ADDR_BITS-1:0] rs2_addr,
    output logic [XLEN-1:0]          rs1_data,
    output logic [XLEN-1:0]          rs2_data,

    // write port (synchronous)
    input  logic                     we,
    input  logic [REG_ADDR_BITS-1:0] rd_addr,
    input  logic [XLEN-1:0]          rd_data
);

    logic [XLEN-1:0] regs [NUM_REGS];

    always_ff @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < NUM_REGS; i++) begin
                regs[i] <= '0;
            end
        end else if (we && rd_addr != '0) begin // x0 is hardwired to 0
            regs[rd_addr] <= rd_data;
        end
    end

    // no write-to-read bypass on purpose: in the single-cycle core rd_data depends on rs1/rs2,
    // a bypass would create a combinational loop. It will be added when we pipeline.
    assign rs1_data = (rs1_addr == '0) ? '0 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == '0) ? '0 : regs[rs2_addr];

endmodule
