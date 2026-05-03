from PIL import Image
img = Image.open('/tmp/breakout_test.png')
print(f'Size: {img.size}')

if img.mode != 'RGB':
    img = img.convert('RGB')

w, h = img.size
print(f'Image: {w}x{h}')

# Scan horizontal rows for content
print("\n=== Row scan (every 10 rows) ===")
for y in range(0, h, 10):
    colors = set()
    for x in range(0, w, 8):
        r, g, b = img.getpixel((x, y))
        if r > 30 or g > 30 or b > 30:
            colors.add((r//32*32, g//32*32, b//32*32))
    if len(colors) > 0 and (len(colors) > 1 or list(colors)[0] != (0,0,0)):
        total = sum(1 for x in range(0, w, 2) if img.getpixel((x, y)) != (0,0,0))
        print(f'  Row {y}: {len(colors)} color groups, {total}px lit - {colors}')

# Check for white in PMG area (middle rows)
print("\n=== Checking for white (PMG ball/paddle) ===")
white_positions = []
for y in range(40, h-10, 2):
    for x in range(0, w, 2):
        r, g, b = img.getpixel((x, y))
        if r > 180 and g > 180 and b > 180:
            white_positions.append((x, y))

print(f'White pixels: {len(white_positions)}')
if white_positions:
    xs = [p[0] for p in white_positions]
    ys = [p[1] for p in white_positions]
    print(f'  X range: {min(xs)}-{max(xs)}, Y range: {min(ys)}-{max(ys)}')

# Check for text (bright pixels at very top)
print("\n=== Checking for score text ===")
text_rows = 0
for y in range(0, 30):
    lit = sum(1 for x in range(0, w, 4) if img.getpixel((x, y)) != (0,0,0))
    if lit > 3:
        text_rows += 1
print(f'Rows with content in top 30: {text_rows}/30')
