; ═══════════════════════════════════════════════════════════════════
;  MINIMAL DISPLAY TEST v1.1 — ATASCII-Fix + DL-Kürzung
;  Nur statisches Bild: 5 Brick-Reihen, Score-Text, kein Game-Loop
;
;  Fixes:
;  - ATASCII → Internal Code (alle Buchstaben minus $20)
;  - DL auf vernünftige Länge gekürzt (32 Zeilen = 296 SL)
;  - Playfield mit $00 statt $55 gefüllt (Hintergrund)
;  - JVB-Befehl sauber mit !word dl_start
; ═══════════════════════════════════════════════════════════════════

COLPF0  = $D016
COLPF1  = $D017
COLPF2  = $D018
COLBK   = $D01A
PRIOR   = $D01B
DMACTL  = $D400
DLISTL  = $D402
DLISTH  = $D403
SDMCTL  = $022F
SDLSTL  = $0230
PCOLR0  = $02C0
PCOLR1  = $02C1
COLPF0S = $02C4
COLPF1S = $02C5
COLPF2S = $02C6
COLBKS  = $02C8
GPRIOR  = $026F
PORTB   = $D301

DL_ADDR = $0600
SSC     = $4000
SFC     = $4100

        * = $0700

; ─── Display List ────────────────────────────────────────────
dl_data
  !byte $70,$70,$70           ; 3×8 = 24 Blank Scanlines
  !byte $42,<SSC,>SSC         ; LMS Mode 2 (GR.0 Score), Adresse $4000
  !byte $02                   ; Mode 2 (zweite Textzeile)
  !byte $4C,<SFC,>SFC         ; LMS Mode C (GR.3 Playfield), Adresse $4100
  ; 32 Mode-C Zeilen × 8 SL = 256 SL Playfield
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  ; Total: 24 + 16 + 256 = 296 SL — passt in PAL/NTSC
  !byte $41                    ; JVB
  !word dl_data
dl_len = * - dl_data

; ─── INIT ────────────────────────────────────────────────────
go
        ; BASIC + Selftest aus
        lda PORTB
        ora #3
        sta PORTB

        ; DMACTL $22 = Playfield standard (40B), kein PMG
        lda #$22
        sta SDMCTL
        sta DMACTL

        ; Colors
        lda #$84            ; Dunkelblau Hintergrund
        sta COLBK
        sta COLBKS
        lda #$C4            ; Grün (Reihe 1)
        sta COLPF0
        sta COLPF0S
        lda #$0E            ; Weiss fuer Text
        sta COLPF1
        sta COLPF1S
        lda #$00            ; Schwarz fuer Text-Hintergrund
        sta COLPF2
        sta COLPF2S

        ; PRIOR: Standard (0)
        lda #0
        sta PRIOR
        sta GPRIOR

        ; Display List kopieren nach $0600
        ldx #dl_len-1
cpdl    lda dl_data,x
        sta DL_ADDR,x
        dex
        bpl cpdl

        ; DL Pointer setzen
        lda #<DL_ADDR
        sta SDLSTL
        sta DLISTL
        lda #>DL_ADDR
        sta SDLSTL+1
        sta DLISTH

        ; Playfield $4100-$47FF mit $00 fuellen (= COLBK = Hintergrund)
        ldx #0
        lda #$00
init_pf sta SFC,x
        inx
        bne init_pf
init_p2 sta SFC+$100,x
        inx
        bne init_p2
init_p3 sta SFC+$200,x
        inx
        bne init_p3
init_p4 sta SFC+$300,x
        inx
        bne init_p4
init_p5 sta SFC+$400,x
        inx
        bne init_p5
init_p6 sta SFC+$500,x
        inx
        bne init_p6
init_p7 sta SFC+$600,x
        inx
        cpx #64
        bne init_p7

        ; Score-Text schreiben — ATASCII → Internal Code
        ; ATASCII $20-$5F minus $20 = Internal $00-$3F
        ; 'S'=$53→$33, 'C'=$43→$23, 'O'=$4F→$2F, 'R'=$52→$32, 'E'=$45→$25
        ; ':'=$3A→$1A, '0'=$30→$10, 'L'=$4C→$2C, 'I'=$49→$29, 'V'=$56→$36
        ; '3'=$33→$13

        ldx #0
        lda #$53     ; 'S' ATASCII
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$43     ; 'C'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$4F     ; 'O'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$52     ; 'R'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$45     ; 'E'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$3A     ; ':'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$30     ; '0'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$30     ; '0'
        sec
        sbc #$20
        sta SSC,x

        ; LIVES-Text in zweiter Zeile (SSC+40)
        ldx #40
        lda #$4C     ; 'L'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$49     ; 'I'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$56     ; 'V'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$45     ; 'E'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$53     ; 'S'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$3A     ; ':'
        sec
        sbc #$20
        sta SSC,x
        inx
        lda #$33     ; '3'
        sec
        sbc #$20
        sta SSC,x

        ; Unendliche Schleife
loop    jmp loop
