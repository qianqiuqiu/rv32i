`ifndef DEFINES_V
`define DEFINES_V

// Opcodes
`define OPCODE_R_TYPE       7'b0110011
`define OPCODE_I_TYPE       7'b0010011
`define OPCODE_LOAD         7'b0000011
`define OPCODE_STORE        7'b0100011
`define OPCODE_BRANCH       7'b1100011
`define OPCODE_JAL          7'b1101111
`define OPCODE_JALR         7'b1100111
`define OPCODE_LUI          7'b0110111
`define OPCODE_AUIPC        7'b0010111
`define OPCODE_SYSTEM       7'b1110011
`define OPCODE_FENCE        7'b0001111

// Funct3 for ALU Operations (R-Type & I-Type)
`define FUNCT3_ADD_SUB      3'b000
`define FUNCT3_SLL          3'b001
`define FUNCT3_SLT          3'b010
`define FUNCT3_SLTU         3'b011
`define FUNCT3_XOR          3'b100
`define FUNCT3_SRL_SRA      3'b101
`define FUNCT3_OR           3'b110
`define FUNCT3_AND          3'b111

// Funct7 for R-Type
`define FUNCT7_ADD          7'b0000000
`define FUNCT7_SUB          7'b0100000
`define FUNCT7_SLL          7'b0000000
`define FUNCT7_SLT          7'b0000000
`define FUNCT7_SLTU         7'b0000000
`define FUNCT7_XOR          7'b0000000
`define FUNCT7_SRL          7'b0000000
`define FUNCT7_SRA          7'b0100000
`define FUNCT7_OR           7'b0000000
`define FUNCT7_AND          7'b0000000

// Funct3 for Load/Store
`define FUNCT3_LB           3'b000
`define FUNCT3_LH           3'b001
`define FUNCT3_LW           3'b010
`define FUNCT3_LBU          3'b100
`define FUNCT3_LHU          3'b101
`define FUNCT3_SB           3'b000
`define FUNCT3_SH           3'b001
`define FUNCT3_SW           3'b010

// Funct3 for Branch
`define FUNCT3_BEQ          3'b000
`define FUNCT3_BNE          3'b001
`define FUNCT3_BLT          3'b100
`define FUNCT3_BGE          3'b101
`define FUNCT3_BLTU         3'b110
`define FUNCT3_BGEU         3'b111

// Funct3 for System (CSR)
`define FUNCT3_CSRRW        3'b001
`define FUNCT3_CSRRS        3'b010
`define FUNCT3_CSRRC        3'b011
`define FUNCT3_PRIV         3'b000 // ECALL, EBREAK

// ALU Control Signals
`define ALU_ADD             4'b0000
`define ALU_SUB             4'b0001
`define ALU_SLL             4'b0010
`define ALU_SLT             4'b0011
`define ALU_SLTU            4'b0100
`define ALU_XOR             4'b0101
`define ALU_SRL             4'b0110
`define ALU_SRA             4'b0111
`define ALU_OR              4'b1000
`define ALU_AND             4'b1001
`define ALU_LUI             4'b1010 // Pass B (Immediate)

// CSR Addresses
`define CSR_MSTATUS         12'h300
`define CSR_MIE             12'h304
`define CSR_MTVEC           12'h305
`define CSR_MEPC            12'h341
`define CSR_MCAUSE          12'h342
`define CSR_MIP             12'h344

// Immediate Types
`define IMM_I               3'b000
`define IMM_S               3'b001
`define IMM_B               3'b010
`define IMM_U               3'b011
`define IMM_J               3'b100
`define IMM_NONE            3'b101

`endif
