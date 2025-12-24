# custom-os

A minimal x86_64 hobby OS that boots via BIOS, jumps from real mode to protected mode to long mode, and runs a higher-half 64-bit kernel. The boot image is built from a custom boot sector (stage1), a stage2 loader, and a small higher-half ELF kernel.

## Layout
- `Makefile` – builds the boot sector + embedded stage2, links the 64-bit kernel, and packages `build/os-image.bin`.
- `boot/loader.asm` – stage1 (boot sector). Prints a banner, loads the combined loader, reads the kernel, then jumps to stage2 at 0x1000.
- `boot/stage2.asm` – stage2 loader. Enables A20, sets up GDT, enters protected mode then long mode, parses the ELF64 kernel loaded at `KERNEL_LOAD_OFFSET`, copies PT_LOAD segments to higher-half, and jumps to the kernel entry.
- `kernel/kernel.c` – higher-half kernel that writes to VGA text memory and halts.
- `kernel/linker.ld` – links the kernel at VMA `0xFFFFFFFF80000000`, LMA `0x00100000`.
- `build/` – build outputs (`boot.bin`, `stage2.bin`, `kernel.elf`, `os-image.bin`).

## Prerequisites
- `nasm`
- `x86_64-elf-gcc` and `x86_64-elf-ld` (cross compiler toolchain)
- `qemu-system-x86_64` for running the image

## Build
```
make clean all
```
Outputs go to `build/`.

## Run (BIOS, QEMU)
```
make run
```
This invokes `qemu-system-x86_64 -drive format=raw,file=build/os-image.bin`.

## Boot flow
1) Stage1 (boot sector) loads the rest of the loader and the kernel from disk and jumps to stage2 at 0x0000:0x1000.
2) Stage2 switches from real mode → protected mode → long mode, sets up paging, parses the ELF64 kernel image, copies PT_LOAD segments to their higher-half addresses (mapped to physical 1MB), and jumps to the kernel entry.
3) The kernel writes a message to VGA memory and halts in a loop.

## Notes
- `Makefile` recomputes `KERNEL_LOAD_OFFSET` and sector counts so stage1 knows where the kernel resides on disk and in memory.
- If you change disk layout or kernel size, rebuild via `make clean all` so the embedded offsets are refreshed.
