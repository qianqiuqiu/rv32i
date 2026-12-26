`timescale 1ns/1ps

module tb_riscv_core;

    reg clk;
    reg rst_n;

    wire [31:0] i_addr;
    wire [31:0] i_data;
    wire [31:0] d_addr;
    wire [31:0] d_data_w;
    wire [31:0] d_data_r;
    wire        d_we;
    wire [3:0]  d_be;

    // Clock Generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz
    end

    // Reset Generation
    initial begin
        rst_n = 0;
        #20 rst_n = 1;
    end

    // DUT Instantiation
    riscv_core_top u_core (
        .clk      (clk),
        .rst_n    (rst_n),
        .i_addr_o (i_addr),
        .i_data_i (i_data),
        .d_addr_o (d_addr),
        .d_data_o (d_data_w),
        .d_data_i (d_data_r),
        .d_we_o   (d_we),
        .d_be_o   (d_be)
    );

    // Instruction Memory
    inst_mem u_inst_mem (
        .addr_i (i_addr),
        .data_o (i_data)
    );

    // Data Memory
    data_mem u_data_mem (
        .clk     (clk),
        .addr_i  (d_addr),
        .wdata_i (d_data_w),
        .we_i    (d_we),
        .be_i    (d_be),
        .rdata_o (d_data_r)
    );

    integer failures;
    integer checks;

    task check_reg;
        input [4:0] idx;
        input [31:0] expected;
        reg [31:0] observed;
        begin
            observed = u_core.u_datapath.u_reg_file.regs[idx];
            checks = checks + 1;
            if (observed !== expected) begin
                $display("x%0d expected %0d, observed %0d", idx, $signed(expected), $signed(observed));
                failures = failures + 1;
            end
        end
    endtask

    initial begin
        failures = 0;
        checks = 0;
        if ($test$plusargs("wave")) begin
            $dumpfile("riscv_core.vcd");
            $dumpvars(0, tb_riscv_core);
        end

        // test.asm loops after writing a signature. Allow the pipeline to drain.
        repeat (200) @(negedge clk);
        if (u_data_mem.mem[64] !== 32'h0000CAFE)
            $fatal(1, "Missing pass signature at address 0x100, observed %h", u_data_mem.mem[64]);

        // Check independent constants. Two wrong values can still compare equal.
        check_reg(2, 20);
        check_reg(3, 32'h12345000);
        check_reg(4, 30);
        check_reg(5, 10);
        check_reg(6, 30);
        check_reg(7, 0);
        check_reg(8, 30);
        check_reg(9, 1);
        check_reg(10, 1);
        check_reg(11, 1024);
        check_reg(12, 1);
        check_reg(13, 30);
        check_reg(14, 32'hABC);
        check_reg(15, 32'hABC);
        check_reg(16, 32'h600D);
        check_reg(20, 5);
        check_reg(21, 10);
        check_reg(22, 30);
        check_reg(23, 40);
        check_reg(24, 100);
        check_reg(30, 32'hCAFE);

        if (failures != 0)
            $fatal(1, "%0d of %0d register checks failed despite the pass signature", failures, checks);
        $display("PASS: signature 0xCAFE and %0d register checks", checks);
        $finish;
    end

endmodule
