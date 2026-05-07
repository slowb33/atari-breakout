; ═══════════════════════════════════════════════════════════════════
;  MINIMAL DISPLAY TEST v2.1 — ATASCII-Fix + DL-Kürzung
;  Display List bei $0700, Code initialisiert danach
;
;  Fixes:
;  - ATASCII → Internal Code Konvertierung (sbc #$20 in der Schleife)
;  - Display List auf 32 Mode-C Zeilen gekürzt (296 SL total, passt in PAL)
;  - JVB mit !word dl_start statt <$0700 (robuster bei Relokation)
;  - Playfield mit $00 gefüllt (Hintergrundfarbe, nicht $55)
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
COLPF0S = $02C4
COLBKS  = $02C8
GPRIOR  = $026F
PORTB   = $D301
WSYNC   = $D40A
VCOUNT  = $D40B

        * = $0700

; ─── Display List ─────────────────────────────────────────────
dl_start
        !byte $70,$70,$70           ; 3×8 = 24 Blank Scanlines
        !byte $42,$00,$40           ; LMS Mode 2 (GR.0), liest ab $4000
        !byte $02                   ; Mode 2 (2. Zeile = 16 SL Score)
        !byte $4C,$00,$41           ; LMS Mode C (GR.3), liest ab $4100
        ; 32 Mode-C Zeilen × 8 SL = 256 SL Playfield
        !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
        ; ← Hier nach 32 Zeilen ist Schluss
        ; Total: 24 + 16 + 256 = 296 SL — passt in PAL (312) und NTSC (262)
        ; JVB — zurück zum DL-Anfang
        !byte $41
        !word dl_start

; ─── Setup-Code ──────────────────────────────────────────────
start
        ; BASIC + Selftest aus
        lda PORTB
        ora #3
        sta PORTB

        ; DMACTL: $22 = Playfield Standard, kein PMG
        lda #$22
        sta SDMCTL
        sta DMACTL

        ; Farben
        lda #$84            ; Dunkelblau Hintergrund
        sta COLBK
        sta COLBKS
        lda #$C4            ; Hellgrün (COLPF0)
        sta COLPF0
        sta COLPF0S
        lda #$0E            ; Weiss (COLPF1, für Text)
        sta COLPF1
        lda #$00            ; Schwarz (COLPF2)
        sta COLPF2

        ; PRIOR Standard
        lda #0
        sta PRIOR
        sta GPRIOR

        ; DL Pointer
        lda #<dl_start
        sta SDLSTL
        sta DLISTL
        lda #>dl_start
        sta SDLSTL+1
        sta DLISTH

        ; Playfield $4100-$47FF mit $00 fuellen (= COLBK = Hintergrund)
        ldx #0
        lda #$00
pf_fill  sta $4100,x
        inx
        bne pf_fill
pf_f2    sta $4200,x
        inx
        bne pf_f2
pf_f3    sta $4300,x
        inx
        bne pf_f3
pf_f4    sta $4400,x
        inx
        bne pf_f4
pf_f5    sta $4500,x
        inx
        bne pf_f5
pf_f6    sta $4600,x
        inx
        bne pf_f6
pf_f7    sta $4700,x
        inx
        cpx #64
        bne pf_f7

        ; Score-Text bei $4000 — ATASCII → Internal Code Konvertierung
        ; (ATASCII $20-$5F → Internal $00-$3F)
        ldx #0
st_loop  lda score,x
        beq st_done
        sec
        sbc #$20            ; ATASCII minus $20 = Internal Code
        sta $4000,x
        inx
        bne st_loop
st_done

        ; Text in Zeile 2 ($4000+40=$4028)
        ldx #0
sl_loop  lda lives,x
        beq sl_done
        sec
        sbc #$20            ; ATASCII → Internal
        sta $4028,x
        inx
        bne sl_loop
sl_done

loop    jmp loop

score   !text "BREAKOUT MINIMAL TEST",0
lives   !text "PRESS START TO BEGIN",0
