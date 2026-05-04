; Atari 800XL Breakout v0.8
; RTCLOK frame sync, sound with decay timers, collision cooldown
hp0=$D000:hp1=$D001:grc=$D01D:hic=$D01E
ac0=$D204:ac1=$D205:ac2=$D206:af0=$D200:af1=$D201:af2=$D202
act=$D208:poa=$D300:pmb=$D407:smc=$022F:sdl=$0230
ck0=$02C4:ckb=$02C8:ssc=$4000:sfc=$4100:rtc=$0012

bx=$CB:by=$CC:bd=$CD:bv=$CE:fx=$CF:fy=$D0:sp=$D1:px=$D2
sl=$D3:sh=$D4:lv=$D5:sx=$D7:tp=$D8:co=$D9:st0=$DA:st1=$DB
lt=$06FC              ; Last RTCLOK tick (safe on page 6)

*=$0700
dlst
 !byte $70,$70,$70
 !byte $42,<ssc,>ssc              ; LMS+Mode 2 (Score, ChibiAkumas: $40=LMS)
 !byte $02
 !byte $4C,<sfc,>sfc              ; LMS+Mode C (160px, ChibiAkumas: $40=LMS)
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
 !byte $0C,$0C
 !byte $41,<$0600,>$0600

go ldx#$FF:txs
 jsr i_1:jsr i_2:jsr i_3:jsr i_4:jsr i_5:jsr i_6

ml0 lda $D40B:cmp #$80:bcc ml0     ; Warte auf VBLANK
wt lda $D40B:cmp #$80:bcs wt       ; Warte auf Frame-Start
inc $061A
 ; Sound decay
 ldx st0:beq m1:dex:stx st0:bne m1:lda #$A0:sta ac0
m1 ldx st1:beq m2:dex:stx st1:bne m2:lda #$C0:sta ac1
m2 jsr ball:jsr coll:jsr joy:jsr scr:jsr snd:jsr lvl:jmp ml0

i_1 lda#0:sta ckb:sta ck0+1:sta ck0+2:sta ck0+3
   lda#$C4:sta ck0:rts

i_2 lda#0:ldx#0
sc0 sta ssc,x:inx:cpx#80:bne sc0
   ldx#0
cp0 lda dlst,x:sta $0600,x:inx:cpx#165:bne cp0
   lda#<$0600:sta sdl:lda#>$0600:sta sdl+1
   lda#$22:sta smc:lda#$C0:sta $D40D:rts   ; NMIEN = VBI+DLI ($C0, war $40)

i_3 lda#$60:sta pmb:lda#0:ldx#0
cl0 sta $6000,x:sta $6100,x:sta $6200,x:sta $6300,x
   sta $6400,x:sta $6500,x:sta $6600,x:sta $6700,x
   inx:bne cl0
   lda#$3E:sta smc             ; $3E = PF+Players+Missiles+SingleLine
   lda#3:sta grc
   lda#0:sta $D01B:sta $026F
   lda#$0F:sta $D012:sta $02C0       ; COLPM0 = Weiß (Paddle)
   lda#$0F:sta $D013:sta $02C1       ; COLPM1 = Weiß (Ball)
   lda#$96:sta $D016:sta $02C2       ; COLPF0 = Helles Blau (Reihe 1 + Score)
   lda#$7A:sta $D017:sta $02C3       ; COLPF1 = Gelb (Reihe 2)
   lda#$7C:sta $D018:sta $02C4       ; COLPF2 = Hellblau (Reihe 3)
   lda#$9C:sta $D019:sta $02C5       ; COLPF3 = Blau (Paddle-Kollision?)
   lda#$00:sta $D01A:sta $02C6:rts   ; COLBK = Schwarz

i_4 lda#0:sta act:sta ac0:sta ac1:sta ac2:rts

i_5 lda#100:sta px:lda#1:sta sp    ; Speed = 1 pixel/frame
   lda#80:sta bx:lda#120:sta by
   lda#1:sta bd:lda#$FF:sta bv
   lda#0:sta fx:sta fy:sta sx:sta st0:sta st1:sta co:sta lt
   lda#3:sta lv:lda#0:sta sl:sta sh
   jsr brk0:jsr i_7:jsr scr:rts

i_6 ldx#6:pd0 lda pim,x:sta $64AF,x:dex:bpl pd0   ; Paddle → Player 0
   ldx#3
bl0 lda bim,x:sta $6578,x:dex:bpl bl0:rts           ; Ball → Player 1

; Bricks initialisieren (5 Reihen × 20 Bytes = 100 Bytes Playfield)
i_7 ldx #0
   lda #$55
bw0 sta sfc,x:inx:cpx#20:bne bw0       ; Reihe 0: grün
   lda #$AA
bw1 sta sfc,x:inx:cpx#40:bne bw1       ; Reihe 1: gelb
   lda #$FF
bw2 sta sfc,x:inx:cpx#60:bne bw2       ; Reihe 2: hellblau
   lda #$33
bw3 sta sfc,x:inx:cpx#80:bne bw3       ; Reihe 3: gemischt
   lda #$CC
bw4 sta sfc,x:inx:cpx#100:bne bw4      ; Reihe 4: gemischt
   rts

brk0 lda#0:ldx#0
bc0 sta sfc+$000,x:sta sfc+$100,x:sta sfc+$200,x
   sta sfc+$300,x:sta sfc+$400,x:sta sfc+$500,x
   sta sfc+$600,x:sta sfc+$700,x:sta sfc+$800,x
   sta sfc+$900,x:sta sfc+$A00,x:inx:bne bc0
   ldx#0
bc1 sta sfc+$B00,x:inx:cpx#<224:bne bc1
   ldx#0:lda#$FF
br0 sta sfc+$000,x:sta sfc+$100,x:sta sfc+$200,x:inx:bne br0
   ldx#0
br1 sta sfc+$300,x:inx:cpx#<32:bne br1:rts

joy lda poa:and#$0F:eor#$0F:tax
   txa:and#10:beq j1:inc px:lda px:cmp#148:bmi j1:lda#148:sta px  ; Links/Hoch
j1 txa:and#5:beq j2:dec px:lda px:bpl j2:lda#0:sta px             ; Rechts/Runter
j2 lda px:clc:adc#48:sta hp0:rts

ball; Clear old ball, move, draw new
   lda by:tax:lda#0
   sta $6500,x:sta $6501,x:sta $6502,x:sta $6503,x
   ; Direct pixel movement (no subpixel)
   lda bx:clc:adc bd:sta bx
   cmp#152:bmi xl
   lda#$FF:sta bd:lda#150:sta bx
xl lda bx:bpl xo:lda#1:sta bd:lda#2:sta bx
xo lda bx:clc:adc#48:sta hp1
   lda by:clc:adc bv:sta by
   cmp#40:bcs yb:lda#1:sta bv:lda#42:sta by:jmp yu
yb lda by:cmp#188:bcc yu:dec lv:lda lv:bpl rb
   jsr gmo:jmp yu
rb lda#80:sta bx:lda#120:sta by
   lda#1:sta bd:lda#$FF:sta bv
yu lda by:tax
   lda bim+0:sta $6500,x
   lda bim+1:sta $6501,x
   lda bim+2:sta $6502,x
   lda bim+3:sta $6503,x
by1 rts

coll lda co:beq cg:dec co:jmp ck
cg   lda $D005:beq c1
   lda bv:eor#$FF:sta bv:lda#1:sta sx
   lda by:sec:sbc#40:lsr:lsr:lsr:cmp#5:bcs c1
   tay:tya:asl:asl:asl:asl:sta tp
   tya:asl:asl:clc:adc tp:tay
   lda#0:sta sfc,y:sta sfc+1,y
   lda#3:sta co:inc sl:bne c1:inc sh
c1 lda $D00D:and#2:beq c2
   lda bv:eor#$FF:sta bv:lda#$FF:sta bv:lda#2:sta sx
c2 sta hic:rts
ck sta hic:rts

gmo lda#0:sta act:lda#$0F:sta ac2:lda#50:sta af2
   ldx#$FF:g1 dex:bne g1:ldx#$FF:g2 dex:bne g2
   lda#0:sta ac2:jsr i_5:rts

lvl ldx#0
la lda sfc,x:bne l2:inx:bne la
lb lda sfc+$100,x:bne l2:inx:bne lb
lc lda sfc+$200,x:bne l2:inx:cpx#<288:bne lc
   jsr brk0:inc sp:lda#4:sta sx
l2 rts

snd lda sx:beq ns
   lsr:bcc d1:lda#10:sta st0
   lda#$A8:sta ac0:lda#30:sta af0
d1 lsr:bcc d2:lda#8:sta st1
   lda#$C8:sta ac1:lda#50:sta af1
d2 lsr:bcc d3:lda#15:sta st0:lda#15:sta st1
   lda#$A8:sta ac0:lda#100:sta af0
   lda#$A8:sta ac1:lda#150:sta af1
d3 lda#0:sta sx
ns rts

scr ldx#0:sc1 lda#0:sta ssc,x:inx:cpx#40:bne sc1
   lda#$53:sta ssc:lda#$43:sta ssc+1
   lda#$4F:sta ssc+2:lda#$52:sta ssc+3
   lda#$45:sta ssc+4:lda#$3A:sta ssc+5
   lda sh:sta dh:lda sl:sta dl:ldx#0:stx df
sd ldy#0
ss lda dl:sec:sbc pl,x:sta dl
   lda dh:sbc ph,x:bmi so:sta dh:iny:bne ss
so lda dl:clc:adc pl,x:sta dl
   lda dh:adc ph,x:sta dh:tya:sta dg,x:inx:cpx#5:bne sd
   ldx#0:stx df
sw lda dg,x:ldy df:bne sn:cmp#0:bne sn2:cpx#4:beq sn2
   lda#$20:jmp st
sn2 ldy#1:sty df
sn clc:adc#$30
st ora#$80:sta ssc+7,x:inx:cpx#5:bne sw
   lda#$4C:sta ssc+20:lda#$3A:sta ssc+21
   lda lv:clc:adc#$30:sta ssc+22:rts

dh !byte 0:dl !byte 0:df !byte 0
dg !byte 0,0,0,0,0
pl !byte 16,232,100,10,1
ph !byte 39,3,0,0,0
pim !byte $3C,$7E,$7E,$7E,$7E,$7E,$3C
bim !byte $3C,$7E,$7E,$3C
