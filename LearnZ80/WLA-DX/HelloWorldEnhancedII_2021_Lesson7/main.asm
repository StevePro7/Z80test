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
.define JoypadPort1 $dc
.define ScreenColumns 32
.define ScreenRows 24

;==============================================================
; RAM variables
;==============================================================
.enum $c800
NextCharX db    ; Text cursor column
NextCharY db    ; Text cursor row
.ende

.enum $d800
TestRam dsb 32  ; Scratch area for the block copy tests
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

    ; Start printing on the line below "Hello World!"
    xor a
    ld (NextCharX),a
    inc a
    ld (NextCharY),a

    jp Lesson7
.ends

;==============================================================
; Lesson 7 - block copies, ports and OTIR
;==============================================================
.section "Lesson 7" free
Lesson7:
    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    jp TestLdirLddr
    ;jp TestOutIn_SMS
    ;jp TestOtir_SMS

;--------------------------------------------------------------
; LDIR / LDDR / LDI / LDD
;--------------------------------------------------------------
TestLdirLddr:
    ; RAM isn't guaranteed to be zero at power on, so clear it first
    ld hl,TestRam
    ld de,TestRam+1
    ld bc,31
    ld (hl),0
    ldir

    call ShowTestRam

    ld hl,TestData              ; Source
    ld de,TestRam               ; Destination
    ld bc,6                     ; Byte count
    ldir                        ; Copy BC bytes from HL to DE

    call ShowTestRam

    ld hl,TestDataEnd-1         ; Source
    ld de,TestRam+15            ; Destination
    ld bc,6                     ; Byte count
    lddr                        ; Copy BC bytes from HL to DE, descending

    call ShowTestRam

    call NewLine

    call ShowTestRam

    ld hl,TestData2             ; Source
    ld de,TestRam               ; Destination
    ldi                         ; Copy 1 byte from HL to DE
    ldi
    ldi

    call ShowTestRam

    ld hl,TestData2End-1        ; Source
    ld de,TestRam+15            ; Destination
    ldd                         ; Copy 1 byte from HL to DE, descending
    ldd
    ldd

    call ShowTestRam

    jp Finish

TestData:
    .db $01,$02,$03,$04,$05,$06
TestDataEnd:

TestData2:
    .db $ff,$ee,$dd,$cc,$aa,$99
TestData2End:

ShowTestRam:
    ld hl,TestRam               ; Address to dump
    ld c,16                     ; Bytes to dump
    jp Monitor_MemDumpDirect

;--------------------------------------------------------------
; OUT and IN: set the background colour, then read the joypad
;--------------------------------------------------------------
TestOutIn_SMS:
    ld hl,CRAMWrite             ; Palette entry 0
    ld c,VDPControl

    out (c),l                   ; Send L to port C
    nop                         ; Short delay
    out (c),h                   ; Send H to port C
    nop

    ld a,%00000000              ; %--BBGGRR
    out (VDPData),a

TestOutIn_SMSb:
    ; Bits are 0 when pressed: 0=Up 1=Down 2=Left 3=Right 4=Fire1 5=Fire2
    in a,(JoypadPort1)
    call ShowA

    ld bc,$4000
    call PauseBC

    jp TestOutIn_SMSb

PauseBC:
    dec bc
    ld a,b
    or c
    jr nz,PauseBC
    ret

;--------------------------------------------------------------
; OTIR: load a whole palette
;--------------------------------------------------------------
TestOtir_SMS:
    ld hl,Lesson7Message
    call PrintString

    ld hl,CRAMWrite             ; Palette entry 0
    ld c,VDPControl
    out (c),l                   ; Send L to port C
    nop                         ; Short delay
    out (c),h                   ; Send H to port C
    nop

    ld hl,PaletteDataSMS        ; Source of data
    ld b,PaletteDataSMSEnd-PaletteDataSMS
    ld c,VDPData                ; Destination port
    otir                        ; out (c),(hl), inc hl, dec b, repeat until b=0

    jp Finish

Lesson7Message:
    .db "Hello World 323!",255

PaletteDataSMS:
    ;    --BBGGRR
    .db %00000000   ; 0
    .db %00001100   ; 1
    .db %00010101   ; 2
    .db %00101010   ; 3
    .db %00111111   ; 4
    .db %00011000   ; 5
    .db %00001100   ; 6
    .db %00000011   ; 7
    .db %00010111   ; 8
    .db %00011011   ; 9
    .db %00011111   ; 10
    .db %00100010   ; 11
    .db %00110011   ; 12
    .db %00110000   ; 13
    .db %00100100   ; 14
    .db %00111100   ; 15
PaletteDataSMSEnd:

Finish:
    di
    halt                        ; Lock the CPU
.ends

;==============================================================
; Register display
;==============================================================
.section "Register display" free
ShowAHLBC:
; Shows A, BC, DE and HL, then starts a new line
; Preserves all registers and flags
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

ShowA:
; Shows the value of A
; Preserves all registers and flags
    push af
    push hl
        ld l,a
        ld a,'A'
        call ShowHexOne
    pop hl
    pop af
    ret

ShowHexOne:
; Shows "A:LL " where A is a label character and LL is the value of L
    call PrintChar
    ld a,':'
    call PrintChar
    jr ShowHexOneB

ShowHexPair:
; Shows "BC:HHLL " where B and C are label characters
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
PrintString:
; Prints a string terminated by 255
; Parameters: hl = string address
; Affects: a, hl, flags
    ld a,(hl)
    cp 255
    ret z
    inc hl
    call PrintChar
    jr PrintString

Printchar:
PrintChar:
; Prints a character at the cursor, then moves the cursor on
; Parameters: a = ASCII character
; Preserves all registers and flags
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
        sub ' '                 ; Font starts at the space character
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
; Moves the cursor to the start of the next line, wrapping to the top
; Preserves all registers and flags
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
        rrca
        rrca
        rrca
        rrca
        call PrintHexDigit
    pop af
PrintHexDigit:
    and $0f
    add a,'0'
    cp '9' + 1
    jr c,+
    add a,'A' - '9' - 1
+:  jp PrintChar

Monitor_MemDumpDirect:
; Dumps memory as hex and text, 8 bytes per line
; Parameters: hl = address, c = byte count (not zero)
; Affects: a, bc, hl, flags
    ld a,h
    call ShowHex
    ld a,l
    call ShowHex
    ld a,':'
    call PrintChar
    call NewLine
MemDumpLine:
    ld a,c
    cp 8
    jr c,+
    ld a,8
+:  ld b,a                      ; Bytes on this line
    ld a,c
    sub b
    ld c,a                      ; Bytes left after this line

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
    cp ' '
    jr c,+
    cp '~' + 1
    jr c,++
+:  ld a,'.'                    ; Not in the font
++: call PrintChar
    inc hl
    djnz -

    ld a,c
    or a
    jr nz,MemDumpLine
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