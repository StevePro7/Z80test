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
; Kept clear of $c000, which Lesson 1 uses as scratch memory
;==============================================================
.enum $c800
NextCharX db    ; text cursor column
NextCharY db    ; text cursor row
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

    jp Lesson1
.ends

;==============================================================
; Lesson 1 (ported from 2021_Lesson1.asm)
;==============================================================
.section "Lesson 1" free
Lesson1:
    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    ; Enable ONE of these
    ;jp SubsAndLabels        ; Subroutines, labels, jumps
    jp RegisterLoads       ; Load immediates
    ;jp MemoryWrites        ; Work with addresses
    ;jp IncDecNeg           ; Inc Dec
    ;jp AddSub              ; Add Sub

;--------------------------------------------------------------

SubsAndLabels:
    call ShowHello          ; a subroutine - it runs and comes back
    jp Finish               ; jump to label Finish

ShowHello:
    ld hl,Lesson1Message
    call PrintString
    ret

;--------------------------------------------------------------

RegisterLoads:
    ld a,$69                ; Load A with hex value 69
    call ShowAHLBC
    call NewLine

    ; 8 bit loads
    ld a,-1
    ld b,69
    ld c,%11110000
    ld d,255
    call ShowAHLBC
    call NewLine

    ; 16 bit pair loads
    ld bc,$1234
    ld de,$5678
    ld hl,16383             ; $3fff
    call ShowAHLBC
    call NewLine

    ; Transfer registers
    ld a,b
    ld c,d
    ld h,d                  ; DE to HL has to be done in two parts
    ld l,e
    call ShowAHLBC

    jp Finish

;--------------------------------------------------------------

MemoryWrites:
    call NewLine

    ld hl,$c000             ; Address to dump
    ld c,16                 ; Bytes to dump
    call Monitor_MemDumpDirect
    call NewLine
    call NewLine

    ld hl,$c000             ; Load HL with immediate $c000
    ld de,($c000)           ; Load DE from address $c000
    call ShowAHLBC
    call NewLine

    ld a,$69
    ld ($c000),a            ; Store A at address $c000
    ld bc,($c002)           ; Load BC from address $c002
    ld de,$0666
    ld ($c004),de           ; Store DE at $c004
    call ShowAHLBC
    call NewLine

    ld hl,IAmALabel         ; Load HL with address of label
    ld a,(hl)
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    call ShowAHLBC
    call NewLine

    ld a,$69
    ld bc,$c006
    ld (bc),a               ; Store A at the address in BC
    call ShowAHLBC
    call NewLine

    ld hl,$c008             ; Destination address
    ld de,$9876             ; Test value
    ld (hl),e
    inc hl
    ld (hl),d
    inc hl

    ;ld (hl),de             ; Impossible - only 1 byte at a time
    ;ld (de),h              ; Impossible - (de) (bc) only work with A

    call ShowAHLBC
    call NewLine

    ld hl,$c000
    ld c,16
    call Monitor_MemDumpDirect
    call NewLine

    ld hl,IAmALabel
    ld c,16
    call Monitor_MemDumpDirect

    jp Finish

IAmALabel:
.db $fe,$dc

;--------------------------------------------------------------

IncDecNeg:
    ld hl,$00fe

    call ShowAHLBC
    inc hl
    call ShowAHLBC
    inc hl
    call ShowAHLBC
    call NewLine

    call ShowAHLBC
    dec hl
    call ShowAHLBC
    dec hl
    call ShowAHLBC
    call NewLine

    call ShowAHLBC
    inc l
    call ShowAHLBC
    inc l
    call ShowAHLBC
    call NewLine

    call ShowAHLBC
    dec l
    call ShowAHLBC
    dec l
    call ShowAHLBC
    call NewLine

    ld a,1
    neg                     ; Negate A
    call ShowAHLBC
    neg
    call ShowAHLBC
    neg
    call ShowAHLBC
    call NewLine

    jp Finish

;--------------------------------------------------------------

AddSub:
    ld a,$f0
    ld b,2
    ld c,$10
    call ShowAHLBC
    call NewLine

    add a,b                 ; A=A+B
    add a,b
    call ShowAHLBC
    call NewLine

    add a,1                 ; A=A+1 (immediate value)
    call ShowAHLBC
    call NewLine

    ;add b,a                ; Impossible - destination must be A
    ;add b,c

    sub c
    sub 1
    call ShowAHLBC
    call NewLine
    call NewLine

    ld hl,$0666
    ld bc,$1001
    call ShowAHLBC
    call NewLine

    add hl,bc
    call ShowAHLBC
    call NewLine

    ;sub hl,bc              ; This doesn't exist
    or a                    ; Carry=0
    sbc hl,bc               ; HL=HL-(BC+Carry)
    call ShowAHLBC
    call NewLine

    ld bc,-$100
    add hl,bc
    call ShowAHLBC

    jp Finish

;--------------------------------------------------------------

Finish:
    di
-:  halt                    ; Stop here
    jr -

Lesson1Message:
.db "Hello World 323!",255  ; ASCII, 255 terminated
.ends

;==============================================================
; Text output
; All of these preserve every register unless noted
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
    and %11110000

PrintHexChar:
    or a                    ; Clear carry
    daa                     ; Converts 0-15 to '0'-'9', 'A'-'F'
    add a,$f0
    adc a,$40
    jp PrintChar

ShowAHLBC:
; Prints A, BC, DE and HL, preserving all of them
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
    call PrintChar
    ld a,':'
    call PrintChar
    jr ShowHexOneB

ShowHexPair:
; Prints "bc:hhll " where bc = label characters, hl = value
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