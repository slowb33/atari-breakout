# Atari 800XL Breakout v2.0 - Build System
ASM       = acme
ASMFLAGS  = --cpu 6502
SRC       = src/breakout.asm
BLD       = bin
RAW       = $(BLD)/breakout.bin
TARGET    = $(BLD)/breakout.xex

.PHONY: all clean run

all: $(TARGET)

# Step 1: Assemble raw binary
$(RAW): $(SRC) | $(BLD)
	$(ASM) $(ASMFLAGS) -o $(RAW) $(SRC)
	@echo "=== Raw: $$(wc -c < $(RAW)) bytes ==="

# Step 2: Wrap in XEX format
$(TARGET): $(RAW) tools/build_xex.py
	python3 tools/build_xex.py $(RAW) $(TARGET)
	@echo "=== XEX: $$(wc -c < $(TARGET)) bytes ==="
	@ls -la $(TARGET)

$(BLD):
	mkdir -p $(BLD)

clean:
	rm -f $(BLD)/*.bin $(BLD)/*.xex

run: $(TARGET)
	@echo "Install atari800 for emulation: apt-get install atari800"
