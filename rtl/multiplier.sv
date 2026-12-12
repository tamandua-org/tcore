import isa_pkg::*;
import tcore_pkg::*;

module multiplier (
    input  mul_op_t            mul_op,
    input  logic    [XLEN-1:0] a,
    input  logic    [XLEN-1:0] b,
    output logic    [XLEN-1:0] result
);

    // One extra sign bit lets the same multiplier handle signed and unsigned operands.
    logic signed [    XLEN:0] operand_a;
    logic signed [    XLEN:0] operand_b;
    logic signed [2*XLEN-1:0] product;

    assign operand_a = {a[XLEN-1] && mul_op != MUL_HIGH_UU, a};
    assign operand_b = {b[XLEN-1] && mul_op == MUL_HIGH_SS, b};
    assign product = operand_a * operand_b;

    // Signedness only affects the high half.
    assign result = (mul_op == MUL_LOW) ? product[XLEN-1:0] : product[2*XLEN-1:XLEN];

endmodule
