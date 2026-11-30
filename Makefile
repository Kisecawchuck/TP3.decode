ASM				:= nasm
LD				:= ld

IN_DIR			:= in
OUT_DIR			:= out
EXP_DIR			:= esperado
SRC_DIR			:= src
BUILD_DIR		:= build
TEST_DIR		:= tests
BIN_DIR			:= bin

SRCS			:= $(wildcard $(SRC_DIR)/*.asm)
TESTS			:= $(wildcard $(IN_DIR)/*.txt)
OBJS			:= $(patsubst $(SRC_DIR)/%.asm, $(BUILD_DIR)/%.o, $(SRCS))
TARGETS			:= $(patsubst $(SRC_DIR)/%.asm, $(BIN_DIR)/%, $(SRCS))
SAIDAS			:= $(TESTS:$(IN_DIR)/%.txt=teste-%)

.PHONY: all test clean

all: $(TARGETS)

test: $(SAIDAS)

$(BIN_DIR)/%: $(BUILD_DIR)/%.o | $(BIN_DIR)
	$(LD) -o $@ $^

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.asm | $(BUILD_DIR)
	$(ASM) -o $@ -f elf64 $^

$(SAIDAS): teste-%: $(IN_DIR)/%.txt $(EXP_DIR)/%_saida.txt $(BIN_DIR)/tarefa3-Grupo17 | $(OUT_DIR)
	$(RM) $(OUT_DIR)/$*.out
	printf '%s\n%s\n' '$<' '$(OUT_DIR)/$*.out' | $(BIN_DIR)/tarefa3-Grupo17 > /dev/null
	diff -u $(EXP_DIR)/$*_saida.txt $(OUT_DIR)/$*.out

$(BUILD_DIR):
	mkdir -p $@

$(BIN_DIR):
	mkdir -p $@

$(OUT_DIR):
	mkdir -p $@

clean:
	rm -rf $(OBJS) $(TARGETS) $(OUT_DIR) $(BUILD_DIR) $(BIN_DIR)
