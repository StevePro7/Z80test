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

    ; RAM is not guaranteed to be zero at power on
    ld hl,TestRam
    ld de,TestRam+1
    ld bc,31
    ld (hl),0
    ldir

    jp Lesson3
.ends

;==============================================================
; Lesson 3 (ported from 2021_Lesson3.asm)
;==============================================================
.section "Lesson 3" free
Lesson3:
    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    ; Enable ONE of these
    jp Zero
    ;jp Carry
    ;jp OverFlow
    ;jp Parity
    ;jp Compare
    ;jp BitTest

;--------------------------------------------------------------
; Zero flag

Zero:
    ld a,$03

RepeatUntilZero:
    call ShowAF
    dec a                   ; Decrease A (sets Z flag)
    jr nz,RepeatUntilZero   ; Jump if not zero

    call NewLines
    call ShowAF
    call NewLines

    ; DJNZ is good for loop counting
    ld b,$04
RepeatUntilZeroB:
    call ShowBF             ; DJNZ does not use flags
    djnz RepeatUntilZeroB   ; Decrease B and jump if B>0

    call NewLines
    call ShowBF
    call NewLines

    ; Not all commands change the flags - check the cheatsheet
    ld a,1
    dec a                   ; Zero flag set
    call ShowAF

    ld a,32                 ; This does not alter the Zero flag
    call ShowAF

    ;sub 32                 ; This alters the Zero flag (Z=True)
    sub 31                  ; This alters the Zero flag (Z=False)
    call ShowAF

    call z,ZeroString       ; Call only if Z flag is set
    call nz,NonZeroString   ; Call only if Z flag is clear

    jr z,ShowZero           ; Jump only if Z flag is set
    jr nz,ShowNonZero       ; Jump only if Z flag is clear

    jp Finish

ZeroString:
    push af                 ; Back up A + flags
        ld hl,strZero
        call PrintString
        call NewLine
    pop af                  ; Restore A + flags
    ret

NonZeroString:
    push af
        ld hl,strNonZero
        call PrintString
        call NewLine
    pop af
    ret

strNonZero:
.db "NonZero",255
strZero:
.db "Zero",255

ShowNonZero:
    ld a,'N'
    call PrintChar
ShowZero:
    ld a,'Z'
    call PrintChar
    jp Finish

;--------------------------------------------------------------
; Carry flag

Carry:
    ld a,253
    ld b,4
CarryTestA:
    add a,1
    call c,ShowCarry
    call nc,ShowNoCarry
    call ShowAF
    djnz CarryTestA

    call NewLine

    ld hl,$0001
    ld (TestRam+2),hl
    ld hl,$fffe
    ld (TestRam),hl

    ; Carry can extend values - use HL to work at 32 bit
    ld b,3
CarryTest32:
    call ShowTestRam

    ld hl,(TestRam)
    ld de,$0001
    add hl,de               ; HL=HL+DE
    ld (TestRam),hl

    ld hl,(TestRam+2)
    ld de,$0000
    adc hl,de               ; HL=HL+DE+Carry
    ld (TestRam+2),hl

    djnz CarryTest32

    call ShowTestRam
    call NewLine

    ; SBC is subtract with carry - carry acts as a borrow
    ld b,4
CarryTest32b:
    call ShowTestRam

    ld hl,(TestRam)
    ld de,$0001
    or a                    ; Clears carry (there is no 16 bit SUB)
    sbc hl,de               ; HL=HL-DE
    ld (TestRam),hl

    ld hl,(TestRam+2)
    ld de,$0000
    sbc hl,de               ; HL=HL-(DE+Carry)
    ld (TestRam+2),hl

    djnz CarryTest32b

    jp Finish

ShowCarry:
    push af
        ld hl,strCarry
        call PrintString
    pop af
    ret

ShowNoCarry:
    push af
        ld hl,strNoCarry
        call PrintString
    pop af
    ret

strCarry:
.db "Carry ",255
strNoCarry:
.db " NoC  ",255

ShowTestRam:
    push bc
    push de
        ld hl,TestRam       ; Address to dump
        ld c,8              ; Bytes to dump
        call Monitor_MemDumpDirect
    pop de
    pop bc
    ret

;--------------------------------------------------------------
; Overflow flag

OverFlow:
    ld a,$78
    ld b,3

    call AddAndTestOverflow
    call ShowAF
    call AddAndTestOverflow
    call ShowAF
    call AddAndTestOverflow
    call ShowAF
    call AddAndTestOverflow
    call ShowAF
    call AddAndTestOverflow
    call ShowAF

    call NewLines

    call SubAndTestOverflow
    call ShowAF
    call SubAndTestOverflow
    call ShowAF
    call SubAndTestOverflow
    call ShowAF
    call SubAndTestOverflow
    call ShowAF
    call SubAndTestOverflow
    call ShowAF

    jp Finish

AddAndTestOverflow:
    add a,b
    call m,ShowMinus        ; Minus S=1
    call p,ShowPlus         ; Plus S=0
    ret po                  ; PO=no overflow / PE=overflow

    push af
        ld hl,strOverflow
        call PrintString
    pop af
    ret

SubAndTestOverflow:
    sub b
    call m,ShowMinus
    call p,ShowPlus
    ret po

    push af
        ld hl,strOverflow
        call PrintString
    pop af
    ret

ShowMinus:
    push af
        ld a,'-'
        call PrintChar
        ld a,' '
        call PrintChar
    pop af
    ret

ShowPlus:
    push af
        ld a,'+'
        call PrintChar
        ld a,' '
        call PrintChar
    pop af
    ret

strOverflow:
.db "OverFlow ",255

;--------------------------------------------------------------
; Parity flag (shares the P/V bit with overflow)
; Add/Sub use it as overflow, bit logic uses it as parity

Parity:
    ld b,8

    ld a,%11001101          ; LD sets no flags, so this first
    call po,ShowOdd         ; result comes from earlier code
    call pe,ShowEven
    call ShowAbitsF

    call NewLines

ParityTestAgain:
    srl a                   ; Bit shift
    call po,ShowOdd         ; P/V = 0
    call pe,ShowEven        ; P/V = 1
    call ShowAbitsF
    djnz ParityTestAgain

    jp Finish

ShowOdd:
    push af
        ld hl,strOdd
        call PrintString
    pop af
    ret

ShowEven:
    push af
        ld hl,strEven
        call PrintString
    pop af
    ret

strOdd:
.db "Odd  ",255
strEven:
.db "Even ",255

;--------------------------------------------------------------
; Compare

Compare:
    ld a,32

    cp 32                   ; Set flags like SUB 32
    call ShowAF
    call z,ZeroString
    call nz,NonZeroString
    call NewLines

    ld b,31
    ;ld b,32
    cp b                    ; Set flags like SUB B
    call ShowAF
    call z,ZeroString
    call nz,NonZeroString
    call NewLines

    ;ld d,32
    ld d,48
    ;ld d,16
    cp d                    ; Set flags like SUB D
    call ShowAF
    call z,ZeroString       ; A =  D
    call nz,NonZeroString   ; A != D
    call c,ShowCarry        ; A <  D
    call nc,ShowNoCarry     ; A >= D

    jp Finish

;--------------------------------------------------------------
; Bit test

BitTest:
    ld a,%01110010

    bit 0,a
    call ShowAF
    bit 1,a
    call ShowAF
    bit 7,a
    call ShowAF
    bit 6,a
    call ShowAF

    jp Finish

;--------------------------------------------------------------

Finish:
    di
-:  halt                    ; Stop here
    jr -
.ends

;==============================================================
; Register display
; All of these preserve every register and flag unless noted
;==============================================================
.section "Register display" free
NewLines:
    push af
        call NewLine
    pop af
    ret

; ShowBF, ShowAbitsF and ShowAF share the flag printing code at
; ShowBFB, so they must stay together in this section.
; Flags: C=carry V=parity/overflow Z=zero S=sign, '-' if clear

ShowBF:
; Prints B and the flags
    push af
    push hl
    push bc
        push af
            ld l,b
            ld a,'B'
            call ShowHexOne
            jp ShowBFB

ShowAbitsF:
; Prints A in hex and binary, and the flags
    push af
    push hl
    push bc
        push af
            ld l,a
            ld a,'A'
            call ShowHexOne

            ld b,8
ShowAbit:
            ld a,'0'
            sla l
            jr nc,+
            ld a,'1'
+:          call PrintChar
            djnz ShowAbit

            ld a,' '
            call PrintChar
            jp ShowBFB

ShowAF:
; Prints A and the flags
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
+:          call PrintChar
        pop af
        push af
            ld a,'V'
            jp pe,+
            ld a,'-'
+:          call PrintChar
        pop af
        push af
            ld a,'Z'
            jp z,+
            ld a,'-'
+:          call PrintChar
        pop af
        push af
            ld a,'S'
            jp m,+
            ld a,'-'
+:          call PrintChar
        pop af

        call NewLine
    pop bc
    pop hl
    pop af
    ret

ShowAHLIX:
; Prints A, HL, IX and IY
    push af
    push hl
    push bc
        push hl
            ld l,a
            ld a,'A'
            call ShowHexOne
        pop hl

        ld bc,('H' * 256) + 'L'
        call ShowHexPair

        ld bc,('I' * 256) + 'X'
        ld a,ixl
        ld l,a
        ld a,ixh
        ld h,a
        call ShowHexPair

        ld bc,('I' * 256) + 'Y'
        ld a,iyl
        ld l,a
        ld a,iyh
        ld h,a
        call ShowHexPair

        call NewLine
    pop bc
    pop hl
    pop af
    ret

ShowAHLBC:
; Prints A, BC, DE and HL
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

            ld bc,('D' * 256) + 'E'
            ld h,d
            ld l,e
            call ShowHexPair
        pop hl
        ld bc,('H' * 256) + 'L'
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
; All of these preserve every register and flag unless noted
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

PrintString:
; Prints a 255 terminated ASCII string
; Parameters: hl = string address
; Affects: a, hl, flags
    ld a,(hl)
    cp 255
    ret z
    inc hl
    call PrintChar
    jr PrintString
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