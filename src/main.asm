; Atari 800XL Breakout
; ACME --cpu 6502
; Build: acme --cpu 6502 -o bin/breakout.xex src/main.asm

; Hardware constants
hp0 = $D000 : hp1 = $D001
sp0 = $D008 : sp1 = $D009
cp0 = $D012 : cp1 = $D013
cf0 = $D016 : cf1 = $D017 : cf2 = $D018 : cbk = $D01A
pri = $D01B : grc = $D01D : hic = $D01E
ac0 = $D204 : ac1 = $D205 : ac2 = $D206
af0 = $D200 : af1 = $D201 : af2 = $D202
act = $D208
poa = $D300
dma = $D400 : pmb = $D407 : nmi = $D40D

; OS shadows
smc = $022F : sdl = $0230
ck0 = $02C4 : ckb = $02C8

; Memory
ssc = $4000 : sfc = $4100

; ZP
bx = $CB : by = $CC
bd = $CD : bv = $CE
fx = $CF : fy = $D0
sp = $D1 : px = $D2
sl = $D3 : sh = $D4
lv = $D5 : ff = $D6
sx = $D7 : tp = $D8

; ===== Code =====
        * = $0700
dlst
        !byte $70,$70,$70
        !byte $42,<ssc,>ssc
        !byte $02
        !byte $C2,<sfc,>sfc
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $0C,$0C,$0C,$0C,$0C
        !byte $41,<$0600,>$0600   ; JVB to copied DL at $0600
; go starts at the next byte
go_len = * - dlst

go
        ldx #$FF
        txs
        jsr initsys
        jsr initdisp
        jsr initpmg
        jsr initsnd
        jsr initgam
        jsr initimg

        sei
        lda #<vb
        sta $0222
        lda #>vb
        sta $0223
        lda #$C0
        sta nmi
        cli

mainlp
        lda ff
        beq mainlp
        lda #0
        sta ff
        jsr chklvl
        jsr shows
        jsr dosnd
        jmp mainlp

initsys
        lda #0
        sta ckb
        sta ck0
        sta ck0+1
        sta ck0+2
        sta ck0+3
        lda #$34
        sta ck0
        rts

initdisp
        ldx #0
copydl
        lda dlst,x
        sta $0600,x
        inx
        cpx #26
        bne copydl
        lda #<$0600
        sta sdl
        lda #>$0600
        sta sdl+1
        lda #$22
        sta smc
        lda #<dli
        sta $025C
        lda #>dli
        sta $025D
        lda #$C0
        sta nmi
        rts

initpmg
        lda #$60
        sta pmb
        lda #0
        ldx #0
clrpmg
        sta $6000,x
        sta $6100,x
        sta $6200,x
        sta $6300,x
        sta $6400,x
        sta $6500,x
        sta $6600,x
        sta $6700,x
        inx
        bne clrpmg
        lda #$2E
        sta smc
        lda #3
        sta grc
        lda #0
        sta pri
        lda #$0C
        sta cp0
        lda #$0E
        sta cp1
        rts

initsnd
        lda #0
        sta act
        sta ac0
        sta ac1
        sta ac2
        rts

initgam
        lda #100
        sta px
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
        sta ff
        sta sx
        lda #3
        sta lv
        lda #0
        sta sl
        sta sh
        jsr initbrk
        jsr shows
        rts

initbrk
        ldx #0
        lda #$FF
brk1
        ldy #0
brk2
        sta sfc,x
        inx
        sta sfc,x
        inx
        iny
        cpy #10
        bne brk2
        cpx #100
        bne brk1
        rts

initimg
        ldx #0
cpypdl
        lda pimg,x
        sta $6300,x
        inx
        cpx #7
        bne cpypdl
        ldx #0
cpybal
        lda bimg,x
        sta $6400,x
        inx
        cpx #4
        bne cpybal
        rts

; DLI
dli
        pha
        lda $D40B
        cmp #48
        bne dl2
        lda #$34
        sta cf0
        jmp dle
dl2
        cmp #56
        bne dl3
        lda #$58
        sta cf0
        jmp dle
dl3
        cmp #64
        bne dl4
        lda #$7C
        sta cf0
        jmp dle
dl4
        cmp #72
        bne dl5
        lda #$9C
        sta cf0
        jmp dle
dl5
        cmp #80
        bne dle
        lda #$1C
        sta cf0
dle
        pla
        rti

; VBLANK
vb
        sta vba
        stx vbx
        sty vby

        ; Paddle
        lda poa
        and #$0F
        eor #$0F
        tax
        txa
        and #1
        beq vn1
        inc px
        lda px
        cmp #144
        bmi vn1
        lda #144
        sta px
vn1
        txa
        and #2
        beq vn2
        dec px
        lda px
        bpl vn2
        lda #0
        sta px
vn2
        lda px
        clc
        adc #48
        sta hp0

        ; Ball X
        clc
        lda fx
        adc sp
        sta fx
        bcc vbx1
        lda bx
        clc
        adc bd
        sta bx
        cmp #152
        bmi vx1
        lda #$FF
        sta bd
        lda #150
        sta bx
vx1
        lda bx
        bpl vx2
        lda #1
        sta bd
        lda #2
        sta bx
vx2
        lda bx
        clc
        adc #48
        sta hp1
vbx1

        ; Ball Y
        clc
        lda fy
        adc sp
        sta fy
        bcc vby1
        lda by
        clc
        adc bv
        sta by
        cmp #32
        bcs vy1
        lda #1
        sta bv
        lda #33
        sta by
        jmp vy2
vy1
        lda by
        cmp #190
        bcc vy2
        dec lv
        lda lv
        bpl vr1
        jsr gmo
        jmp ve
vr1
        lda #80
        sta bx
        lda #120
        sta by
        lda #1
        sta bd
        lda #$FF
        sta bv
vy2
vby1

        ; Collisions
        lda $D005
        beq vc1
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
        bcs vc1
        tay
        lda bx
        lsr
        lsr
        lsr
        lsr
        asl
        tax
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
        bne vc1
        inc sh
vc1
        lda $D00D
        and #2
        beq vc2
        lda bv
        eor #$FF
        sta bv
        lda #$FF
        sta bv
        lda #2
        sta sx
vc2
        sta hic

ve
        lda #1
        sta ff
        lda vba
        ldx vbx
        ldy vby
        rts                     ; RTS zum OS-NMI-Handler zurück

vba !byte 0
vbx !byte 0
vby !byte 0

gmo
        lda #0
        sta act
        lda #$0F
        sta ac2
        lda #50
        sta af2
        ldx #$FF
gd1
        dex
        bne gd1
        ldx #$FF
gd2
        dex
        bne gd2
        lda #0
        sta ac2
        jsr initgam
        rts

chklvl
        ldx #0
cl1
        lda sfc,x
        bne cl2
        inx
        cpx #100
        bne cl1
        jsr initbrk
        inc sp
        lda #4
        sta sx
cl2
        rts

shows
        ldx #0
sc1
        lda #0
        sta ssc,x
        inx
        cpx #40
        bne sc1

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
        sta dh
        lda sl
        sta dl
        ldx #0
        stx df
sd1
        ldy #0
ss1
        lda dl
        sec
        sbc pl,x
        sta dl
        lda dh
        sbc ph,x
        bmi so1
        sta dh
        iny
        bne ss1
so1
        lda dl
        clc
        adc pl,x
        sta dl
        lda dh
        adc ph,x
        sta dh
        tya
        sta dg,x
        inx
        cpx #5
        bne sd1

        ldx #0
        stx df
sw1
        lda dg,x
        ldy df
        bne sn1
        cmp #0
        bne sn2
        cpx #4
        beq sn2
        lda #$20
        jmp ss2
sn2
        ldy #1
        sty df
sn1
        clc
        adc #$30
ss2
        ora #$80
        sta ssc+7,x
        inx
        cpx #5
        bne sw1

        lda #$4C
        sta ssc+20
        lda #$3A
        sta ssc+21
        lda lv
        clc
        adc #$30
        sta ssc+22
        rts

dh !byte 0
dl !byte 0
df !byte 0
dg !byte 0,0,0,0,0
pl !byte 16, 232, 100, 10, 1
ph !byte 39, 3, 0, 0, 0

dosnd
        lda sx
        beq dns
        lsr
        bcc dc1
        lda #$A8
        sta ac0
        lda #30
        sta af0
dc1
        lsr
        bcc dc2
        lda #$C8
        sta ac1
        lda #50
        sta af1
dc2
        lsr
        bcc dc3
        lda #$A8
        sta ac0
        lda #100
        sta af0
        lda #$A8
        sta ac1
        lda #150
        sta af1
dc3
        lda #0
        sta sx
dns
        rts

pimg
        !byte $3C,$7E,$7E,$7E,$7E,$7E,$3C

bimg
        !byte $3C,$7E,$7E,$3C
