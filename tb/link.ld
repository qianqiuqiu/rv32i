OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY
{
  RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 0x00004000  /* 16KB */
}
SECTIONS
{
  .text :
  {
    *(.text*)
  } > RAM
  .rodata : { *(.rodata*) } > RAM
  .data : { *(.data*) } > RAM
  .bss : { *(.bss*) *(COMMON) } > RAM
  /DISCARD/ : { *(.comment*) *(.note*) }
}
