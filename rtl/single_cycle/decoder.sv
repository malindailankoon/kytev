module decoder import kytev_pkg::*; (
    input logic [31:0] inst,
    input logic inst_valid,

    output logic [4:0] rs1, rs2, rd,
    output logic [31:0] imm,
    output logic use_imm,
    output logic [3:0] alu_op,
    output alu_src_a_e alu_src_a,
    output logic reg_write, mem_read, mem_write,
    output logic [2:0] funct3

);

    localparam logic [6:0] OP_REG = 7'b0110011;
    localparam logic [6:0] OP_IMM = 7'b0010011;
    localparam logic [6:0] OP_AUIPC = 7'b0010111;
    localparam logic [6:0] OP_STORE = 7'b0100011;
    localparam logic [6:0] OP_LOAD = 7'b0000011;
    localparam logic [6:0] OP_BRNCH = 7'b1100011;
    localparam logic [6:0] OP_JALR = 7'b1100111;
    localparam logic [6:0] OP_JAL = 7'b1101111;
    localparam logic [6:0] OP_LUI = 7'b0110111;
    localparam logic [6:0] OP_FNCE = 7'b0001111;
    localparam logic [6:0] OP_SYS = 7'b1110011;




    logic [2:0] f3;
    logic [6:0] f7;

    

    always_comb begin

        rd = inst[11:7];
        rs1 = inst[19:15];
        rs2 = inst[24:20];
        f3 = inst[14:12];
        f7 = inst[31:25]; 
        funct3 = f3;
        imm = '0;
        use_imm = 1'b0;
        alu_op = ALU_ADD;
        alu_src_a = SRC_A_RS1;
        reg_write = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;

        case (inst[6:0])

            OP_FNCE: begin
                case (f3) 
                    3'b000: begin
                        // fence
                    end

                    defalut: ;
                endcase
            end

            OP_LUI: begin
                // lui
                imm = {inst[31:12], 12'b0};
                alu_op = ALU_ADD;
                alu_src_a = SRC_A_ZERO;
                use_imm = 1'b1;
                reg_write = 1'b1;
                
            end

            OP_REG: begin
                case (f3) 
                    3'b000: begin
                        if (f7 == 7'b0100000) begin
                            // sub
                            alu_op = ALU_SUB;
                            reg_write = 1'b1;

                        end else if (f7 == 7'b0000000) begin
                            // add
                            alu_op = ALU_ADD;
                            reg_write = 1'b1;
                        end
                    end

                    3'b001: begin
                        // sll 
                        if (f7 == 7'b0000000) begin
                            alu_op = ALU_SLL;
                            reg_write = 1'b1;
                        end
                    end

                    3'b010: begin
                        // slt 
                        if (f7 == 7'b0000000) begin
                            alu_op = ALU_SLT;
                            reg_write = 1'b1;
                        end
                    end

                    3'b011: begin
                        // sltu 
                        if (f7 == 7'b0000000) begin
                            alu_op = ALU_SLTU;
                            reg_write = 1'b1;
                        end
                    end

                    3'b100: begin
                        // xor 
                        if (f7 == 7'b0000000) begin
                            alu_op = ALU_XOR;
                            reg_write = 1'b1;
                        end
                    end

                    3'b101: begin
                        if (f7 == 7'b0100000) begin
                            // sra 
                            alu_op = ALU_SRA;
                            reg_write = 1'b1;
                        end else if (f7 == 7'b0000000) begin
                            // srl
                            alu_op = ALU_SRL;
                            reg_write = 1'b1;
                        end
                    end

                    3'b110: begin
                        // or
                        if (f7 == 7'b0000000) begin
                            alu_op = ALU_OR;
                            reg_write = 1'b1;
                        end
                    end

                    3'b111: begin
                        // and
                        if (f7 == 7'b0000000) begin
                            alu_op = ALU_AND;
                            reg_write = 1'b1;
                        end

                    end

                    defalut: ;
                endcase

            end

            OP_IMM: begin
                imm = {{20{inst[31]}}, inst[31:20]};
                case (f3) 
                    3'b000: begin
                        // addi
                        use_imm = 1'b1;
                        alu_op = ALU_ADD;
                        reg_write = 1'b1;
                    end

                    3'b001: begin
                        // slli
                        if (f7 == 7'b0000000) begin
                            use_imm = 1'b1;
                            alu_op = ALU_SLL;
                            reg_write = 1'b1;
                        end
                    end

                    3'b010: begin
                        // slti
                        use_imm = 1'b1;
                        alu_op = ALU_SLT;
                        reg_write = 1'b1;
                    end

                    3'b011: begin
                        // sltiu 
                        use_imm = 1'b1;
                        reg_write = 1'b1;
                        alu_op = ALU_SLTU;
                    end

                    3'b100: begin
                        // xori 
                        use_imm = 1'b1;
                        alu_op = ALU_XOR;
                        reg_write = 1'b1;
                    end

                    3'b101: begin
                        if (f7 == 7'b0000000) begin
                            // srli
                            use_imm = 1'b1;
                            alu_op = ALU_SRL;
                            reg_write = 1'b1;
                        end else if (f7 == 7'b0100000) begin
                            // slli
                            use_imm = 1'b1;
                            alu_op = ALU_SLL;
                            reg_write = 1'b1;
                        end
                    end

                    3'b110: begin
                        // ori
                        use_imm = 1'b1;
                        alu_op = ALU_OR;
                        reg_write = 1'b1;
                    end

                    3'b111: begin
                        // andi
                        use_imm = 1'b1;
                        alu_op = ALU_AND;
                        reg_write = 1'b1;
                    end

                    defalut: ;
                endcase
                
            end

            OP_AUIPC: begin
                imm = {inst[31:12], 12'b0}
                // auipc
                alu_op = ALU_ADD;
                alu_src_a = SRC_A_PC;
                use_imm = 1'b1;
                reg_write = 1'b1;

            end

            OP_STORE: begin
                imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
                case (f3) 
                    3'b000: begin
                        // sb
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        mem_write = 1'b1;
                    end

                    3'b001: begin
                        // sh
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        mem_write = 1'b1;
                    end

                    3'b010: begin
                        // sw
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        mem_write = 1'b1;
                    end

                    defalut: ;
                endcase
            end

            OP_LOAD: begin
                imm = {{20{inst[31]}}, inst[31:20]};
                case (f3) 
                    3'b000: begin
                        // lb
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        reg_write = 1'b1;
                        mem_read = 1'b1;

                    end

                    3'b001: begin
                        // lh
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        reg_write = 1'b1;
                        mem_read = 1'b1;
                    end

                    3'b010: begin
                        // lw
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        reg_write = 1'b1;
                        mem_read = 1'b1;
                    end

                    3'b100: begin
                        // lbu
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        reg_write = 1'b1;
                        mem_read = 1'b1;
                    end

                    3'b101: begin
                        // lhu
                        alu_op = ALU_ADD;
                        use_imm = 1'b1;
                        reg_write = 1'b1;
                        mem_read = 1'b1;
                    end
                endcase
            end

            OP_BRNCH: begin
                imm = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
                case (f3) 
                    3'b000: begin
                        // beq
                    end

                    3'b001: begin
                        // bne
                    end

                    3'b100: begin
                        // blt
                    end

                    3'b101: begin
                        // bge
                    end

                    3'b110: begin
                        // bltu
                    end

                    3'b111: begin
                        // bgeu
                    end
                endcase
            end

            OP_JAL: begin
                imm = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};
                // jal

            end

            OP_JALR: begin
                imm = {{20{inst[31]}}, inst[31:20]};
                // jalr
            end

            OP_FNCE: begin

            end

            OP_SYS: begin
                if (funct3 == 3'b000 && (inst[31:20] == 12'h000 || inst[31:20] == 12'h001)) begin

                end
            end


            default: ;
        endcase
    end

endmodule
