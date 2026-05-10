# WIP — Atari Breakout v2.2 Bugfix-Session (10.05.2026)

## Status: pausiert (nicht commited, kein PR offen)

Branch: `claude/naughty-edison-b6e0f4`  
Working tree: dirty — `Makefile`, `src/breakout.asm`, `tools/build_xex.py` modifiziert.  
Build funktioniert: `make` erzeugt `bin/breakout.xex` (~1.4 KB).

## Was schon gefixt ist (verifiziert im Altirra-Emulator)

1. **`tools/build_xex.py`** — liest jetzt die Run-Adresse aus dem `.sym`-File
   (ACME `--symbollist`). Vorher war sie auf `$0723` hardcoded, tatsächliches
   `go` liegt bei `$07D9`. Makefile generiert das `.sym` jetzt mit.
2. **DL-Copy-Loop** — original verwendete `ldx #dl_len-1 ; bpl` rückwärts,
   aber `dl_len = 204 = $CC` hat Bit 7 gesetzt → `bpl` sofort false → es
   wurde **nur 1 Byte** der DL kopiert. Auf forward-loop umgestellt.
   *(Kritischer Bug — die DL war nie korrekt am Schirm.)*
3. **DL-LMS-Bits** — `$8C` → `$CC`/`$4C` für LMS+ModeC korrekt platziert,
   DLI-Bit auf LETZTE SL der vorherigen Reihe.
4. **PMG-Adressen** — `P0_BASE = $6400`, `P1_BASE = $6500` (Single-Line).
5. **PMG-Speicher** wird beim Init genullt.
6. **`clear_pf` / `init_bricks`** — A-Reload pro Iteration (war geclobbert
   vom Counter-Read).
7. **ATASCII → Internal Code** Konvertierung in allen Mode-2-Text-Routinen
   (`sec ; sbc #$20`). **Wichtig:** funktioniert nur für Uppercase + digits
   + punctuation ($20-$5F). Lowercase ('v' etc.) → Garbage. Title deshalb
   in Uppercase: `*** BREAKOUT V2.2 ***`.
8. **`init_bricks`** schreibt `$FF` (solide Bricks in Mode C 1bpp), nicht
   `$55` (gestreift).
9. **`draw_ball`** kopiert das Bitmap (vorher nur HPOSP1).
10. **Kollisions-`dy`-Negation** korrekt mit `eor #$FF / clc / adc #1`.
11. **Sound** — `lose_life` auf eigenem Kanal (kein Bit-Overlap mit Brick/
    Paddle).
12. **`SIZEP0 = $01`** (16-Pixel-Paddle).

## Sichtbarer Status im Emulator (letzter Test)

- Titel-Text "*** BREAKOUT V2.2 ***" wird korrekt angezeigt
- Bricks erscheinen als solider grüner Block

## Was offen ist

### Hauptbug: DLI cyclt keine Farben
Alle 5 Brick-Reihen erscheinen in der **gleichen Farbe** (grün). Es sollten
5 verschiedene Farben (grün/gold/orange/rot/cyan) per DLI gesetzt werden.

**Letzter Stand der DLI-Logik im File** (nicht gebaut/getestet — der Build
wurde abgebrochen):
- Versuch mit Index-basiertem Handler in ZP `$DC` → einfarbig
- Versuch mit Index in absolutem Speicher (`dli_idx !byte 0`) → einfarbig
- Aktuell im File: **Handler-Kette** `dl_handler1..5`, jeder Handler setzt
  `VDSLST` auf den nächsten. `vbl_handler` setzt VDSLST am Frame-Anfang
  zurück auf `dl_handler1`. Diese Variante wurde noch **nicht gebaut**.

**Nächster Schritt zum Resümee:**
```bash
make            # baut bin/breakout.xex
"C:/Users/dirka/scoop/apps/altirra/current/Altirra64.exe" \
  "$(pwd -W)/bin/breakout.xex"
```
Sollte 5 farbige Brick-Reihen zeigen. Falls noch immer einfarbig:
mögliche Ursachen sind (a) `STA NMIRES` ($D40F) am Ende jedes DLI-Handlers
fehlt, (b) das DLI-Bit auf den $8C-Bytes wird vom Emulator anders
interpretiert als gedacht.

### Weitere offene Punkte (noch nicht im Emulator getestet)

- **Lives-Zeile leer** im Title-Screen — `draw_lives` wird erst nach
  `game_init` aufgerufen. Cosmetisch.
- **Titel "v2.2" jetzt "V2.2"** in Uppercase. Wer Lowercase will, müsste
  die ATASCII→IC-Konvertierung um den $60-$7F-Bereich erweitern (Lowercase
  IC = ATASCII − $40, nicht − $20).
- **Game-Loop nach START** wurde noch nicht getestet (Joystick, Ball-
  Physik, Kollisionen, Score, Sound). Theoretisch funktional aber unverifiziert.
- **`dli_colors` und `dli_idx`** sind im Datensegment noch übrig
  (vom Index-Versuch) — werden nicht mehr verwendet, könnten weg.

## Zusätzliche Findings (nicht in Code übertragen)

- `P0PL` ist `$D00C`, nicht `$D00D` (im File noch falsch — original Bug)
- `P1PF` ist `$D005`, nicht `$D00C` (in v2.2 falsch "korrigiert" — bitte
  zurück auf `$D005`)

Diese beiden würde ich beim Wiederaufnehmen als allererstes fixen, da sie
die Kollisions-Logik betreffen.

## Toolchain-Pfade (für nächste Session)

- ACME: `C:/Users/dirka/OneDrive/Portable_Programms/ATARI_800_development/acme0.97win/acme/acme.exe`
- Altirra: `C:/Users/dirka/scoop/apps/altirra/current/Altirra64.exe`
- atari800: `atari800` (Scoop-Shim)
- Build: `make` (im Worktree-Root)

## Permissions / Fewer Prompts

Du hast `/permissions` und `/fewer-permission-prompts` erwähnt — die
Skill `fewer-permission-prompts` analysiert die Session und erzeugt
Allowlist-Einträge für `.claude/settings.json`. Beim nächsten Start
direkt aufrufen, dann fragt der Build (acme/python/Altirra/taskkill)
nicht mehr nach.
