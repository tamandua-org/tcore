package isa_pkg;

    localparam int XLEN = 32;
    localparam int NUM_REGS = 32;
    localparam int REG_ADDR_BITS = $clog2(NUM_REGS);

    localparam logic [XLEN-1:0] NOP = 32'h0000_0013;  // addi x0, x0, 0

    // encoded instruction stuff
    // we divide it more than just i,s,j... due to exceptions to the cases
    // Opcodes, instr[6:0]
    localparam logic [6:0] OPC_AUIPC = 7'b0010111;
    localparam logic [6:0] OPC_MISC_MEM = 7'b0001111;
    localparam logic [6:0] OPC_SYSTEM = 7'b1110011;
    localparam logic [6:0] OPC_LUI = 7'b0110111;
    localparam logic [6:0] OPC_JAL = 7'b1101111;
    localparam logic [6:0] OPC_JALR = 7'b1100111;  // project "JUMP r1, offset"
    localparam logic [6:0] OPC_BRANCH = 7'b1100011;
    localparam logic [6:0] OPC_LOAD = 7'b0000011;
    localparam logic [6:0] OPC_STORE = 7'b0100011;
    localparam logic [6:0] OPC_OPIMM = 7'b0010011;
    localparam logic [6:0] OPC_OP = 7'b0110011;  // ADD, SUB, MUL (+ others)

    // funct3
    // OP / OP-IMM
    localparam logic [2:0] F3_ADD_SUB = 3'b000;  // also MUL when funct7 = F7_MUL
    localparam logic [2:0] F3_SLL = 3'b001;
    localparam logic [2:0] F3_SLT = 3'b010;
    localparam logic [2:0] F3_SLTU = 3'b011;
    localparam logic [2:0] F3_XOR = 3'b100;
    localparam logic [2:0] F3_SRL_SRA = 3'b101;
    localparam logic [2:0] F3_OR = 3'b110;
    localparam logic [2:0] F3_AND = 3'b111;
    // Zmmul
    localparam logic [2:0] F3_MUL = 3'b000;
    localparam logic [2:0] F3_MULH = 3'b001;
    localparam logic [2:0] F3_MULHSU = 3'b010;
    localparam logic [2:0] F3_MULHU = 3'b011;
    // load / store
    localparam logic [2:0] F3_H = 3'b001;
    localparam logic [2:0] F3_BU = 3'b100;
    localparam logic [2:0] F3_HU = 3'b101;
    localparam logic [2:0] F3_B = 3'b000;  // LB / SB
    localparam logic [2:0] F3_W = 3'b010;  // LW / SW
    // branch
    localparam logic [2:0] F3_BEQ = 3'b000;
    localparam logic [2:0] F3_BNE = 3'b001;
    localparam logic [2:0] F3_BLT = 3'b100;
    localparam logic [2:0] F3_BGE = 3'b101;
    localparam logic [2:0] F3_BLTU = 3'b110;
    localparam logic [2:0] F3_BGEU = 3'b111;

    // funct7
    localparam logic [6:0] F7_NORMAL = 7'b0000000;  // ADD, SRL...
    localparam logic [6:0] F7_ALT = 7'b0100000;  // SUB, SRA
    localparam logic [6:0] F7_MUL = 7'b0000001;  // MUL

    // Synchronous exception codes. ECALL assumes user mode until privilege is added.
    typedef enum logic [3:0] {
        EXC_INSTR_MISALIGNED = 4'd0,
        EXC_INSTR_ACCESS     = 4'd1,
        EXC_ILLEGAL_INSTR    = 4'd2,
        EXC_BREAKPOINT       = 4'd3,
        EXC_LOAD_MISALIGNED  = 4'd4,
        EXC_LOAD_ACCESS      = 4'd5,
        EXC_STORE_MISALIGNED = 4'd6,
        EXC_STORE_ACCESS     = 4'd7,
        EXC_ECALL_U          = 4'd8
    } exception_t;

endpackage
