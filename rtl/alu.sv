import isa_pkg::*;
import tcore_pkg::*;

module alu (
    input  alu_op_t                alu_op,
    input  logic    [XLEN-1:0]     a,
    input  logic    [XLEN-1:0]     b,
    output logic    [XLEN-1:0]     result
);

    localparam int SHAMT_BITS = $clog2(XLEN);

    always_comb begin
        case (alu_op)
            ALU_ADD:  result = a + b;
            ALU_SUB:  result = a - b;
            ALU_AND:  result = a & b;
            ALU_OR:   result = a | b;
            ALU_XOR:  result = a ^ b;
            ALU_SLT:  result = XLEN'($signed(a) < $signed(b));
            ALU_SLTU: result = XLEN'(a < b);
            ALU_SLL:  result = a << b[SHAMT_BITS-1:0];
            ALU_SRL:  result = a >> b[SHAMT_BITS-1:0];
            ALU_SRA:  result = XLEN'($signed(a) >>> b[SHAMT_BITS-1:0]);
            default:  result = '0;
        endcase
    end

endmodule
