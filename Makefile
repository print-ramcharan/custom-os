BUILD = build
CC = x86_64-elf-gcc
LD = x86_64-elf-ld

STAGE1 = boot/loader.asm
STAGE2 = boot/stage2.asm
KERNEL_C = kernel/kernel.c
LINKER = kernel/linker.ld

all: $(BUILD)/os-image.bin

# --------------------------------------------
# Build boot loader (boot sector + embedded stage2)
# --------------------------------------------
$(BUILD)/boot.bin: $(STAGE1) $(BUILD)/kernel.elf
	mkdir -p $(BUILD)
	STAGE2_SIZE=$$(wc -c < $(BUILD)/stage2.bin | tr -d ' ') ; \
	STAGE2_SECT=$$(( (STAGE2_SIZE + 511) / 512 )) ; \
	KERNEL_SIZE=$$(wc -c < $(BUILD)/kernel.elf | tr -d ' ') ; \
	KERNEL_SECT=$$(( (KERNEL_SIZE + 511) / 512 )) ; \
	KERNEL_LOAD_OFFSET=$$((0x1000 + STAGE2_SECT * 512)) ; \

	# Reassemble stage2 with the computed kernel-load offset so it knows
	nasm -f bin $(STAGE2) -D KERNEL_LOAD_OFFSET=$$KERNEL_LOAD_OFFSET -o $(BUILD)/stage2.bin ; \

	# Assemble boot sector with kernel-sector/count/start values
	nasm -f bin $(STAGE1) -D KERNEL_SECTORS=$$KERNEL_SECT -D KERNEL_START=$$((2 + STAGE2_SECT)) -D KERNEL_LOAD_OFFSET=$$KERNEL_LOAD_OFFSET -o $(BUILD)/boot.bin


# Note: stage2 is now combined into loader.asm; only `boot/loader.asm` is built


# --------------------------------------------
# Build 64-bit higher-half ELF kernel
# --------------------------------------------
$(BUILD)/kernel.o: $(KERNEL_C)
	$(CC) -ffreestanding -mcmodel=kernel -m64 -c $(KERNEL_C) -o $(BUILD)/kernel.o

$(BUILD)/kernel.elf: $(BUILD)/kernel.o $(LINKER)
	$(LD) -nostdlib -z max-page-size=0x1000 -T $(LINKER) -o $(BUILD)/kernel.elf $(BUILD)/kernel.o


# --------------------------------------------
# Combine disk image: loader already contains stage2 + kernel
# --------------------------------------------
$(BUILD)/os-image.bin: $(BUILD)/boot.bin
	cp $(BUILD)/boot.bin $(BUILD)/os-image.bin


# --------------------------------------------
# Run in QEMU (BIOS mode)
# --------------------------------------------
run: all
	qemu-system-x86_64 -drive format=raw,file=$(BUILD)/os-image.bin


# --------------------------------------------
# Clean
# --------------------------------------------
clean:
	rm -f $(BUILD)/*.bin $(BUILD)/*.o $(BUILD)/*.elf
