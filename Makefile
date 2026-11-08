ASM		:= nasm
LD		:= ld
OUT		:= out

SRCS	:= $(shell find *.asm)
OBJS	:= $(SRCS:.asm=.o)
TARGETS	:= $(basename $(SRCS))

.PHONY: all clean

all: $(TARGETS)

$(TARGETS): %: %.o | $(OUT)
	$(LD) -o $@ $^

%.o: %.asm
	$(ASM) -f elf64 $^ -o $@

$(OUT):
	mkdir -p $@

clean:
	$(RM) $(OBJS) $(TARGETS) 
