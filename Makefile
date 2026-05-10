# Atari 800XL Breakout v2.2 - Build System
ASM       = acme
ASMFLAGS  = --cpu 6502
SRC       = src/breakout.asm
BLD       = bin
RAW       = $(BLD)/breakout.bin
SYM       = $(BLD)/breakout.sym
TARGET    = $(BLD)/breakout.xex

.PHONY: all clean run

all: $(TARGET)

# Step 1: Assemble raw binary + symbol list (so build_xex.py can find `go`)
$(RAW): $(SRC) | $(BLD)
	$(ASM) $(ASMFLAGS) --symbollist $(SYM) -o $(RAW) $(SRC)
	@echo "=== Raw: $$(wc -c < $(RAW)) bytes ==="

# Step 2: Wrap in XEX format (run address auto-detected from .sym)
$(TARGET): $(RAW) tools/build_xex.py
	python3 tools/build_xex.py $(RAW) $(TARGET)
	@echo "=== XEX: $$(wc -c < $(TARGET)) bytes ==="
	@ls -la $(TARGET)

$(BLD):
	mkdir -p $(BLD)

clean:
	rm -f $(BLD)/*.bin $(BLD)/*.xex $(BLD)/*.sym $(BLD)/*.lst

run: $(TARGET)
	atari800 -run $(TARGET) -nobasic -xl -pal
