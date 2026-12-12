import isa_pkg::*;
import tcore_pkg::*;

module decoder (
    input  logic  [ARCHSIZE-1:0] instr,
    output ctrl_t                ctrl
);

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    assign opcode = instr[6:0];
    assign funct3 = instr[14:12];
    assign funct7 = instr[31:25];

    // alt selects SUB over ADD and SRA over SRL
    function automatic alu_op_t get_alu_op(input logic [2:0] f3, input logic alt);
        case (f3)
            F3_ADD_SUB: return alt ? ALU_SUB : ALU_ADD;
            F3_SLL:     return ALU_SLL;
            F3_SLT:     return ALU_SLT;
            F3_SLTU:    return ALU_SLTU;
            F3_XOR:     return ALU_XOR;
            F3_SRL_SRA: return alt ? ALU_SRA : ALU_SRL;
            F3_OR:      return ALU_OR;
            F3_AND:     return ALU_AND;
            default:    return ALU_ADD;
        endcase
    endfunction

    always_comb begin
        // Zero selects rs1, rs2, ALU_ADD and WB_ALU with all writes disabled.
        ctrl = '0;

        case (opcode)
            OPC_OP: begin
                ctrl.uses_rs1  = 1'b1;
                ctrl.uses_rs2  = 1'b1;
                ctrl.reg_write = 1'b1;
                case (funct7)
                    F7_NORMAL: ctrl.alu_op = get_alu_op(funct3, 1'b0);
                    F7_ALT: begin
                        if (funct3 == F3_ADD_SUB || funct3 == F3_SRL_SRA)
                            ctrl.alu_op = get_alu_op(funct3, 1'b1);
                        else ctrl.illegal_instr = 1'b1;
                    end
                    F7_MUL: begin
                        ctrl.wb_sel = WB_MUL;
                        case (funct3)
                            F3_MUL:    ctrl.mul_op = MUL_LOW;
                            F3_MULH:   ctrl.mul_op = MUL_HIGH_SS;
                            F3_MULHSU: ctrl.mul_op = MUL_HIGH_SU;
                            F3_MULHU:  ctrl.mul_op = MUL_HIGH_UU;
                            default:   ctrl.illegal_instr = 1'b1;
                        endcase
                    end
                    default:   ctrl.illegal_instr = 1'b1;
                endcase
            end

            OPC_OPIMM: begin
                ctrl.uses_rs1  = 1'b1;
                ctrl.reg_write = 1'b1;
                ctrl.src_b     = SRC_B_IMM;
                ctrl.imm_type  = IMM_I;
                ctrl.alu_op    = get_alu_op(funct3, instr[30] && funct3 == F3_SRL_SRA);

                // Only shifts reserve the upper seven immediate bits.
                if (funct3 == F3_SLL && funct7 != F7_NORMAL) ctrl.illegal_instr = 1'b1;
                if (funct3 == F3_SRL_SRA && funct7 != F7_NORMAL && funct7 != F7_ALT)
                    ctrl.illegal_instr = 1'b1;
            end

            OPC_LOAD, OPC_STORE: begin
                ctrl.uses_rs1  = 1'b1;
                ctrl.uses_rs2  = (opcode == OPC_STORE);
                ctrl.src_b     = SRC_B_IMM;
                ctrl.imm_type  = (opcode == OPC_LOAD) ? IMM_I : IMM_S;
                ctrl.mem_read  = (opcode == OPC_LOAD);
                ctrl.mem_write = (opcode == OPC_STORE);
                ctrl.reg_write = (opcode == OPC_LOAD);
                ctrl.wb_sel    = WB_MEM;

                case (funct3)
                    F3_B, F3_BU: ctrl.mem_size = MEM_BYTE;
                    F3_H, F3_HU: ctrl.mem_size = MEM_HALF;
                    F3_W:        ctrl.mem_size = MEM_WORD;
                    default:     ctrl.illegal_instr = 1'b1;
                endcase

                if (funct3 == F3_BU || funct3 == F3_HU) begin
                    if (opcode == OPC_LOAD) ctrl.load_unsigned = 1'b1;
                    else ctrl.illegal_instr = 1'b1;
                end
            end

            OPC_BRANCH: begin
                ctrl.uses_rs1 = 1'b1;
                ctrl.uses_rs2 = 1'b1;
                ctrl.branch   = 1'b1;
                ctrl.imm_type = IMM_B;
                case (funct3)
                    F3_BEQ:  ctrl.branch_op = BR_EQ;
                    F3_BNE:  ctrl.branch_op = BR_NE;
                    F3_BLT:  ctrl.branch_op = BR_LT;
                    F3_BGE:  ctrl.branch_op = BR_GE;
                    F3_BLTU: ctrl.branch_op = BR_LTU;
                    F3_BGEU: ctrl.branch_op = BR_GEU;
                    default: ctrl.illegal_instr = 1'b1;
                endcase
            end

            OPC_JAL, OPC_JALR: begin
                ctrl.reg_write = 1'b1;
                ctrl.wb_sel    = WB_PC4;
                if (opcode == OPC_JAL) begin
                    ctrl.jal      = 1'b1;
                    ctrl.imm_type = IMM_J;
                end else begin
                    ctrl.jalr          = 1'b1;
                    ctrl.uses_rs1      = 1'b1;
                    ctrl.src_b         = SRC_B_IMM;
                    ctrl.imm_type      = IMM_I;
                    ctrl.illegal_instr = (funct3 != 3'b000);
                end
            end

            OPC_LUI, OPC_AUIPC: begin
                ctrl.reg_write = 1'b1;
                ctrl.src_a     = (opcode == OPC_LUI) ? SRC_A_ZERO : SRC_A_PC;
                ctrl.src_b     = SRC_B_IMM;
                ctrl.imm_type  = IMM_U;
            end

            OPC_MISC_MEM: begin
                if (funct3 == 3'b000) ctrl.fence = 1'b1;
                else ctrl.illegal_instr = 1'b1;
            end

            OPC_SYSTEM: begin
                case (instr)
                    32'h0000_0073: ctrl.ecall = 1'b1;
                    32'h0010_0073: ctrl.ebreak = 1'b1;
                    default:       ctrl.illegal_instr = 1'b1;
                endcase
            end

            default: ctrl.illegal_instr = 1'b1;
        endcase

        // Invalid sub-encodings must never issue a partial operation.
        if (ctrl.illegal_instr) begin
            ctrl = '0;
            ctrl.illegal_instr = 1'b1;
        end
    end

endmodule
