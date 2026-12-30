package kytev_pkg;

    localparam logic [31:0] RESET_PC = 32'h8000_0000;

    typedef enum logic [3:0] {
        ALU_ADD,
        ALU_SUB,
        ALU_SLL,
        ALU_SLT,
        ALU_SLTU,
        ALU_XOR,
        ALU_SRL,
        ALU_SRA,
        ALU_OR,
        ALU_AND
    } alu_op_e;


    
    typedef enum logic [1:0] {
        SRC_A_RS1,
        SRC_A_PC, // for auipc
        SRC_A_ZERO // for lui (0+imm)
    } alu_src_a_e;

endpackage