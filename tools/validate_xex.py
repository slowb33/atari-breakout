"""Validate Atari XEX binary structure and disassemble entry point"""
import sys

with open('bin/breakout.xex', 'rb') as f:
    data = f.read()

print(f"File size: {len(data)} bytes")
pos = 0
segments = []

while pos < len(data):
    if data[pos:pos+2] != b'\xff\xff':
        print(f"ERROR: No FFFF header at offset {pos}")
        sys.exit(1)
    
    start = data[pos+2] + data[pos+3]*256
    end = data[pos+4] + data[pos+5]*256
    size = end - start + 1
    payload = data[pos+6:pos+6+size]
    
    segments.append({'start': start, 'end': end, 'size': size, 'data': payload})
    print(f"  Segment: ${start:04X}-${end:04X} ({size} bytes)")
    
    if start == 0x02E0:
        run_addr = payload[0] + payload[1]*256
        print(f"  -> Run address: ${run_addr:04X}")
    
    pos += 6 + size

print(f"\nTotal segments: {len(segments)}")
print(f"File OK: {len(segments)} segments, valid FFFF headers")

# Find code segment and show entry
code_seg = [s for s in segments if s['start'] >= 0x0700]
if code_seg:
    cs = code_seg[0]
    run_addr = [s for s in segments if s['start'] == 0x02E0]
    if run_addr:
        addr = run_addr[0]['data'][0] + run_addr[0]['data'][1]*256
        offset = addr - cs['start']
        if 0 <= offset < len(cs['data']):
            # Show first 16 bytes of code at entry point
            entry_bytes = cs['data'][offset:offset+16]
            print(f"\nEntry point ${addr:04X} (offset {offset}):")
            print(f"  Bytes: {' '.join(f'{b:02X}' for b in entry_bytes)}")
            
            # Quick 6502 decode of first few instructions
            instrs = {
                0xA2: 'LDX #', 0xA0: 'LDY #', 0xA9: 'LDA #',
                0x9A: 'TXS', 0x20: 'JSR', 0x4C: 'JMP',
                0x85: 'STA ZP', 0x86: 'STX ZP', 0x84: 'STY ZP',
                0xA5: 'LDA ZP', 0xA6: 'LDX ZP', 0xA4: 'LDY ZP',
                0xE8: 'INX', 0xCA: 'DEX', 0xC8: 'INY', 0x88: 'DEY',
                0x60: 'RTS', 0x38: 'SEC', 0x18: 'CLC',
                0x78: 'SEI', 0x58: 'CLI', 0xEA: 'NOP',
                0xD0: 'BNE', 0xF0: 'BEQ', 0xB0: 'BCS', 0x90: 'BCC',
                0x30: 'BMI', 0x10: 'BPL', 0x4D: 'EOR abs',
                0x0D: 'ORA abs', 0x2D: 'AND abs',
                0x4A: 'LSR A', 0x0A: 'ASL A',
            }
            i = 0
            while i < min(len(entry_bytes), 16):
                b = entry_bytes[i]
                if b in instrs:
                    name = instrs[b]
                    if name.endswith('#'):
                        # Immediate - next byte is value
                        val = entry_bytes[i+1] if i+1 < len(entry_bytes) else 0
                        print(f"    ${addr+offset+i:04X}: {name}${val:02X}")
                        i += 2
                    elif name == 'JSR' or name == 'JMP':
                        addr_j = entry_bytes[i+1] + entry_bytes[i+2]*256 if i+2 < len(entry_bytes) else 0
                        print(f"    ${addr+offset+i:04X}: {name}${addr_j:04X}")
                        i += 3
                    else:
                        print(f"    ${addr+offset+i:04X}: {name}")
                        i += 1
                elif b == 0x02:
                    print(f"    ${addr+offset+i:04X}: ** KIL **")
                    i += 1
                else:
                    i += 1

print("\n=== Ready for Emulator ===")
print("Download: https://github.com/minionhermi/atari-breakout/releases/tag/v0.1-alpha")
print("Online: https://jsa8e.anides.de/ (drag breakout.xex onto 'Load Disk')")
print("Altirra: File -> Open -> breakout.xex")
