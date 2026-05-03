import sys

# Read the raw assembled binary (output from ACME)
with open('bin/breakout.bin', 'rb') as f:
    data = f.read()

# Find the code: it starts after the $02E0 run-address segment
# ACME outputs the binary from lowest to highest address
# $02E0-$02E1 = 2 bytes (run addr $0700)
# $0700-$xxxx = code

run_addr = data[0] + data[1] * 256
code_start = data[2]  # Actually data continues from $0700...

# Wait, this isn't right. The ACME plain output intermixes segments.
# Let me just build a proper XEX from scratch.

# The ACME binary contains:
# [0:2] = $02E0 segment: word at $0700 (run address)  
# [2:]  = $0700 segment: code

if len(data) > 2:
    code = data[2:]
else:
    code = data

# Build XEX with two segments
xex = b''
# Segment 1: Code at $0700
code_start = 0x0700
code_end = code_start + len(code) - 1
xex += b'\xff\xff'
xex += bytes([code_start & 0xFF, code_start >> 8])
xex += bytes([code_end & 0xFF, code_end >> 8])
xex += code

# Segment 2: Run address at $02E0
run_addr = 0x0700 + 26  # go = dlst + 26 bytes
xex += b'\xff\xff'
xex += b'\xe0\x02\xe1\x02'
xex += bytes([run_addr & 0xFF, run_addr >> 8])

with open('bin/breakout.xex', 'wb') as f:
    f.write(xex)

print(f"XEX written: {len(xex)} bytes")
print(f"Code: ${code_start:04X}-${code_end:04X} ({len(code)} bytes)")
