#!/bin/bash
# Automated test using atari800's monitor (-monitor)
# Reads PMG/GTIA registers to verify setup

XEX="$1"
ROMDIR="/usr/local/share/atari800"

if [ ! -f "$XEX" ]; then
    echo "Usage: $0 <xex_file>"
    exit 1
fi

export ATARI800_ROM_DIR="$ROMDIR"
export DISPLAY=":99"

# Start Xvfb
Xvfb :99 -screen 0 1024x768x16 &>/dev/null &
sleep 1

# Create monitor command file
cat > /tmp/mon_cmds.txt << 'CMDS'
.gtia
.pmg  
.pokey
.antic
x
CMDS

# Run emulator with monitor, pipe commands
timeout 10 atari800 -nobasic -xl -run "$XEX" -monitor < /tmp/mon_cmds.txt 2>/dev/null | tee /tmp/mon_out.txt

# Kill Xvfb
pkill Xvfb 2>/dev/null

echo ""
echo "=== PMG/GTIA Register Dump ==="
grep -i "player\|missile\|pmbase\|colpm\|gractl\|prior\|dmactl\|hpos" /tmp/mon_out.txt | head -30
