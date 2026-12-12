import isa_pkg::*;
import tcore_pkg::*;

module multiplier (
    input  mul_op_t                mul_op,
    input  logic    [ARCHSIZE-1:0] a,
    input  logic    [ARCHSIZE-1:0] b,
    output logic    [ARCHSIZE-1:0] result
);

    // One extra sign bit lets the same multiplier handle signed and unsigned operands.
    logic signed [    ARCHSIZE:0] operand_a;
    logic signed [    ARCHSIZE:0] operand_b;
    logic signed [2*ARCHSIZE-1:0] product;

    assign operand_a = {a[ARCHSIZE-1] && mul_op != MUL_HIGH_UU, a};
    assign operand_b = {b[ARCHSIZE-1] && mul_op == MUL_HIGH_SS, b};
    assign product = operand_a * operand_b;

    // Signedness only affects the high half.
    assign result = (mul_op == MUL_LOW) ? product[ARCHSIZE-1:0] : product[2*ARCHSIZE-1:ARCHSIZE];

endmodule
