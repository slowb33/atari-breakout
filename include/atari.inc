; Atari 800XL Hardware-Konstanten
; Quellen: De Re Atari, Mapping the Atari, OS Source Listing

; ===== GTIA/CTIA ($D000-$D01F) =====
HPOSP0  = $D000      ; Hor. Pos. Player 0
HPOSP1  = $D001      ; Hor. Pos. Player 1
HPOSP2  = $D002
HPOSP3  = $D003
HPOSM0  = $D004      ; Hor. Pos. Missile 0
HPOSM1  = $D005
HPOSM2  = $D006
HPOSM3  = $D007
SIZEP0  = $D008      ; Size Player 0
SIZEP1  = $D009
SIZEP2  = $D00A
SIZEP3  = $D00B
SIZEM   = $D00C      ; Size Missiles
GRAFP0  = $D00D      ; Player 0 Shape
GRAFP1  = $D00E
GRAFP2  = $D00F
GRAFP3  = $D010
GRAFM   = $D011      ; Missile Shape
COLPM0  = $D012      ; Player 0 Color
COLPM1  = $D013
COLPM2  = $D014
COLPM3  = $D015
COLPF0  = $D016      ; Playfield 0 Color
COLPF1  = $D017
COLPF2  = $D018
COLPF3  = $D019
COLBK   = $D01A      ; Background
PRIOR   = $D01B      ; Priority + GTIA Mode
VDELAY  = $D01C      ; Vertical Delay
GRACTL  = $D01D      ; Graphics Control
HITCLR  = $D01E      ; Clear Collisions
CONSOL  = $D01F      ; Console Keys

; ===== POKEY ($D200-$D20F) =====
AUDF0   = $D200      ; Freq Channel 0
AUDF1   = $D201
AUDF2   = $D202
AUDF3   = $D203
AUDC0   = $D204      ; Control Channel 0
AUDC1   = $D205
AUDC2   = $D206
AUDC3   = $D207
AUDCTL  = $D208      ; Global Sound Control
RANDOM  = $D20A      ; Random Number
POT0    = $D20B      ; Paddle 0
POT1    = $D20C
POT2    = $D20D
POT3    = $D20E
STIMER  = $D20F      ; Start Timers
KBCODE  = $D20F      ; Keyboard Code
IRQEN   = $D215      ; IRQ Enable
IRQST   = $D216      ; IRQ Status

; ===== PIA ($D300-$D303) =====
PORTA   = $D300      ; Joystick Directions
PORTB   = $D301      ; Memory Mgmt / Cassette

; ===== ANTIC ($D400-$D40F) =====
DMACTL  = $D400      ; DMA Control
CHACTL  = $D401      ; Character Control
DLISTL  = $D402      ; Display List Ptr Low
DLISTH  = $D403      ; Display List Ptr High
HSCROL  = $D404      ; Hor. Fine Scroll
VSCROL  = $D405      ; Vert. Fine Scroll
PMBASE  = $D407      ; P/M Base Page
CHBASE  = $D409      ; Character Set Base
WSYNC   = $D40A      ; Wait H. Sync
VCOUNT  = $D40B      ; Vert. Line Counter
NMIEN   = $D40D      ; NMI Enable
NMIRES  = $D40E      ; NMI Reset
NMIST   = $D40F      ; NMI Status

; ===== OS Shadows ($0200-$02FF) =====
SDMCTL  = $022F      ; DMA Control Shadow
SDLSTL  = $0230      ; Display List Ptr Shadow
GPRIOR  = $026F      ; Priority Shadow
PCOLR0  = $02C0      ; Player 0 Color Shadow
PCOLR1  = $02C1
PCOLR2  = $02C2
PCOLR3  = $02C3
COLOR0  = $02C4      ; Playfield Shadows
COLOR1  = $02C5
COLOR2  = $02C6
COLOR3  = $02C7
COLBK_OS = $02C8     ; Background Shadow
COLOR4  = $02C8      ; Alias
VVBLKI  = $0222      ; VBLANK Immediate Vector
VVBLKD  = $0224      ; VBLANK Deferred Vector

; ===== OS Entry Points =====
CIOV    = $E456      ; Central I/O Entry
SIOV    = $E459      ; Serial I/O Entry
SETVBV  = $E45C      ; Set VBLANK Vector
SYSVBV  = $E465      ; System VBLANK Entry
XITVBV  = $E468      ; Exit VBLANK
WARMSV  = $E47D      ; Warmstart

; ===== Nützliche Konstanten =====
DMACTL_STD   = $22   ; Standard (Playfield on)
DMACTL_PMG   = $2E   ; Playfield + Players + Missiles + Single-Line
GRACTL_ON    = $03   ; Enable Players + Missiles
NMI_VBL      = $40   ; VBLANK NMI enable
NMI_DLI      = $80   ; DLI NMI enable
NMI_ALL      = $C0   ; VBLANK + DLI
HPOS_LEFT    = 48    ; Linker sichtbarer Rand
HPOS_RIGHT   = 208   ; Rechter sichtbarer Rand
HPOS_CENTER  = 128   ; Mitte
SCR_LINES    = 192   ; Sichtbare Scanlines
PADDLE_BITS  = $03   ; DMACTL + PMG paddles
