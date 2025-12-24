// ============================================================
// 64-bit Higher-Half Kernel
// VMA = 0xFFFFFFFF80000000
// LMA = 0x00100000 (physical 1MB)
// ============================================================

#include <stdint.h>

#define VGA_MEMORY   ((volatile uint16_t*)0xB8000)
#define WHITE_ON_BLACK 0x0F

void print(const char* msg)
{
    volatile uint16_t* vga = VGA_MEMORY;
    uint16_t pos = 0;

    while (*msg) {
        vga[pos++] = ((WHITE_ON_BLACK << 8) | *msg++);
    }
}

void kernel_main(void)
{
    print("Higher-Half Kernel OK!");

    // Hang forever
    while (1) {
        __asm__ volatile("hlt");
    }
}
