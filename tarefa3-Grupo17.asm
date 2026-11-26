
; Esqueleto NASM x86-64 Linux

; Obseravação para as funções unir_code_points e gera_string_hexadecimal:
; MUITO IMPORTANTE POR FAVOR!!! QUANDO SALVAR O CARACTERE EM VAR PARA USO DAS FUNÇÕES,
; SALVAR EXATAMENTE COMO UM CARACTERE É SALVO NA MEMÓRIA, OU SEJA,
; LITTLE-ENDIAN - PRIMEIRO BYTE É SEMPRE O MENOS SIGNIFICATIVO
; EXEMPLO: '€' É SALVO EM UTF-8 COMO UM NÚMERO INTEIRO DE 32 BITS NA MEMÓRIA
; NA SEGUINTE ORDEM 0xAC82E2 ONDE E2 É SEU PRIMEIRO BYTE
; SE FOR SALVO NA ORDEM ERRADA A FUNÇÃO NÃO FUNCIONARÁ CORRETAMENTE !!!!

; Uso das funções unir_code_points e gera_string_hexadecimal:
; endereço = onde o UTF-8 do caracter está salvo na memória
; lea rdi, [rel endereço]
; call unir_code_points

; lea rdi, [rel unicode_buffer] !USAR NECESSARIAMENTE unicode_buffer PARA A NOSSA tarefa.
; MINHA FUNÇÃO AINDA FUNCIONA PARA QUALQUER ENDEREÇO DE VALOR PASSADO, MAS OS CODE POINTS 
; ESTARÃO SALVOS EM unicode_buffer APÓS A EXECUÇÃO DE unir_code_points
; call gera_string_hexadecimal
; A string final que deverá ser salva no arquivo estará em buffer_hex

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    len_msg_entrada equ $ - msg_entrada
    msg_saida   db "Digite o nome do arquivo de saída: ", 0
    len_msg_saida equ $ - msg_saida

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16          ;string final: "0x" + dígitos + LF + NUL (no máximo 10 bytes)
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1
    char_utf resb 4 

    ;Buffers usados nas funções de unir_code_points e gera_string_hexadecimal
    byte_atual  resb 1            ; guarda o dígito hex ASCII atual 

    unicode_buffer resb 3         ; codepoint, byte mais significativo primeiro (até 3 bytes, pois o máximo é U+10FFFF)
    tam_char resb 1               ; seletor do buffer de saída (1, 2 ou 4)
    salvos resb 1                 ; quantidade de bytes válidos em unicode_buffer

    one_word_buffer resb 2;       ; dígitos para 1 byte  -> 2 dígitos hex
    two_word_buffer resb 4;       ; dígitos para 2 bytes -> 4 dígitos hex
    three_word_buffer resb 6;     ; dígitos para 3 bytes -> 6 dígitos hex  

section .text
    global _start

_start:
    ; solicitar nome do arquivo de entrada
    mov rax, 1                  ; syscall write
    mov rdi, 1                  ; stdout (saída padrão)
    mov rsi, msg_entrada        ; buffer da mensagem de entrada
    mov rdx, len_msg_entrada    ; tamanho do buffer de escrita
    syscall                     ; imprime no terminal
    ; ler nome do arquivo de entrada
    mov rax, 0                  ; syscall read
    mov rdi, 0                  ; stdin (entrada padrão)
    mov rsi, nome_entrada       ; buffer de destino da leitura
    mov rdx, 255                ; lê até 255 bytes, precisamos adicionar \0
    syscall
    mov byte [nome_entrada + rax - 1], 0
    ; solicitar nome do arquivo de saída
    mov rax, 1                  ; syscall write
    mov rdi, 1                  ; stdout (saída padrão)
    mov rsi, msg_saida          ; buffer da mensagem de entrada
    mov rdx, len_msg_saida      ; tamanho do buffer de escrita
    syscall                     ; imprime no terminal
    ; ler nome do arquivo de saída
    mov rax, 0                  ; syscall read
    mov rdi, 0                  ; stdin (entrada padrão)
    mov rsi, nome_saida         ; buffer de destino da leitura
    mov rdx, 255                ; lê até 256 bytes, precisamos adicionar \0
    syscall
    mov byte [nome_saida + rax - 1], 0
    ; abre arquivo de entrada
    mov rdi, nome_entrada       ; nome_arquivo
    mov rsi, 0                  ; modo_abertura: O_RDONLY
    call abre_arquivo
    mov [descr_entrada], al     ; guarda o descritor do arquivo
    ; abre arquivo de saída
    mov rdi, nome_saida         ; nome_arquivo
    mov rsi, 577                ; modo_abertura: O_WRONLY | O_CREAT | O_TRUNC
    call abre_arquivo
    mov [descr_saida], al
    ; TODO: loop de leitura byte a byte
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; sim, por enquanto faz duas verificações no primeiro byte 

  ; Lê um caracter,ainda em utf-8 byte a byte, considerando quantos bytes ele possui
  ; e salva em char_utf.

  ler_char_byte_a_byte:

    mov r8, rax
    push r8

    call le_byte_arquivo
    
    cmp rax, 0
    jle erro

    mov al, [byte_arq]

    ; 1110xxxx -> 3 bytes
    mov bh, 0xF0                  ; máscara 11110000b
    and bh, al                    ; isola os 4 bits mais significativos do primeiro byte
    cmp bh, 0xE0                  ; são 1110 ?
    jz three_bytes_char

    ; 11110xxx -> 4 bytes
    mov bh, 0xF8                  ; máscara 11111000b
    and bh, al                    ; isola os 5 bits mais significativos do primeiro byte
    cmp bh, 0xF0                  ; são 11110 ?
    jz four_bytes_char

    ; 110xxxxx -> 2 bytes
    mov bh, 0xE0                  ; máscara 11100000b
    and bh, al                    ; isola os 3 bits mais significativos do primeiro byte
    cmp bh, 0xC0                  ; são 110 ?
    jz two_bytes_char
    
    ; 0xxxxxxx -> 1 byte
    mov bh, 0xC0                  ; move a mascara 11000000b para bh
    and bh, al                    ; isola os 2 bits mais significativos do primeiro byte
    cmp bh, 0x80                  ; são 0 ?
    jz one_byte_char

    one_byte_char:
        mov byte [tam_char], 1
        mov r12, 1 
        jmp salve_char

    two_bytes_char:
    mov byte [tam_char], 2
        mov r12, 2
        jmp salve_char
    
    three_bytes_char:
        mov byte [tam_char], 3
        mov r12, 3
        jmp salve_char

    four_bytes_char:
        mov byte [tam_char], 4
        mov r12, 4
        jmp salve_char

    salve_char:
        mov rcx, 4
        
        loop_inicio:
            mov ah, [byte_arq]
            lea rdi, [char_utf + (rcx - 1)]
            mov [rdi], ah 
            dec rcx
            dec r12

            cmp r12, 0 ; marca quantos já foram colocados
            jz loop_fim

            push r8
            call le_byte_arquivo

            jmp loop_inicio
            
    loop_fim:

    ; TODO: combinar bits para reconstruir o code point
    ; call unir_code_points

    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
    ; call gera_string_hexadecimal
    
    ; fechar arquivo de entrada
    mov rdi, descr_entrada
    call fecha_arquivo
    ; fechar arquivo de saída
    mov rdi, descr_saida
    call fecha_arquivo
    ; encerra o programa
    jmp fim_programa

abre_arquivo:
    mov rax, 2                  ; syscall open
    mov rdx, 438                ; permissões
    syscall
    cmp rax, 0                  ; verifica se ocorreu erro
    jl erro                     ; se rax < 0, encerra com erro
    ret

fecha_arquivo:
    mov rax, 3                  ; syscall close
    syscall
    ret

fim_programa:
    mov rax, 60     ; syscall exit
    xor rdi, rdi    ; código de saída 0
    syscall         ; encerra o programa


; Entrada: use push descr_entrada
; Saida: rax = numero de bytes lidos e [byte_arq] = byte lido

le_byte_arquivo:
  mov rdi, [rsp + 8]
  mov rsi, byte_arq
  mov rax, 0
  mov rdx, 1
  syscall
  ret 8             ; retorna e limpa os 8 bytes da pilha

erro:
    mov rax, 60     ; syscall exit
    mov rdi, 1      ; código de saída 1
    syscall         ; encerra o programa

; unir_code_points
;  Entrada: ultimo push na pilha = endereço do caractere UTF-8 (4 bytes lidos em EAX)
;  Saída  : unicode_buffer (codepoint já devidamente unido) e  tam_char = seletor de tamanho (1, 2 ou 4)

unir_code_points:
  mov rdi, [rsp + 8]
  push rbx                      ; RBX salva RBX
  mov eax, [rdi]                ; EAX = os 4 bytes do caractere; AL = primeiro byte UTF-8

  ; 1110xxxx -> 3 bytes
  mov bh, 0xF0                  ; máscara 11110000b
  and bh, al                    ; isola os 4 bits mais significativos do primeiro byte
  cmp bh, 0xE0                  ; são 1110 ?
  jz three_bytes

  ; 11110xxx -> 4 bytes
  mov bh, 0xF8                  ; máscara 11111000b
  and bh, al                    ; isola os 5 bits mais significativos do primeiro byte
  cmp bh, 0xF0                  ; são 11110 ?
  jz four_bytes

  ; 110xxxxx -> 2 bytes
  mov bh, 0xE0                  ; máscara 11100000b
  and bh, al                    ; isola os 3 bits mais significativos do primeiro byte
  cmp bh, 0xC0                  ; são 110 ?
  jz two_bytes
  
  ; 0xxxxxxx -> 1 byte
  mov bh, 0x80                  ; move a mascara 11000000b para bh
  and bh, al                    ; isola os primeiro bit mais significativos do primeiro byte
  cmp bh, 0x00                  ; é 0?
  jz one_byte                   


; Caractere de 1 byte: 0xxxxxxx
one_byte:

  mov byte [tam_char], 1        ; seletor = 1 (unicode cabe em 1 byte)

  mov al, [rdi]                 ; AL = único byte UTF-8
  mov bh, 01111111b             ; mova a máscara para bh
  and al, bh                    ; garante que o bit mais significativo seja igual a 0
  mov byte [rel unicode_buffer], al ; salva o unicode de 1 dígito em unicode_buffer

  pop rbx                       ; restaura RBX
  ret 8

; Caractere de 2 bytes: 1100xxxx 10xxxxxx
two_bytes:

  mov byte [tam_char], 2        ; seletor = 2: o unicode ocupa 2 bytes em unicode_buffer 

  mov ax, [rdi]                 ; le os 2 primeiros bytes do caractere (little-endian):
                                ; AL = primeiro byte, AH = segundo byte 

  mov bl, 00111111b             ; BL = máscara 0x3F (mantm os 6 bits de baixo)
  and al, bl                    ; remove o prefixo 110 (o bit 5 do prefixo já vale 0)
                                ; AL = 000aaaaa
  mov bh, al                    ; BH = cópia de AL
  shr bh, 2                     ; descarta os dois bits menos significativos de bh (eles vão para o byte baixo)
                                ; BH = 00000aaa = byte ALTO
  mov byte [rel unicode_buffer], bh   ; move o primeiro byte do unicode para unicode_buffer
  shl al, 6                     ; move os dois bits menos signifcativos de al para as posições mais significativas
                                ; AL = aa000000 

  mov dl, 00111111b             ; DL = máscara 0x3F
  and ah, dl                    ; remove o prefixo 10 do segundo byte
                                ; AH = 00bbbbbb 

  or ah, al                     ; coloca os dois bits salvos em al no byte baixo
                                ; AH =  aabbbbbb = byte BAIXO
  mov byte [rel unicode_buffer + 1], ah   ; move o segundo byte do unicode para unicode_buffer
  pop rbx                       ; restaura RBX
  ret 8


; Caractere de 3 bytes: 1110aaaa 10bbbbbb 10cccccc -> aaaabbbb bbcccccc
three_bytes:
  mov byte [tam_char], 2        ; seletor = 2: o unicode ocupa 2 bytes em
                                ; unicode_buffer (usa o memsmo caso de 2 bytes)
  mov eax, [rdi] ; AL = 1110aaaa, AH = 10bbbbbb, byte 3 = 10cccccc
  shl al, 4                     ; descarta o prefixo 1110 e sobe aaaa para o nibble (4 bits) alto: AL = aaaa0000

  mov dl, 00111111b             ; máscara 00111111b
  and ah, dl                    ; remoe o prefixo 10 do segundo byte: AH = 00bbbbbb

  mov bl, ah ; copia AH para BL
  shr bl, 2                     ; BL = 0000bbbb descarta os 2 bits mais baixos de bbbbbb
  or al, bl                     ; AL = aaaabbbb
  mov byte [rel unicode_buffer], al ; move o primeiro byte do unicode para unicode_buffer

  shl ah, 6                     ; AH = bb000000 os 2 bits mais baixos de bbbbbb sobem para os mais significativos
  mov ebx, [rdi]                ; guarda o valor do caractere UTF-8 em ebx
  shr ebx, 16                   ; shiftamos para salvar: BL = 10cccccc (terceiro byte UTF-8)
  and bl, dl                    ; zera os dois bits mais significativos de BL -> BL = 00cccccc
  or bl, ah                     ; BL = bbcccccc
  mov byte [rel unicode_buffer + 1], bl ; move o segundo byte do unicode para unicode_buffer

  pop rbx                       ; restaura RBX
  ret 8

; Caractere de 4 bytes: 11110aaa 10bbbbbb 10cccccc 10dddddd ->  000aaabb bbbbcccc ccdddddd
four_bytes:

  mov byte [tam_char], 4        ; seletor = 4 o codepoint ocupa 3 bytes em unicode_buffer

  mov eax, [rdi]                ; AL = 11110aaa, AH = 10bbbbbb, byte 3 = 10cccccc, byte 4 = 10dddddd
  mov bl, 00000111b
  and al, bl                    ; AL = 00000aaa remove o prefixo 11110
  shl al, 2                     ; AL = 000aaa00

  mov dl, 001111111b            ; aplicar a máscara de dl em AH = 10bbbbbb o resultado é 00bbbbbb
  and ah, dl                    ; AH = 00bbbbbb
  mov bh, ah
  shr bh, 4                     ; BH = 000000bb move os 2 bits mais significativos de bbbbbb para os menos significativos
  or al, bh                     ; AL = 000aaabb

  mov byte [rel unicode_buffer], al   ; move o primeiro byte do unicode para unicode_buffer

  shl ah, 4                     ; AH = bbbb0000 os 4 bits baixos de bbbbbb sobem para o nibble alto

  mov ebx, [rdi]                ; guardamos o caracter UTF-8 em ebx
  shr ebx, 16                   ; shiftamos para salvar BL = 10cccccc (terceiro byte UTF-8), BH = 10dddddd (quarto byte UTF-8)
  mov cl, bl
  shr cl, 2                     ; descartamos os dois bits menos significativos de cl, CL = 0010cccc  o bit 5 vem do prefixo 10 do terceiro byte
  and cl, 0x0F                  ; CL = 0000cccc  descarta o bit 5 vindo do prefixo 10

  or ah, cl                     ; AH = bbbbcccc 
  mov byte [rel unicode_buffer + 1], ah   ; move o segundo byte do unicode para unicode_buffer
  shl bl, 6                     ; BL = cc000000 2 bits mais baixos de cccccc sobem para os mais significativos

  mov dl, 00111111b
  and bh, dl                    ; BH = 00dddddd remove o prefixo 10 de bh
  or bh, bl                     ; junta bh e bl BH = ccdddddd 

  mov byte [rel unicode_buffer + 2], bh ; move o terceiro byte do unicode para unicode_buffer

  pop rbx                       ; restaura RBX
  ret 8


;Entrada: ultimo push na pilha = endereço do unicode (usar unicode_buffer para a tarefa); usa tam_char
;Saída  : buffer_hex = "0x" + dígitos hex sem zeros à esquerda + LF + NUL

gera_string_hexadecimal:
  mov rdi, [rsp + 8]
  push rbx                      ; Salvar o valor de rbx na pilha, pois ele é sobrescrito na execução da função
  mov r9, -1                    ; índice do byte atual em unicode_buffer
  mov r10, 0                    ; dígito atual para salvar no buffer final

  ; Escolhe o buffer usado para salvar os dígitos dependendo do valor de tam_char.

  cmp byte [rel tam_char], 1
  jz one_word_char

  cmp byte [rel tam_char], 2
  jz two_word_char

  cmp byte [rel tam_char], 4
  jz three_word_char

one_word_char:                  ; 1 byte no buffer -> 2 dígitos hex
  mov byte [salvos], 1
  lea rsi, [rel one_word_buffer]
  jmp init_conversao_digito

two_word_char:                  ; 2 bytes no buffer -> 4 dígitos hex
  mov byte [rel salvos], 2
  lea rsi, [rel two_word_buffer]
  jmp init_conversao_digito

three_word_char:                ; 3 bytes no buffer -> 6 dígitos hex
  mov byte [rel salvos], 3
  lea rsi, [rel three_word_buffer]
  jmp init_conversao_digito

; percorrer os bytes de unicode_buffer
init_conversao_digito:
  inc r9                        ; vai para o próximo byte de unicode_buffer
  cmp r9b, [rel salvos]         ; já procesou todos os bytes?
  jz salve_string_final         ; sim: salva a string final com "0x"

  mov r8, 0                     ; recomeça pelo nibble ALTO do novo byte

; converter um nibble (4 bits), alto e baixo, um por vez
init_conversao_4bits:
  cmp r8, 2                     ; os dois nibbles deste byte já foram convertidos?
  jz init_conversao_digito      ; sim: vai para o próximo byte

byte_section:
  cmp r8, 1
  jz low_section                ; r8 = 1 -> nibble baixo
  jnz high_section              ; r8 = 0 -> nibble alto

low_section:
  mov al, 0x0F                  ; máscara para o nibble baixo
  jmp section_selected

high_section:
  mov al, 0xF0                  ; máscara para o nibble alto
  jmp section_selected

replacement:                    ; chamado só para o nibble alto
  shr al, 4                     ; desloca o nibble alto para a posição baixa
  jmp replacement_done

section_selected:
  and al, [rdi + r9]            ; AL = nibble selecionado do byte atual do codepoint
  cmp r8, 0                     ; é o nibble alto?
  jz replacement                ; sim: precisa deslocar 4 bits para a direita
                                ; não (nibble baixo): segue direto para replacement_done

replacement_done:
  ; cmp al, 16              

  ; Valores 10 a 15 viram as letras A-F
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

  add al, '0'                   ; valores 0 a 9 viram os caracteres '0'-'9'
  mov byte [rel byte_atual], al ; guarda o dgito ASCII em byte_atual

; Grava o dígito no buffer de dígitos
; Vou tentar usar registradores que ainda não usei diretamente
salve_digito:
  mov bl, [rel byte_atual]      ; BL = dígito ASCII
  mov [rsi + r10], bl           ; grava 1 byte (o dígito) em rsi+r10

  inc r8                        ; próximo nibble (4 bits) do mesmo byte
  inc r10                       ; próxima posição livre no buffer de dígitos
  jmp init_conversao_4bits

; Salva a string final em buffer_hex: "0x" + dígitos + LF + NUL
salve_string_final:

  lea rdi, [rel buffer_hex]     ; RDI = ponteiro para escrever em buffer_hex

  mov byte [rdi], '0'           ; começa com o prefixo "0x"
  mov byte [rdi + 1], 'x'

  add rdi, 2                    ; RDI aponta para a parte onde começarão os dígitos
  xor rcx, rcx                  ; RCX = índice do dígito lido do buffer de dlgitos (rsi)
                                ; (r10 = quantidade de dígitos gerados)
pula_zeros_esquerda:
  lea rax, [r10 - 1]            ; assim funcionou
  cmp rcx, rax                  ; chegou ao ultimo dígito?
  jge copia_digitos
  cmp byte [rsi + rcx], '0'     ; pulamos cada dígito igual a zero até encontrar o
  jnz copia_digitos             ; primeiro dígito diferente de 0, então comecamos a copiar
  inc rcx                       ; os dígitos no buffer final
  jmp pula_zeros_esquerda       ; quando acabarem os zeros, segue para copia_digitos

copia_digitos:
  cmp rcx, r10                  ; copiou todos os dígitos?
  jge fim_string
  mov al, [rsi + rcx]           ; AL = dígito ASCII
  mov [rdi], al                 ; grava o dígito em buffer_hex
  add rdi, 1                    ; avnça para a próxima posição de buffer_hex
  inc rcx
  jmp copia_digitos

fim_string:
  mov byte [rdi], 10            ; LF depois do último dígito
  mov byte [rdi + 1], 0         ; NUL
  pop rbx                       ; restaura RBX
  ret 8


; Rótulos auxiliares: guardam a letra hexadecimal em byte_atual
; e voltam para salve_digito

equals_A:                       ; nibble = 10
  mov byte [rel byte_atual], 'A'
  jmp salve_digito

equals_B:                       ; nibble = 11
  mov byte [rel byte_atual], 'B'
  jmp salve_digito

equals_C:                       ; nibble = 12
  mov byte [rel byte_atual], 'C'
  jmp salve_digito

equals_D:                       ; nibble = 13
  mov byte [rel byte_atual], 'D'
  jmp salve_digito

equals_E:                       ; nibble = 14
  mov byte [rel byte_atual], 'E'
  jmp salve_digito

equals_F:                       ; nibble = 15
  mov byte [rel byte_atual], 'F'
  jmp salve_digito
