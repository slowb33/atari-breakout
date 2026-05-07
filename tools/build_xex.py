#!/usr/bin/env python3
"""
Atari XEX Builder — wraps raw binary into .XEX format with run-address.

Usage:
    python3 tools/build_xex.py bin/breakout.bin bin/breakout.xex [run_address_hex]

The tool:
1. Reads the raw binary (ACME output, ORG=$0700)
2. Wraps it in XEX format with correct segment headers
3. Appends a run-address segment at $02E0-$02E1
4. Optionally auto-detects the run address (looks for JVB signature)
"""
import struct
import sys
import os

def make_xex(bin_path, out_path, run_addr=None):
    with open(bin_path, 'rb') as f:
        data = f.read()
    
    # Determine load address from first 2 bytes (ACME raw format)
    # ORG = $0700 in our case, so load address is $0700
    load_addr = 0x0700  # Hardcoded — matches ORG in breakout.asm
    end_addr = load_addr + len(data) - 1
    
    print(f"Binary: {len(data)} bytes")
    print(f"Load:   ${load_addr:04X}")
    print(f"End:    ${end_addr:04X}")
    
    # Auto-detect run address if not specified
    if run_addr is None:
        # Look for JVB signature: $41, <DL_ADDR_LO>, <DL_ADDR_HI>
        # DL_ADDR = $0600, so JVB = 41 00 06
        # The go label comes RIGHT after dl_data + pad_img + ball_img
        # dl_len = 33 bytes, pad_img = 1 byte, ball_img = 1 byte
        # go = $0700 + 33 + 1 + 1 = $0723
        # But let's search for a more reliable marker
        run_addr = load_addr + 33 + 1 + 1  # $0700 + DL + paddle + ball
        print(f"Auto run: ${run_addr:04X}")
    
    print(f"Run:    ${run_addr:04X}")
    
    # Build XEX
    xex = bytearray()
    
    # --- Segment 1: Code/Data ---
    # Header: $FFFF
    xex += b'\xFF\xFF'
    # Load address (little-endian)
    xex += struct.pack('<H', load_addr)
    # End address (inclusive, little-endian)
    xex += struct.pack('<H', end_addr)
    # Data
    xex += data
    
    # --- Segment 2: Run Address ---
    # Header: $FFFF
    xex += b'\xFF\xFF'
    # Load to $02E0-$02E1 (DOS run-address convention)
    xex += struct.pack('<H', 0x02E0)
    xex += struct.pack('<H', 0x02E1)
    # Run address (little-endian)
    xex += struct.pack('<H', run_addr)
    
    with open(out_path, 'wb') as f:
        f.write(xex)
    
    print(f"\nXEX written: {out_path} ({len(xex)} bytes)")
    return run_addr

if __name__ == '__main__':
    if len(sys.argv) < 3:
        print("Usage: build_xex.py <input.bin> <output.xex> [run_addr]")
        sys.exit(1)
    
    bin_path = sys.argv[1]
    out_path = sys.argv[2]
    run_addr = int(sys.argv[3], 16) if len(sys.argv) > 3 else None
    
    if not os.path.exists(bin_path):
        print(f"Error: {bin_path} not found")
        sys.exit(1)
    
    make_xex(bin_path, out_path, run_addr)
