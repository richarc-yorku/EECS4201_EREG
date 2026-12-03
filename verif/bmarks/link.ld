ENTRY(main)

SECTIONS
{
    . = 0x01000000;

    .text   : { KEEP(*(.text.init)) *(.text .text.*) }
    .rodata : { *(.rodata .rodata.*) }
    .data   : { *(.data .data.*) *(.sdata .sdata.*) }
    .bss    : { *(.bss .bss.*) *(.sbss .sbss.*) *(COMMON) }
}
