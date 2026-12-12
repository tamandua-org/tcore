import isa_pkg::*;
import tcore_pkg::*;

module alu (
    input  alu_op_t                alu_op,
    input  logic    [ARCHSIZE-1:0] a,
    input  logic    [ARCHSIZE-1:0] b,
    output logic    [ARCHSIZE-1:0] result
);

    localparam int SHAMT_BITS = $clog2(ARCHSIZE);

    always_comb begin
        case (alu_op)
            ALU_ADD:  result = a + b;
            ALU_SUB:  result = a - b;
            ALU_AND:  result = a & b;
            ALU_OR:   result = a | b;
            ALU_XOR:  result = a ^ b;
            ALU_SLT:  result = ARCHSIZE'($signed(a) < $signed(b));
            ALU_SLTU: result = ARCHSIZE'(a < b);
            ALU_SLL:  result = a << b[SHAMT_BITS-1:0];
            ALU_SRL:  result = a >> b[SHAMT_BITS-1:0];
            ALU_SRA:  result = ARCHSIZE'($signed(a) >>> b[SHAMT_BITS-1:0]);
            default:  result = '0;
        endcase
    end

endmodule
