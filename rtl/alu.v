`include "defines.v"

module alu (
    input  wire [31:0] a_i,
    input  wire [31:0] b_i,
    input  wire [3:0]  alu_op_i,
    output reg  [31:0] result_o,
    output wire        zero_o
);

    always @(*) begin
        case (alu_op_i)
            `ALU_ADD:  result_o = a_i + b_i;
            `ALU_SUB:  result_o = a_i - b_i;
            `ALU_SLL:  result_o = a_i << b_i[4:0];
            `ALU_SLT:  result_o = ($signed(a_i) < $signed(b_i)) ? 32'b1 : 32'b0;
            `ALU_SLTU: result_o = (a_i < b_i) ? 32'b1 : 32'b0;
            `ALU_XOR:  result_o = a_i ^ b_i;
            `ALU_SRL:  result_o = a_i >> b_i[4:0];
            `ALU_SRA:  result_o = $signed(a_i) >>> b_i[4:0];
            `ALU_OR:   result_o = a_i | b_i;
            `ALU_AND:  result_o = a_i & b_i;
            `ALU_LUI:  result_o = b_i; // Pass immediate for LUI
            default:   result_o = 32'b0;
        endcase
    end

    assign zero_o = (result_o == 32'b0);

endmodule
