; MUITO IMPORTANTE POR FAVOR!!! QUANDO SALVAR O CARACTERE EM VAR PARA USO DA FUNÇÃO,
; SALVAR EXATAMENTE COMO UM CARACTERE É SALVO NA MEMÓRIA, OU SEJA, 
; LITTE-ENDIAN - PRIMEIRO CARACTERE É SEMPRE O MENOS SIGNIFICATIVO
; EXEMPLO: '€' É SALVO EM UTF-8 COMO UM NÚMERO INTEIRO DE 32 BITS NA MEMÓRIA
; NA SEGUINTE ORDEM 0xAC82E2 ONDE E2 É SEU PRIMEIRO BYTE
; SE FOR SALVO NA ORDEM ERRADA A FUNÇÃO NÃO FUNCIONARÁ !!!!

section .data
  new_line db 10
  var dd 0xAC82E2
  ;var dd 'ç'
  ;var dd 'א'
  ;var dd 'é'
  ;var dd 'Σ'
  ;var dd '県'
  ;var dd '😎'
  ;var dd '🌿'
  ;var dd 10
  ;var dd 'á'
  ;var dd 'O'
  ;var dd '₹'
  ;var dd '€'
  ;var dd '😂' ; 0x0001F602
  ;var dd '😀'
  ;var dd '💩'
  ;var dd '中'
  ;var dd '✓'
  ;var db 'H'
  ;var dq '🍓'

section .bss
  baixa resb 1
  byte_atual  resb 2

  unicode_buffer resb 3
  tam_char resb 1
  salvos resb 1

  one_word_buffer resb 2;
  two_word_buffer resb 4; 
  three_word_buffer resb 6; 
  buffer resb 14

section .text
  global _start
  
_start:
  lea rdi, [rel var] ; rdi 
  call gera_string_hexadecimal
  jmp fim
 
gera_string_hexadecimal:
  push rbx
  mov eax, [rdi]

  mov bh, 0xF0
  and bh, al
  cmp bh, 0xE0
  jz three_bytes

  mov bh, 0xF8
  and bh, al
  cmp bh, 0xF0
  jz four_bytes

  mov bh, 0xE0
  and bh, al
  cmp bh, 0xC0
  jz two_bytes

  mov bh, 0xC0  ; move a mascara 11000000b para bh
  and bh, al ; zera todos os bytes do primeiro byte de var em bh, exceto seus dois bits mais significativos
  cmp bh, 0x80 ; verifica se os dois bits mais significativos de bh são 10
  jz one_byte ; caso sejam, significa que nosso caractere é representado por apenas 1 byte em utf-8
  
one_byte:

  mov byte [tam_char], 1
 
  mov al, [rdi]
  mov bh, 01111111b
  and al, bh
  mov byte [rel unicode_buffer], al
  jmp conversao_hexadecimal

two_bytes:

  mov byte [tam_char], 2
  
  mov ax, [rdi] ; move var para ax
  mov bl, 00111111b ; move a mascara 001111111b  para bl
  and al, bl ; retira 110 do inicio do primeiro bit
  mov bh, al ; move a parte alta do caracter para bl
  shr bh, 2   ; remove os dois bits menos significativos de bh e shifta
  mov byte [rel unicode_buffer], bh ; salva a parte do primeiro byte em buffer1
  shl al, 6 ; move os dois bits finais de ah para os dois bits mais significativos

  mov dl, 00111111b ; move 00111111b para dl
  and ah, dl ; retira os dois bits mais significativos de ah
  
  or ah, al ; une o byte 1 com o byte 2 respeitando a delimtacao de continuacao da utf-8
  mov byte [rel unicode_buffer + 1], ah
  jmp conversao_hexadecimal

three_bytes:
  mov byte [tam_char], 2

  mov eax, [rdi] ; mova rdi para eax
  shl al, 4 ; remove 1110 do bit menos significativo e shifta ele 4 bits
  
  mov dl, 00111111b ; mova a mascara 00111111b para dl
  and ah, dl ; retiro 10 dos dois bits mais significativos de ah (onde o sgundo byte do nosso utf-8 está salvo)

  mov bl, ah ; mova ah para bl
  shr bl, 2 ; shifta bl dois bits para a direita (descartando-os)
  or al, bl ; une o byte al com o byte bl (parte significativa do primeiro byte com a parte significativa do segundo byte de utf-8)
  mov byte [rel unicode_buffer], al ; salva o primeiro byte do unicode no buffer
  
  shl ah, 6
  mov ebx, [rdi]
  shr ebx, 16
  and bl, dl ; zerei os dois bits mais significativos de bl
  or bl, ah
  mov byte [rel unicode_buffer + 1], bl

  jmp conversao_hexadecimal

four_bytes:

  mov byte [tam_char], 4

  mov eax, [rdi] 
  mov bl, 00000111b
  and al, bl ; 00000aaa
  shl al, 2

  mov dl, 001111111b
  and ah, dl
  mov bh, ah
  shr bh, 4
  or al, bh 
  mov byte [rel unicode_buffer], al

  shl ah, 4

  mov ebx, [rdi]
  shr ebx, 16               
  mov cl, bl
  shr cl, 2
  and cl, 0x0F

  or ah, cl
  mov byte [rel unicode_buffer + 1], ah
  shl bl, 6
  
  mov dl, 00111111b
  and bh, dl
  or bh, bl
  mov byte [rel unicode_buffer + 2], bh

  jmp conversao_hexadecimal

conversao_hexadecimal:

  mov r9, -1
  mov r10, 0
  
  cmp byte [rel tam_char], 1
  jz one_word_char

  cmp byte [rel tam_char], 2
  jz two_word_char

  cmp byte [rel tam_char], 3
  jz two_word_char

  cmp byte [rel tam_char], 4
  jz three_word_char

one_word_char:
  mov byte [salvos], 1
  lea rsi, [rel one_word_buffer]
  jmp init_conversao_word

two_word_char:
  mov byte [rel salvos], 2
  lea rsi, [rel two_word_buffer]
  jmp init_conversao_word

three_word_char:
  mov byte [rel salvos], 3
  lea rsi, [rel three_word_buffer]
  jmp init_conversao_word

init_conversao_word:
  inc r9 ; incrementa quando adicionamos mais um caractere a string final
  cmp r9b, [rel salvos]
  jz salve_string_final

  mov r8, 0

init_conversao_4bits:
  cmp r8, 2
  jz init_conversao_word

byte_section:
  cmp r8, 1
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
  and al, [unicode_buffer + r9]
  cmp r8, 0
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
  mov byte [rel byte_atual], al

salve_word:
  mov bx, [rel byte_atual] 
  mov [rsi + r10], bx 

  inc r8
  inc r10
  jmp init_conversao_4bits

salve_string_final:
  ; Vou tentar usar alguns registradores que ainda não usei diretamente

  lea rdi, [rel buffer]         ; RDI = ponteiro de escrita em string_final
  mov byte [rdi], 'L'
  mov byte [rdi + 1],'F'
  mov byte [rdi + 2], '0'       
  mov byte [rdi + 3], 'x'       
  add rdi, 4                   ; RDI aponta para a parte onde começam os dígitos
  xor rcx, rcx                  ; RCX = índice do dígito lido do buffer de saída (rsi)
                                ; (r10 = quantidade de dígitos gerados)
pula_zeros_esquerda:
  lea rax, [r10 - 1]            ; o último dígito nunca é descartado (0 vira "0x0", não "0x")
  cmp rcx, rax                  ; caso 
  jge copia_digitos
  cmp byte [rsi + rcx], '0'     ; pulamos cada dígito igual a zero até encontrar o
  jnz copia_digitos             ; primeiro dígito diferente de '0': então começa a copiar
  inc rcx                       ; quando todos os zeros à esquerda estiverem descartados, começamos a 
  jmp pula_zeros_esquerda       ; adicionar os dígitos dentro de buffer ao pular para copia_digitos 

copia_digitos:
  cmp rcx, r10              
  jge fim_string
  mov ax, [rsi + rcx]         
  mov [rdi], ax                 
  add rdi, 1                    
  inc rcx
  jmp copia_digitos

fim_string:
  mov byte [rdi], 'N'           ; escreve a string 'NUL' no final
  mov byte [rdi + 1], 'U'
  mov byte [rdi + 2], 'L'
  pop rbx 
  ret

fim:
  pop rbx
  mov rax, 1
  mov rdi, 1
  mov rsi, buffer
  mov rdx, 24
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
  mov byte [rel byte_atual], 'A'
  jmp salve_word

equals_B:
  mov byte [rel byte_atual], 'B'
  jmp salve_word

equals_C:
  mov byte [rel byte_atual], 'C'
  jmp salve_word

equals_D:
  mov byte [rel byte_atual], 'D'
  jmp salve_word

equals_E:
  mov byte [rel byte_atual], 'E'
  jmp salve_word

equals_F:
  mov byte [rel byte_atual], 'F'
  jmp salve_word
