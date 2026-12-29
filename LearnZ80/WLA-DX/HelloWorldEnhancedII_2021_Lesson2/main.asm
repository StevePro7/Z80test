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
; Kept clear of $c000, which Lesson 2 uses as scratch memory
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

    jp Lesson2
.ends

;==============================================================
; Lesson 2 (ported from 2021_Lesson2.asm)
;==============================================================
.section "Lesson 2" free
Lesson2:
    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    ; Enable ONE of these
    ;jp Immediate           ; Fixed values inline in the code
    ;jp Register            ; Register is the source
    ;jp Extended            ; 16 bit address is a source
    ;jp Relative            ; Jump relative to running line
    ;jp RegisterIndirect    ; Value in a register as the address
    ;jp Indexed             ; IX/IY +- offset
    jp Implied             ; No destination needs to be specified
    ;jp BitAddressing        ; Alter and read bits of registers

;--------------------------------------------------------------
; Immediate addressing
; A fixed number is specified as a parameter after the opcode

Immediate:
    call ShowAHLBC

    ld a,-10                ; $f6
    ld hl,16383             ; $3fff
    ld bc,$abcd
    ld d,%11110000          ; $f0
    ld e,$69
    call ShowAHLBC

    jp Finish

;--------------------------------------------------------------
; Register addressing
; The source or destination parameter is a register

Register:
    ld a,$69
    ld hl,$0666
    call ShowAHLBC
    call NewLines

    ; DE=HL
    ld d,h
    ld e,l

    ; Swap H and L
    ld a,l
    ld l,h
    ld h,a
    call ShowAHLBC

    jp Finish

;--------------------------------------------------------------
; Extended addressing
; A 16 bit address in brackets is used as the source or
; destination

Extended:
    call NewLine

    ld hl,$c000             ; Address to dump
    ld c,16                 ; Bytes to dump
    call Monitor_MemDumpDirect
    call NewLine

    call ShowAHLBC
    call NewLine

    ld a,$69
    ld ($c000),a            ; Store A at address $c000
    ld a,$77
    ld ($c001),a            ; Store A at address $c001
    ld bc,($c000)           ; Load BC from address $c000
    call ShowAHLBC
    call NewLine

    ld hl,$c000
    ld c,16
    call Monitor_MemDumpDirect

    jp Finish

;--------------------------------------------------------------
; Relative addressing
; The parameter is a signed byte offset (-128 to +127) from
; the address after the JR instruction

Skip2:
    ld a,'B'
    call Printchar
    jr Skip3                ; Jump relative forwards

Relative:
    ld a,'A'
    call Printchar
    jr Skip1

    ld a,'1'                ; This never happens!
    call Printchar
Skip1:
    jr Skip2                ; Jump relative backwards

Skip3:
    ld a,'C'
    call Printchar

    ;jr LongJump            ; This won't work - too far for JR
    ;jp LongJump            ; This will work

    .dsb 128,0              ; 128 bytes of zeros (executed as NOPs)
LongJump:
    jp Finish

;--------------------------------------------------------------
; Register indirect addressing
; The address in a register pair is the source of the parameter

RegisterIndirect:
    call NewLine

    ld hl,TestRam
    ld c,16
    call Monitor_MemDumpDirect
    call NewLine

    ld hl,TestRam
    ld de,$0666
    call ShowAHLBC
    call NewLine

    ld (hl),l               ; Store L at address HL
    inc hl
    ld (hl),h
    inc hl
    ld (hl),e
    inc hl
    ld (hl),d
    inc hl

    ld bc,TestRam
    ld a,(bc)               ; (BC) and (DE) only work with A
    call ShowAHLBC
    call NewLine

    ld hl,TestRam
    ld c,16
    call Monitor_MemDumpDirect
    call NewLine

    ld hl,TestRam+1
    ld a,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    call ShowAHLBC
    call NewLine

    ld a,$f0
    call ShowAHLBC

    add a,(hl)              ; Add the value at address HL
    call ShowAHLBC
    call NewLine

    ld a,'<'
    call PrintChar

    ld hl,JumpTest
    jp (hl)                 ; Jump to the address in HL

    ld a,'!'                ; This never happens
    call PrintChar

JumpTest:
    ld a,'>'
    call PrintChar

    jp Finish

;--------------------------------------------------------------
; Indexed addressing
; IX or IY plus a signed byte offset (-128 to +127)

Indexed:
    ld hl,TestRam
    ld c,16
    call Monitor_MemDumpDirect
    call NewLine

    ld ix,TestRam
    ld iy,TestRam+8
    call ShowAHLIX
    call NewLines

    ld a,$69
    ld bc,$1234

    ; IX and IY are unchanged by these
    ld (ix+0),a
    ld (ix+1),c
    ld (ix+2),b

    inc (iy-1)              ; Offsets work with more than LD
    dec (iy-2)

    call ShowAHLIX
    call NewLines

    ld hl,TestRam
    ld c,16
    call Monitor_MemDumpDirect
    call NewLines

    ; IX is made of IXH and IXL, IY of IYH and IYL
    ld ixl,$69
    ld ixh,$77
    ld a,iyh
    call ShowAHLIX
    call NewLines

    jp Finish

;--------------------------------------------------------------
; Implied addressing
; One parameter is implied (usually the accumulator)

Implied:
    ld a,3
    call ShowAF

    neg                     ; Negate accumulator
    call ShowAF
    neg
    call ShowAF
    neg
    call ShowAF

    call NewLines
    call NewLines

    ld a,$7e
    call ShowAF

    ccf                     ; Complement carry flag
    call ShowAF
    ccf
    call ShowAF
    ccf
    call ShowAF

    call NewLines

    jp Finish

;--------------------------------------------------------------
; Bit addressing
; A single bit of a register is read or altered

BitAddressing:
    ld a,$f0
    ld bc,$00ff
    call ShowAHLBC
    call NewLines
    call NewLines

    set 0,a                 ; Set bit 0 of A
    set 1,b                 ; Set bit 1 of B
    call ShowAHLBC
    call NewLines
    call NewLines

    res 0,c                 ; Reset bit 0 of C
    res 7,a                 ; Reset bit 7 of A
    call ShowAHLBC
    call NewLines
    call NewLines

    res 0,a                 ; Reset bit 0 of A
    res 1,b                 ; Reset bit 1 of B
    call ShowAHLBC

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

ShowAF:
; Prints A and the flags: C=carry V=parity/overflow Z=zero
; S=sign, with '-' for a flag that is clear
    push af
    push hl
    push bc
        push af
            ld l,a
            ld a,'A'
            call ShowHexOne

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
; Prints A, BC, IX and IY
    push af
    push hl
    push bc
        push bc
            ld l,a
            ld a,'A'
            call ShowHexOne
        pop hl

        ld bc,('B' * 256) + 'C'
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