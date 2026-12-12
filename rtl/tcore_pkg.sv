package tcore_pkg;

    import isa_pkg::ARCHSIZE;

    // System constants
    localparam logic [ARCHSIZE-1:0] BOOT_ADDR = 32'h0000_1000;  // pc after reset
    localparam logic [ARCHSIZE-1:0] EXC_ADDR = 32'h0000_2000;  // exception vector (not used yet)

    // decoded control types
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

    typedef enum logic [1:0] {
        SRC_A_RS1,
        SRC_A_PC,
        SRC_A_ZERO
    } src_a_t;

    typedef enum logic {
        SRC_B_RS2,
        SRC_B_IMM
    } src_b_t;

    typedef enum logic [1:0] {
        MEM_BYTE,
        MEM_HALF,
        MEM_WORD
    } mem_size_t;

    typedef enum logic [2:0] {
        BR_EQ,
        BR_NE,
        BR_LT,
        BR_GE,
        BR_LTU,
        BR_GEU
    } branch_op_t;

    typedef enum logic [1:0] {
        MUL_LOW,
        MUL_HIGH_SS,
        MUL_HIGH_SU,
        MUL_HIGH_UU
    } mul_op_t;

    typedef enum logic [1:0] {
        WB_ALU,
        WB_MEM,
        WB_PC4,
        WB_MUL
    } wb_sel_t;

    // control prepped for pipelining
    typedef struct packed {
        logic reg_write;
        logic uses_rs1;
        logic uses_rs2;

        src_a_t    src_a;
        src_b_t    src_b;
        imm_type_t imm_type;
        alu_op_t   alu_op;
        mul_op_t   mul_op;
        wb_sel_t   wb_sel;

        logic      mem_read;
        logic      mem_write;
        mem_size_t mem_size;
        logic      load_unsigned;
        logic      fence;

        logic       branch;
        branch_op_t branch_op;
        logic       jal;
        logic       jalr;

        logic illegal_instr;
        logic ecall;
        logic ebreak;
    } ctrl_t;

endpackage
