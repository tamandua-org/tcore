import isa_pkg::*;
import tcore_pkg::*;

module branchUnit (
    input logic       [XLEN-1:0]     pc,
    input logic       [XLEN-1:0]     imm,
    input logic       [XLEN-1:0]     rs1_data,
    input logic       [XLEN-1:0]     rs2_data,
    input logic                      branch,
    input branch_op_t                branch_op,
    input logic                      jal,
    input logic                      jalr,

    output logic                taken,
    output logic [XLEN-1:0]     target
);

    logic condition_met;

    always_comb begin
        case (branch_op)
            BR_EQ:   condition_met = rs1_data == rs2_data;
            BR_NE:   condition_met = rs1_data != rs2_data;
            BR_LT:   condition_met = $signed(rs1_data) < $signed(rs2_data);
            BR_GE:   condition_met = $signed(rs1_data) >= $signed(rs2_data);
            BR_LTU:  condition_met = rs1_data < rs2_data;
            BR_GEU:  condition_met = rs1_data >= rs2_data;
            default: condition_met = 1'b0;
        endcase
    end

    assign taken = jal || jalr || (branch && condition_met);

    // JALR clears bit 0 after addition, Bit 1 still matters for alignment
    always_comb begin
        target = (jalr ? rs1_data : pc) + imm;
        if (jalr) target[0] = 1'b0;
    end

endmodule
