`include "defines.v"

module csr_file (
    input  wire        clk,
    input  wire        rst_n,

    // Read/Write Interface
    input  wire [11:0] raddr_i,
    output reg  [31:0] rdata_o,
    input  wire [11:0] waddr_i,
    input  wire [31:0] wdata_i,
    input  wire        we_i,

    // Trap Interface
    input  wire        trap_en_i,
    input  wire [31:0] trap_pc_i,
    input  wire [31:0] trap_cause_i,

    // CSR Outputs
    output wire [31:0] mtvec_o,
    output wire [31:0] mepc_o,
    output wire [31:0] mstatus_o
);

    reg [31:0] mstatus;
    reg [31:0] mepc;
    reg [31:0] mcause;
    reg [31:0] mtvec;

    assign mtvec_o   = mtvec;
    assign mepc_o    = mepc;
    assign mstatus_o = mstatus;

    // Read Logic (Asynchronous)
    always @(*) begin
        case (raddr_i)
            `CSR_MSTATUS: rdata_o = mstatus;
            `CSR_MEPC:    rdata_o = mepc;
            `CSR_MCAUSE:  rdata_o = mcause;
            `CSR_MTVEC:   rdata_o = mtvec;
            default:      rdata_o = 32'b0;
        endcase
    end

    // Write Logic (Synchronous)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mstatus <= 32'b0;
            mepc    <= 32'b0;
            mcause  <= 32'b0;
            mtvec   <= 32'b0;
        end else begin
            // Trap Handling (Priority over normal write)
            if (trap_en_i) begin
                mepc   <= trap_pc_i;
                mcause <= trap_cause_i;
            end else if (we_i) begin
                case (waddr_i)
                    `CSR_MSTATUS: mstatus <= wdata_i;
                    `CSR_MEPC:    mepc    <= wdata_i;
                    `CSR_MCAUSE:  mcause  <= wdata_i;
                    `CSR_MTVEC:   mtvec   <= wdata_i;
                endcase
            end
        end
    end

endmodule
