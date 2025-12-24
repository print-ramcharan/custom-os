[org 0x7C00]
BITS 16

cli
xor ax, ax
mov ds, ax
mov es, ax
mov ss, ax
mov sp, 0x7C00
sti

; Save BIOS boot drive (DL from BIOS)
mov [boot_drive], dl

; ----------------------------------------
; Print message: "Stage1 OK"
; ----------------------------------------
mov si, msg
.print_loop:
    lodsb
    test al, al
    jz .done_print
    mov ah, 0x0E
    int 0x10
    jmp .print_loop
.done_print:

; ============================================================
; Load Stage2 and Kernel (loader combined file)
; ============================================================

mov dl, [boot_drive]

; --------------------------
; Read first 31 sectors (part of loader)
; --------------------------
mov ah, 0x02          ; BIOS read sector
mov al, 31            ; 31 sectors
mov ch, 0             ; cylinder
mov cl, 2             ; sector = 2
mov dh, 0             ; head
mov bx, 0x1000        ; load offset
xor ax, ax
mov es, ax            ; ES=0000
int 0x13
jc .read_fail

; --------------------------
; Read next 18 sectors (rest of loader)
; --------------------------
mov ah, 0x02
mov al, 18            ; 18 sectors
mov ch, 0
mov cl, 33            ; start at sector 33
mov dh, 0
mov bx, 0x1000 + 31*512    ; continue loading right after first chunk
xor ax, ax
mov es, ax
int 0x13
jc .read_fail

; --------------------------
; Read kernel into memory (loaded just after loader image)
; KERNEL_SECTORS is provided at assembly time
; --------------------------
    mov cx, KERNEL_SECTORS
    cmp cx, 0
    je .no_kernel_read

    mov bx, KERNEL_LOAD_OFFSET        ; load offset where kernel image will be placed
    mov si, KERNEL_START              ; first kernel sector on disk

.read_kernel_loop:
    mov ah, 0x02
    mov al, 1
    mov ch, 0
    mov cl, si
    mov dh, 0
    mov dl, [boot_drive]
    xor ax, ax
    mov es, ax
    int 0x13
    jc .read_fail

    add bx, 512
    inc si
    dec cx
    jnz .read_kernel_loop

.no_kernel_read:

; --------------------------
; Success → Jump to Stage2 (loader code at 0x1000)
; --------------------------
jmp 0x0000:0x1000     ; jump to Stage2_Main

.read_fail:
    jmp $


; --------------------------
; Data
; --------------------------
msg: db "Stage1 OK", 0
boot_drive: db 0

; Boot signature
times 510 - ($ - $$) db 0
dw 0xAA55
incbin "build/stage2.bin"
incbin "build/kernel.elf"
