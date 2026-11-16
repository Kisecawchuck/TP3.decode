;Pega 4 bits e converte para hexadecimal

section .data
  new_line db 10
  ;var dd  0xE282AC
  ;var dw 0xC3A9
  ;var dd 'é'
  ;var dd '₹'
  ;var dd '€'
  var dd '😂'
  ;var db 'A'
   msg db 'testeststs', 10
  tam equ $ - msg

section .bss
  baixa resb 1
  alta  resb 2

  unicode_buffer resb 4
  hex_buffer resw 1

section .text
  global _start
  
byte_section:
  cmp r8, 0
  jz low_section
  jnz high_section

low_section:
  mov al, 0x0F
  jmp section_selected

high_section:
  mov al, 0xF0 
  jmp section_selected

_start:
  mov bh, 0xC0  ; move a mascara 11000000b para bh
  and bh, [rel var] ; zera todos os bytes do primeiro byte de var em bh, exceto seus dois bits mais significativos
  cmp bh, 0x80 ; verifica se os dois bits mais significativos de bh são 10
  jz one_byte ; caso sejam, significa que nosso caractere é representado por apenas 1 byte em utf-8
  
  mov bl, [rel var]
  and bl,0xE0
  cmp bl, 0xC0
  jz two_bytes
  
  mov bh, 0xF0
  mov eax, [rel var]
  and bh, al
  cmp bh, 0xF0
  jz four_bytes

  mov bh, 0xE0
  mov eax, [rel var]; movi o primeiro byte de var para a parte alta de ax
  and bh, al
  cmp bh, 0xE0
  jz three_bytes

one_byte:
  mov al, [rel var]
  mov bh, 01111111b
  and al, bh
  mov byte [rel unicode_buffer + 3], al
  jmp convert_init

two_bytes:

  mov ax, [rel var] ; move var para ax
  mov bl, 00111111b ; move a mascara 001111111b  para bh
  and al, bl ; retira 110 do inicio do primeiro bit
  mov bh, al ; move a parte alta do caracter para bh
  shr bh, 2   ; remove os dois bits menos significativos de bl e shifta
  mov byte [rel unicode_buffer + 2], bl ; salva a parte do primeiro byte em buffer1
  shl al, 6 ; move os dois bits finais de ah para os dois bits mais significativos

  mov dl, 00111111b ; move 00111111b para dl
  and ah, dl ; retira os dois bits mais significativos de ah
  
  or ah, al ; une o byte 1 com o byte 2 respeitando a delimtacao de continuacao da utf-8
  mov byte [rel unicode_buffer + 3], ah
  jmp convert_init

three_bytes:
  mov bl, 00001111b ; move a mascara 000011111b  para bl
  and al, bl ; retira 1110 do inicio do byte em ah
  mov bh, al; move al para bh
  shr bh, 2 ; desloca bh duas unidades para a direita
  mov byte [rel unicode_buffer + 1], bh ; salva o valor do primeiro byte em buffer2
  
  shl al, 6 ; move os dois bits finais de al para os dois bits mais significativos de al

  mov dl, 00111111b ; move a mascara 00111111b para dl
  and ah, dl ; retira os dois bits mais significativos de ah

  or ah, al ; une os dois bits menos significativos do  byte 1 com o byte 2 respeitando a delimitacao de continuacao da utf-8
  mov bl, ah ; move ah para bl
  shr bl, 2  ; desloca bl duas casas para direita, fazemos isso para desconsiderar os dois bits que serão colocados no byte 3 na hora de salvar o byte 2
  mov byte [rel unicode_buffer + 2], bl ; salvamos o segundo byte do caracter em buffer3
  shl ah, 6 ; faz com que os 2 bits menos significativos de ah se tornem os dois mais significativos de ah
  
  mov al, ah ; move ah para al
  mov ebx, [rel var] ; move o caracter salvo em var para ebx
  shr ebx, 16; desloca o  primeiro byte da parte alta de ebx para bl
  and bl, dl ; retira os dois bits mais significativos de bl
  or bl, al ; une os dois bits menos significativos do  byte 2 com o byte 3 respeitando a delimitacao de conitnuacao da utf-8
  mov byte [rel unicode_buffer + 3], bl ; salva o valor do ultimo byte do caracter em buffer4
  jmp convert_init

four_bytes:
  mov eax, [rel var]
  mov bl, 00000111b
  and al, bl
  mov bh, al
  shr bh, 2
  mov byte [rel unicode_buffer], bh
  shl al, 6
  
  mov dl, 00111111b
  and ah, dl ; retira os dois bits mais significativos de ah
  
  or ah, al
  mov byte [rel unicode_buffer + 1], ah
 
  mov eax, [rel var]
  shr eax, 16

  and al, dl
  mov bl, al
  shr bl, 2
  mov byte [rel unicode_buffer + 2], bl
  shr al, 6
  
  and ah, dl
  or ah, al
  mov byte [rel unicode_buffer + 3], ah

convert_init:
  mov r8, -1
  mov r12, 0

inicio:
  cmp r12, 2
  jz fim

  add r8, 1
  jmp byte_section

replacement:
  shr al, 4
  jmp replacement_done

section_selected:
  and al, [rel unicode_buffer + 1]
  cmp r8, 1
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

  mov rax, 1
  mov rdi, 1
  lea rsi, [rel alta]
  mov rdx, 1
  Syscall
  
  mov rax, 1
  mov rdi, 1
  mov rsi, new_line
  mov rax, 1
  Syscall
  
  inc r12
  jmp inicio


fim:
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






