#!/usr/bin/env python3
"""Automated testing of Breakout XEX via atari800 emulator.
Captures a screenshot after N frames and analyzes pixel content."""

import subprocess, time, os, sys
from PIL import Image

XEX = "bin/breakout.xex"
FRAMES = 60  # Wait ~1 second
OUTPUT = "/tmp/breakout_test.png"

def capture_screenshot():
    """Run atari800 for FRAMES frames and capture screenshot."""
    env = os.environ.copy()
    env["DISPLAY"] = ":99"
    
    # Start Xvfb
    xvfb = subprocess.Popen(["Xvfb", ":99", "-screen", "0", "1024x768x16"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1)
    
    # Run emulator
    emu = subprocess.Popen(["atari800", "-nobasic", "-xl", "-run", XEX, "-turbo"],
                           env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    
    # Wait
    time.sleep(max(2, FRAMES / 60))
    
    # Capture
    subprocess.run(["import", "-window", "root", OUTPUT],
                   env=env, capture_output=True, timeout=10)
    
    emu.kill()
    xvfb.kill()
    
    if os.path.exists(OUTPUT):
        return OUTPUT
    return None

def analyze_image(path):
    """Analyze screenshot for game elements."""
    img = Image.open(path)
    if img.mode != "RGB":
        img = img.convert("RGB")
    
    w, h = img.size
    results = {}
    
    # Find the Atari display area (non-black content)
    non_black_rows = []
    for y in range(h):
        for x in range(0, w, 10):
            r, g, b = img.getpixel((x, y))
            if r > 10 or g > 10 or b > 10:
                non_black_rows.append(y)
                break
    
    if not non_black_rows:
        return {"error": "No display content found"}
    
    atari_top = min(non_black_rows)
    atari_bot = max(non_black_rows)
    atari_h = atari_bot - atari_top
    results["display_area"] = f"y={atari_top}-{atari_bot} ({atari_h}px)"
    
    # Scan the Atari display area
    green = 0
    white = 0
    brown = 0
    total = 0
    
    for y in range(atari_top, atari_bot, 2):
        for x in range(0, w, 2):
            r, g, b = img.getpixel((x, y))
            if r < 10 and g < 10 and b < 10:
                continue
            total += 1
            if g > 80 and g > r * 1.3 and g > b * 1.3:
                green += 1
            if r > 180 and g > 180 and b > 180:
                white += 1
            if r > 80 and g > 40 and b < 40:
                brown += 1
    
    results["green_pct"] = f"{green/max(total,1)*100:.0f}%" if total > 0 else "0%"
    results["white_pct"] = f"{white/max(total,1)*100:.0f}%" if total > 0 else "0%"
    results["brown_pct"] = f"{brown/max(total,1)*100:.0f}%" if total > 0 else "0%"
    results["total_lit"] = total
    
    # Check for score text (top of display)
    text_rows = 0
    for y in range(atari_top, atari_top + 30):
        lit = sum(1 for x in range(0, w, 4) if sum(img.getpixel((x, y))) > 30)
        if lit > 5:
            text_rows += 1
    results["top_text_rows"] = text_rows
    
    # Check for white objects in lower half (ball/paddle)
    mid_y = atari_top + atari_h // 2
    white_bottom = 0
    for y in range(mid_y, atari_bot, 2):
        for x in range(0, w, 2):
            r, g, b = img.getpixel((x, y))
            if r > 180 and g > 180 and b > 180:
                white_bottom += 1
    results["white_lower"] = white_bottom
    
    # Summary
    if green > 100:
        results["bricks"] = "YES"
    else:
        results["bricks"] = "NO"
    
    if white > 10:
        results["pmg"] = "YES (ball/paddle visible)"
    elif white > 0:
        results["pmg"] = "TRACE"
    else:
        results["pmg"] = "NO"
    
    if text_rows > 3:
        results["score_text"] = "YES"
    else:
        results["score_text"] = "NO"
    
    return results

# Main
if not os.path.exists(XEX):
    print(f"Build first: {XEX} not found")
    sys.exit(1)

print(f"Capturing {XEX}...")
screenshot = capture_screenshot()
if not screenshot:
    print("Failed to capture screenshot")
    sys.exit(1)

print(f"Screenshot: {screenshot}")
results = analyze_image(screenshot)

print("\n=== Test Results ===")
for k, v in results.items():
    print(f"  {k}: {v}")

# Determine if game is running correctly
errors = []
if results.get("bricks") == "NO":
    errors.append("No bricks visible")
if results.get("pmg") == "NO":
    errors.append("No PMG (ball/paddle)")
if results.get("score_text") == "NO":
    errors.append("No score text")

if errors:
    print(f"\n❌ FAILED: {', '.join(errors)}")
    sys.exit(1)
else:
    print("\n✅ PASSED: All elements detected")
    sys.exit(0)
