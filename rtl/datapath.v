`include "defines.v"

module datapath (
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
    output reg  [3:0]  d_be_o,

    // Control Signals (Inputs from Control Unit)
    input  wire [3:0]  alu_op_i,
    input  wire        alu_src_i,
    input  wire        alu_src_a_i,
    input  wire [1:0]  mem_to_reg_i,
    input  wire        reg_write_i,
    input  wire        mem_read_i,
    input  wire        mem_write_i,
    input  wire        branch_i,
    input  wire        jump_i,
    input  wire        is_jalr_i,
    input  wire [2:0]  imm_sel_i,
    input  wire        csr_we_i,

    // Hazard Signals (Inputs from Hazard Unit)
    input  wire        stall_if_i,
    input  wire        stall_id_i,
    input  wire        flush_id_i,
    input  wire        flush_ex_i,
    input  wire [1:0]  forward_a_i,
    input  wire [1:0]  forward_b_i,

    // Outputs to Control Unit
    output wire [6:0]  opcode_o,
    output wire [2:0]  funct3_o,
    output wire [6:0]  funct7_o,

    // Outputs to Hazard Unit
    output wire [4:0]  rs1_id_o,
    output wire [4:0]  rs2_id_o,
    output wire [4:0]  rs1_ex_o,
    output wire [4:0]  rs2_ex_o,
    output wire [4:0]  rd_ex_o,
    output wire [4:0]  rd_mem_o,
    output wire [4:0]  rd_wb_o,
    output wire        reg_write_mem_o,
    output wire        reg_write_wb_o,
    output wire        mem_read_ex_o,
    output wire        branch_taken_o
);

    // --- Internal Signals ---

    // IF Stage
    reg  [31:0] pc;
    wire [31:0] pc_next;
    wire [31:0] pc_plus_4;
    wire [31:0] branch_target;
    wire        pc_src; // 1: Branch/Jump, 0: PC+4

    // IF/ID Pipeline Registers
    reg  [31:0] if_id_pc;
    reg  [31:0] if_id_inst;
    reg  [31:0] if_id_pc_plus_4;

    // ID Stage
    wire [31:0] reg_rdata1;
    wire [31:0] reg_rdata2;
    wire [31:0] imm;
    wire [31:0] csr_rdata;
    wire [31:0] mtvec, mepc, mstatus; // CSR outputs

    // ID/EX Pipeline Registers
    reg  [31:0] id_ex_pc;
    reg  [31:0] id_ex_pc_plus_4;
    reg  [31:0] id_ex_rs1_data;
    reg  [31:0] id_ex_rs2_data;
    reg  [31:0] id_ex_imm;
    reg  [31:0] id_ex_csr_rdata; // Added for CSR
    reg  [4:0]  id_ex_rs1_addr;
    reg  [4:0]  id_ex_rs2_addr;
    reg  [4:0]  id_ex_rd_addr;
    reg  [2:0]  id_ex_funct3;

    // ID/EX Control Signals
    reg         id_ex_reg_write;
    reg  [1:0]  id_ex_mem_to_reg;
    reg         id_ex_mem_read;
    reg         id_ex_mem_write;
    reg         id_ex_branch;
    reg         id_ex_jump;
    reg         id_ex_is_jalr;
    reg  [3:0]  id_ex_alu_op;
    reg         id_ex_alu_src;
    reg         id_ex_alu_src_a;
    reg         id_ex_csr_we;

    // EX Stage
    reg  [31:0] alu_in_a;
    reg  [31:0] alu_in_b;
    wire [31:0] forward_a_data;
    wire [31:0] forward_b_data;
    wire [31:0] alu_result;
    wire        alu_zero;
    wire [31:0] branch_base;

    // EX/MEM Pipeline Registers
    reg  [31:0] ex_mem_alu_result;
    reg  [31:0] ex_mem_wdata;
    reg  [4:0]  ex_mem_rd_addr;
    reg  [31:0] ex_mem_pc_plus_4;
    reg  [2:0]  ex_mem_funct3;
    reg  [31:0] ex_mem_csr_rdata; // Added for CSR
    reg  [11:0] ex_mem_csr_addr;  // Added for CSR
    reg         ex_mem_csr_we;    // Added for CSR

    // EX/MEM Control Signals
    reg         ex_mem_reg_write;
    reg  [1:0]  ex_mem_mem_to_reg;
    reg         ex_mem_mem_read;
    reg         ex_mem_mem_write;

    // MEM Stage
    reg  [31:0] mem_rdata_processed;

    // MEM/WB Pipeline Registers
    reg  [31:0] mem_wb_alu_result;
    reg  [31:0] mem_wb_mem_data;
    reg  [4:0]  mem_wb_rd_addr;
    reg  [31:0] mem_wb_pc_plus_4;
    reg  [31:0] mem_wb_csr_rdata; // Added for CSR
    reg  [11:0] mem_wb_csr_addr;  // Added for CSR
    reg         mem_wb_csr_we;    // Added for CSR

    // MEM/WB Control Signals
    reg         mem_wb_reg_write;
    reg  [1:0]  mem_wb_mem_to_reg;

    // WB Stage
    reg  [31:0] wb_wdata;

    // --- IF Stage Logic ---
    assign pc_plus_4 = pc + 4;
    assign pc_next = (pc_src) ? branch_target : pc_plus_4;
    assign i_addr_o = pc;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 32'b0;
        end else if (!stall_if_i) begin
            pc <= pc_next;
        end
    end

    // --- IF/ID Pipeline Register ---
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            if_id_pc        <= 32'b0;
            if_id_inst      <= 32'b0;
            if_id_pc_plus_4 <= 32'b0;
        end else if (flush_id_i) begin
            if_id_pc        <= 32'b0;
            if_id_inst      <= 32'b0; // NOP
            if_id_pc_plus_4 <= 32'b0;
        end else if (!stall_id_i) begin
            if_id_pc        <= pc;
            if_id_inst      <= i_data_i;
            if_id_pc_plus_4 <= pc_plus_4;
        end
    end

    // --- ID Stage Logic ---
    assign opcode_o = if_id_inst[6:0];
    assign funct3_o = if_id_inst[14:12];
    assign funct7_o = if_id_inst[31:25];
    assign rs1_id_o = if_id_inst[19:15];
    assign rs2_id_o = if_id_inst[24:20];

    reg_file u_reg_file (
        .clk      (clk),
        .rst_n    (rst_n),
        .raddr1_i (if_id_inst[19:15]),
        .raddr2_i (if_id_inst[24:20]),
        .waddr_i  (mem_wb_rd_addr),
        .wdata_i  (wb_wdata),
        .we_i     (mem_wb_reg_write),
        .rdata1_o (reg_rdata1),
        .rdata2_o (reg_rdata2)
    );

    imm_gen u_imm_gen (
        .inst_i    (if_id_inst),
        .imm_sel_i (imm_sel_i),
        .imm_o     (imm)
    );



    csr_file u_csr_file (
        .clk        (clk),
        .rst_n      (rst_n),
        .raddr_i    (imm[11:0]), // CSR addr is in imm field (I-type)
        .rdata_o    (csr_rdata),
        .waddr_i    (mem_wb_csr_addr), // Use pipelined address from WB
        .wdata_i    (mem_wb_alu_result), // Use calculated new value from WB (ALU result)
        .we_i       (mem_wb_csr_we),     // Use pipelined WE from WB
        .trap_en_i  (1'b0),      // TODO: Trap logic
        .trap_pc_i  (32'b0),
        .trap_cause_i(32'b0),
        .mtvec_o    (mtvec),
        .mepc_o     (mepc),
        .mstatus_o  (mstatus)
    );

    // --- ID/EX Pipeline Register ---
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            id_ex_pc          <= 32'b0;
            id_ex_pc_plus_4   <= 32'b0;
            id_ex_rs1_data    <= 32'b0;
            id_ex_rs2_data    <= 32'b0;
            id_ex_imm         <= 32'b0;
            id_ex_csr_rdata   <= 32'b0;
            id_ex_rs1_addr    <= 5'b0;
            id_ex_rs2_addr    <= 5'b0;
            id_ex_rd_addr     <= 5'b0;
            id_ex_funct3      <= 3'b0;
            id_ex_reg_write   <= 1'b0;
            id_ex_mem_to_reg  <= 2'b0;
            id_ex_mem_read    <= 1'b0;
            id_ex_mem_write   <= 1'b0;
            id_ex_branch      <= 1'b0;
            id_ex_jump        <= 1'b0;
            id_ex_is_jalr     <= 1'b0;
            id_ex_alu_op      <= 4'b0;
            id_ex_alu_src     <= 1'b0;
            id_ex_alu_src_a   <= 1'b0;
            id_ex_csr_we      <= 1'b0;
        end else if (flush_ex_i) begin
            id_ex_reg_write   <= 1'b0;
            id_ex_mem_write   <= 1'b0;
            id_ex_mem_read    <= 1'b0;
            id_ex_branch      <= 1'b0;
            id_ex_jump        <= 1'b0;
            id_ex_csr_we      <= 1'b0;
        end else begin
            id_ex_pc          <= if_id_pc;
            id_ex_pc_plus_4   <= if_id_pc_plus_4;
            id_ex_rs1_data    <= reg_rdata1;
            id_ex_rs2_data    <= reg_rdata2;
            id_ex_imm         <= imm;
            id_ex_csr_rdata   <= csr_rdata;
            id_ex_rs1_addr    <= if_id_inst[19:15];
            id_ex_rs2_addr    <= if_id_inst[24:20];
            id_ex_rd_addr     <= if_id_inst[11:7];
            id_ex_funct3      <= if_id_inst[14:12];
            id_ex_reg_write   <= reg_write_i;
            id_ex_mem_to_reg  <= mem_to_reg_i;
            id_ex_mem_read    <= mem_read_i;
            id_ex_mem_write   <= mem_write_i;
            id_ex_branch      <= branch_i;
            id_ex_jump        <= jump_i;
            id_ex_is_jalr     <= is_jalr_i;
            id_ex_alu_op      <= alu_op_i;
            id_ex_alu_src     <= alu_src_i;
            id_ex_alu_src_a   <= alu_src_a_i;
            id_ex_csr_we      <= csr_we_i;
        end
    end

    // --- EX Stage Logic ---
    assign rs1_ex_o = id_ex_rs1_addr;
    assign rs2_ex_o = id_ex_rs2_addr;
    assign rd_ex_o  = id_ex_rd_addr;
    assign mem_read_ex_o = id_ex_mem_read;

    // Forwarding Muxes
    assign forward_a_data = (forward_a_i == 2'b00) ? id_ex_rs1_data :
                            (forward_a_i == 2'b10) ? ex_mem_alu_result :
                            (forward_a_i == 2'b01) ? wb_wdata : 32'b0;

    assign forward_b_data = (forward_b_i == 2'b00) ? id_ex_rs2_data :
                            (forward_b_i == 2'b10) ? ex_mem_alu_result :
                            (forward_b_i == 2'b01) ? wb_wdata : 32'b0;

    // ALU Input Muxes
    always @(*) begin
        if (id_ex_csr_we && id_ex_funct3[2]) begin
            alu_in_a = {27'b0, id_ex_rs1_addr};
        end else if (id_ex_alu_src_a) begin
            alu_in_a = id_ex_pc;
        end else begin
            alu_in_a = forward_a_data;
        end

        if (id_ex_csr_we) begin
            if (id_ex_funct3[1:0] == 2'b01) alu_in_b = 32'b0;
            else alu_in_b = id_ex_csr_rdata;
        end else if (id_ex_alu_src) begin
            alu_in_b = id_ex_imm;
        end else begin
            alu_in_b = forward_b_data;
        end
    end

    alu u_alu (
        .a_i      (alu_in_a),
        .b_i      (alu_in_b),
        .alu_op_i (id_ex_alu_op),
        .result_o (alu_result),
        .zero_o   (alu_zero)
    );

    // Branch Logic
    assign branch_base = (id_ex_is_jalr) ? forward_a_data : id_ex_pc;
    assign branch_target = branch_base + id_ex_imm;

    // Branch Taken Logic
    reg branch_condition;
    always @(*) begin
        case (id_ex_funct3)
            `FUNCT3_BEQ:  branch_condition = alu_zero;
            `FUNCT3_BNE:  branch_condition = !alu_zero;
            `FUNCT3_BLT:  branch_condition = (alu_result != 0); // ALU result is 1 if LT
            `FUNCT3_BGE:  branch_condition = (alu_result == 0); // ALU result is 0 if !LT (GE)
            `FUNCT3_BLTU: branch_condition = (alu_result != 0);
            `FUNCT3_BGEU: branch_condition = (alu_result == 0);
            default:      branch_condition = 1'b0;
        endcase
    end

    assign pc_src = (id_ex_branch && branch_condition) || id_ex_jump;
    assign branch_taken_o = pc_src;

    // --- EX/MEM Pipeline Register ---
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ex_mem_alu_result <= 32'b0;
            ex_mem_wdata      <= 32'b0;
            ex_mem_rd_addr    <= 5'b0;
            ex_mem_pc_plus_4  <= 32'b0;
            ex_mem_funct3     <= 3'b0;
            ex_mem_csr_rdata  <= 32'b0;
            ex_mem_csr_addr   <= 12'b0;
            ex_mem_csr_we     <= 1'b0;
            ex_mem_reg_write  <= 1'b0;
            ex_mem_mem_to_reg <= 2'b0;
            ex_mem_mem_read   <= 1'b0;
            ex_mem_mem_write  <= 1'b0;
        end else begin
            ex_mem_alu_result <= alu_result;
            ex_mem_wdata      <= forward_b_data; // Store data
            ex_mem_rd_addr    <= id_ex_rd_addr;
            ex_mem_pc_plus_4  <= id_ex_pc_plus_4;
            ex_mem_funct3     <= id_ex_funct3;
            ex_mem_csr_rdata  <= id_ex_csr_rdata;
            ex_mem_csr_addr   <= id_ex_imm[11:0];
            ex_mem_csr_we     <= id_ex_csr_we;
            ex_mem_reg_write  <= id_ex_reg_write;
            ex_mem_mem_to_reg <= id_ex_mem_to_reg;
            ex_mem_mem_read   <= id_ex_mem_read;
            ex_mem_mem_write  <= id_ex_mem_write;
        end
    end

    // --- MEM Stage Logic ---
    assign d_addr_o = ex_mem_alu_result;
    assign d_data_o = ex_mem_wdata;


    reg [31:0] aligned_wdata;
    always @(*) begin
        case (ex_mem_funct3)
            `FUNCT3_SB: aligned_wdata = ex_mem_wdata << (ex_mem_alu_result[1:0] * 8);
            `FUNCT3_SH: aligned_wdata = ex_mem_wdata << (ex_mem_alu_result[1:0] * 8);
            default:    aligned_wdata = ex_mem_wdata;
        endcase
    end
    assign d_data_o = aligned_wdata;

    assign d_we_o = ex_mem_mem_write;
    assign rd_mem_o = ex_mem_rd_addr;
    assign reg_write_mem_o = ex_mem_reg_write;

    // Byte Enable Generation
    always @(*) begin
        if (ex_mem_mem_write) begin
            case (ex_mem_funct3)
                `FUNCT3_SB: d_be_o = 4'b0001 << ex_mem_alu_result[1:0];
                `FUNCT3_SH: d_be_o = 4'b0011 << ex_mem_alu_result[1:0];
                `FUNCT3_SW: d_be_o = 4'b1111;
                default:    d_be_o = 4'b0000;
            endcase
        end else begin
            d_be_o = 4'b0000;
        end
    end

    // Load Data Processing (Alignment & Extension)
    always @(*) begin
        case (ex_mem_funct3)
            `FUNCT3_LB: begin
                case (ex_mem_alu_result[1:0])
                    2'b00: mem_rdata_processed = {{24{d_data_i[7]}}, d_data_i[7:0]};
                    2'b01: mem_rdata_processed = {{24{d_data_i[15]}}, d_data_i[15:8]};
                    2'b10: mem_rdata_processed = {{24{d_data_i[23]}}, d_data_i[23:16]};
                    2'b11: mem_rdata_processed = {{24{d_data_i[31]}}, d_data_i[31:24]};
                endcase
            end
            `FUNCT3_LBU: begin
                case (ex_mem_alu_result[1:0])
                    2'b00: mem_rdata_processed = {24'b0, d_data_i[7:0]};
                    2'b01: mem_rdata_processed = {24'b0, d_data_i[15:8]};
                    2'b10: mem_rdata_processed = {24'b0, d_data_i[23:16]};
                    2'b11: mem_rdata_processed = {24'b0, d_data_i[31:24]};
                endcase
            end
            `FUNCT3_LH: begin
                case (ex_mem_alu_result[1:0])
                    2'b00: mem_rdata_processed = {{16{d_data_i[15]}}, d_data_i[15:0]};
                    2'b10: mem_rdata_processed = {{16{d_data_i[31]}}, d_data_i[31:16]};
                    default: mem_rdata_processed = 32'b0; // Unaligned
                endcase
            end
            `FUNCT3_LHU: begin
                case (ex_mem_alu_result[1:0])
                    2'b00: mem_rdata_processed = {16'b0, d_data_i[15:0]};
                    2'b10: mem_rdata_processed = {16'b0, d_data_i[31:16]};
                    default: mem_rdata_processed = 32'b0;
                endcase
            end
            `FUNCT3_LW: mem_rdata_processed = d_data_i;
            default:    mem_rdata_processed = d_data_i;
        endcase
    end

    // --- MEM/WB Pipeline Register ---
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mem_wb_alu_result <= 32'b0;
            mem_wb_mem_data   <= 32'b0;
            mem_wb_rd_addr    <= 5'b0;
            mem_wb_pc_plus_4  <= 32'b0;
            mem_wb_csr_rdata  <= 32'b0;
            mem_wb_csr_addr   <= 12'b0;
            mem_wb_csr_we     <= 1'b0;
            mem_wb_reg_write  <= 1'b0;
            mem_wb_mem_to_reg <= 2'b0;
        end else begin
            mem_wb_alu_result <= ex_mem_alu_result;
            mem_wb_mem_data   <= mem_rdata_processed;
            mem_wb_rd_addr    <= ex_mem_rd_addr;
            mem_wb_pc_plus_4  <= ex_mem_pc_plus_4;
            mem_wb_csr_rdata  <= ex_mem_csr_rdata;
            mem_wb_csr_addr   <= ex_mem_csr_addr;
            mem_wb_csr_we     <= ex_mem_csr_we;
            mem_wb_reg_write  <= ex_mem_reg_write;
            mem_wb_mem_to_reg <= ex_mem_mem_to_reg;
        end
    end

    // --- WB Stage Logic ---
    assign rd_wb_o = mem_wb_rd_addr;
    assign reg_write_wb_o = mem_wb_reg_write;

    always @(*) begin
        case (mem_wb_mem_to_reg)
            2'b00: wb_wdata = mem_wb_alu_result;
            2'b01: wb_wdata = mem_wb_mem_data;
            2'b10: wb_wdata = mem_wb_pc_plus_4;
            2'b11: wb_wdata = mem_wb_csr_rdata;
            default: wb_wdata = 32'b0;
        endcase
    end

endmodule
