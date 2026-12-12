import isa_pkg::*;
import tcore_pkg::*;

module programCounter (
    input  logic                clk,
    input  logic                rst,
    input  logic                enable,
    input  logic [ARCHSIZE-1:0] next_pc,
    output logic [ARCHSIZE-1:0] pc
);

    always_ff @(posedge clk) begin
        if (rst) begin
            pc <= BOOT_ADDR;
        end else if (enable) begin
            pc <= next_pc;
        end
    end

endmodule
