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

;==============================================================
; RAM variables
;==============================================================
.enum $c800
NextCharX db        ; text cursor column
NextCharY db        ; text cursor row
.ende

.enum $d800
TestRam dsb 32      ; scratch memory for the lesson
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

    ; Start the text cursor on the line below the message
    xor a
    ld (NextCharX),a
    inc a
    ld (NextCharY),a

    jp Lesson4
.ends

;==============================================================
; Lesson 4 (ported from 2021_Lesson4.asm)
;==============================================================
.section "Lesson 4" free
Lesson4:
    ; Round the stack pointer down to a multiple of 16
    ld ix,0
    add ix,sp
    ld a,ixl
    and %11110000
    ld ixl,a
    ld sp,ix

    ld bc,-8
    add ix,bc               ; IX points 8 bytes below our test stack

    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    ; Enable ONE of these
    jp StackTest1          ; Simple backup / restore of values
    ;jp StackTest2          ; The stack and subroutines
    ;jp StackTest3          ; Special stack commands
    ;jp ShadowRegs           ; Shadow registers and swaps

;--------------------------------------------------------------

StackTest1:
    ld hl,$fedc
    call ShowTestStackB
    call NewLine

    push hl                 ; Back up HL
        ld hl,$9876
        call ShowTestStackB
        call NewLine

        push hl             ; Back up 2nd HL
            call ShowTestStackB
            call NewLine
        pop hl              ; Restore 2nd HL
        call ShowTestStackB
        call NewLine
    pop bc                  ; Restore 1st HL ... into BC
    call ShowTestStackB
    call NewLine

    push af                 ; Can also push/pop AF/BC/DE/IX/IY
    pop af

    jp Finish

;--------------------------------------------------------------
; Subroutines also use the stack - they push the return address

StackTest2:
    ld bc,RetTest
    call ShowTestStackB     ; Show current stack
    call Subroutine1
RetTest:
    call ShowTestStackB

    jp Finish

Subroutine1:
    ld hl,$1234
    push hl
        call ShowTestStackB
        call Subroutine2
        call ShowTestStackB
    pop hl
    ret

Subroutine2:
    ld hl,$5678
    push hl
        call NewLine
        call ShowTestStackB
        call NewLine
    pop hl
    ret

;--------------------------------------------------------------
; Other commands that work with SP

StackTest3:
    call ShowTestStackB
    ld hl,$ffee
    push hl                 ; 2 bytes onto stack
        push hl             ; 2 bytes onto stack
            call ShowTestStackB
        inc sp              ; Shift SP 1 byte
        inc sp
    inc sp
    inc sp

    call ShowTestStackB
    call NewLine

    call ShowAHLBCSP

    ld hl,0                 ; There's no LD HL,SP command
    add hl,sp               ; Get the stack pointer in HL
    call ShowAHLBCSP

    dec hl                  ; Reduce HL
    ld sp,hl                ; Store back to the stack pointer
    call ShowAHLBCSP

    ld (TestRam),sp         ; Back up SP to address TestRam
    ld sp,(TestRam)         ; Restore SP from address TestRam

    call NewLine
    call ShowTestStackB

    ld hl,$ffee
    push hl                 ; Put a value on the stack
    ld hl,$1234
    call ShowTestStackB

    ex (sp),hl              ; Swap HL and the value at (SP)
    call ShowTestStackB

    jp Finish

;--------------------------------------------------------------
; There are spare AF, BC, DE and HL registers, intended for
; interrupt handlers. Their contents at power on are undefined.

ShadowRegs:
    ld hl,$1234
    ld bc,$5678
    ld de,$9abc
    ld a,$ff
    call ShowRegsPlus

    ex af,af'               ; Swap AF and shadow AF
        call ShowRegsPlus

        exx                 ; Swap BC,DE,HL and shadow versions
            call ShowRegsPlus
            call NewLines

            ld a,$01
            ld bc,$0202
            ld de,$0303
            ld hl,$0404
            call ShowRegsPlus
            call NewLines
        exx                 ; Swap BC,DE,HL back
    ex af,af'               ; Swap AF back

    call ShowRegsPlus
    call NewLines

    ; DE and HL can also be swapped - many commands only use HL,
    ; so this is a quick way to use them with DE
    call ShowRegsPlusB
    ex de,hl
    call ShowRegsPlusB
    ex de,hl
    call ShowRegsPlusB

    jp Finish

;--------------------------------------------------------------

Finish:
    di
-:  halt                    ; Stop here
    jr -
.ends

;==============================================================
; Stack and register display
;==============================================================
.section "Register display" free
NewLines:
    push af
        call NewLine
    pop af
    ret

ShowTestStackB:
; Dumps the test stack, then shows A, BC, HL and SP
    push af
    push af
    push hl
    push bc
        call ShowTestStack
    pop bc
    pop hl
    pop af
    pop af
    jp ShowAHLBCSP

ShowTestStack:
; Dumps the 8 bytes at IX
; Affects: a, bc, hl, flags
    push ix
    pop hl                  ; Address to dump
    ld c,8                  ; Bytes to dump
    jp Monitor_MemDumpDirect

ShowRegsPlus:
; Shows the registers and their shadow versions (marked ')
; Affects: ixl
    ld ixl,':'
    call ShowRegsPlusB
    ld ixl,39               ; ASCII '
    ex af,af'
    exx
        call ShowRegsPlusB
        call NewLines
    ex af,af'
    exx
    ret

ShowRegsPlusB:
; Shows AF, BC, DE and HL, with ixl as the separator
; This fills exactly one 32 column line, so it wraps by itself
    push af
    push hl
    push bc
        push hl
            push bc
                push af
                pop hl
                ld bc,('A' * 256) + 'F'
                call ShowHexPairs
            pop hl
            ld bc,('B' * 256) + 'C'
            call ShowHexPairs

            ld l,e
            ld h,d
            ld bc,('D' * 256) + 'E'
            call ShowHexPairs
        pop hl
        ld bc,('H' * 256) + 'L'
        call ShowHexPairs
    pop bc
    pop hl
    pop af
    ret

ShowHexPairs:
; Prints "bc?hhll " where ? = the character in ixl
; Affects: a, flags
    ld a,b
    call PrintChar
    ld a,c
    call PrintChar
    ld a,ixl
    call PrintChar
    ld a,h
    call ShowHex
    ld a,l
    call ShowHex
    ld a,' '
    jp PrintChar

ShowAHLBCSP:
; Prints A, BC, HL and the caller's SP, preserving all of them
    push af
    push hl
    push bc
        push hl
            ld l,a
            ld a,'A'
            call ShowHexOne

            ld h,b
            ld l,c
            ld bc,('B' * 256) + 'C'
            call ShowHexPair
        pop hl
        ld bc,('H' * 256) + 'L'
        call ShowHexPair

        ld bc,('S' * 256) + 'P'
        ld hl,8             ; Skip the 3 pushes and return address
        add hl,sp
        call ShowHexPair

        call NewLine
    pop bc
    pop hl
    pop af
    ret

ShowHexOne:
; Prints "a:ll " where a = label character, l = value
; Affects: a, flags
    call PrintChar
    ld a,':'
    call PrintChar
    jr ShowHexOneB

ShowHexPair:
; Prints "bc:hhll " where bc = label characters, hl = value
; Affects: a, flags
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
; All of these preserve every register and flag
;==============================================================
.section "Text output" free
Printchar:                  ; WLA-DX is case sensitive, the lessons use both
PrintChar:
; Prints a character and advances the cursor
; Parameters: a = ASCII code
    push af
        call PrintCharNoInc
        ld a,(NextCharX)
        inc a
        ld (NextCharX),a
        cp ScreenColumns
        call nc,NewLine
    pop af
    ret

PrintCharNoInc:
; Prints a character at the cursor without moving it
; Parameters: a = ASCII code
    push af
    push bc
    push hl
        push af
            ; Name table address = $3800 + (Y * 32 + X) * 2
            ld a,(NextCharY)
            ld l,a
            ld h,0
            add hl,hl
            add hl,hl
            add hl,hl
            add hl,hl
            add hl,hl
            ld a,(NextCharX)
            ld c,a
            ld b,0
            add hl,bc
            add hl,hl
            ld bc,$3800 | VRAMWrite
            add hl,bc
            call SetVDPAddress
        pop af
        sub 32              ; The font starts at space
        out (VDPData),a
        push ix             ; Delay: the screen is on, so the VDP
        pop ix              ; needs time between writes
        xor a
        out (VDPData),a
    pop hl
    pop bc
    pop af
    ret

NewLine:
; Moves the cursor to the start of the next line, wrapping to the top
    push af
        xor a
        ld (NextCharX),a
        ld a,(NextCharY)
        inc a
        cp ScreenRows
        jr c,+
        xor a
+:      ld (NextCharY),a
    pop af
    ret
.ends

;==============================================================
; Debug output
;==============================================================
.section "Debug output" free
ShowHex:
; Prints A as two hex digits
; Affects: a, flags
    push af
        and %11110000
        rrca
        rrca
        rrca
        rrca
        call PrintHexChar
    pop af
    and %00001111
PrintHexChar:
    or a                    ; Clear carry
    daa                     ; Converts 0-15 to '0'-'9', 'A'-'F'
    add a,$f0
    adc a,$40
    jp PrintChar

Monitor_MemDumpDirect:
; Dumps memory as hex and characters, 8 bytes per line
; Parameters: hl = address, c = byte count (1-255)
; Affects: a, b, c, hl, flags
    ld a,h
    call ShowHex
    ld a,l
    call ShowHex
    ld a,':'
    call PrintChar
    call NewLine
--: ld a,c
    cp 8
    jr c,+
    ld a,8
+:  ld b,a                  ; b = bytes on this line
    ld a,c
    sub b
    ld c,a                  ; c = bytes left afterwards
    push bc
    push hl
-:      ld a,(hl)
        call ShowHex
        ld a,' '
        call PrintChar
        inc hl
        djnz -
    pop hl
    pop bc
-:  ld a,(hl)
    cp 32
    jr nc,+
    ld a,'.'                ; Unprintable
+:  call PrintChar          ; A full line wraps by itself
    inc hl
    djnz -
    ld a,c
    or a
    jr nz,--
    ret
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