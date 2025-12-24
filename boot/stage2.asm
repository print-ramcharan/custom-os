[org 0x1000]


; ============================================================
; Stage2 Loader — FIXED FINAL VERSION
; Works with BIOS, PM, LM, ELF64
; ============================================================


; ============================================================
; 16-BIT REAL MODE
; ============================================================
BITS 16

Stage2_Main:
    ; Quick debug print so we can see Stage2 is reached in real mode
    mov si, stage2_msg
    call print_string
    call wait_key    ; pause here until a key is pressed so we can observe output

    cli

    ; Enable A20
    in  al, 0x92
    or  al, 00000010b
    out 0x92, al

    ; Load 32-bit GDT
    lgdt [gdt_descriptor]

    ; Enter Protected Mode
    mov eax, cr0
    or  eax, 1
    mov cr0, eax
    jmp 0x08:pm_start


; ============================================================
; 32-BIT PROTECTED MODE
; ============================================================
BITS 32
pm_start:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax

    ; Load PML4
    mov eax, pml4_table
    mov cr3, eax

    ; Enable PAE
    mov eax, cr4
    or  eax, (1 << 5)
    mov cr4, eax

    ; Enable Long Mode
    mov ecx, 0xC0000080
    rdmsr
    or eax, (1 << 8)
    wrmsr

    ; Enable Paging
    mov eax, cr0
    or  eax, (1 << 31)
    mov cr0, eax

    ; Jump into Long Mode
    jmp 0x28:lm_start


; ============================================================
; 64-BIT LONG MODE
; ============================================================
BITS 64
lm_start:
    mov ax, 0x30
    mov ds, ax
    mov ss, ax

    ; Kernel load location
    mov rdi, 0x100000       ; 1MB (kernel will be relocated here)

    ; Kernel image has already been loaded by stage1 into memory at
    ; physical address 0x7200 (0x1000 + 49*512). Parse ELF from there.
    mov rbx, 51            ; Kernel starts at sector 51 (on disk)
    call LoadKernelELF

    jmp rax                ; Jump to entry point


; ============================================================
; LOAD ELF64 KERNEL
; ============================================================
LoadKernelELF:
%ifndef KERNEL_LOAD_OFFSET
%define KERNEL_LOAD_OFFSET 0x7200
%endif

    ; Kernel image base as loaded by stage1
    mov rsi, KERNEL_LOAD_OFFSET        ; physical address where kernel image sits

    cmp dword [rsi], 0x464C457F   ; ELF magic
    jne .fail

    mov rax, [rsi + 24]    ; entry point VMA

    mov rcx, [rsi + 32]    ; PH offset
    add rcx, rsi           ; point to program header table in the loaded image

    mov r8w, [rsi + 54]    ; PH entry size
    mov r9w, [rsi + 56]    ; PH count

.next_ph:
    cmp r9w, 0
    je .done

    cmp dword [rcx], 1     ; PT_LOAD?
    jne .skip

    mov rbx, [rcx + 8]     ; file offset (within image)
    mov r11, [rcx + 16]    ; vaddr
    mov r12, [rcx + 32]    ; filesz

    mov r10, r11
    sub r10, 0xFFFFFFFF80000000
    add r10, 0x100000      ; phys load address (where kernel expects to run)

    call LoadELFSegment

.skip:
    add rcx, r8
    dec r9w
    jmp .next_ph

.done:
    ret

.fail:
    hlt
    jmp $


; ============================================================
; LOAD SINGLE ELF SEGMENT
; ============================================================
LoadELFSegment:
    push r12
    push r10
    push rbx

    cmp r12, 0
    je .end

    ; Source = kernel image base (0x7200) + file offset (rbx)
    mov rsi, 0x7200
    add rsi, rbx

    mov rcx, r12
    mov rdi, r10
    rep movsb

.end:
    pop rbx
    pop r10
    pop r12
    ret



; ============================================================
; BIOS SECTOR READ (16-bit)
; ============================================================
BITS 16
ReadOneSector:
    push ax
    push bx
    push cx
    push dx
    push es

    mov ax, 0
    mov es, ax

    mov bx, dx        ; buffer offset in DX

    mov ah, 0x02
    mov al, 1
    mov dl, [boot_drive]
    mov ch, 0
    mov dh, 0
    mov cl, bl        ; sector number in BL
    int 0x13

    pop es
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Simple BIOS text output (SI -> NUL-terminated string)
print_string:
    push ax
    push si
    push dx
    ; prepare serial base in DX (COM1 = 0x3F8)
    mov dx, 0x03F8
.loop:
    lodsb
    test al, al
    jz .done
    ; VGA teletype
    mov ah, 0x0E
    int 0x10
    ; Serial: wait for THR empty (LSR bit 5)
    push ax
    mov bx, dx
    add bx, 5
.wait_lsr:
    mov dx, bx
    in al, dx
    test al, 0x20
    jz .wait_lsr
    mov dx, bx
    sub dx, 5
    out dx, al
    pop ax
    jmp .loop
.done:
    pop dx
    pop si
    pop ax
    ret

stage2_msg: db "Stage2 OK", 0

; Wait for a keypress (BIOS int 0x16)
wait_key:
    push ax
    mov ah, 0x00
    int 0x16
    pop ax
    ret


; ============================================================
; DATA SECTION (MUST BE LAST)
; ============================================================
BITS 32

gdt_start:
    dq 0
    dq 0x00CF9A000000FFFF
    dq 0x00CF92000000FFFF
    dq 0x00AF9A000000FFFF
    dq 0x00AF92000000FFFF
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start


ALIGN 4096
pml4_table:
    dq pdpt_low + 3
    dq pdpt_hh  + 3
    times 510 dq 0


ALIGN 4096
pdpt_low:
    dq pd_low + 3
    times 511 dq 0


ALIGN 4096
pd_low:
%assign i 0
%rep 512
    dq (i * 0x200000) + 0x83
%assign i i+1
%endrep


ALIGN 4096
pdpt_hh:
    dq pd_hh + 3
    times 511 dq 0


ALIGN 4096
pd_hh:
    dq 0x100000 + 0x83
    times 511 dq 0

boot_drive: db 0
