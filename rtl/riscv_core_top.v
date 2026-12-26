`include "defines.v"

module riscv_core_top (
    input  wire        clk,
    input  wire        rst_n,

    // Instruction Memory Interface
    output wire [31:0] i_addr_o,
    input  wire [31:0] i_data_i,

    // Data Memory Interface
    output wire [31:0] d_addr_o,
    output wire [31:0] d_data_o,
    input  wire [31:0] d_data_i,
    output wire        d_we_o,
    output wire [3:0]  d_be_o
);

    // Control Signals
    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;
    wire [3:0] alu_op;
    wire       alu_src;
    wire       alu_src_a;
    wire [1:0] mem_to_reg;
    wire       reg_write;
    wire       mem_read;
    wire       mem_write;
    wire       branch;
    wire       jump;
    wire       is_jalr;
    wire [2:0] imm_sel;
    wire       csr_we;

    // Hazard Signals
    wire       stall_if;
    wire       stall_id;
    wire       flush_id;
    wire       flush_ex;
    wire [1:0] forward_a;
    wire [1:0] forward_b;
    wire [4:0] rs1_id;
    wire [4:0] rs2_id;
    wire [4:0] rs1_ex;
    wire [4:0] rs2_ex;
    wire [4:0] rd_ex;
    wire [4:0] rd_mem;
    wire [4:0] rd_wb;
    wire       reg_write_mem;
    wire       reg_write_wb;
    wire       mem_read_ex;
    wire       branch_taken;

    // Control Unit
    control_unit u_control_unit (
        .opcode_i     (opcode),
        .funct3_i     (funct3),
        .funct7_i     (funct7),
        .alu_op_o     (alu_op),
        .alu_src_o    (alu_src),
        .alu_src_a_o  (alu_src_a),
        .mem_read_o   (mem_read),
        .mem_write_o  (mem_write),
        .reg_write_o  (reg_write),
        .mem_to_reg_o (mem_to_reg),
        .branch_o     (branch),
        .jump_o       (jump),
        .is_jalr_o    (is_jalr),
        .imm_sel_o    (imm_sel),
        .csr_we_o     (csr_we)
    );

    // Hazard Unit
    hazard_unit u_hazard_unit (
        .rs1_ex_i        (rs1_ex),
        .rs2_ex_i        (rs2_ex),
        .rd_mem_i        (rd_mem),
        .reg_write_mem_i (reg_write_mem),
        .rd_wb_i         (rd_wb),
        .reg_write_wb_i  (reg_write_wb),
        .rs1_id_i        (rs1_id),
        .rs2_id_i        (rs2_id),
        .rd_ex_i         (rd_ex),
        .mem_read_ex_i   (mem_read_ex),
        .branch_taken_i  (branch_taken),
        .forward_a_o     (forward_a),
        .forward_b_o     (forward_b),
        .stall_if_o      (stall_if),
        .stall_id_o      (stall_id),
        .flush_id_o      (flush_id),
        .flush_ex_o      (flush_ex)
    );

    // Datapath
    datapath u_datapath (
        .clk             (clk),
        .rst_n           (rst_n),
        .i_addr_o        (i_addr_o),
        .i_data_i        (i_data_i),
        .d_addr_o        (d_addr_o),
        .d_data_o        (d_data_o),
        .d_data_i        (d_data_i),
        .d_we_o          (d_we_o),
        .d_be_o          (d_be_o),
        .alu_op_i        (alu_op),
        .alu_src_i       (alu_src),
        .alu_src_a_i     (alu_src_a),
        .mem_to_reg_i    (mem_to_reg),
        .reg_write_i     (reg_write),
        .mem_read_i      (mem_read),
        .mem_write_i     (mem_write),
        .branch_i        (branch),
        .jump_i          (jump),
        .is_jalr_i       (is_jalr),
        .imm_sel_i       (imm_sel),
        .csr_we_i        (csr_we),
        .stall_if_i      (stall_if),
        .stall_id_i      (stall_id),
        .flush_id_i      (flush_id),
        .flush_ex_i      (flush_ex),
        .forward_a_i     (forward_a),
        .forward_b_i     (forward_b),
        .opcode_o        (opcode),
        .funct3_o        (funct3),
        .funct7_o        (funct7),
        .rs1_id_o        (rs1_id),
        .rs2_id_o        (rs2_id),
        .rs1_ex_o        (rs1_ex),
        .rs2_ex_o        (rs2_ex),
        .rd_ex_o         (rd_ex),
        .rd_mem_o        (rd_mem),
        .rd_wb_o         (rd_wb),
        .reg_write_mem_o (reg_write_mem),
        .reg_write_wb_o  (reg_write_wb),
        .mem_read_ex_o   (mem_read_ex),
        .branch_taken_o  (branch_taken)
    );

endmodule
