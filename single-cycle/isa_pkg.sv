package isa_pkg;

    localparam int XLEN          = 32;
    localparam int NUM_REGS      = 32;
    localparam int REG_ADDR_BITS = $clog2(NUM_REGS);

    // --- System constants ---
    localparam logic [XLEN-1:0] BOOT_ADDR = 32'h0000_1000; // pc after reset
    localparam logic [XLEN-1:0] EXC_ADDR  = 32'h0000_2000; // exception vector (not used yet)
    localparam logic [XLEN-1:0] NOP       = 32'h0000_0013; // addi x0, x0, 0

    // --- Opcodes, instr[6:0] ---
    localparam logic [6:0] OPC_LUI    = 7'b0110111;
    localparam logic [6:0] OPC_JAL    = 7'b1101111;
    localparam logic [6:0] OPC_JALR   = 7'b1100111; // project "JUMP r1, offset"
    localparam logic [6:0] OPC_BRANCH = 7'b1100011; // BEQ (+ BNE, BLT... optional)
    localparam logic [6:0] OPC_LOAD   = 7'b0000011; // LB, LW
    localparam logic [6:0] OPC_STORE  = 7'b0100011; // SB, SW
    localparam logic [6:0] OPC_OPIMM  = 7'b0010011; // ADDI (+ others optional)
    localparam logic [6:0] OPC_OP     = 7'b0110011; // ADD, SUB, MUL (+ others)

    // --- funct3 ---
    // OP / OP-IMM
    localparam logic [2:0] F3_ADD_SUB = 3'b000; // also MUL when funct7 = F7_MUL
    localparam logic [2:0] F3_SLL     = 3'b001;
    localparam logic [2:0] F3_SLT     = 3'b010;
    localparam logic [2:0] F3_SLTU    = 3'b011;
    localparam logic [2:0] F3_XOR     = 3'b100;
    localparam logic [2:0] F3_SRL_SRA = 3'b101;
    localparam logic [2:0] F3_OR      = 3'b110;
    localparam logic [2:0] F3_AND     = 3'b111;
    // load / store
    localparam logic [2:0] F3_B       = 3'b000; // LB / SB
    localparam logic [2:0] F3_W       = 3'b010; // LW / SW
    // branch
    localparam logic [2:0] F3_BEQ     = 3'b000;
    localparam logic [2:0] F3_BNE     = 3'b001;
    localparam logic [2:0] F3_BLT     = 3'b100;
    localparam logic [2:0] F3_BGE     = 3'b101;
    localparam logic [2:0] F3_BLTU    = 3'b110;
    localparam logic [2:0] F3_BGEU    = 3'b111;

    // --- funct7 ---
    localparam logic [6:0] F7_NORMAL  = 7'b0000000; // ADD, SRL...
    localparam logic [6:0] F7_ALT     = 7'b0100000; // SUB, SRA
    localparam logic [6:0] F7_MUL     = 7'b0000001; // MUL

    // --- Decoded control types ---
    typedef enum logic [3:0] {
        ALU_ADD,
        ALU_SUB,
        ALU_AND,
        ALU_OR,
        ALU_XOR,
        ALU_SLT,
        ALU_SLTU,
        ALU_SLL,
        ALU_SRL,
        ALU_SRA
    } alu_op_t;

    typedef enum logic [2:0] {
        IMM_I,
        IMM_S,
        IMM_B,
        IMM_U,
        IMM_J
    } imm_type_t;

    // what gets written back to rd
    typedef enum logic [2:0] {
        WB_ALU,
        WB_MEM,
        WB_PC4,  // link value for JAL / JALR
        WB_MUL,
        WB_IMM   // LUI
    } wb_sel_t;

    // everything the decoder produces for one instruction
    // (the pipeline registers will carry this struct later)
    typedef struct packed {
        logic      reg_write;
        logic      mem_read;
        logic      mem_write;
        logic      branch;
        logic      jal;
        logic      jalr;
        logic      use_imm;  // alu operand b: 0 = rs2, 1 = immediate
        imm_type_t imm_type;
        alu_op_t   alu_op;
        wb_sel_t   wb_sel;
    } ctrl_t;

endpackage
