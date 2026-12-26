module data_mem (
    input  wire        clk,
    input  wire [31:0] addr_i,
    input  wire [31:0] wdata_i,
    input  wire        we_i,
    input  wire [3:0]  be_i,
    output wire [31:0] rdata_o
);

    reg [31:0] mem [0:1023]; // 4KB Data Memory
    integer i;

    initial begin
        for (i = 0; i < 1024; i = i + 1) begin
            mem[i] = 32'b0;
        end
    end

    // Read (Asynchronous or Synchronous? Usually Sync for BlockRAM, Async for simple models)
    // Spec says "Data Memory... read data input".
    // In real hardware, it's usually synchronous read.
    // But for simple pipeline without stall logic for memory wait states,
    // we often assume single-cycle memory.
    // If I make it synchronous read, the data comes in MEM stage, available in WB.
    // My datapath expects data in MEM stage (combinational read or sync read available at end of cycle).
    // If I use `assign rdata_o = mem[...]`, it's async read.
    // This fits the "MEM stage logic" where we latch the data into MEM/WB register at the end of the cycle.
    assign rdata_o = mem[addr_i[11:2]];

    // Write (Synchronous)
    always @(posedge clk) begin
        if (we_i) begin
            if (be_i[0]) mem[addr_i[11:2]][7:0]   <= wdata_i[7:0];
            if (be_i[1]) mem[addr_i[11:2]][15:8]  <= wdata_i[15:8];
            if (be_i[2]) mem[addr_i[11:2]][23:16] <= wdata_i[23:16];
            if (be_i[3]) mem[addr_i[11:2]][31:24] <= wdata_i[31:24];
        end
    end

endmodule
