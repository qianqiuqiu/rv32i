module inst_mem (
    input  wire [31:0] addr_i,
    output wire [31:0] data_o
);

    reg [31:0] mem [0:1023]; // 4KB Instruction Memory
    integer i;

    initial begin
        // Initialize memory with 0
        for (i = 0; i < 1024; i = i + 1) begin
            mem[i] = 32'b0;
        end
        // Load test program
        // One 32-bit hex word per line. Read only the supplied program.
        begin : load_program
            integer fd, count;
            reg [31:0] word;
            fd = $fopen("tb/test.hex", "r");
            if (fd == 0) $fatal(1, "Cannot open tb/test.hex from the project root");
            count = 0;
            while ($fscanf(fd, "%h", word) == 1) begin
                if (count >= 1024) $fatal(1, "Program exceeds instruction memory");
                mem[count] = word;
                count = count + 1;
            end
            if (count == 0 || !$feof(fd)) $fatal(1, "Invalid test image");
            $fclose(fd);
        end
    end

    // Word aligned read
    assign data_o = mem[addr_i[11:2]];

endmodule
