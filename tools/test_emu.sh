#!/bin/bash
# Test Breakout in atari800 emulator
XEX="bin/breakout.xex"
ROMDIR="/usr/local/share/atari800"

[ -f "$XEX" ] || { echo "Build first: make"; exit 1; }

export ATARI800_ROM_DIR="$ROMDIR"
echo "=== Testing: $XEX ==="

# Run atari800 in background, capture output, kill after N seconds
timeout 8 atari800 -nobasic -xl -run "$XEX" -turbo -nopatches > /tmp/emu_out.txt 2>&1 &
PID=$!
sleep 3

# Check if it's still running (good sign) and kill it
if kill -0 $PID 2>/dev/null; then
    echo "✅ Game is running! (process alive)"
    kill $PID 2>/dev/null
    wait $PID 2>/dev/null
else
    wait $PID 2>/dev/null
    EXIT=$?
    if [ $EXIT -eq 0 ] || [ $EXIT -eq 124 ]; then
        echo "✅ Game ran and exited normally"
    else
        echo "❌ Game crashed (exit code $EXIT)"
        cat /tmp/emu_out.txt | grep -i "error\|crash\|illegal\|kill\|abort" | head -5
    fi
fi

echo "=== Done ==="