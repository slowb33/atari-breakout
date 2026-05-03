# Atari 800XL Breakout - Build System
# Verwendet ACME Cross-Assembler (v0.97+)
# Ziel: Atari XEX (DOS Binary) Format

ASM       = acme
ASMFLAGS  = --cpu 6502
XEX2ATR   = bin/xex2atr
EMU       = atari800

SRC_DIR   = src
INC_DIR   = include
BLD_DIR   = bin

TARGET    = $(BLD_DIR)/breakout.xex
DISK_IMG  = $(BLD_DIR)/breakout.atr

# Alle .asm Quellen
SOURCES   = $(wildcard $(SRC_DIR)/*.asm)
OBJECTS   = $(SOURCES:$(SRC_DIR)/%.asm=$(BLD_DIR)/%.o)

.PHONY: all clean run test

all: $(TARGET)

# Einzeln assembliere
$(BLD_DIR)/%.o: $(SRC_DIR)/%.asm $(INC_DIR)/atari.inc | $(BLD_DIR)
	$(ASM) $(ASMFLAGS) $< -o $@

# Haupt-XEX bauen (linken)
$(TARGET): $(SOURCES) $(INC_DIR)/atari.inc | $(BLD_DIR)
	$(ASM) $(ASMFLAGS) -o $(TARGET) $(SRC_DIR)/main.asm
	@echo "=== Build OK: $(TARGET) ==="
	@ls -la $(TARGET)

# Disketten-Image bauen
atr: $(TARGET) $(XEX2ATR)
	$(XEX2ATR) $(TARGET) $(DISK_IMG)
	@echo "=== Disk-Image: $(DISK_IMG) ==="

# Im Atari800-Emulator testen
run: $(TARGET)
	$(EMU) $(TARGET) 2>/dev/null &

# Aufräumen
clean:
	rm -f $(BLD_DIR)/*.o $(BLD_DIR)/*.xex $(BLD_DIR)/*.atr

$(BLD_DIR):
	mkdir -p $(BLD_DIR)

# Hilfreich
help:
	@echo "Atari Breakout Build System"
	@echo "  make        = baut breakout.xex"
	@echo "  make atr    = baut Disketten-Image"
	@echo "  make run    = startet im Emulator"
	@echo "  make clean  = räumt auf"
	@echo ""
	@echo "Tools:"
	@echo "  acme    = $(shell which acme)"
	@echo "  xa      = $(shell which xa)"
	@echo "  atari800= $(shell which atari800 2>/dev/null || echo 'nicht installiert')"
