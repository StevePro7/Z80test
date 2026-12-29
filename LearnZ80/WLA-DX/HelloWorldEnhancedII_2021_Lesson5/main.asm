;==============================================================
; WLA-DX banking setup
;==============================================================
.memorymap
defaultslot 0
slotsize $8000
slot 0 $0000
.endme

.rombankmap
bankstotal 1
banksize $8000
banks 1
.endro

;==============================================================
; SMS defines
;==============================================================
.define VDPControl $bf
.define VDPData $be
.define VRAMWrite $4000
.define CRAMWrite $c000
.define ScreenColumns 32
.define ScreenRows 24

.enum $c800
NextCharX db
NextCharY db
.ende

;==============================================================
; SDSC tag and SMS rom header
;==============================================================
.sdsctag 1.2,"Hello World!","SMS programming tutorial program - enhanced version","Maxim"

.bank 0 slot 0
.org $0000
;==============================================================
; Boot section
;==============================================================
.section "Boot" force
boot:
    di              ; disable interrupts
    im 1            ; Interrupt mode 1
    jp main         ; jump to main program
.ends

.org $0066
;==============================================================
; Pause button handler
;==============================================================
    ; Do nothing
    retn

;==============================================================
; Main program
;==============================================================
.section "Main control structure" free
main:
    ld sp, $dff0

    ;==============================================================
    ; Set up VDP registers
    ;==============================================================
    ld hl,VDPInitData
    ld b,VDPInitDataEnd-VDPInitData
    ld c,VDPControl
    otir

    ;==============================================================
    ; Clear VRAM
    ;==============================================================
    ; 1. Set VRAM write address to $0000
    ld hl,$0000 | VRAMWrite
    call SetVDPAddress
    ; 2. Output 16KB of zeroes
    ld bc,$4000     ; Counter for 16KB of VRAM
-:  xor a
    out (VDPData),a ; Output to VRAM address, which is auto-incremented after each write
    dec bc
    ld a,b
    or c
    jr nz,-

    ;==============================================================
    ; Load palette
    ;==============================================================
    ; 1. Set VRAM write address to CRAM (palette) address 0
    ld hl,$0000 | CRAMWrite
    call SetVDPAddress
    ; 2. Output colour data
    ld hl,PaletteData
    ld bc,PaletteDataEnd-PaletteData
    call CopyToVDP

    ;==============================================================
    ; Load tiles (font)
    ;==============================================================
    ; 1. Set VRAM write address to tile index 0
    ld hl,$0000 | VRAMWrite
    call SetVDPAddress
    ; 2. Output tile data
    ld hl,FontData              ; Location of tile data
    ld bc,FontDataSize          ; Counter for number of bytes to write
    call CopyToVDP

    ;==============================================================
    ; Write text to name table
    ;==============================================================
    ; 1. Set VRAM write address to tilemap index 0
    ld hl,$3800 | VRAMWrite
    call SetVDPAddress
    ; 2. Output tilemap data
    ld hl,Message
-:  ld a,(hl)
    cp $ff
    jr z,+
    out (VDPData),a
    xor a
    out (VDPData),a
    inc hl
    jr -
+:

    ; Turn screen on
    ld a,%01000000
;          ||||||`- Zoomed sprites -> 16x16 pixels
;          |||||`-- Doubled sprites -> 2 tiles per sprite, 8x16
;          ||||`--- Mega Drive mode 5 enable
;          |||`---- 30 row/240 line mode
;          ||`----- 28 row/224 line mode
;          |`------ VBlank interrupts
;          `------- Enable display
    out (VDPControl),a
    ld a,$81
    out (VDPControl),a

    ; Start below the existing message
    xor a
    ld (NextCharX),a
    inc a
    ld (NextCharY),a
    jp Lesson5
.ends

;==============================================================
; Lesson 5 - rotates, shifts and bitwise operations
;==============================================================
.section "Lesson 5" free
Lesson5:
    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    jp RLC_RRC
    ;jp SLA_SRA
    ;jp SLL_SRL
    ;jp RL_RR
    ;jp BitwiseOps

RLC_RRC:
    ld a,%01010111
    call ShowAbitsF
    call NewLine
    ld b,8
Example1A:
    rlc a
    call ShowAbitsF
    djnz Example1A
    call NewLine
    ld a,%01010111
    call ShowAbitsF
    call NewLine
    ld b,8
Example1B:
    rrc a
    call ShowAbitsF
    djnz Example1B
    jp Finish

SLA_SRA:
    ld a,%01010111
    call ShowAbitsF
    call NewLine
    ld b,8
Example2A:
    sla a
    call ShowAbitsF
    djnz Example2A
    call NewLine
    ld a,%11010111
    call ShowAbitsF
    call NewLine
    ld b,8
Example2B:
    sra a
    call ShowAbitsF
    djnz Example2B
    jp Finish

SLL_SRL:
    ld a,%01010111
    call ShowAbitsF
    call NewLine
    ld b,8
Example3A:
    sll a                   ; Undocumented Z80 instruction
    call ShowAbitsF
    djnz Example3A
    call NewLine
    ld a,%01010111
    call ShowAbitsF
    call NewLine
    ld b,8
Example3B:
    srl a
    call ShowAbitsF
    djnz Example3B
    jp Finish

RL_RR:
    ld de,$0057
    ld de,$00d6             ; Comment out to use the value above
    call ShowDEbits
    call NewLine
    ld b,8
Example4A:
    sla e
    rl d
    call ShowDEbits
    djnz Example4A
    call NewLine
    ld de,$5700
    ld de,$d600             ; Comment out to use the value above
    call ShowDEbits
    call NewLine
    ld b,8
Example4B:
    sra d
    rr e
    call ShowDEbits
    djnz Example4B
    jp Finish

BitwiseOps:
    ld a,%01010111
    call ShowAbitsF
    and $f0
    call ShowAbitsF
    call NewLine
    ld a,%01010111
    call ShowAbitsF
    or $f0
    call ShowAbitsF
    call NewLine
    ld a,%01010111
    ld b,$f0
    call ShowAbitsF
    xor b
    call ShowAbitsF
    call NewLine
    call ShowAbitsF
    cpl
    call ShowAbitsF
    cpl
    call ShowAbitsF
    jp Finish

Finish:
    di
    halt
.ends

;==============================================================
; Bit and flag display
;==============================================================
.section "Bit display" free
ShowDEbits:
; Displays D and E in hex and binary; preserves registers and flags
    push af
    push hl
    push bc
    ld l,d
    ld a,'D'
    call ShowHexOne
    call ShowLbits
    ld l,e
    ld a,'E'
    call ShowHexOne
    call ShowLbits
    call NewLine
    pop bc
    pop hl
    pop af
    ret

ShowAbitsF:
; Displays A in hex and binary and the flags; preserves registers and flags
    push af
    push hl
    push bc
    push af
    ld l,a
    ld a,'A'
    call ShowHexOne
    call ShowLbits
    jp ShowBFB

ShowAF:
; Displays A in hex and the flags; preserves registers and flags
    push af
    push hl
    push bc
    push af
    ld l,a
    ld a,'A'
    call ShowHexOne
ShowBFB:
    ld a,'F'
    call PrintChar
    ld a,':'
    call PrintChar
    pop af
    push af
    ld a,'C'
    jr c,+
    ld a,'-'
+:  call PrintChar
    pop af
    push af
    ld a,'V'
    jp pe,+
    ld a,'-'
+:  call PrintChar
    pop af
    push af
    ld a,'Z'
    jp z,+
    ld a,'-'
+:  call PrintChar
    pop af
    push af
    ld a,'S'
    jp m,+
    ld a,'-'
+:  call PrintChar
    pop af
    call NewLine
    pop bc
    pop hl
    pop af
    ret

ShowLbits:
; Prints L in binary; affects A, B and L
    ld b,8
-:  ld a,'0'
    sla l
    jr nc,+
    ld a,'1'
+:  call PrintChar
    djnz -
    ld a,' '
    jp PrintChar

ShowHexOne:
; Prints a label in A followed by the value of L
    call PrintChar
    ld a,':'
    call PrintChar
    jr ShowHexOneB

ShowHexPair:
; Prints the label in BC followed by the value of HL
    ld a,b
    call PrintChar
    ld a,c
    call PrintChar
    ld a,':'
    call PrintChar
    ld a,h
    call ShowHex
ShowHexOneB:
    ld a,l
    call ShowHex
    ld a,' '
    jp PrintChar
.ends

;==============================================================
; Text output
;==============================================================
.section "Text output" free
Printchar:
PrintChar:
; Prints ASCII A at the cursor; preserves registers and flags
    call PrintCharNoInc
    push af
    ld a,(NextCharX)
    inc a
    ld (NextCharX),a
    cp ScreenColumns
    call nc,NewLine
    pop af
    ret

PrintCharNoInc:
    push af
    push bc
    push hl
    sub ' '
    ld c,a
    ; Name table address = $3800 + (y * 32 + x) * 2
    ld a,(NextCharY)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,(NextCharX)
    add a,l
    ld l,a
    add hl,hl
    ld a,h
    or >($3800 | VRAMWrite)
    ld h,a
    call SetVDPAddress
    ld a,c
    out (VDPData),a
    push ix                 ; Delay between VDP writes
    pop ix
    xor a
    out (VDPData),a
    pop hl
    pop bc
    pop af
    ret

NewLine:
; Wraps to the top after row 23; preserves registers and flags
    push af
    xor a
    ld (NextCharX),a
    ld a,(NextCharY)
    inc a
    cp ScreenRows
    jr c,+
    xor a
+:  ld (NextCharY),a
    pop af
    ret

ShowHex:
; Prints A as two hexadecimal digits; affects A and flags
    push af
    rrca
    rrca
    rrca
    rrca
    call PrintHexDigit
    pop af
PrintHexDigit:
    and $0f
    add a,'0'
    cp '9'+1
    jr c,+
    add a,'A'-'9'-1
+:  jp PrintChar
.ends

;==============================================================
; Helper functions
;==============================================================
.section "Helper functions" free
SetVDPAddress:
; Sets the VDP address
; Parameters: hl = address
    push af
        ld a,l
        out (VDPControl),a
        ld a,h
        out (VDPControl),a
    pop af
    ret

CopyToVDP:
; Copies data to the VDP
; Parameters: hl = data address, bc = data length
; Affects: a, hl, bc
-:  ld a,(hl)    ; Get data byte
    out (VDPData),a
    inc hl       ; Point to next letter
    dec bc
    ld a,b
    or c
    jr nz,-
    ret
.ends

;==============================================================
; Data
;==============================================================
.section "Text section" free
.asciitable
map " " to "~" = 0
.enda

Message:
.asc "Hello World!"
.db $ff
.ends

.section "Content section"
PaletteData:
.db $00,$3f ; Black, white
PaletteDataEnd:

; VDP initialisation data
VDPInitData:
.db $04,$80,$00,$81,$ff,$82,$ff,$85,$ff,$86,$ff,$87,$00,$88,$00,$89,$ff,$8a
VDPInitDataEnd:
.ends

.section "Font include" free
FontData:
.incbin "font.bin" fsize FontDataSize
.ends