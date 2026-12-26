`include "defines.v"

module imm_gen (
    input  wire [31:0] inst_i,
    input  wire [2:0]  imm_sel_i,
    output reg  [31:0] imm_o
);

    always @(*) begin
        case (imm_sel_i)
            `IMM_I: imm_o = {{20{inst_i[31]}}, inst_i[31:20]};
            `IMM_S: imm_o = {{20{inst_i[31]}}, inst_i[31:25], inst_i[11:7]};
            `IMM_B: imm_o = {{20{inst_i[31]}}, inst_i[7], inst_i[30:25], inst_i[11:8], 1'b0};
            `IMM_U: imm_o = {inst_i[31:12], 12'b0};
            `IMM_J: imm_o = {{12{inst_i[31]}}, inst_i[19:12], inst_i[20], inst_i[30:21], 1'b0};
            default: imm_o = 32'b0;
        endcase
    end

endmodule
