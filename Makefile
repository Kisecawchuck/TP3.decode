ASM		:= nasm
LD		:= ld
OUT		:= out

SRC		:= $(shell find *.asm)
OBJ		:= $(SRC:.asm=.o)
TARGET	:= $(basename $(SRC))

.PHONY: all clean

all: $(TARGET)

$(TARGET): $(OBJ) | $(OUT)
	$(LD) -o $@ $^

%.o: %.asm
	$(ASM) -f elf64 $^ -o $@

$(OUT):
	mkdir -p $@

clean:
	$(RM) $(OBJ) $(TARGET) 
