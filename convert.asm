;Pega 4 bits e converte para hexadecimal

section .data
  new_line db 10
  ;var dw 0xC3A9
  ;var dd 'é'
  ;var dd '₹'
  ;var dd '€'
  var dd '😂' ; 0x0001F602
  ;var dd '😀'
  ;var dd '💩'
  ;var dd '中'
  ;var dd '✓'
  ;var db 'H'

section .bss
  baixa resb 1
  alta  resb 2

  unicode_buffer resb 4
  word_buffer resw 6

section .text
  global _start
  
_start:

  mov eax, [rel word_buffer]
  xor [rel word_buffer], eax

  mov bh, 0xF0
  mov eax, [rel var]; movi o primeiro byte de var para a parte alta de ax
  and bh, al
  cmp bh, 0xE0
  jz three_bytes

  mov bh, 0xF8
  mov eax, [rel var]
  and bh, al
  cmp bh, 0xF0
  jz four_bytes

  mov bl, [rel var]
  and bl,0xE0
  cmp bl, 0xC0
  jz two_bytes

  mov bh, 0xC0  ; move a mascara 11000000b para bh
  and bh, [rel var] ; zera todos os bytes do primeiro byte de var em bh, exceto seus dois bits mais significativos
  cmp bh, 0x80 ; verifica se os dois bits mais significativos de bh são 10
  jz one_byte ; caso sejam, significa que nosso caractere é representado por apenas 1 byte em utf-8
  
one_byte:

  mov al, [rel var]
  mov bh, 01111111b
  and al, bh
  mov byte [rel unicode_buffer + 3], al
  jmp init_loop

two_bytes:
  
  mov ax, [rel var] ; move var para ax
  mov bl, 00111111b ; move a mascara 001111111b  para bl
  and al, bl ; retira 110 do inicio do primeiro bit
  mov bh, al ; move a parte alta do caracter para bl
  shr bh, 2   ; remove os dois bits menos significativos de bh e shifta
  mov byte [rel unicode_buffer + 1], bh ; salva a parte do primeiro byte em buffer1
  shl al, 6 ; move os dois bits finais de ah para os dois bits mais significativos

  mov dl, 00111111b ; move 00111111b para dl
  and ah, dl ; retira os dois bits mais significativos de ah
  
  or ah, al ; une o byte 1 com o byte 2 respeitando a delimtacao de continuacao da utf-8
  mov byte [rel unicode_buffer + 2], ah
  jmp init_loop

three_bytes:

  mov eax, [rel var] ; mova var para eax
  shl al, 4 ; remove 1110 do bit menos significativo e shifta ele 4 bits
  
  mov dl, 00111111b ; mova a mascara 00111111b para dl
  and ah, dl ; retiro 10 dos dois bits mais significativos de ah (onde o sgundo byte do nosso utf-8 está salvo)

  mov bl, ah ; mova ah para bl
  shr bl, 2 ; shifta bl dois bits para a direita (descartando-os)
  or al, bl ; une o byte al com o byte bl (parte significativa do primeiro byte com a parte significativa do segundo byte de utf-8)
  mov byte [rel unicode_buffer + 1], al ; salva o primeiro byte do unicode no buffer
  
  shl ah, 6
  mov ebx, [rel var]
  shr ebx, 16
  and bl, dl ; zerei os dois bits mais significativos de bl
  or bl, ah
  mov byte [rel unicode_buffer + 2], bl

  jmp init_loop

four_bytes:
  mov eax, [rel var] ; al = 11110aaa, ah = 10bbbbbb
  mov bl, 00000111b
  and al, bl ; 00000aaa
  shl al, 2

  mov dl, 001111111b
  and ah, dl
  mov bh, ah
  shr bh, 4
  or al, bh 
  mov byte [rel unicode_buffer + 1], al

  shl ah, 4

  mov ebx, [rel var]
  shr ebx, 16                ; al = 10cccccc, ah = 10dddddd

  mov cl, bl
  shr cl, 2

  or ah, cl
  mov byte [rel unicode_buffer + 2], ah
  shl bl, 6
  
  mov dl, 00111111b
  and bh, dl
  or bh, bl
  mov byte [rel unicode_buffer + 3], bh

  jmp init_loop


init_loop:
  mov r13, -1
  mov r14, 0

convert_init:
  inc r13 ; incrementa quando adicionamos mais um caractere a string final
  cmp r13, 4
  jz fim

  mov r12, 0

inicio:
  cmp r12, 2
  jz convert_init

byte_section:
  cmp r12, 1
  jz low_section
  jnz high_section

low_section:
  mov al, 0x0F
  jmp section_selected

high_section:
  mov al, 0xF0 
  jmp section_selected  

replacement:
  shr al, 4
  jmp replacement_done

section_selected:
  and al, [unicode_buffer + r13]
  cmp r12, 0
  jz replacement
  
replacement_done:
  cmp al, 16
  jge fim

  cmp al, 10
  jz equals_A
  
  cmp al, 11
  jz equals_B

  cmp al, 12
  jz equals_C
  
  cmp al, 13
  jz equals_D

  cmp al, 14
  jz equals_E

  cmp al, 15
  jz equals_F
  
  add al, '0'
  mov byte [rel alta], al
  
imprima:
  lea r15, [word_buffer]
  mov bx, [rel alta] 
  mov [r15 + r14*2], bx 

  inc r12
  inc r14
  jmp inicio

fim:
  mov rax, 1
  mov rdi, 1
  mov rsi, word_buffer
  mov rdx, 16
  Syscall

  mov rax, 1
  mov rdi, 1
  mov rsi, new_line
  mov rdx, 1
  Syscall

  mov rax, 60
  xor rdi, rdi
  Syscall

equals_A:
  mov byte [rel alta], 'A'
  jmp imprima

equals_B:
  mov byte [rel alta], 'B'
  jmp imprima

equals_C:
  mov byte [rel alta], 'C'
  jmp imprima

equals_D:
  mov byte [rel alta], 'D'
  jmp imprima

equals_E:
  mov byte [rel alta], 'E'
  jmp imprima

equals_F:
  mov byte [rel alta], 'F'
  jmp imprima
