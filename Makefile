ASM				:= nasm
LD				:= ld

OUT_DIR			:= out
SRC_DIR			:= src
BUILD_DIR		:= build
TEST_DIR		:= tests
BIN_DIR			:= bin

SRCS			:= $(wildcard $(SRC_DIR)/*.asm)
OBJS			:= $(patsubst $(SRC_DIR)/%.asm, $(BUILD_DIR)/%.o, $(SRCS))
TARGETS			:= $(patsubst $(SRC_DIR)/%.asm, $(BIN_DIR)/%, $(SRCS))

.PHONY: all clean

all: $(TARGETS) $(TESTS)

$(BIN_DIR)/%: $(BUILD_DIR)/%.o | $(BIN_DIR)
	$(LD) -o $@ $^

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.asm | $(BUILD_DIR)
	$(ASM) -o $@ -f elf64 $^

$(BUILD_DIR):
	mkdir -p $@

$(BIN_DIR):
	mkdir -p $@

clean:
	$(RM) $(OBJS) $(TARGETS) 
