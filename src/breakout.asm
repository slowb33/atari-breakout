; ═══════════════════════════════════════════════════════════════════
;  ATARI BREAKOUT v2.0 — 6502 Assembly (ACME Cross-Assembler)
;  Atari 800XL, NTSC, 64K
; ═══════════════════════════════════════════════════════════════════

; ─── Hardware Equates ─────────────────────────────────────────
HPOSP0  = $D000
HPOSP1  = $D001
SIZEP0  = $D008
SIZEP1  = $D009
COLPF0  = $D016
COLPF1  = $D017
COLPF2  = $D018
COLPF3  = $D019
COLBK   = $D01A
PRIOR   = $D01B
GRACTL  = $D01D
HITCLR  = $D01E
CONSOL  = $D01F
P1PF    = $D005
P0PL    = $D00D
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
AUDF2   = $D202
AUDC1   = $D205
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
SSC     = $4000
SFC     = $4100
DL_ADDR = $0600
P0_BASE = $6200       ; PMBASE=$60 → base=$60*256=$6000 → +$200 = Player 0
P1_BASE = $6300       ; +$300 = Player 1

; ─── Constants ───────────────────────────────────────────────
PADDLE_ROW = 175
BALL_SX    = 80
BALL_SY    = 120
PAD_SX     = 64
MAX_LIVES  = 3
GAME_SPEED = 4
COOLDOWN   = 4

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

; ═══════════════════════════════════════════════════════════════
;  Code start at $0700
; ═══════════════════════════════════════════════════════════════
* = $0700

; ─── Display List ────────────────────────────────────────────
dl_data
        !byte $70,$70,$70
        !byte $42,<SSC,>SSC
        !byte $02
        !byte $CC,<SFC,>SFC
        ; 24 Mode C lines = 192 scanlines (5 brick + 19 playfield)
        !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C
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

        ; Copy display list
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

        ; DMACTL: $3E
        lda #$3E
        sta SDMCTL
        sta DMACTL

        ; PMBASE
        lda #$60
        sta PMBASE

        ; GRACTL: Players on
        lda #1
        sta GRACTL

        ; PRIOR
        lda #0
        sta PRIOR
        sta GPRIOR

        ; Colors
        lda #$94
        sta COLBK
        sta COLBKS
        lda #$B4
        sta COLPF0
        sta COLPF0S
        lda #$C4
        sta COLPF1
        sta COLPF1S
        lda #$44
        sta COLPF2
        sta COLPF2S
        lda #$8E
        sta PCOLR0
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
        lda CONSOL
        and #1
        bne tit_wait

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

        ; Draw paddle image
        ldx #pad_len-1
gi_pad lda pad_img,x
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
ml_vbl lda VCOUNT
        cmp #$80
        bcc ml_vbl
ml_frm lda VCOUNT
        cmp #$80
        bcs ml_frm

        ; Now in VBLANK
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
        eor #$0F
        tax
        and #1
        beq joy_nr
        inc zp_pad_x
        lda zp_pad_x
        cmp #145
        bmi joy_nr
        lda #144
        sta zp_pad_x
joy_nr
        txa
        and #2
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
        ; X movement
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
        ; Y movement
        clc
        lda zp_ball_fy
        adc zp_speed
        sta zp_ball_fy
        bcc ball_ny
        lda zp_ball_y
        clc
        adc zp_ball_dy
        sta zp_ball_y
        ; Top wall
        cmp #34
        bcs ball_yb
        lda #1
        sta zp_ball_dy
        lda #35
        sta zp_ball_y
ball_yb
        ; Bottom → lose life
        lda zp_ball_y
        cmp #190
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
        ; Ball (P1) → Playfield (bricks)
        lda P1PF
        and #1
        beq coll_pd
        ; Reverse Y
        lda zp_ball_dy
        eor #$FF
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
;  BRICK REMOVAL
; ═══════════════════════════════════════════════════════════════
remove_brick
        ; row = (ball_y - 40) / 8
        lda zp_ball_y
        sec
        sbc #40
        lsr
        lsr
        lsr
        cmp #5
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
        asl               ; col * 2
        sta rb_col

        ; Y = row * 20 + col * 2
        lda rb_row
        asl
        asl               ; *4
        clc
        adc rb_row        ; *5
        asl               ; *10
        asl               ; *20
        clc
        adc rb_col        ; + col*2
        tay

        ; Clear 2 bytes
        lda #0
        sta SFC,y
        iny
        sta SFC,y

rb_exit
        rts

rb_row !byte 0
rb_col !byte 0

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
        ldx #0
        txa
cpf_lp  sta SFC,x
        inx
        bne cpf_lp
cpf_l2  sta SFC+$100,x
        inx
        cpx #164
        bne cpf_l2
        rts

init_bricks
        ; 5 rows × 10 bricks = 100 bytes
        ; Row 0: $FF
        ldx #0
ibr0    lda #$FF
        sta SFC,x
        inx
        cpx #20
        bne ibr0
        ; Row 1: $FF
ibr1    lda #$FF
        sta SFC+20,x
        inx
        cpx #40
        bne ibr1
        ; Row 2: $FF
ibr2    lda #$FF
        sta SFC+40,x
        inx
        cpx #60
        bne ibr2
        ; Row 3: $FF
ibr3    lda #$FF
        sta SFC+60,x
        inx
        cpx #80
        bne ibr3
        ; Row 4: $FF
ibr4    lda #$FF
        sta SFC+80,x
        inx
        cpx #100
        bne ibr4
        rts

; ═══════════════════════════════════════════════════════════════
;  DLI HANDLER
; ═══════════════════════════════════════════════════════════════
dl_handler
        pha
        lda VCOUNT
        cmp #48
        bne dlh2
        lda #$C4              ; Green
        sta COLPF0
        jmp dlh_ex
dlh2    cmp #56
        bne dlh3
        lda #$D8              ; Yellow
        sta COLPF0
        jmp dlh_ex
dlh3    cmp #64
        bne dlh4
        lda #$2C              ; Orange
        sta COLPF0
        jmp dlh_ex
dlh4    cmp #72
        bne dlh5
        lda #$44              ; Red
        sta COLPF0
        jmp dlh_ex
dlh5    cmp #80
        bne dlh_ex
        lda #$B4              ; Cyan
        sta COLPF0
dlh_ex  pla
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
title_text !text "*** BREAKOUT v2.0 ***",0
lives_text !text "LIVES:",0
