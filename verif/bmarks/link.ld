SECTIONS
{
    . = 0x01000000;

    .text   : { *(.text.main) *(.text.startup) *(.text .text.*) }
    .rodata : { *(.rodata .rodata.*) }
    .data   : { *(.data .data.*) *(.sdata .sdata.*) }
    .bss    : { *(.bss .bss.*) *(.sbss .sbss.*) *(COMMON) }
}
