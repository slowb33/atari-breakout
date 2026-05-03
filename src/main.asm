; Atari 800XL Breakout - Main Entry Point
; Test: initialisiert PMG + Sound, dann Endlosschleife
;
; Build: acme --cpu 6502 src/main.asm -o bin/breakout.xex
; Run:   atari800 bin/breakout.xex

; ===== Include Hardware-Konstanten =====
        !src "include/atari.inc"

; ===== XEX-Header (DOS Binary) =====
        * = $0600                     ; Page 6 - sicherer Start

; ===== Entry Point =====
start
        ; System initialisieren
        jsr init_system
        jsr init_pmg
        jsr init_sound

        ; Test: Player 0 anzeigen
        lda #HPOS_CENTER
        sta HPOSP0

        lda #$9C                      ; Hellblau
        sta COLPM0                    ; oder Shadow PCOLR0

        ; Player-Bild laden (Pfeil nach unten)
        lda #PM_BASE_ADDR
        sta PMBASE

        ; Player-Daten schreiben
        ldx #0
-
        lda player_image,x
        sta PM_BASE_ADDR + $200 + 80, x   ; Player 0 bei Y=80
        inx
        cpx #8
        bne -

        ; Ton für Test
        lda #$A8
        sta AUDC0
        lda #121                      ; Middle C
        sta AUDF0

        ; Endlosschleife
loop
        jmp loop

; ===== System Initialisierung =====
init_system
        ; Stack zeigen
        ldx #$FF
        txs

        ; Bildschirm auf Graphics 0 + schwarzer Hintergrund
        lda #$22
        sta SDMCTL

        lda #$00
        sta COLBK_OS
        sta COLOR0
        sta COLOR1
        sta COLOR2
        sta COLOR3
        rts

; ===== PMG Initialisierung =====
PM_BASE_ADDR = $6000 / 256            ; Page = $60 (= 2K unter 48K)

init_pmg
        ; PMBASE setzen
        lda #PM_BASE_ADDR
        sta PMBASE

        ; PM-RAM löschen (2K)
        lda #0
        ldx #0
-
        sta $6000, x
        inx
        bne -
-
        sta $6100, x
        inx
        bne -
-
        sta $6200, x
        inx
        bne -
-
        sta $6300, x
        inx
        bne -
-
        sta $6400, x
        inx
        bne -
-
        sta $6500, x
        inx
        bne -
-
        sta $6600, x
        inx
        bne -
-
        sta $6700, x
        inx
        bne -

        ; DMA aktivieren + Single-Line Resolution
        lda #DMACTL_PMG
        sta SDMCTL

        ; Player-Missile Display aktivieren
        lda #GRACTL_ON
        sta GRACTL

        rts

; ===== Sound Initialisierung =====
init_sound
        lda #0
        sta AUDC0
        sta AUDC1
        sta AUDC2
        sta AUDC3
        sta AUDCTL
        rts

; ===== Player Image Data =====
; Pfeil nach unten (8 Bytes, 8 Pixel breit)
player_image
        !byte %00011000               ; ..XX...
        !byte %00011000               ; ..XX...
        !byte %00011000               ; ..XX...
        !byte %00011000               ; ..XX...
        !byte %01111110               ; .XXXXX.
        !byte %00111100               ; ..XXX..
        !byte %00011000               ; ..XX...
        !byte %00000000               ; .......

; ===== XEX Run Address =====
        * = $02E0                     ; DOS RUN Address
        !word start

; ===== End of File =====
