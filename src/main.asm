; Atari 800XL Breakout v0.2 - VCOUNT polling (no VBI vectors)
; ACME --cpu 6502

hp0 = $D000 : hp1 = $D001 : grc = $D01D : hic = $D01E
ac0 = $D204 : ac1 = $D205 : ac2 = $D206
af0 = $D200 : af1 = $D201 : af2 = $D202
act = $D208 : poa = $D300 : pmb = $D407 : vc = $D40B
smc = $022F : sdl = $0230 : ck0 = $02C4 : ckb = $02C8
ssc = $4000 : sfc = $4100

bx = $CB : by = $CC : bd = $CD : bv = $CE
fx = $CF : fy = $D0 : sp = $D1 : px = $D2
sl = $D3 : sh = $D4 : lv = $D5 : ff = $D6
sx = $D7 : tp = $D8

        * = $0700
dlst
        !byte $70,$70,$70
        !byte $42,<ssc,>ssc
        !byte $02
        !byte $42,<sfc,>sfc
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $41,<$0600,>$0600

go
        ldx #$FF
        txs
        jsr init_1
        jsr init_2
        jsr init_3
        jsr init_4
        jsr init_5
        jsr init_6

main_0
        lda vc
        cmp #$80
        bcc main_0
        inc $061A

        jsr joy_0
        jsr ball_0
        jsr col_0
        jsr lvl_0
        jsr scr_0
        jsr snd_0

main_1
        lda vc
        cmp #$80
        bcs main_1
        jmp main_0

init_1
        lda #0
        sta ckb
        sta ck0+1
        sta ck0+2
        sta ck0+3
        lda #$C4
        sta ck0
        rts

init_2
        ; Clear score screen
        lda #0
        ldx #0
scc_0   sta ssc,x
        inx
        cpx #80
        bne scc_0

        ldx #0
cp_0    lda dlst,x
        sta $0600,x
        inx
        cpx #26
        bne cp_0
        lda #<$0600
        sta sdl
        lda #>$0600
        sta sdl+1
        lda #$22
        sta smc
        lda #$40
        sta $D40D
        rts

init_3
        lda #$60
        sta pmb
        lda #0
        ldx #0
cl_0    sta $6000,x
        sta $6100,x
        sta $6200,x
        sta $6300,x
        sta $6400,x
        sta $6500,x
        sta $6600,x
        sta $6700,x
        inx
        bne cl_0
        ; DMACTL: Playfield + Players + Missiles + Single-Line (Standard)
        lda #$2E
        sta smc
        lda #3
        sta grc
        lda #0
        sta $D01B
        sta $026F               ; GPRIOR shadow
        lda #$0E
        sta $D012
        sta $02C0               ; PCOLR0 shadow
        lda #$0E
        sta $D013
        sta $02C1               ; PCOLR1 shadow
        rts

init_4
        lda #0
        sta act
        sta ac0
        sta ac1
        sta ac2
        rts

init_5
        lda #100
        sta px
        lda #2
        sta sp
        lda #80
        sta bx
        lda #120
        sta by
        lda #1
        sta bd
        lda #$FF
        sta bv
        lda #0
        sta fx
        sta fy
        sta sx
        lda #3
        sta lv
        lda #0
        sta sl
        sta sh
        jsr brk_0
        jsr scr_0
        rts

init_6
        ; Place paddle image at Y=175 in Player 0 RAM ($62AF)
        ldx #6
pi_0    lda pimg,x
        sta $62AF,x
        dex
        bpl pi_0
        ; Place ball at Y=120 in Player 1 RAM ($6378+4)
        ldx #3
bi_0    lda bimg,x
        sta $6378,x
        dex
        bpl bi_0
        rts

brk_0
        ; Clear entire playfield screen (420 bytes)
        lda #0
        ldx #0
br_cl   sta sfc,x
        sta sfc+$100,x
        inx
        bne br_cl
        ; Clear the remaining bytes (420-256 = 164)
        ldx #0
br_cl2  sta sfc+$100+$A4,x
        inx
        cpx #<164
        bne br_cl2
        ; Draw 5 rows of bricks (solid $FF bars)
        ldx #0
        lda #$FF
br_0    sta sfc,x
        inx
        sta sfc,x
        inx
        cpx #100
        bne br_0
        rts

joy_0
        lda poa
        and #$0F
        eor #$0F
        tax
        txa
        and #1
        beq jy_1
        inc px
        lda px
        cmp #148
        bmi jy_1
        lda #148
        sta px
jy_1    txa
        and #2
        beq jy_2
        dec px
        lda px
        bpl jy_2
        lda #0
        sta px
jy_2    lda px
        clc
        adc #48
        sta hp0
        rts

ball_0
        ; Clear old ball position
        lda by
        tax
        lda #0
        sta $6300,x
        sta $6301,x
        sta $6302,x
        sta $6303,x

        clc
        lda fx
        adc sp
        sta fx
        bcc ba_1
        lda bx
        clc
        adc bd
        sta bx
        cmp #152
        bmi ba_2
        lda #$FF
        sta bd
        lda #150
        sta bx
ba_2    lda bx
        bpl ba_3
        lda #1
        sta bd
        lda #2
        sta bx
ba_3    lda bx
        clc
        adc #48
        sta hp1
ba_1
        clc
        lda fy
        adc sp
        sta fy
        bcc ba_4
        lda by
        clc
        adc bv
        sta by
        cmp #36
        bcs ba_5
        lda #1
        sta bv
        lda #38
        sta by
        jmp ba_4
ba_5    lda by
        cmp #188
        bcc ba_4
        dec lv
        lda lv
        bpl ba_6
        jsr gmo_0
        jmp ba_4
ba_6    lda #80
        sta bx
        lda #120
        sta by
        lda #1
        sta bd
        lda #$FF
        sta bv
ba_4
        ; Write ball at new position
        lda by
        tax
        lda bimg+0
        sta $6300,x
        lda bimg+1
        sta $6301,x
        lda bimg+2
        sta $6302,x
        lda bimg+3
        sta $6303,x
        rts

col_0
        lda $D005
        beq co_1
        lda bv
        eor #$FF
        sta bv
        lda #1
        sta sx
        lda by
        sec
        sbc #48
        lsr
        lsr
        lsr
        cmp #5
        bcs co_1
        tay
        tya
        asl
        asl
        asl
        asl
        sta tp
        tya
        asl
        asl
        clc
        adc tp
        tay
        lda #0
        sta sfc,y
        sta sfc+1,y
        inc sl
        bne co_1
        inc sh
co_1    lda $D00D
        and #2
        beq co_2
        lda bv
        eor #$FF
        sta bv
        lda #$FF
        sta bv
        lda #2
        sta sx
co_2    sta hic
        rts

gmo_0
        lda #0
        sta act
        lda #$0F
        sta ac2
        lda #50
        sta af2
        ldx #$FF
gd_1    dex
        bne gd_1
        ldx #$FF
gd_2    dex
        bne gd_2
        lda #0
        sta ac2
        jsr init_5
        rts

lvl_0
        ldx #0
lv_1    lda sfc,x
        bne lv_2
        inx
        cpx #100
        bne lv_1
        jsr brk_0
        inc sp
        lda #4
        sta sx
lv_2    rts

scr_0
        ldx #0
sc_1    lda #0
        sta ssc,x
        inx
        cpx #40
        bne sc_1
        lda #$53
        sta ssc
        lda #$43
        sta ssc+1
        lda #$4F
        sta ssc+2
        lda #$52
        sta ssc+3
        lda #$45
        sta ssc+4
        lda #$3A
        sta ssc+5
        lda sh
        sta dh_0
        lda sl
        sta dl_0
        ldx #0
        stx df_0
sd_0    ldy #0
ss_0    lda dl_0
        sec
        sbc pl_0,x
        sta dl_0
        lda dh_0
        sbc ph_0,x
        bmi so_0
        sta dh_0
        iny
        bne ss_0
so_0    lda dl_0
        clc
        adc pl_0,x
        sta dl_0
        lda dh_0
        adc ph_0,x
        sta dh_0
        tya
        sta dg_0,x
        inx
        cpx #5
        bne sd_0
        ldx #0
        stx df_0
sw_0    lda dg_0,x
        ldy df_0
        bne sn_0
        cmp #0
        bne sn_1
        cpx #4
        beq sn_1
        lda #$20
        jmp st_0
sn_1    ldy #1
        sty df_0
sn_0    clc
        adc #$30
st_0    ora #$80
        sta ssc+7,x
        inx
        cpx #5
        bne sw_0
        lda #$4C
        sta ssc+20
        lda #$3A
        sta ssc+21
        lda lv
        clc
        adc #$30
        sta ssc+22
        rts

dh_0 !byte 0
dl_0 !byte 0
df_0 !byte 0
dg_0 !byte 0,0,0,0,0
pl_0 !byte 16,232,100,10,1
ph_0 !byte 39,3,0,0,0

snd_0
        lda sx
        beq sn_2
        lsr
        bcc sd_1
        lda #$A8
        sta ac0
        lda #30
        sta af0
sd_1    lsr
        bcc sd_2
        lda #$C8
        sta ac1
        lda #50
        sta af1
sd_2    lsr
        bcc sd_3
        lda #$A8
        sta ac0
        lda #100
        sta af0
        lda #$A8
        sta ac1
        lda #150
        sta af1
sd_3    lda #0
        sta sx
sn_2    rts

pimg !byte $3C,$7E,$7E,$7E,$7E,$7E,$3C
bimg !byte $3C,$7E,$7E,$3C
