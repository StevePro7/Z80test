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
NextCharX db    ; Text cursor column
NextCharY db    ; Text cursor row
.ende

.enum $c900
RstRam dsb 8    ; RAM copy of the RST handler
.ende

;==============================================================
; Macros (must be defined before they are used)
;==============================================================
.macro showstring args MyString
    ld hl,MyString          ; Load HL with the parameter
    call PrintString        ; Print message
    call NewLine
.endm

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

.org $0008
;==============================================================
; RST $08 handler (used by the VectorTable lesson)
;==============================================================
.section "RST 08" force
    jp RstRam       ; The handler is copied to RAM before use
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

    jp Lesson6
.ends

;==============================================================
; Lesson 6 - labels, symbols, data, vectors, macros and org
;==============================================================
.section "Lesson 6" free
Lesson6:
    ld hl,0
    ld de,0
    ld bc,0
    ld a,0

    ; The first jp that isn't commented out is the one that runs
    jp LabelsAndSymbols        ; Labels and symbols
    ;jp OrgStatement             ; Origin
    ;jp ConditionalCompilation
    ;jp DefinedBytes            ; Defined bytes, aligns and lookups
    ;jp VectorTable              ; Vectors, custom RST, relocatable code
    ;jp Macros

;--------------------------------------------------------------
; Labels and symbols
;--------------------------------------------------------------
LabelsAndSymbols:

IAmALabel:                      ; A label is the address of the current line

.define IAmASymbol $1234        ; A symbol is a name we give a value
.define EightBit $69

    ld hl,IAmALabel             ; Load HL with the address 'IAmALabel'
    ld bc,IAmASymbol            ; Load BC with the value 'IAmASymbol'
    ld a,EightBit

    call ShowAHLBC

    ; We can use symbols in any part of our code, eg:
    sub EightBit
    cp EightBit
    out (EightBit),a            ; Note: on SMS, port $69 is the sound chip
    ld bc,(IAmASymbol)

    jp Finish

;--------------------------------------------------------------
; Conditional compilation
;--------------------------------------------------------------
ConditionalCompilation:

.define Positive 1

.ifdef Positive
    ld hl,HelloMessage          ; If Positive is defined we do this
.else
    ld hl,GoodbyeMessage        ; If not we do this
.endif

    call PrintString
    jp Finish

HelloMessage:   .db "Hello Glorious World!",255
GoodbyeMessage: .db "GoodBye Cruel World!",255

;--------------------------------------------------------------
; Defined bytes, aligns and lookup tables
;--------------------------------------------------------------
MyData:
    .db $69,$77                 ; Define two bytes
    .dw $0666                   ; Define a word
    .dsb 4,0                    ; Define 4 bytes of space
    .dsb 4,$11                  ; Define 4 bytes of space filled with $11
    .dw $ffee                   ; Define a word

DefinedBytes:
    ld hl,MyData                ; Address to dump
    ld c,16                     ; Bytes to dump
    call Monitor_MemDumpDirect

    ld hl,Alphabet              ; Address of the lookup table
    call ShowAHLBC

    ld l,0                      ; Lookup entry 0
    ld a,(hl)
    call Printchar

    ld l,1                      ; Lookup entry 1
    ld a,(hl)
    call Printchar

    ld l,2                      ; Lookup entry 2
    ld a,(hl)
    call Printchar

    jp Finish

;--------------------------------------------------------------
; Vectors, custom RST and relocatable code
;--------------------------------------------------------------
VectorTable:
    ; LD A + CALL = 5 bytes
    ld a,0
    call DoCmd
    ld a,1
    call DoCmd
    ld a,2
    call DoCmd

    call NewLine
    call NewLine

    ; $0000-$0038 is ROM on the SMS, so the handler is copied to RAM
    ; and the fixed jp at $0008 sends RST $08 there
    ld hl,RstTest
    ld de,RstRam
    ld bc,RstTest_END-RstTest
    ldir

    ; RST + DB = 2 bytes
    rst $08                     ; This is now our DoCmd command!
    .db 0
    rst $08
    .db 1
    rst $08
    .db 3

    jp Finish

; This is relocatable - it runs from RstRam
RstTest:
    ex (sp),hl                  ; Get the calling address
    ld a,(hl)                   ; Get the byte after the calling address
    inc hl
    ex (sp),hl                  ; Update the return address
    jp DoCmd
RstTest_END:

DoCmd:                          ; Execute command A
    ld b,0
    ld c,a
    ld hl,MyVectorTable
    add hl,bc                   ; Add A twice,
    add hl,bc                   ; as there are 2 bytes per entry
    ld a,(hl)                   ; Load L
    inc hl
    ld h,(hl)                   ; Load H
    ld l,a
    jp (hl)                     ; Jump to HL

MyVectorTable:
    .dw ShowCow
    .dw ShowSays
    .dw ShowMoo
    .dw ShowWoof

ShowCow:
    ld hl,strCow
    jp PrintString              ; A jp instead of call + ret saves a byte

ShowSays:
    ld hl,strSays
    jp PrintString

ShowMoo:
    ld hl,strMoo
    jp PrintString

ShowWoof:
    ld hl,strWoof
    jp PrintString

strCow:  .db "Cow",255
strSays: .db "Says",255
strMoo:  .db "Moo",255
strWoof: .db "Woof",255

;--------------------------------------------------------------
; Macros - the assembler inserts the macro's lines at each use
;--------------------------------------------------------------
Macros:
    showstring HelloMessage
    showstring GoodbyeMessage

    jp Finish

;--------------------------------------------------------------
; Origin
;--------------------------------------------------------------
OrgStatement:
    ld bc,BeforeOrg
    ld de,AfterOrg

    call ShowAHLBC
    jp Finish

BeforeOrg:

Finish:
    di
    halt                        ; Lock the CPU
.ends

; AfterOrg is placed at a fixed address, like "org &4000" in the tutorial
.org $4000
.section "AfterOrg" force
AfterOrg:
    jp Finish
.ends

; "Align 8": start the table on a $xx00 boundary, so L can be the index
.section "Alphabet" align 256 free
Alphabet:
    .db 'A','B','C','D','E','F'
    .db 'G','H','I','J','K','L'
    .db 'M','N','O','P','Q','R'
    .db 'S','T','U','V','W','X'
    .db 'Y','Z'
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