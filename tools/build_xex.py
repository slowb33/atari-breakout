import sys

# Read ACME raw binary (starts at $0700, display list + code)
with open('bin/breakout.bin', 'rb') as f:
    code = f.read()

code_start = 0x0700
code_end = code_start + len(code) - 1

# Build XEX with two segments
xex = b''
# Segment 1: Code at $0700
xex += b'\xff\xff'
xex += bytes([code_start & 0xFF, code_start >> 8])
xex += bytes([code_end & 0xFF, code_end >> 8])
xex += code

# Segment 2: Run address at $02E0
# Find entry point: JVB $41,<$0600,>$0600 followed by go (LDX #$FF = $A2 $FF)
jvb_sig = bytes([0x41, 0x00, 0x06, 0xA2, 0xFF])
pos = code.find(jvb_sig)
if pos >= 0:
    run_addr = code_start + pos + 3  # Skip $41 $00 $06 = JVB opcode + address
    print(f"Auto-detected entry: ${run_addr:04X}")
else:
    # Fallback: 33 bytes of display list data
    run_addr = code_start + 33
    print(f"Using fallback entry: ${run_addr:04X}")

xex += b'\xff\xff'
xex += b'\xe0\x02\xe1\x02'
xex += bytes([run_addr & 0xFF, run_addr >> 8])

with open('bin/breakout.xex', 'wb') as f:
    f.write(xex)

print(f"XEX written: {len(xex)} bytes")
print(f"Code: ${code_start:04X}-${code_end:04X} ({len(code)} bytes)")
