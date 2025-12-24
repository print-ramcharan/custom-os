/* ===========================================================
   Higher-Half 64-bit Kernel Linker Script (ELF64)
   VMA = 0xFFFFFFFF80000000 (virtual)
   LMA = 0x00100000 (physical 1 MB)
   =========================================================== */

OUTPUT_FORMAT("elf64-x86-64")
OUTPUT_ARCH(i386:x86-64)
ENTRY(kernel_main)

/* Higher-half virtual base & physical load base */
BASE_VMA = 0xFFFFFFFF80000000;
BASE_LMA = 0x00100000;

SECTIONS
{
    /* -------------------------------------------------------
       TEXT (Code)
       Virtual: BASE_VMA
       Physical: BASE_LMA
       ------------------------------------------------------- */
    . = BASE_VMA;

    .text : AT(BASE_LMA)
    {
        *(.text*)
    }

    /* -------------------------------------------------------
       RODATA
       Virtual: next aligned
       Physical: LMA + (VMA - BASE_VMA)
       ------------------------------------------------------- */
    .rodata : AT(ADDR(.rodata) - BASE_VMA + BASE_LMA)
    {
        *(.rodata*)
    }

    /* -------------------------------------------------------
       DATA
       ------------------------------------------------------- */
    .data : AT(ADDR(.data) - BASE_VMA + BASE_LMA)
    {
        *(.data*)
    }

    /* -------------------------------------------------------
       BSS
       ------------------------------------------------------- */
    .bss : AT(ADDR(.bss) - BASE_VMA + BASE_LMA)
    {
        *(COMMON)
        *(.bss*)
    }

    /* End symbol for page tables / memory manager */
    _kernel_end = .;
}
