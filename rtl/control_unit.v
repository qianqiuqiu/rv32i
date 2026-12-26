`include "defines.v"

module control_unit (
    input  wire [6:0] opcode_i,
    input  wire [2:0] funct3_i,
    input  wire [6:0] funct7_i,

    output reg  [3:0] alu_op_o,
    output reg        alu_src_o,
    output reg        mem_read_o,
    output reg        mem_write_o,
    output reg        reg_write_o,
    output reg  [1:0] mem_to_reg_o, // 00: ALU, 01: MEM, 10: PC+4, 11: CSR
    output reg        branch_o,
    output reg        jump_o,
    output reg        is_jalr_o,
    output reg  [2:0] imm_sel_o,
    output reg        csr_we_o,
    output reg        alu_src_a_o // 0: rs1, 1: PC
);

    always @(*) begin
        // Default values
        alu_op_o     = `ALU_ADD;
        alu_src_o    = 1'b0;
        alu_src_a_o  = 1'b0;
        mem_read_o   = 1'b0;
        mem_write_o  = 1'b0;
        reg_write_o  = 1'b0;
        mem_to_reg_o = 2'b00;
        branch_o     = 1'b0;
        jump_o       = 1'b0;
        is_jalr_o    = 1'b0;
        imm_sel_o    = `IMM_I;
        csr_we_o     = 1'b0;

        case (opcode_i)
            `OPCODE_R_TYPE: begin
                reg_write_o = 1'b1;
                case (funct3_i)
                    `FUNCT3_ADD_SUB: alu_op_o = (funct7_i == `FUNCT7_SUB) ? `ALU_SUB : `ALU_ADD;
                    `FUNCT3_SLL:     alu_op_o = `ALU_SLL;
                    `FUNCT3_SLT:     alu_op_o = `ALU_SLT;
                    `FUNCT3_SLTU:    alu_op_o = `ALU_SLTU;
                    `FUNCT3_XOR:     alu_op_o = `ALU_XOR;
                    `FUNCT3_SRL_SRA: alu_op_o = (funct7_i == `FUNCT7_SRA) ? `ALU_SRA : `ALU_SRL;
                    `FUNCT3_OR:      alu_op_o = `ALU_OR;
                    `FUNCT3_AND:     alu_op_o = `ALU_AND;
                endcase
            end

            `OPCODE_I_TYPE: begin
                reg_write_o = 1'b1;
                alu_src_o   = 1'b1;
                imm_sel_o   = `IMM_I;
                case (funct3_i)
                    `FUNCT3_ADD_SUB: alu_op_o = `ALU_ADD;
                    `FUNCT3_SLL:     alu_op_o = `ALU_SLL;
                    `FUNCT3_SLT:     alu_op_o = `ALU_SLT;
                    `FUNCT3_SLTU:    alu_op_o = `ALU_SLTU;
                    `FUNCT3_XOR:     alu_op_o = `ALU_XOR;
                    `FUNCT3_SRL_SRA: alu_op_o = (funct7_i == `FUNCT7_SRA) ? `ALU_SRA : `ALU_SRL;
                    `FUNCT3_OR:      alu_op_o = `ALU_OR;
                    `FUNCT3_AND:     alu_op_o = `ALU_AND;
                endcase
            end

            `OPCODE_LOAD: begin
                reg_write_o  = 1'b1;
                alu_src_o    = 1'b1;
                mem_read_o   = 1'b1;
                mem_to_reg_o = 2'b01; // From MEM
                imm_sel_o    = `IMM_I;
                alu_op_o     = `ALU_ADD;
            end

            `OPCODE_STORE: begin
                mem_write_o = 1'b1;
                alu_src_o   = 1'b1;
                imm_sel_o   = `IMM_S;
                alu_op_o    = `ALU_ADD;
            end

            `OPCODE_BRANCH: begin
                branch_o  = 1'b1;
                alu_src_o = 1'b0;
                imm_sel_o = `IMM_B;
                case (funct3_i)
                    `FUNCT3_BEQ:  alu_op_o = `ALU_SUB;
                    `FUNCT3_BNE:  alu_op_o = `ALU_SUB;
                    `FUNCT3_BLT:  alu_op_o = `ALU_SLT;
                    `FUNCT3_BGE:  alu_op_o = `ALU_SLT;
                    `FUNCT3_BLTU: alu_op_o = `ALU_SLTU;
                    `FUNCT3_BGEU: alu_op_o = `ALU_SLTU;
                endcase
            end

            `OPCODE_JAL: begin
                jump_o       = 1'b1;
                reg_write_o  = 1'b1;
                imm_sel_o    = `IMM_J;
                mem_to_reg_o = 2'b10; // PC+4
            end

            `OPCODE_JALR: begin
                jump_o       = 1'b1;
                is_jalr_o    = 1'b1;
                reg_write_o  = 1'b1;
                alu_src_o    = 1'b1;
                imm_sel_o    = `IMM_I;
                mem_to_reg_o = 2'b10; // PC+4
                alu_op_o     = `ALU_ADD;
            end

            `OPCODE_LUI: begin
                reg_write_o = 1'b1;
                alu_src_o   = 1'b1;
                imm_sel_o   = `IMM_U;
                alu_op_o    = `ALU_LUI;
            end

            `OPCODE_AUIPC: begin
                reg_write_o = 1'b1;
                alu_src_o   = 1'b1; // Use Imm
                alu_src_a_o = 1'b1; // Use PC
                imm_sel_o   = `IMM_U;
                alu_op_o    = `ALU_ADD;
            end

            `OPCODE_SYSTEM: begin
                if (funct3_i != 3'b000) begin // CSR instructions
                    reg_write_o  = 1'b1;
                    csr_we_o     = 1'b1;
                    mem_to_reg_o = 2'b11;
                    imm_sel_o    = `IMM_I;
                end
            end
        endcase
    end

endmodule
