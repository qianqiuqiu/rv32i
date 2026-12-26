module hazard_unit (
    // Forwarding Inputs
    input  wire [4:0] rs1_ex_i,
    input  wire [4:0] rs2_ex_i,
    input  wire [4:0] rd_mem_i,
    input  wire       reg_write_mem_i,
    input  wire [4:0] rd_wb_i,
    input  wire       reg_write_wb_i,

    // Load-Use Stall Inputs
    input  wire [4:0] rs1_id_i,
    input  wire [4:0] rs2_id_i,
    input  wire [4:0] rd_ex_i,
    input  wire       mem_read_ex_i,

    // Control Hazard Input
    input  wire       branch_taken_i,

    // Outputs
    output reg  [1:0] forward_a_o,
    output reg  [1:0] forward_b_o,
    output reg        stall_if_o,
    output reg        stall_id_o,
    output reg        flush_id_o,
    output reg        flush_ex_o
);

    // Forwarding Logic
    always @(*) begin
        // Forward A
        if (reg_write_mem_i && (rd_mem_i != 0) && (rd_mem_i == rs1_ex_i)) begin
            forward_a_o = 2'b10; // Forward from MEM
        end else if (reg_write_wb_i && (rd_wb_i != 0) && (rd_wb_i == rs1_ex_i)) begin
            forward_a_o = 2'b01; // Forward from WB
        end else begin
            forward_a_o = 2'b00; // No forwarding
        end

        // Forward B
        if (reg_write_mem_i && (rd_mem_i != 0) && (rd_mem_i == rs2_ex_i)) begin
            forward_b_o = 2'b10; // Forward from MEM
        end else if (reg_write_wb_i && (rd_wb_i != 0) && (rd_wb_i == rs2_ex_i)) begin
            forward_b_o = 2'b01; // Forward from WB
        end else begin
            forward_b_o = 2'b00; // No forwarding
        end
    end

    // Stall and Flush Logic
    always @(*) begin
        stall_if_o = 1'b0;
        stall_id_o = 1'b0;
        flush_id_o = 1'b0;
        flush_ex_o = 1'b0;

        // Load-Use Hazard
        if (mem_read_ex_i && ((rd_ex_i == rs1_id_i) || (rd_ex_i == rs2_id_i))) begin
            stall_if_o = 1'b1;
            stall_id_o = 1'b1;
            flush_ex_o = 1'b1; // Insert bubble in EX
        end

        // Control Hazard (Branch Taken)
        if (branch_taken_i) begin
            flush_id_o = 1'b1;
            flush_ex_o = 1'b1;
        end
    end

endmodule
