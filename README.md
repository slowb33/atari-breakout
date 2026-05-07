# 🏓 Atari Breakout — 800XL

> **Vollständig in 6502 Assembler geschrieben.** 1.043 Bytes, 60fps, DLI-Farben, Subpixel-Physik.

[![Release](https://img.shields.io/github/v/release/minionhermi/atari-breakout?style=flat-square&logo=github)](https://github.com/minionhermi/atari-breakout/releases)
[![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Code size](https://img.shields.io/github/languages/code-size/minionhermi/atari-breakout?style=flat-square&color=success)](https://github.com/minionhermi/atari-breakout)
[![Build](https://img.shields.io/badge/ACME-6502%20Assembler-orange?style=flat-square)](#build)

---

## 🎮 Features

| Feature | Details |
|---------|---------|
| **Playfield** | ANTIC Mode C — 160×192 Pixel, 4 Farben |
| **Bricks** | 5×10 Raster, jede Reihe mit eigenem DLI-Farbstreifen 🌈 |
| **Paddle** | Player 0 Missile, Single-Line Resolution, 7 Pixel |
| **Ball** | Player 1 Missile, 4 Pixel, Subpixel-Bewegung |
| **Physik** | Fractional X/Y, winkelabhängige Reflexion |
| **Sound** | POKEY 3-Voice — Hit, Paddle, Timer-Fade |🎵|
| **Steuerung** | Joystick 0 (PORTA `$D300`) |
| **Score** | 16-Bit, 3 Leben, Level-Progression |
| **Timing** | VCOUNT-Polling (`$D40B`) — 60 fps, kein VBLANK-Vector nötig |
| **Kollision** | P1PF (Bricks) + P0PL (Paddle), hardware-beschleunigt |

---

## 🚀 Quick Start

### Emulator (atari800)

```bash
# XEX aus dem Release herunterladen
wget https://github.com/minionhermi/atari-breakout/releases/download/v2.0/breakout.xex

# Starten
atari800 -run breakout.xex -nobasic -xl -pal
```

**Tasten:**
- 🕹️ **Joystick 0** — Paddle bewegen
- ▶️ **START** — Spiel starten
- ⏹️ **SYSTEM RESET** — Neustart

### Build aus dem Source

```bash
# Voraussetzungen
sudo apt-get install acme atari800

# Bauen
git clone https://github.com/minionhermi/atari-breakout.git
cd atari-breakout
make clean && make

# Ausführen
atari800 -run bin/breakout.xex -nobasic -xl -pal
```

---

## 📁 Projektstruktur

```
atari-breakout/
├── src/
│   └── breakout.asm      # 1.043 Zeilen ACME 6502 Assembler
├── tools/
│   └── build_xex.py       # XEX-Wrapper mit Run-Address
├── include/
│   └── atari.inc          # Hardware-Konstanten-Referenz
├── bin/                    # Build-Output (gitignored)
│   ├── breakout.bin       # Raw Binary
│   └── breakout.xex       # Atari ausführbar
└── Makefile               # build & clean
```

---

## 🧠 Technische Details

### Speicherlayout

| Adresse | Inhalt |
|---------|--------|
| `$0600` | Display List (ANTIC-DL) |
| `$0700` | Code + Daten (ORG) |
| `$6200` | Paddle Bitmap (Player 0) |
| `$6300` | Ball Bitmap (Player 1) |

### Display List

```
  DMACTL = $3E  (Playfield + 2 Player + 2 Missiles + Single-Line)
  PMBASE = $60  (P/M memory at $6000)
```

26 Mode-C Zeilen (160×192) + 4 Textzeilen (Score/Status) + 12 Blank-Zeilen.

### DLI-Farbverlauf

```
  Reihe 0: COLPF0 = $C4 (grün)
  Reihe 1: COLPF0 = $C6 (gelb)
  Reihe 2: COLPF0 = $46 (orange)
  Reihe 3: COLPF0 = $64 (rot)
  Reihe 4: COLPF0 = $8A (cyan)
```

### Sound

| Ereignis | Kanal | Frequenz | Dauer |
|----------|-------|----------|-------|
| Brick-Hit | CH0 | $40 (sägezahn) | 8 Frames |
| Paddle | CH1 | $80 (sägezahn) | 6 Frames |
| Timer-Decay | CH0-1 | fades über 60 Frames |

---

## 📚 Quellen

Das Spiel basiert auf Wissen aus **118 verarbeiteten Atari-Fachbüchern**:

- [retro-game-mechanics](https://github.com/minionhermi/chibi-atari-tutorials) — Game-Loop, VBLANK, Timing
- atari-graphics — ANTIC Display Lists, PMG, DLI
- atari-sound — POKEY Architektur, 4-Kanal-Sound
- atari-io-os — Joystick, Kollision, OS-Entry-Points
- atari-6502-instruction-set — CPU-Referenz
- De Re Atari, Mapping the Atari, Atari Roots, etc.

---

## 📜 Versionen

| Version | Datum | Änderungen |
|---------|-------|------------|
| **v2.1** | 07.05.2026 | Bugfix: Display-List, Brick-Layout, DLI-Farben, 16-Bit |
| **v2.0** | 07.05.2026 | Komplette Neuschreibung: DLI, Subpixel, POKEY-Sound |
| v0.4.3 | 04.05.2026 | LMS $42/$4C Fix |
| v0.4.2 | 04.05.2026 | Joystick-getauscht |
| v0.4.1 | 04.05.2026 | Joystick-Fix + hellere Farben |
| v0.4 | 04.05.2026 | Display List LMS Fix |
| v0.3.1 | 04.05.2026 | Score-Hintergrund |
| v0.3-alpha | 04.05.2026 | Bricks + Farben + VBLANK |
| v0.2-alpha | 03.05.2026 | Breakout läuft! |
| v0.1-alpha | 03.05.2026 | Erster Build |

---

<p align="center">
  <sub>Built with 💜 and 118 Atari reference books</sub>
  <br>
  <sub>ACME Assembler • atari800 Emulator • Hermes Agent</sub>
</p>
