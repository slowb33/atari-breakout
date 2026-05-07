; ═══════════════════════════════════════════════════════════════════
;  ATARI BREAKOUT v2.1 — 6502 Assembly (ACME Cross-Assembler)
;  Atari 800XL, PAL, 64K
;  Fix: DL auf 192 Mode-C-Lines, init_bricks 8×40 pro Reihe, DLI
; ═══════════════════════════════════════════════════════════════════

; ─── Hardware Equates ─────────────────────────────────────────
HPOSP0  = $D000
HPOSP1  = $D001
SIZEP0  = $D008
SIZEP1  = $D009
P1PF    = $D005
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
TRIG0   = $D011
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
SDMCTL  = $022F
SDLSTL  = $0230
PCOLR0  = $02C0
PCOLR1  = $02C1
COLPF0S = $02C4
COLPF1S = $02C5
COLPF2S = $02C6
COLBKS  = $02C8
GPRIOR  = $026F

; ─── Memory Layout ───────────────────────────────────────────
DL_ADDR = $0600       ; Display List (~200 Bytes)
SSC     = $4000       ; Score/Status Text (Mode 2)
SFC     = $4100       ; Playfield (Mode C, 192×40=7680 Bytes)
P0_BASE = $6200       ; PMBASE=$60 → base $6000 → +$200 = Player 0
P1_BASE = $6300       ; +$300 = Player 1

; ─── Constants ───────────────────────────────────────────────
PADDLE_ROW = 175
BALL_SX    = 80
BALL_SY    = 120
PAD_SX     = 64
MAX_LIVES  = 3
GAME_SPEED = 4
COOLDOWN   = 4

; ─── Brick Layout ────────────────────────────────────────────
; 5 Rows × 8 Scanlines = 40 Scanlines Bricks
; 1 Scanline = 40 Bytes (160 Pixel, 2 Bit/Pixel)
; 1 Brick Row = 320 Bytes
; 10 Bricks × 16 Pixel = 160 Pixel → 4 Bytes pro Brick
BRICK_ROWS  = 5
BRICK_SL    = 8             ; Scanlines pro Brick-Reihe
BRICK_BPR   = 40            ; Bytes pro Scanline
BRICK_BPRW  = 320           ; Bytes pro Reihe (8×40)
BRICK_BB    = 4             ; Bytes pro Brick (16 Pixel)

; Text offset in Display List
TEXT_LINES = 2              ; 2 Mode-2 Zeilen = 16 Scanlines
BLANK_LINES = 3             ; 3 Blank = 24 Scanlines
TEXT_START_V = BLANK_LINES*8  ; VCOUNT = 24 (Text beginnt)
BRICK_START_V = TEXT_START_V + TEXT_LINES*8  ; VCOUNT = 40 (Bricks)

; ═══════════════════════════════════════════════════════════════
;  Zero-Page Symbols (nur Labels, keine !byte Daten!)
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
zp_st1_t    = $DA
zp_ptr      = $E0    ; 2 Bytes: Zeiger
zp_cnt      = $E2    ; 2 Bytes: 16-Bit-Zähler
zp_tmp_b    = $E4    ; 1 Byte: temporär

; ═══════════════════════════════════════════════════════════════
;  Code start at $0700
; ═══════════════════════════════════════════════════════════════
* = $0700

; ─── Display List ────────────────────────────────────────────
; Bauplan:
;   3× $70   = 24 Blank-Scanlines
;   $42+Addr = LMS Mode 2 (Score-Zeile, 8 SL)
;   $02      = Mode 2 (Lives-Zeile, 8 SL)
;   5× ($8C + 7×$0C) = 5 Brick-Reihen mit DLI (40 SL)
;   152× $0C = Freier Playfield-Bereich (152 SL)
;   $41+Addr = JVB
;
dl_data
  ; 3 Blank = 24 Scanlines
  !byte $70,$70,$70

  ; LMS Mode 2 ($42) → Score-Zeile bei SSC ($4000)
  !byte $42,<SSC,>SSC
  ; Mode 2 → Lives-Zeile (liest ab $4028 weiter)
  !byte $02

  ; 5 Brick-Reihen mit DLI-Farbwechsel
  !byte $8C,<SFC,>SFC       ; DLI + LMS + Mode C → Row 0 Start
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C   ; +7 = 8 SL

  !byte $8C                  ; DLI → Row 1 (liest ab SFC+320 weiter)
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C

  !byte $8C                  ; DLI → Row 2
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C

  !byte $8C                  ; DLI → Row 3
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C

  !byte $8C                  ; DLI → Row 4
  !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C

  ; Freier Playfield-Bereich (ohne DLI)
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

  ; JVB → zurück zum DL-Anfang
  !byte $41,<dl_data,>dl_data
dl_len = * - dl_data

; ─── Player Images ───────────────────────────────────────────
pad_img  !byte %11111110
pad_len  = * - pad_img
ball_img !byte %01111100
ball_len = * - ball_img

; ═══════════════════════════════════════════════════════════════
;  INIT
; ═══════════════════════════════════════════════════════════════
go
        ; BASIC + Selftest disable
        lda PORTB
        ora #3
        sta PORTB

        ; POKEY silence
        lda #0
        sta AUDC0
        sta AUDC1
        sta AUDC2
        sta AUDC3
        sta AUDCTL
        sta STIMER

        ; Copy display list to $0600
        ldx #dl_len-1
cpdl    lda dl_data,x
        sta DL_ADDR,x
        dex
        bpl cpdl

        ; Set DL pointer
        lda #<DL_ADDR
        sta SDLSTL
        sta DLISTL
        lda #>DL_ADDR
        sta SDLSTL+1
        sta DLISTH

        ; DMACTL: $3E → Playfield + 2 Players + 2 Missiles + 1-Line Res
        lda #$3E
        sta SDMCTL
        sta DMACTL

        ; PMBASE
        lda #$60
        sta PMBASE

        ; GRACTL: Players on (1 = Enable, kein 2-Line Res)
        lda #1
        sta GRACTL

        ; PRIOR: Standard (0)
        lda #0
        sta PRIOR
        sta GPRIOR

        ; ─── Colors ───────────────────────────────────────────
        ; COLBK = $84 → dark blue background
        lda #$84
        sta COLBK
        sta COLBKS

        ; COLPF0 = $C4 → grün (wird von DLI pro Reihe geändert)
        lda #$C4
        sta COLPF0
        sta COLPF0S

        ; COLPF1 = $0E → hell/weiss fuer Score-Text (Mode 2)
        lda #$0E
        sta COLPF1
        sta COLPF1S

        ; COLPF2 = $00 → schwarz fuer Text-Hintergrund
        lda #$00
        sta COLPF2
        sta COLPF2S

        ; Player 0 (Paddle) = helloranger/weiss
        lda #$0A
        sta PCOLR0

        ; Player 1 (Ball) = weiss
        lda #$0E
        sta PCOLR1

        ; Player size normal
        lda #0
        sta SIZEP0
        sta SIZEP1

        ; DLI vector
        lda #<dl_handler
        sta VDSLST
        lda #>dl_handler
        sta VDSLST+1

        ; NMI: DLI + VBLANK
        lda #$C0
        sta NMIEN

; ═══════════════════════════════════════════════════════════════
;  TITLE SCREEN
; ═══════════════════════════════════════════════════════════════
title
        jsr clear_score
        jsr write_title_text
        jsr init_bricks

tit_wait
        ; Warte auf START-Taste (CONSOL Bit 0 = 0 → gedrückt)
        lda CONSOL
        and #1
        bne tit_wait

        ; Entprellen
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
        sta zp_sfx
        sta zp_fr_flag
        sta zp_cooldown
        sta zp_st0_t
        sta zp_st1_t

        ; Draw paddle image (1 Byte in Player 0 bei Row 175)
        ldx #pad_len-1
gi_pad  lda pad_img,x
        sta P0_BASE+PADDLE_ROW,x
        dex
        bpl gi_pad

        jsr clear_pf
        jsr init_bricks
        jsr draw_score
        jsr draw_lives
        jsr erase_ball

; ═══════════════════════════════════════════════════════════════
;  MAIN LOOP
; ═══════════════════════════════════════════════════════════════
main_loop
        ; Frame sync via VCOUNT
        ; Warte bis VCOUNT ≥ $80, dann bis < $80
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

ml_gover
        jsr sound_tick
        jsr draw_paddle
        jsr draw_ball
        jsr draw_score
        jsr draw_lives

        lda zp_lives
        bne main_loop

        jsr game_over_snd
        jsr delay_60
        jmp title

; ═══════════════════════════════════════════════════════════════
;  JOYSTICK (PORTA $D300, active low)
; ═══════════════════════════════════════════════════════════════
read_joy
        lda PORTA
        and #$0F
        eor #$0F         ; Invert: 1 = pressed
        tax
        and #1           ; Bit 0 = right
        beq joy_nr
        inc zp_pad_x
        lda zp_pad_x
        cmp #145
        bmi joy_nr
        lda #144
        sta zp_pad_x
joy_nr
        txa
        and #2           ; Bit 1 = left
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
        ; X movement (Subpixel)
        clc
        lda zp_ball_fx
        adc zp_speed
        sta zp_ball_fx
        bcc ball_nx
        lda zp_ball_x
        clc
        adc zp_ball_dx
        sta zp_ball_x
        ; Left wall
        cmp #2
        bcs ball_xr
        lda #1
        sta zp_ball_dx
        lda #3
        sta zp_ball_x
ball_xr
        ; Right wall
        lda zp_ball_x
        cmp #152
        bmi ball_nx
        lda #$FF
        sta zp_ball_dx
        lda #149
        sta zp_ball_x
ball_nx
        ; Y movement (Subpixel)
        clc
        lda zp_ball_fy
        adc zp_speed
        sta zp_ball_fy
        bcc ball_ny
        lda zp_ball_y
        clc
        adc zp_ball_dy
        sta zp_ball_y
        ; Top wall (oberhalb der Bricks = VCOUNT 24-39, also ball_y < 40)
        cmp #40
        bcs ball_yb
        lda #1
        sta zp_ball_dy
        lda #41
        sta zp_ball_y
ball_yb
        ; Bottom → lose life (ball_y > PADDLE_ROW+8)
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
        ; Ball (P1) → Playfield (Bricks)
        ; P1PF Bit 0 = Ball berührt COLPF0 (=unsere Bricks mit $55)
        lda P1PF
        and #1
        beq coll_pd
        ; Reverse Y → Ball prallt ab
        lda #$FF
        sta zp_ball_dy
        lda #1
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
        ; Paddle (P0) → Ball (P1)
        ; P0PL Bit 1 = Player 0 berührt Player 1
        lda P0PL
        and #2
        beq coll_clr
        lda #$FF
        sta zp_ball_dy
        lda #1
        sta zp_ball_dy
        lda #172
        sta zp_ball_y
        lda #2
        sta zp_sfx

coll_clr
        sta HITCLR
        rts

; ═══════════════════════════════════════════════════════════════
;  BRICK REMOVAL — löscht 4 Bytes (1 Brick) aus SFC
; ═══════════════════════════════════════════════════════════════
; Brick-Layout:
;   Row 0: SFC[0..319]     = 8 SL × 40 B = 320 B
;   Row 1: SFC[320..639]   = 8 SL × 40 B = 320 B
;   Row 2: SFC[640..959]
;   Row 3: SFC[960..1279]
;   Row 4: SFC[1280..1599]
;
;   Col 0: Bytes 0..3  (Pixel 0-15)
;   Col 1: Bytes 4..7  (Pixel 16-31)
;   ...
;   Col 9: Bytes 36..39 (Pixel 144-159)
;
;   Offset = row * 320 + col * 4
; ═══════════════════════════════════════════════════════════════
remove_brick
        ; row = (ball_y - 40) / 8
        lda zp_ball_y
        sec
        sbc #40
        lsr
        lsr
        lsr
        cmp #BRICK_ROWS
        bcs rb_exit
        sta rb_row

        ; col = ball_x / 16
        lda zp_ball_x
        lsr
        lsr
        lsr
        lsr
        cmp #10
        bcs rb_exit
        sta rb_col

        ; Offset = row * 320 + col * 4
        ; row * 320 = row * 256 + row * 64
        ; High-Teil: row (von row*256)
        lda rb_row
        sta zp_tmp_b          ; High-Byte = row

        ; Low-Teil: row * 64
        lda rb_row
        ldx #6
rb_mul  asl
        dex
        bne rb_mul
        ; A = (row*64) & $FF, C = carry
        pha                   ; Low-Byte sichern
        lda #0
        adc #0                ; High-Byte von row*64 (0 oder 1)
        tay
        pla                   ; Low-Byte zurück

        ; + col * 4
        pha
        lda rb_col
        asl                   ; *2
        asl                   ; *4
        sta zp_cnt            ; col*4 (0-36)
        pla
        clc
        adc zp_cnt
        sta zp_cnt            ; Low-Byte Resultat

        ; High-Byte: row*256 + row*64 + carry from addition
        tya
        adc zp_tmp_b
        tay                   ; Y = High-Byte des Offsets

        ; Sta SFC,Y (direct page) — nutze X als Zählregister
        ; Da Y = High-Teil, müssen wir anders indizieren
        ; SFC + offset = $4100 + (Y*256 + ZP_CNT)
        ; = $4100 + Y*256 + ZP_CNT
        ; Store via: sta $4100 + Y*256 + ZP_CNT
        ; → Nutze SFC,y mit Offset in der Adresse
        
        ; Einfacher: lösche über 16-Bit-Pointer
        lda #<SFC
        sta zp_ptr
        lda #>SFC
        sta zp_ptr+1
        
        ; Offset addieren
        tya
        clc
        adc zp_ptr+1
        sta zp_ptr+1
        
        ; ZP_CNT enthält Low-Byte des Offsets
        ldy zp_cnt

        ; Clear 4 Bytes (Brick = 16 Pixel = 4 Mode-C-Bytes)
        lda #0
        sta (zp_ptr),y
        iny
        sta (zp_ptr),y
        iny
        sta (zp_ptr),y
        iny
        sta (zp_ptr),y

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
        ; Brick hit
        lda #$A8
        sta AUDC0
        lda #30
        sta AUDF0
        lda #8
        sta zp_st0_t
st_s1
        lsr
        bcc st_s2
        ; Paddle hit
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
        lda #$A0
        sta AUDC0
st_t1
        lda zp_st1_t
        beq st_ex
        dec zp_st1_t
        bne st_ex
        lda #$C0
        sta AUDC1
st_ex rts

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
        ; Paddle X = zp_pad_x + Offset für sichtbaren Bereich
        lda zp_pad_x
        clc
        adc #48
        sta HPOSP0
        rts

draw_ball
        ; Ball X positionieren
        lda zp_ball_x
        clc
        adc #48
        sta HPOSP1
        rts

erase_ball
        ; Ball Bitmap löschen (4 Bytes bei Y-Position)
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
        jsr hex_to_ascii
        sta SSC+7
        pla
        and #$0F
        jsr hex_to_ascii
        sta SSC+8
        rts

hex_to_ascii
        clc
        adc #$30
        cmp #$3A
        bmi hta_ok
        adc #6
hta_ok  rts

clear_score
        ; SSC ($4000) = 80 Bytes löschen (2 Zeilen Mode 2)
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
        sta SSC,x
        inx
        bpl wtt_lp
wtt_ex  rts

draw_lives
        ldx #0
dl_lp   lda lives_text,x
        beq dl_go
        sta SSC+40,x
        inx
        bpl dl_lp
dl_go
        lda zp_lives
        clc
        adc #$30
        sta SSC+46
        rts

; ═══════════════════════════════════════════════════════════════
;  PLAYFIELD
; ═══════════════════════════════════════════════════════════════
clear_pf
        ; Lösche Playfield: SFC ($4100) = 7680 Bytes (192×40)
        lda #<SFC
        sta zp_ptr
        lda #>SFC
        sta zp_ptr+1

        lda #<7680
        sta zp_cnt
        lda #>7680
        sta zp_cnt+1

        ldy #0
        lda #0
cpf_loop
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
        ; 5 Brick-Reihen, jede = 8 SL × 40 B = 320 Bytes
        ; Fülle mit $55 → alle 4 Pixel = COLPF0 (01 binär)
        ; 5 × 320 = 1600 Bytes
        ;
        ; Nutze 16-Bit-Pointer für >255 Bytes

        ; Pointer = SFC
        lda #<SFC
        sta zp_ptr
        lda #>SFC
        sta zp_ptr+1

        ; Counter = 1600
        lda #<(5*320)
        sta zp_cnt
        lda #>(5*320)
        sta zp_cnt+1

        ldy #0
        lda #$55

ib_loop
        sta (zp_ptr),y

        ; 16-Bit-Counter dekrementieren
        lda zp_cnt
        bne ib_dec
        lda zp_cnt+1
        beq ib_done       ; High+Low beide 0 → fertig
        dec zp_cnt+1
ib_dec  dec zp_cnt

        ; Pointer erhöhen
        inc zp_ptr
        bne ib_loop
        inc zp_ptr+1
        jmp ib_loop

ib_done
        rts

; ═══════════════════════════════════════════════════════════════
;  DLI HANDLER — 5 Brick-Farben via VCOUNT
; ═══════════════════════════════════════════════════════════════
; DLI feuert während der letzten Scanline jedes Brick-Blocks:
;   VCOUNT 39 → Row 0 DLI (letzte Text-SL) → setze grün
;   VCOUNT 47 → Row 1 DLI (letzte SL Row 0) → setze gelb
;   VCOUNT 55 → Row 2 DLI → orange
;   VCOUNT 63 → Row 3 DLI → rot
;   VCOUNT 71 → Row 4 DLI → cyan
;
; Erste $8C feuert bei VCOUNT 39 → Farbe für Row 0 (VCOUNT 40-47)
; Zweite $8C feuert bei VCOUNT 47 → Farbe für Row 1 (VCOUNT 48-55)
; usw.
; ═══════════════════════════════════════════════════════════════
dl_handler
        pha
        lda VCOUNT
        cmp #39           ; Row 0 DLI
        bne dh2
        lda #$C4          ; Grün
        sta COLPF0
        jmp dh_ex
dh2     cmp #47           ; Row 1 DLI
        bne dh3
        lda #$D8          ; Gelb
        sta COLPF0
        jmp dh_ex
dh3     cmp #55           ; Row 2 DLI
        bne dh4
        lda #$2C          ; Orange
        sta COLPF0
        jmp dh_ex
dh4     cmp #63           ; Row 3 DLI
        bne dh5
        lda #$44          ; Rot
        sta COLPF0
        jmp dh_ex
dh5     cmp #71           ; Row 4 DLI
        bne dh_ex
        lda #$8A          ; Cyan
        sta COLPF0
dh_ex   pla
        rti

; ═══════════════════════════════════════════════════════════════
;  UTILITIES
; ═══════════════════════════════════════════════════════════════
lose_life
        dec zp_lives
        lda #3
        sta zp_sfx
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
;  TEXT DATA
; ═══════════════════════════════════════════════════════════════
score_text !text "SCORE:",0
title_text !text "*** BREAKOUT v2.1 ***",0
lives_text !text "LIVES:",0
