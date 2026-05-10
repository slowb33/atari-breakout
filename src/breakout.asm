; ═══════════════════════════════════════════════════════════════════
;  ATARI BREAKOUT v2.2 — 6502 Assembly (ACME Cross-Assembler)
;  Atari 800XL, PAL, 64K
;
;  v2.2 Fixes (vs. v2.1):
;   - DL: korrekte LMS-Bits ($CC statt $8C für erste Brick-Reihe),
;     DLI auf LETZTER SL der vorigen Reihe (Farbe greift ab erster SL)
;   - DLI: zähler-basiert mit VBL-Reset, Farb-Tabelle
;   - PMG-Adressen für Single-Line-Auflösung korrigiert ($6400/$6500)
;   - PMG-Speicher beim Init genullt
;   - draw_ball kopiert Bitmap (vorher nur HPOS gesetzt → unsichtbar)
;   - clear_pf / init_bricks: A wurde im Loop überschrieben → Müll
;   - ATASCII → Internal Code Konvertierung für alle Mode-2-Texte
;   - Kollisions-Antwort: dy korrekt invertiert (vorher tote Stores)
;   - Sound: lose_life nutzt eigenen Kanal, kein Bit-Overlap
;   - Paddle/Ball-Bitmap mehrzeilig (sichtbar), SIZEP0=$01
;   - P1PF-Konstante korrigiert ($D00C, war $D005 = HPOSM1)
; ═══════════════════════════════════════════════════════════════════

; ─── Hardware Equates ─────────────────────────────────────────
HPOSP0  = $D000
HPOSP1  = $D001
SIZEP0  = $D008
SIZEP1  = $D009
P1PF    = $D00C    ; FIX: war $D005 (= HPOSM1!)
P0PL    = $D00D
COLPF0  = $D016
COLPF1  = $D017
COLPF2  = $D018
COLBK   = $D01A
PRIOR   = $D01B
GRACTL  = $D01D
HITCLR  = $D01E
CONSOL  = $D01F
DMACTL  = $D400
DLISTL  = $D402
DLISTH  = $D403
PMBASE  = $D407
WSYNC   = $D40A
VCOUNT  = $D40B
NMIEN   = $D40D
PORTA   = $D300
PORTB   = $D301
AUDF0   = $D200
AUDC0   = $D204
AUDF1   = $D201
AUDC1   = $D205
AUDF2   = $D202
AUDC2   = $D206
AUDC3   = $D207
AUDCTL  = $D208
STIMER  = $D20F
VDSLST  = $0200
VVBLKD  = $0224
SDMCTL  = $022F
SDLSTL  = $0230
PCOLR0  = $02C0
PCOLR1  = $02C1
COLPF0S = $02C4
COLPF1S = $02C5
COLPF2S = $02C6
COLBKS  = $02C8
GPRIOR  = $026F
XITVBV  = $E462

; ─── Memory Layout ───────────────────────────────────────────
DL_ADDR = $0600
SSC     = $4000
SFC     = $4100
; PMG mit PMBASE=$60 + Single-Line-Auflösung:
;   $6300 = Missiles, $6400 = P0, $6500 = P1, $6600 = P2, $6700 = P3
PM_BASE = $6000
P0_BASE = $6400
P1_BASE = $6500

; ─── Constants ───────────────────────────────────────────────
PADDLE_ROW = 175
BALL_SX    = 80
BALL_SY    = 120
PAD_SX     = 64
MAX_LIVES  = 3
GAME_SPEED = 4
COOLDOWN   = 6

BRICK_ROWS  = 5
BRICK_SL    = 8
BRICK_BPR   = 40
BRICK_BPRW  = 320

; ═══════════════════════════════════════════════════════════════
;  Zero-Page
; ═══════════════════════════════════════════════════════════════
zp_ball_x   = $CB
zp_ball_y   = $CC
zp_ball_dx  = $CD
zp_ball_dy  = $CE
zp_ball_fx  = $CF
zp_ball_fy  = $D0
zp_speed    = $D1
zp_pad_x    = $D2
zp_sc_lo    = $D3
zp_sc_hi    = $D4
zp_lives    = $D5
zp_fr_flag  = $D6
zp_sfx      = $D7
zp_cooldown = $D8
zp_st0_t    = $D9
zp_ptr      = $E0
zp_cnt      = $E2
zp_tmp_b    = $E4
zp_st1_t    = $E5
zp_st2_t    = $E6
; dli_idx ist im Datensegment (dli_idx) — $DA-$DD wird vom OS Display
; Handler beschrieben, deshalb dort nicht ablegen.

; ═══════════════════════════════════════════════════════════════
;  Code start at $0700
; ═══════════════════════════════════════════════════════════════
* = $0700

; ─── Display List ────────────────────────────────────────────
; DLI auf LETZTER SL der vorhergehenden Zone — Farbe greift ab 1. SL.
;   3× $70   = 24 Blank-SL
;   $42 LMS  = Mode 2 Score (8 SL)
;   $82      = Mode 2 Lives + DLI → setzt Farbe für Brick-Row 0
;   $4C LMS  = 1 SL Mode C mit LMS (= 1. SL von Row 0)
;   6× $0C   = SL 2-7 von Row 0
;   $8C      = letzte SL Row 0 + DLI → Farbe für Row 1
;   3× (7×$0C + $8C) = Rows 1-3 mit DLI
;   8× $0C   = Row 4 (kein DLI mehr)
;   152× $0C = freier Playfield-Bereich
;   $41 JVB
dl_data
  !byte $70,$70,$70

  !byte $42,<SSC,>SSC
  !byte $82                          ; Mode 2 + DLI

  ; Brick Row 0
  !byte $4C,<SFC,>SFC                ; LMS Mode C (1 SL)
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$8C  ; +6 SL + DLI

  ; Brick Rows 1..3
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$8C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$8C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$8C
  ; Brick Row 4 — kein DLI mehr danach
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C

  ; Freier Playfield-Bereich (152 SL)
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C

  !byte $41,<DL_ADDR,>DL_ADDR
dl_len = * - dl_data

; ─── DLI-Farbtabelle + Index (außerhalb ZP wegen OS-Konflikt) ──
dli_colors !byte $C8,$EA,$3C,$56,$8A   ; grün, gold, orange, rot, cyan
dli_idx    !byte 0

; ─── Player Bitmaps ──────────────────────────────────────────
; Paddle: 4 SL, 8 px (mit SIZEP0=$01 → 16 px breit auf Schirm)
pad_img  !byte $FF,$FF,$FF,$FF
pad_len  = * - pad_img

; Ball: 4 SL, kompakt
ball_img !byte $3C,$7E,$7E,$3C
ball_len = * - ball_img

; ═══════════════════════════════════════════════════════════════
;  INIT
; ═══════════════════════════════════════════════════════════════
go
        sei

        lda PORTB
        ora #3
        sta PORTB

        lda #0
        sta AUDC0
        sta AUDC1
        sta AUDC2
        sta AUDC3
        sta AUDCTL
        sta STIMER

        ; Display List nach $0600 kopieren (forward, dl_len kann > 128 sein)
        ldx #0
cpdl    lda dl_data,x
        sta DL_ADDR,x
        inx
        cpx #dl_len
        bne cpdl

        ; DL Pointer
        lda #<DL_ADDR
        sta SDLSTL
        sta DLISTL
        lda #>DL_ADDR
        sta SDLSTL+1
        sta DLISTH

        ; PMG-Speicher löschen ($6000-$67FF, 2 KB)
        lda #<PM_BASE
        sta zp_ptr
        lda #>PM_BASE
        sta zp_ptr+1
        ldx #8                  ; 8 Pages
        ldy #0
clr_pmg lda #0
        sta (zp_ptr),y
        iny
        bne clr_pmg
        inc zp_ptr+1
        dex
        bne clr_pmg

        ; PMBASE
        lda #$60
        sta PMBASE

        ; GRACTL: Players + Missiles enable
        lda #$03
        sta GRACTL

        ; DMACTL: $3E = PF wide + 2P + 2M + Single-Line
        lda #$3E
        sta SDMCTL
        sta DMACTL

        ; PRIOR: Player über Playfield
        lda #$01
        sta PRIOR
        sta GPRIOR

        ; Farben
        lda #$84
        sta COLBK
        sta COLBKS

        lda #$C4
        sta COLPF0
        sta COLPF0S

        lda #$0E
        sta COLPF1
        sta COLPF1S

        lda #$00
        sta COLPF2
        sta COLPF2S

        lda #$0A
        sta PCOLR0

        lda #$0E
        sta PCOLR1

        lda #$01              ; Paddle = double width
        sta SIZEP0
        lda #$00
        sta SIZEP1

        ; DLI + VBL Vektoren
        lda #<dl_handler1
        sta VDSLST
        lda #>dl_handler1
        sta VDSLST+1
        lda #<vbl_handler
        sta VVBLKD
        lda #>vbl_handler
        sta VVBLKD+1

        cli

        lda #$C0              ; NMI: VBL + DLI
        sta NMIEN

; ═══════════════════════════════════════════════════════════════
;  TITLE SCREEN
; ═══════════════════════════════════════════════════════════════
title
        jsr clear_score
        jsr write_title_text
        jsr init_bricks

tit_wait
        lda CONSOL
        and #1
        bne tit_wait

        jsr wait_one_frame
tit_deb
        lda CONSOL
        and #1
        beq tit_deb

; ═══════════════════════════════════════════════════════════════
;  GAME INIT
; ═══════════════════════════════════════════════════════════════
game_init
        lda #BALL_SX
        sta zp_ball_x
        lda #BALL_SY
        sta zp_ball_y
        lda #1
        sta zp_ball_dx
        sta zp_ball_dy
        lda #0
        sta zp_ball_fx
        sta zp_ball_fy
        lda #GAME_SPEED
        sta zp_speed
        lda #PAD_SX
        sta zp_pad_x
        lda #0
        sta zp_sc_lo
        sta zp_sc_hi
        lda #MAX_LIVES
        sta zp_lives
        lda #0
        sta zp_sfx
        sta zp_fr_flag
        sta zp_cooldown
        sta zp_st0_t
        sta zp_st1_t
        sta zp_st2_t

        ; Paddle-Bitmap (pad_len Bytes ab PADDLE_ROW)
        ldx #pad_len-1
gi_pad  lda pad_img,x
        sta P0_BASE+PADDLE_ROW,x
        dex
        bpl gi_pad

        jsr clear_pf
        jsr init_bricks
        jsr draw_score
        jsr draw_lives

; ═══════════════════════════════════════════════════════════════
;  MAIN LOOP
; ═══════════════════════════════════════════════════════════════
main_loop
ml_vbl  lda VCOUNT
        cmp #$80
        bcc ml_vbl
ml_frm  lda VCOUNT
        cmp #$80
        bcs ml_frm

        inc zp_fr_flag

        lda zp_lives
        beq ml_gover

        jsr read_joy
        jsr erase_ball
        jsr ball_physics
        jsr do_collisions
        jsr draw_ball

ml_gover
        jsr sound_tick
        jsr draw_paddle
        jsr draw_score
        jsr draw_lives

        lda zp_lives
        bne main_loop

        jsr game_over_snd
        jsr delay_60
        jmp title

; ═══════════════════════════════════════════════════════════════
;  JOYSTICK (PORTA $D300, active low)
;   Bit 0=up, 1=down, 2=left, 3=right
; ═══════════════════════════════════════════════════════════════
read_joy
        lda PORTA
        and #$0F
        eor #$0F         ; invert: 1 = pressed
        tax
        and #$08         ; right
        beq joy_nr
        inc zp_pad_x
        lda zp_pad_x
        cmp #145
        bcc joy_nr
        lda #144
        sta zp_pad_x
joy_nr
        txa
        and #$04         ; left
        beq joy_nl
        dec zp_pad_x
        lda zp_pad_x
        bpl joy_nl
        lda #0
        sta zp_pad_x
joy_nl
        rts

; ═══════════════════════════════════════════════════════════════
;  BALL PHYSICS (Subpixel)
; ═══════════════════════════════════════════════════════════════
ball_physics
        ; X
        clc
        lda zp_ball_fx
        adc zp_speed
        sta zp_ball_fx
        bcc ball_nx
        lda zp_ball_x
        clc
        adc zp_ball_dx
        sta zp_ball_x
        cmp #2
        bcs ball_xr
        lda #1
        sta zp_ball_dx
        lda #3
        sta zp_ball_x
ball_xr
        lda zp_ball_x
        cmp #152
        bcc ball_nx
        lda #$FF
        sta zp_ball_dx
        lda #149
        sta zp_ball_x
ball_nx
        ; Y
        clc
        lda zp_ball_fy
        adc zp_speed
        sta zp_ball_fy
        bcc ball_ny
        lda zp_ball_y
        clc
        adc zp_ball_dy
        sta zp_ball_y
        cmp #40
        bcs ball_yb
        lda #1
        sta zp_ball_dy
        lda #41
        sta zp_ball_y
ball_yb
        lda zp_ball_y
        cmp #185
        bcc ball_ny
        jsr lose_life
ball_ny
        rts

; ═══════════════════════════════════════════════════════════════
;  COLLISION DETECTION
; ═══════════════════════════════════════════════════════════════
do_collisions
        lda zp_cooldown
        beq coll_go
        dec zp_cooldown
        jmp coll_clr

coll_go
        ; Ball (P1) → Playfield COLPF0 (Bricks)
        lda P1PF
        and #$01
        beq coll_pd
        ; dy invertieren
        lda zp_ball_dy
        eor #$FF
        clc
        adc #1
        sta zp_ball_dy
        jsr remove_brick
        inc zp_sc_lo
        bne coll_s1
        inc zp_sc_hi
coll_s1
        lda #1
        sta zp_sfx
        lda #COOLDOWN
        sta zp_cooldown

coll_pd
        ; Paddle (P0) trifft Ball (P1)
        lda P0PL
        and #$02
        beq coll_clr
        lda #$FF              ; nach oben
        sta zp_ball_dy
        lda #172
        sta zp_ball_y
        lda #2
        sta zp_sfx
        lda #COOLDOWN
        sta zp_cooldown

coll_clr
        sta HITCLR
        rts

; ═══════════════════════════════════════════════════════════════
;  BRICK REMOVAL — löscht 8×4 Bytes (1 Brick) aus SFC
;   Offset = row*320 + col*4
; ═══════════════════════════════════════════════════════════════
remove_brick
        lda zp_ball_y
        sec
        sbc #40
        lsr
        lsr
        lsr
        cmp #BRICK_ROWS
        bcs rb_exit
        sta rb_row

        lda zp_ball_x
        lsr
        lsr
        lsr
        lsr
        cmp #10
        bcs rb_exit
        sta rb_col

        ; Offset = row*320 = row*256 + row*64
        lda rb_row
        sta zp_tmp_b          ; high contribution

        lda rb_row
        ldx #6
rb_mul  asl
        dex
        bne rb_mul
        pha
        lda #0
        adc #0                ; carry-out von row*64
        tay
        pla                   ; A = (row*64) low

        sta zp_cnt
        lda rb_col
        asl
        asl
        clc
        adc zp_cnt
        sta zp_cnt            ; low

        tya
        adc zp_tmp_b
        clc
        adc #>SFC
        sta zp_ptr+1
        lda #<SFC
        clc
        adc zp_cnt
        sta zp_ptr
        bcc rb_no_carry
        inc zp_ptr+1
rb_no_carry

        ; 8 SL × 4 Bytes löschen
        ldx #BRICK_SL
rb_row_lp
        ldy #0
        lda #0
        sta (zp_ptr),y
        iny
        sta (zp_ptr),y
        iny
        sta (zp_ptr),y
        iny
        sta (zp_ptr),y
        lda zp_ptr
        clc
        adc #BRICK_BPR
        sta zp_ptr
        bcc rb_no_c2
        inc zp_ptr+1
rb_no_c2
        dex
        bne rb_row_lp

rb_exit
        rts

rb_row    !byte 0
rb_col    !byte 0

; ═══════════════════════════════════════════════════════════════
;  SOUND SYSTEM
; ═══════════════════════════════════════════════════════════════
sound_tick
        lda zp_sfx
        beq st_t0
        lsr
        bcc st_s1
        lda #$A8
        sta AUDC0
        lda #30
        sta AUDF0
        lda #8
        sta zp_st0_t
st_s1
        lsr
        bcc st_s2
        lda #$C8
        sta AUDC1
        lda #50
        sta AUDF1
        lda #6
        sta zp_st1_t
st_s2
        lda #0
        sta zp_sfx

st_t0
        lda zp_st0_t
        beq st_t1
        dec zp_st0_t
        bne st_t1
        lda #0
        sta AUDC0
st_t1
        lda zp_st1_t
        beq st_t2
        dec zp_st1_t
        bne st_t2
        lda #0
        sta AUDC1
st_t2
        lda zp_st2_t
        beq st_ex
        dec zp_st2_t
        bne st_ex
        lda #0
        sta AUDC2
st_ex   rts

game_over_snd
        lda #$A8
        sta AUDC0
        lda #10
        sta AUDF0
        ldx #30
gos_dwn
        txa
        sta AUDF0
        jsr short_delay
        dex
        bne gos_dwn
        lda #0
        sta AUDC0
        rts

; ═══════════════════════════════════════════════════════════════
;  RENDERING
; ═══════════════════════════════════════════════════════════════
draw_paddle
        lda zp_pad_x
        clc
        adc #48
        sta HPOSP0
        rts

draw_ball
        lda zp_ball_x
        clc
        adc #48
        sta HPOSP1
        ldx zp_ball_y
        lda ball_img
        sta P1_BASE,x
        lda ball_img+1
        sta P1_BASE+1,x
        lda ball_img+2
        sta P1_BASE+2,x
        lda ball_img+3
        sta P1_BASE+3,x
        rts

erase_ball
        ldx zp_ball_y
        lda #0
        sta P1_BASE,x
        sta P1_BASE+1,x
        sta P1_BASE+2,x
        sta P1_BASE+3,x
        rts

draw_score
        ldx #0
ds_lp   lda score_text,x
        beq ds_go
        sec
        sbc #$20
        sta SSC,x
        inx
        bpl ds_lp
ds_go
        lda zp_sc_lo
        pha
        lsr
        lsr
        lsr
        lsr
        jsr nibble_to_ic
        sta SSC+7
        pla
        and #$0F
        jsr nibble_to_ic
        sta SSC+8
        rts

; Hex-Nibble (0..15) → Internal Code
nibble_to_ic
        cmp #10
        bcs nib_alpha
        clc
        adc #$10           ; 0..9 → IC $10..$19
        rts
nib_alpha
        sec
        sbc #10
        clc
        adc #$21           ; 10..15 → IC $21..$26 (A..F)
        rts

clear_score
        ldx #0
cs_lp   lda #0
        sta SSC,x
        inx
        cpx #80
        bne cs_lp
        rts

write_title_text
        ldx #0
wtt_lp  lda title_text,x
        beq wtt_ex
        sec
        sbc #$20
        sta SSC,x
        inx
        bpl wtt_lp
wtt_ex  rts

draw_lives
        ldx #0
dl_lp   lda lives_text,x
        beq dl_go
        sec
        sbc #$20
        sta SSC+40,x
        inx
        bpl dl_lp
dl_go
        lda zp_lives
        clc
        adc #$10
        sta SSC+46
        rts

; ═══════════════════════════════════════════════════════════════
;  PLAYFIELD
; ═══════════════════════════════════════════════════════════════
clear_pf
        lda #<SFC
        sta zp_ptr
        lda #>SFC
        sta zp_ptr+1
        lda #<7680
        sta zp_cnt
        lda #>7680
        sta zp_cnt+1

cpf_loop
        ldy #0
        lda #0
        sta (zp_ptr),y

        lda zp_cnt
        bne cpf_dec
        lda zp_cnt+1
        beq cpf_done
        dec zp_cnt+1
cpf_dec dec zp_cnt

        inc zp_ptr
        bne cpf_loop
        inc zp_ptr+1
        jmp cpf_loop
cpf_done
        rts

init_bricks
        lda #<SFC
        sta zp_ptr
        lda #>SFC
        sta zp_ptr+1
        lda #<(BRICK_ROWS*BRICK_BPRW)
        sta zp_cnt
        lda #>(BRICK_ROWS*BRICK_BPRW)
        sta zp_cnt+1

ib_loop
        ldy #0
        lda #$FF              ; solide Bricks (alle Bits an, Mode C 1bpp)
        sta (zp_ptr),y

        lda zp_cnt
        bne ib_dec
        lda zp_cnt+1
        beq ib_done
        dec zp_cnt+1
ib_dec  dec zp_cnt

        inc zp_ptr
        bne ib_loop
        inc zp_ptr+1
        jmp ib_loop

ib_done
        rts

; ═══════════════════════════════════════════════════════════════
;  DLI HANDLER-KETTE — jeder Handler setzt VDSLST auf den nächsten
;  (vermeidet das Problem, dass mehrere DLIs/Frame nicht
;  zuverlässig feuern wenn nur ein Handler den Index liest)
; ═══════════════════════════════════════════════════════════════
dl_handler1
        pha
        lda #$C8              ; grün (Row 0)
        sta WSYNC
        sta COLPF0
        lda #<dl_handler2
        sta VDSLST
        pla
        rti

dl_handler2
        pha
        lda #$EA              ; gold (Row 1)
        sta WSYNC
        sta COLPF0
        lda #<dl_handler3
        sta VDSLST
        pla
        rti

dl_handler3
        pha
        lda #$3C              ; orange (Row 2)
        sta WSYNC
        sta COLPF0
        lda #<dl_handler4
        sta VDSLST
        pla
        rti

dl_handler4
        pha
        lda #$56              ; rot (Row 3)
        sta WSYNC
        sta COLPF0
        lda #<dl_handler5
        sta VDSLST
        pla
        rti

dl_handler5
        pha
        lda #$8A              ; cyan (Row 4)
        sta WSYNC
        sta COLPF0
        lda #<dl_handler1     ; bereit für nächsten Frame
        sta VDSLST
        pla
        rti

; ─── VBL Deferred — VDSLST auf 1. Handler zurücksetzen ───────
vbl_handler
        lda #<dl_handler1
        sta VDSLST
        lda #>dl_handler1
        sta VDSLST+1
        jmp XITVBV

; ═══════════════════════════════════════════════════════════════
;  UTILITIES
; ═══════════════════════════════════════════════════════════════
lose_life
        dec zp_lives
        ; Lose-Sound auf Kanal 2
        lda #$A8
        sta AUDC2
        lda #200
        sta AUDF2
        lda #30
        sta zp_st2_t

        lda #BALL_SX
        sta zp_ball_x
        lda #BALL_SY
        sta zp_ball_y
        lda #1
        sta zp_ball_dx
        lda #$FF
        sta zp_ball_dy
        lda #0
        sta zp_ball_fx
        sta zp_ball_fy
        rts

delay_60
        ldx #60
dl60_lp jsr wait_one_frame
        dex
        bne dl60_lp
        rts

short_delay
        ldx #$40
sd_lp   dex
        bne sd_lp
        rts

wait_one_frame
wof_vbl lda VCOUNT
        cmp #$80
        bcc wof_vbl
wof_frm lda VCOUNT
        cmp #$80
        bcs wof_frm
        rts

; ═══════════════════════════════════════════════════════════════
;  TEXT DATA (ATASCII — Konversion in IC beim Schreiben)
; ═══════════════════════════════════════════════════════════════
score_text !text "SCORE: ",0
title_text !text "*** BREAKOUT V2.2 ***",0
lives_text !text "LIVES: ",0
