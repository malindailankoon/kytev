ENTRY(_start)

SECTIONS {
    . = 0x80000000;

    .text : {
        *(.text*)
    }

    .rodata : {
        *(.rodata*)
    }

    .data : {
        *(.data*)
    }

    .bss : {
        *(.bss*)
    }

    /* Fixed halt address near the top of your 1 MB RAM.
       (NOLOAD) keeps test.bin tiny instead of padding it to 1 MB of zeros. */
    .tohost 0x800FFF00 (NOLOAD) : {
        tohost = .;
        . += 8;
        fromhost = .;
        . += 8;
    }
}