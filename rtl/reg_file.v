module reg_file (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [4:0]  raddr1_i,
    input  wire [4:0]  raddr2_i,
    input  wire [4:0]  waddr_i,
    input  wire [31:0] wdata_i,
    input  wire        we_i,
    output wire [31:0] rdata1_o,
    output wire [31:0] rdata2_o
);

    reg [31:0] regs [0:31];
    integer i;

    // Write operation (Synchronous)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 32; i = i + 1) begin
                regs[i] <= 32'b0;
            end
        end else if (we_i && (waddr_i != 5'b0)) begin
            regs[waddr_i] <= wdata_i;
        end
    end

    // WB and ID may address the same register at one rising edge. The
    // ID/EX latch needs this cycle's write before the array update settles.
    wire write_valid = rst_n && we_i && (waddr_i != 5'd0);
    assign rdata1_o = (raddr1_i == 5'd0) ? 32'd0 :
                      (write_valid && waddr_i == raddr1_i) ? wdata_i : regs[raddr1_i];
    assign rdata2_o = (raddr2_i == 5'd0) ? 32'd0 :
                      (write_valid && waddr_i == raddr2_i) ? wdata_i : regs[raddr2_i];

endmodule
