# test.asm - RISC-V RV32I Test Program

.section .text
.globl _start

_start:
    # 1. Initialization
    addi x1, x0, 10         # x1 = 10
    addi x2, x0, 20         # x2 = 20
    lui  x3, 0x12345        # x3 = 0x12345000

    # 2. Arithmetic Logic
    add  x4, x1, x2         # x4 = 10 + 20 = 30
    sub  x5, x2, x1         # x5 = 20 - 10 = 10
    or   x6, x1, x2         # x6 = 10 | 20 = 30 (0x1E)
    and  x7, x1, x2         # x7 = 10 & 20 = 0
    xor  x8, x1, x2         # x8 = 10 ^ 20 = 30
    slt  x9, x1, x2         # x9 = (10 < 20) ? 1 : 0 = 1

    # 3. Shift Operations
    addi x10, x0, 1         # x10 = 1
    sll  x11, x10, x1       # x11 = 1 << 10 = 1024
    srl  x12, x11, x1       # x12 = 1024 >> 10 = 1

    # 4. Memory Operations
    sw   x4, 0(x0)          # Mem[0] = 30
    lw   x13, 0(x0)         # x13 = Mem[0] = 30

    # Byte/Halfword
    li   x14, 0xABC
    sh   x14, 4(x0)         # Mem[4] = 0x0ABC (Halfword)
    lhu  x15, 4(x0)         # x15 = 0x0ABC

    # 5. Control Flow
    beq  x4, x13, label_eq  # 30 == 30, Taken
    li   x16, 0xBAD         # Should be skipped
    j    test_fail

label_eq:
    li   x16, 0x600D        # x16 = 0x600D (GOOD)

    # 6. Data Hazards
    # Forwarding EX->EX
    addi x20, x0, 5
    add  x21, x20, x20      # x21 = 10 (Forwarding)

    # Load-Use Stall
    lw   x22, 0(x0)         # Load 30
    addi x23, x22, 10       # x23 = 40 (Stall + Forwarding)

    # 7. Jump
    jal  x1, func_call      # Call function
    j    test_pass          # Jump to pass

func_call:
    addi x24, x0, 100
    jalr x0, x1, 0          # Return

test_fail:
    li   x30, 0xDEAD
    sw   x30, 256(x0)       # Write Fail code
    j    end_loop

test_pass:
    li   x30, 0xCAFE
    sw   x30, 256(x0)       # Write Pass code

end_loop:
    beq  x0, x0, end_loop
