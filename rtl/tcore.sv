import isa_pkg::*;
import tcore_pkg::*;

module tcore (
    input logic clk,
    input logic rst,

    // Instruction fetch
    output logic [XLEN-1:0] imem_addr,
    input  logic [XLEN-1:0] imem_instr,
    input  logic            imem_fault,

    // data memory access with a byte mask for writing to offset bytes or halfwords
    output logic            dmem_req,
    output logic [XLEN-1:0] dmem_addr,
    output logic [XLEN-1:0] dmem_wdata,
    output logic [     3:0] dmem_byte_mask,
    input  logic [XLEN-1:0] dmem_rdata,
    input  logic            dmem_fault,

    // imem_addr holds the faulting PC while trap is asserted
    output logic                  trap,
    output exception_t            trap_cause,
    output logic       [XLEN-1:0] trap_value
);

    // Fetch
    logic [XLEN-1:0] pc;
    logic [XLEN-1:0] pc_plus_four;
    logic [XLEN-1:0] next_pc;

    programCounter pcReg (
        .clk,
        .rst,
        .enable(!trap),
        .next_pc,
        .pc
    );

    assign imem_addr    = pc;
    assign pc_plus_four = pc + 32'd4;

    // Decode and register read
    ctrl_t            ctrl;
    logic  [XLEN-1:0] imm;
    logic  [XLEN-1:0] rs1_data;
    logic  [XLEN-1:0] rs2_data;
    logic  [XLEN-1:0] rd_data;

    decoder instructionDecoder (
        .instr(imem_instr),
        .ctrl
    );

    immGen immediateGenerator (
        .instr(imem_instr),
        .imm_type(ctrl.imm_type),
        .imm
    );

    logic [4:0] rs1_addr;
    logic [4:0] rs2_addr;
    logic [4:0] rd_addr;

    assign rs1_addr = imem_instr[19:15];
    assign rs2_addr = imem_instr[24:20];
    assign rd_addr = imem_instr[11:7];

    regFile registers (
        .clk,
        .rst,
        .rs1_addr,
        .rs2_addr,
        .rs1_data,
        .rs2_data,
        .we(ctrl.reg_write && !trap && !rst),
        .rd_addr,
        .rd_data
    );

    // Execute
    logic [XLEN-1:0] operand_a;
    logic [XLEN-1:0] operand_b;
    logic [XLEN-1:0] alu_result;
    logic [XLEN-1:0] mul_result;

    always_comb begin
        case (ctrl.src_a)
            SRC_A_RS1:  operand_a = rs1_data;
            SRC_A_PC:   operand_a = pc;
            SRC_A_ZERO: operand_a = '0;
            default:    operand_a = '0;
        endcase
    end

    assign operand_b = (ctrl.src_b == SRC_B_IMM) ? imm : rs2_data;

    alu integerAlu (
        .alu_op(ctrl.alu_op),
        .a(operand_a),
        .b(operand_b),
        .result(alu_result)
    );

    multiplier integerMultiplier (
        .mul_op(ctrl.mul_op),
        .a(rs1_data),
        .b(rs2_data),
        .result(mul_result)
    );

    logic            taken;
    logic [XLEN-1:0] target;

    branchUnit branchLogic (
        .pc,
        .imm,
        .rs1_data,
        .rs2_data,
        .branch(ctrl.branch),
        .branch_op(ctrl.branch_op),
        .jal(ctrl.jal),
        .jalr(ctrl.jalr),
        .taken,
        .target
    );

    assign next_pc = taken ? target : pc_plus_four;

    // Memory. FENCE needs no stall while all accesses complete in program order
    // within one cycle. A store buffer will need to drain on ctrl.fence.
    logic [XLEN-1:0] load_data;
    logic [     3:0] byte_mask;
    logic            misaligned;

    loadStoreUnit lsu (
        .mem_size(ctrl.mem_size),
        .load_unsigned(ctrl.load_unsigned),
        .addr(alu_result),
        .store_data(rs2_data),
        .mem_rdata(dmem_rdata),
        .mem_addr(dmem_addr),
        .load_data,
        .mem_wdata(dmem_wdata),
        .byte_mask,
        .misaligned
    );

    assign dmem_req = !rst && !imem_fault && !misaligned && (ctrl.mem_read || ctrl.mem_write);
    assign dmem_byte_mask = (dmem_req && ctrl.mem_write) ? byte_mask : '1;

    // Hold on a synchronous trap until reset. Faulting memory requests must be
    // rejected by the memory, so the response never feeds back into the request.
    always_comb begin
        trap       = 1'b1;
        trap_cause = EXC_INSTR_MISALIGNED;
        trap_value = '0;

        if (rst) begin
            trap = 1'b0;
        end else if (imem_fault) begin
            trap_cause = EXC_INSTR_ACCESS;
            trap_value = pc;
        end else if (ctrl.illegal_instr) begin
            trap_cause = EXC_ILLEGAL_INSTR;
            trap_value = imem_instr;
        end else if (ctrl.ebreak) begin
            trap_cause = EXC_BREAKPOINT;
            trap_value = pc;
        end else if (ctrl.ecall) begin
            trap_cause = EXC_ECALL_U;
        end else if (taken && target[1:0] != 2'b00) begin
            trap_cause = EXC_INSTR_MISALIGNED;
            trap_value = target;
        end else if ((ctrl.mem_read || ctrl.mem_write) && misaligned) begin
            trap_cause = ctrl.mem_read ? EXC_LOAD_MISALIGNED : EXC_STORE_MISALIGNED;
            trap_value = alu_result;
        end else if (dmem_req && dmem_fault) begin
            trap_cause = ctrl.mem_read ? EXC_LOAD_ACCESS : EXC_STORE_ACCESS;
            trap_value = alu_result;
        end else begin
            trap = 1'b0;
        end
    end

    // Writeback
    always_comb begin
        case (ctrl.wb_sel)
            WB_ALU:  rd_data = alu_result;
            WB_MEM:  rd_data = load_data;
            WB_PC4:  rd_data = pc_plus_four;
            WB_MUL:  rd_data = mul_result;
            default: rd_data = '0;
        endcase
    end

endmodule
