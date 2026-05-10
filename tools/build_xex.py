#!/usr/bin/env python3
"""
Atari XEX Builder — wraps raw binary into .XEX format with run-address.

Usage:
    python3 tools/build_xex.py bin/breakout.bin bin/breakout.xex [run_address_hex]

If no run_address is given, looks for the symbol `go` in the .sym file
sitting next to the .bin (ACME --symbollist output).
"""
import re
import struct
import sys
import os


def find_run_addr(sym_path, symbol='go'):
    """Parse ACME's --symbollist output for a label's address."""
    pattern = re.compile(r'\s*' + re.escape(symbol) + r'\s*=\s*\$([0-9a-fA-F]+)')
    with open(sym_path) as f:
        for line in f:
            m = pattern.match(line)
            if m:
                return int(m.group(1), 16)
    raise ValueError(f"Symbol '{symbol}' not found in {sym_path}")


def make_xex(bin_path, out_path, run_addr=None):
    with open(bin_path, 'rb') as f:
        data = f.read()

    # ORG = $0700 (matches breakout.asm)
    load_addr = 0x0700
    end_addr = load_addr + len(data) - 1

    print(f"Binary: {len(data)} bytes")
    print(f"Load:   ${load_addr:04X}")
    print(f"End:    ${end_addr:04X}")

    if run_addr is None:
        sym_path = os.path.splitext(bin_path)[0] + '.sym'
        if not os.path.exists(sym_path):
            raise SystemExit(
                f"No run address given and no symbol file at {sym_path}. "
                "Pass run address as 3rd arg or generate .sym with "
                "'acme --symbollist <sym_path> ...'"
            )
        run_addr = find_run_addr(sym_path, 'go')
        print(f"Auto run (from {os.path.basename(sym_path)}): ${run_addr:04X}")
    else:
        print(f"Run:    ${run_addr:04X}")

    xex = bytearray()

    # Segment 1: Code/Data
    xex += b'\xFF\xFF'
    xex += struct.pack('<H', load_addr)
    xex += struct.pack('<H', end_addr)
    xex += data

    # Segment 2: Run Address ($02E0-$02E1)
    xex += b'\xFF\xFF'
    xex += struct.pack('<H', 0x02E0)
    xex += struct.pack('<H', 0x02E1)
    xex += struct.pack('<H', run_addr)

    with open(out_path, 'wb') as f:
        f.write(xex)

    print(f"\nXEX written: {out_path} ({len(xex)} bytes)")
    return run_addr


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print("Usage: build_xex.py <input.bin> <output.xex> [run_addr_hex]")
        sys.exit(1)

    bin_path = sys.argv[1]
    out_path = sys.argv[2]
    run_addr = int(sys.argv[3], 16) if len(sys.argv) > 3 else None

    if not os.path.exists(bin_path):
        print(f"Error: {bin_path} not found")
        sys.exit(1)

    make_xex(bin_path, out_path, run_addr)
