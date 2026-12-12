import isa_pkg::*;

module decoder (
    input  logic [XLEN-1:0] instr,
    output ctrl_t           ctrl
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
            default:    return ALU_AND;
        endcase
    endfunction

    always_comb begin
        // all zeros = no write, no memory, no jump (IMM_I, ALU_ADD, WB_ALU are the 0 values of the enums)
        // so unknown opcodes behave like a nop
        ctrl = '0;

        case (opcode)
            OPC_OP: begin
                ctrl.reg_write = 1'b1;

                if (funct7 == F7_MUL && funct3 == F3_ADD_SUB) begin
                    ctrl.wb_sel = WB_MUL;
                end else begin
                    ctrl.alu_op = get_alu_op(funct3, funct7 == F7_ALT);
                end
            end

            OPC_OPIMM: begin
                ctrl.reg_write = 1'b1;
                ctrl.use_imm   = 1'b1;
                ctrl.imm_type  = IMM_I;
                // instr[30] only means "alt" for shifts, for ADDI it is part of the immediate
                ctrl.alu_op    = get_alu_op(funct3, instr[30] && funct3 == F3_SRL_SRA);
            end

            OPC_LOAD: begin
                ctrl.reg_write = 1'b1;
                ctrl.mem_read  = 1'b1;
                ctrl.use_imm   = 1'b1;
                ctrl.imm_type  = IMM_I;
                ctrl.alu_op    = ALU_ADD; // address = rs1 + imm
                ctrl.wb_sel    = WB_MEM;
            end

            OPC_STORE: begin
                ctrl.mem_write = 1'b1;
                ctrl.use_imm   = 1'b1;
                ctrl.imm_type  = IMM_S;
                ctrl.alu_op    = ALU_ADD; // address = rs1 + imm
            end

            OPC_BRANCH: begin
                ctrl.branch   = 1'b1;
                ctrl.imm_type = IMM_B; // condition (funct3) is evaluated outside the alu
            end

            OPC_JAL: begin
                ctrl.reg_write = 1'b1;
                ctrl.jal       = 1'b1;
                ctrl.imm_type  = IMM_J;
                ctrl.wb_sel    = WB_PC4;
            end

            OPC_JALR: begin
                ctrl.reg_write = 1'b1;
                ctrl.jalr      = 1'b1;
                ctrl.use_imm   = 1'b1;
                ctrl.imm_type  = IMM_I;
                ctrl.alu_op    = ALU_ADD; // target = rs1 + imm
                ctrl.wb_sel    = WB_PC4;
            end

            OPC_LUI: begin
                ctrl.reg_write = 1'b1;
                ctrl.imm_type  = IMM_U;
                ctrl.wb_sel    = WB_IMM;
            end

            default: begin end
        endcase
    end

endmodule
