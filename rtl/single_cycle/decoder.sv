module decoder(
    input logic [31:0] inst,

    output logic [4:0] rs1, rs2, rd,
    output logic [31:0] imm,
);

    localparam OP_REG = 7'b0110011;
    localparam OP_IMM = 7'b0010011;
    localparam OP_AUIPC = 7'b0010111;
    localparam OP_STORE = 7'b0100011;
    localparam OP_LOAD = 7'b0000011;
    localparam OP_BRNCH = 7'b1100011;
    localparam OP_JALR = 7'b1100111;
    localparam OP_JAL = 7'b1101111;
    localparam OP_LUI = 7'b0110111;
    localparam OP_FNCE = 7'b0001111;
    localparam OP_ECLL = 7'b1110011;


    logic [2:0] f3;
    logic [6:0] f7;

    always_comb begin

        rd = inst[11:7];
        rs1 = inst[19:15];
        rs2 = inst[24:20];
        f3 = inst[14:12];
        f7 = inst[31:25]; 
        imm = '0;

        case (inst[6:0])
            OP_ECLL: begin
                case (f3) 
                    3'b000: begin
                        if (inst[31:20]==12'h000) begin
                            // ecall
                        end else if (inst[31:20]==12'h001) begin
                            // ebrk
                        end
                    end
                endcase
            end

            OP_FNCE: begin
                case (f3) 
                    3'b000: begin
                        // fence
                    end
                endcase
            end

            OP_LUI: begin
                // lui
            end

            OP_REG: begin
                case (f3) 
                    3'b000: begin
                        if (inst[30]) begin
                            // sub
                        end else begin
                            // add
                        end
                    end

                    3'b001: begin
                        // sll 
                    end

                    3'b010: begin
                        // slt 
                    end

                    3'b011: begin
                        // sltu 
                    end

                    3'b100: begin
                        // xor 
                    end

                    3'b101: begin
                        if (inst[30]) begin
                            // sra 
                        end else begin
                            // srl
                        end
                    end

                    3'b110: begin
                        // or
                    end

                    3'b111: begin
                        // and
                    end
                endcase

            end

            OP_IMM: begin
                imm = {{20{inst[31]}}, inst[31:20]};
                case (f3) 
                    3'b000: begin
                        // addi
                    end

                    3'b001: begin
                        // slli
                    end

                    3'b010: begin
                        // slti
                    end

                    3'b011: begin
                        // sltiu 
                    end

                    3'b100: begin
                        // xori 
                    end

                    3'b101: begin
                        if (inst[30]) begin
                            // srli
                        end else begin
                            // slli
                        end
                    end

                    3'b110: begin
                        // ori
                    end

                    3'b111: begin
                        // andi
                    end
                endcase
                
            end

            OP_AUIPC: begin
                imm = {inst[31:12], 12'b0}
                // auipc
            end

            OP_STORE: begin
                imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
                case (f3) 
                    3'b000: begin
                        // sb
                    end

                    3'b001: begin
                        // sh
                    end

                    3'b010: begin
                        // sw
                    end
                endcase
            end

            OP_LOAD: begin
                imm = {{20{inst[31]}}, inst[31:20]};
                case (f3) 
                    3'b000: begin
                        // lb
                    end

                    3'b001: begin
                        // lh
                    end

                    3'b010: begin
                        // lw
                    end

                    3'b100: begin
                        // lbu
                    end

                    3'b101: begin
                        // lhu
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

            default: begin
                

            end
        endcase
    end

endmodule
