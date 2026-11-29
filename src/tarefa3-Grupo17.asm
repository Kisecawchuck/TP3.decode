; Tarefa 3, decodificação de textos. Grupo 17

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    msg_saida   db "Digite o nome do arquivo de saída: ", 0

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

    ;buffers a mais
    byte_atual      resb 1
    buffer_temp     resb 6
    unicode_buffer  resb 3

section .text
    global _start

_start:
    ; solicitar nome do arquivo de entrada
    push msg_entrada                ; parâmetro buffer
    call escreve_string             ; pede o nome do arquivo de entrada
    add rsp, 8                      ; limpamos a pilha

    ; ler nome do arquivo de entrada
    push 256                        ; parâmetro tam_max
    push nome_entrada               ; parâmetro buffer
    call le_string                  ; lê o nome do arquivo de entrada
    add rsp, 16                     ; limpamos a pilha

    ; solicitar nome do arquivo de saída
    push msg_saida                  ; parâmetro buffer
    call escreve_string             ; pede o nome do arquivo de saída
    add rsp, 8                      ; limpamos a pilha

    ; ler nome do arquivo de saída
    push 256                        ; parâmetro tam_max
    push nome_saida                 ; parâmetro buffer
    call le_string                  ; lê o nome do arquivo de saída
    add rsp, 16                     ; limpamos a pilha

    ; abre arquivo de entrada
    push 0                          ; modo_abertura: O_RDONLY
    push nome_entrada               ; nome_arquivo
    call abre_arquivo		        ; abre arquivo de entrada com permissão 438
    add rsp, 16                     ; limpamos a pilha
    mov [descr_entrada], rax        ; guarda descritor do arquivo de entrada

    ; abre arquivo de saída
    push 577                        ; modo_abertura: O_WRONLY | O_CREAT | O_TRUNC
    push nome_saida                 ; nome_arquivo
    call abre_arquivo		        ; abre arquivo de saída com permissão 438
    add rsp, 16                     ; limpamos pilha
    mov [descr_saida], rax          ; guarda descritor do arquivo de saída

    ; TODO: loop de leitura byte a byte
    ler_byte_a_byte:
        lea rax, [rel byte_arq]         ; byte_arq
        push rax
        push qword [rel descr_entrada]  ; descritor_arquivo
        call le_byte_arquivo            ; lê do arquivo e salva em byte_arq
        add rsp, 16

        test rax, rax                   ; verifica a quantidade de bytes lidos
        js erro                         ; RAX < 0, erro na leitura
        jz fim_da_leitura               ; RAX = 0, EOF

        ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
        mov al, [rel byte_arq]          ; move o byte para RAX 
        mov [rel code_point], al        ; salve o primeiro byte
        mov r12, 1

        test al, 0x80                   ; 0xxxxxxx
        jz .fim_char                    ; finaliza a leitura do caractere

        mov dl, al
        and dl, 0xE0                    ; 110xxxxx
        mov rcx, 1                      ; falta 1 byte
        cmp dl, 0xC0
        je .salva_char                  ; continua a leitura do caractere

        mov dl, al
        and dl, 0xF0                    ; 1110xxxx
        mov rcx, 2                      ; faltam 2 bytes
        cmp dl, 0xE0 
        je .salva_char                  ; continua a leitura do caractere

        mov dl, al
        and dl, 0xF8                    ; 11110xxx
        mov rcx, 3                      ; faltam 3 bytes
        cmp dl, 0xF0
        je .salva_char                  ; continua a leitura do caractere

        jmp erro                        ; byte inicial inválido (não deveria chegar aqui)

    .salva_char:
        push rcx                        ; preserva número de bytes restantes
        lea rax, [rel byte_arq]         ; byte_arq
        push rax
        push qword [rel descr_entrada]  ; descritor_arquivo
        call le_byte_arquivo            ; lê arquivo de entrada e salva em byte_arq
        add rsp, 16                     ; limpamos a pilha
        pop rcx                         ; restaura número de bytes restantes

        test rax, rax                   ; se RAX <= 0, houve erro ou EOF na leitura
        jle erro                        ; erro ou EOF na leitura

        mov al, [rel byte_arq]          ; move byte lido para AL
        mov dl, al                      ; variável temporária
        and dl, 0XC0                    ;
        cmp dl, 0x80                    ; continuação 10xxxxxx
        jne erro                        ; continuação inválida (não deveria acontecer)

        lea rdx, [rel code_point]
        mov [rdx + r12], al
        inc r12

        loop .salva_char

    .fim_char:
        ; TODO: combinar bits para reconstruir o code point
        lea rax, [rel code_point]
        push rax
        call unir_code_points
        add rsp, 8

        ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
        mov qword [rel buffer_hex], 0
        mov qword [rel buffer_hex + 8], 0

        lea rax, [rel buffer_hex]
        push rax
        lea rax, [rel unicode_buffer]
        push rax
        call gera_string_hexadecimal
        add rsp, 16

        ; grava no arquivo de saída
        lea rax, [rel buffer_hex]
        push rax
        push qword [rel descr_saida]
        call grava_string_arquivo
        add rsp, 16

        mov qword [rel code_point], 0   ; limpa code_point
        jmp ler_byte_a_byte
            
    fim_da_leitura:
    ; fechar arquivo de entrada
    push qword [rel descr_entrada]	; descritor do arquivo de entrada
    call fecha_arquivo		        ; fecha arquivo de entrada
    add rsp, 8                      ; limpamos a pilha

    ; fechar arquivo de saída
    push qword [rel descr_saida]        ; descritor do arquivo de saída
    call fecha_arquivo		        ; fecha arquivo de saída
    add rsp, 8                      ; limpamos a pilha

    ; encerra o programa
    jmp fim_programa		        ; encerra o programa com erro 0

; le_string(char *buffer, int tam_max): lê uma linha da entrada padrão,
; armazena a string terminada em NULL e devolve a quantidade de caracters
; lidos
le_string:
    mov rax, 0                      ; syscall read
    mov rdi, 0                      ; stdin (entrada padrão)
    mov rsi, [rsp + 8]              ; buffer de destino da leitura
    mov rdx, [rsp + 16]             ; número maximo de bytes a serem lidos
    dec rdx                         ; necessário pois precismaos terminar a linha lida com 0
    syscall                         ; lê a entrada padrão

    ; se RAX < 0, ocorreu um erro
    ; se RAX = 0, nenhum byte foi lido
    test rax, rax                   ; testa rax
    js .erro                        ; ocorreu um erro na leitura
    jz .grava_nul                   ; nada foi lido

    cmp byte [rsi + rax - 1], 10    ; se ultimo byte lido ser Enter, RAX precisa ser decrementado
    jne .grava_nul
    dec rax

.grava_nul:
    mov byte [rsi + rax], 0         ; acresenta NULL ao final da string
    ret

.erro:
    ret

; escreve_string(char *buffer): escreve na saída padrão uma string 
;                               terminada em NULL
escreve_string:
    mov rsi, [rsp + 8]              ; buffer da mensagem
    xor rcx, rcx                    ; n = 0

.contar_tamanho:
    cmp byte [rsi + rcx], 0         ; compara o caractere atual com NULL
    je .fim_contagem                ; encontramos NULL, termina o loop
    inc rcx                         ; n += 1 
    jmp .contar_tamanho             ; loop continua

.fim_contagem:
    mov rax, 1                      ; syscall write
    mov rdi, 1                      ; stdout (saída padrão)
    mov rdx, rcx                    ; tamanho da mensagem
    syscall                         ; escrevemos a mensagem na saída padrão
    ret

; abre_arquivo(char* nome_arquivo, int modo_abertura): abre um arquivo
; com modo de permissões 438 e modo de abertura modo_abertura
abre_arquivo:
    mov rax, 2                      ; syscall open
    mov rdx, 438                    ; permissões
    mov rdi, [rsp + 8]              ; buffer do arquivo
    mov rsi, [rsp + 16]             ; modo de abertura do arquivo
    syscall			                ; abre arquivo

    cmp rax, 0                      ; verifica se ocorreu erro
    jl erro                         ; se RAX < 0, encerra com erro
    ret

; fecha_arquivo(int descritor_arquivo): fecha arquivo em descritor_arquivo
fecha_arquivo:
    mov rax, 3                      ; syscall close
    mov rdi, [rsp + 8]              ; descritor do arquivo
    syscall			                ; fecha arquivo
    ret

; le_byte_arquivo(int descritor_arquivo, char* byte_arq): lê um byte do
; arquivo, guarda em byte_arq, devolve a quantidade de bytes lidos
le_byte_arquivo:
    mov rax, 0            ; syscall read
    mov rdi, [rsp + 8]    ; descritor do arquivo
    mov rsi, [rsp + 16]   ; buffer de destino
    mov rdx, 1            ; número de bytes a serem lidos 
    syscall               ; lê do arquivo, salve em byte_arq
    ret
; grava_string_arquivo(int descritor_arquivo, char* buffer): grava string
; buffer no arquivo descritor_arquivo

grava_string_arquivo:
    mov rdi, [rsp + 8]              ; descritor_arquivo
    mov rsi, [rsp + 16]             ; buffer da mensagem
    xor rcx, rcx                    ; n = 0

.contar_tamanho:
    cmp byte [rsi + rcx], 0         ; compara o caractere atual com NULL
    je .fim_contagem                ; encontramos NULL, termina o loop
    inc  rcx                        ; n += 1
    jmp .contar_tamanho             ; loop continua

.fim_contagem:
    mov rax, 1                      ; syscall write
    mov rdx, rcx                    ; tamanho
    syscall                         ; escrevemos a mensagem no arquivo
    ret


; unir_code_points(char* buffer): buffer é um caractere UTF-8, retorna
; o code point devidamente unido
unir_code_points:
  mov rdi, [rsp + 8]
  push rbx                              ; salva RBX
  mov word [rel unicode_buffer], 0      ; zera as posições 0 e 1
  mov byte [rel unicode_buffer + 2], 0  ; zera a posição 2
  mov eax, [rdi]                ; EAX = os 4 bytes do caractere; AL = primeiro byte UTF-8

  ; 11110xxx -> 4 bytes
  mov bh, 0xF8                  ; máscara 11111000b
  and bh, al                    ; isola os 5 bits mais significativos do primeiro byte
  cmp bh, 0xF0                  ; são 11110 ?
  jz four_bytes

  ; 1110xxxx -> 3 bytes
  mov bh, 0xF0                  ; máscara 11110000b
  and bh, al                    ; isola os 4 bits mais significativos do primeiro byte
  cmp bh, 0xE0                  ; são 1110 ?
  jz three_bytes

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
  mov al, [rdi]                 ; AL = único byte UTF-8
  mov bh, 01111111b             ; mova a máscara para bh
  and al, bh                    ; garante que o bit mais significativo seja igual a 0
  mov byte [rel unicode_buffer + 2], al ; salva o unicode de 1 dígito em unicode_buffer

  pop rbx                       ; restaura RBX
  ret

; Caractere de 2 bytes: 1100xxxx 10xxxxxx
two_bytes:
  mov ax, [rdi]                 ; le os 2 primeiros bytes do caractere (little-endian):
                                ; AL = primeiro byte, AH = segundo byte 

  mov bl, 00111111b             ; BL = máscara 0x3F (mantm os 6 bits de baixo)
  and al, bl                    ; remove o prefixo 110 (o bit 5 do prefixo já vale 0)
                                ; AL = 000aaaaa
  mov bh, al                    ; BH = cópia de AL
  shr bh, 2                     ; descarta os dois bits menos significativos de bh (eles vão para o byte baixo)
                                ; BH = 00000aaa = byte ALTO
  mov byte [rel unicode_buffer + 1], bh   ; move o primeiro byte do unicode para unicode_buffer
  shl al, 6                     ; move os dois bits menos signifcativos de al para as posições mais significativas
                                ; AL = aa000000 
  mov dl, 00111111b             ; DL = máscara 0x3F
  and ah, dl                    ; remove o prefixo 10 do segundo byte
                                ; AH = 00bbbbbb 
  or ah, al                     ; coloca os dois bits salvos em al no byte baixo
                                ; AH =  aabbbbbb = byte BAIXO
  mov byte [rel unicode_buffer + 2], ah   ; move o segundo byte do unicode para unicode_buffer
  pop rbx                       ; restaura RBX
  ret


; Caractere de 3 bytes: 1110aaaa 10bbbbbb 10cccccc -> aaaabbbb bbcccccc
three_bytes:
  mov eax, [rdi] ; AL = 1110aaaa, AH = 10bbbbbb, byte 3 = 10cccccc
  shl al, 4                     ; descarta o prefixo 1110 e sobe aaaa para o nibble (4 bits) alto: AL = aaaa0000

  mov dl, 00111111b             ; máscara 00111111b
  and ah, dl                    ; remoe o prefixo 10 do segundo byte: AH = 00bbbbbb

  mov bl, ah ; copia AH para BL
  shr bl, 2                     ; BL = 0000bbbb descarta os 2 bits mais baixos de bbbbbb
  or al, bl                     ; AL = aaaabbbb
  mov byte [rel unicode_buffer + 1], al ; move o primeiro byte do unicode para unicode_buffer

  shl ah, 6                     ; AH = bb000000 os 2 bits mais baixos de bbbbbb sobem para os mais significativos
  mov ebx, [rdi]                ; guarda o valor do caractere UTF-8 em ebx
  shr ebx, 16                   ; shiftamos para salvar: BL = 10cccccc (terceiro byte UTF-8)
  and bl, dl                    ; zera os dois bits mais significativos de BL -> BL = 00cccccc
  or bl, ah                     ; BL = bbcccccc
  mov byte [rel unicode_buffer + 2], bl ; move o segundo byte do unicode para unicode_buffer

  pop rbx                       ; restaura RBX
  ret

; Caractere de 4 bytes: 11110aaa 10bbbbbb 10cccccc 10dddddd ->  000aaabb bbbbcccc ccdddddd
four_bytes:
  mov eax, [rdi]                ; AL = 11110aaa, AH = 10bbbbbb, byte 3 = 10cccccc, byte 4 = 10dddddd
  mov bl, 00000111b
  and al, bl                    ; AL = 00000aaa remove o prefixo 11110
  shl al, 2                     ; AL = 000aaa00

  mov dl, 00111111b            ; aplicar a máscara de dl em AH = 10bbbbbb o resultado é 00bbbbbb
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
  ret

; gera_string_hexadecimal(int valor, char* buffer): converte o valor para
; hexadecimal com prefixo 0x, acresenta LF, mas não o NULL
gera_string_hexadecimal:
  mov rdi, [rsp + 8]
  mov rdx, [rsp + 16]
  push rbx                      ; salvar o valor de rbx na pilha, pois ele é sobrescrito na execução da função
  mov r9, -1                    ; índice do byte atual em unicode_buffer
  mov r10, 0                    ; dígito atual para salvar no buffer final
  lea rsi, [rel buffer_temp]    ; buffer temporário para salvar os dígitos em hexadecimal

; percorrer os bytes de unicode_buffer
init_conversao_digito:
  inc r9                        ; vai para o próximo byte de unicode_buffer
  cmp r9b, 3        ; já procesou todos os bytes?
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
  mov rdi, rdx                  ; RDI = ponteiro para escrever no buffer passado como parametro  
  ;lea rdi, [rel buffer_hex]    ; RDI = ponteiro para escrever em buffer_hex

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
  ret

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

; fim programa: encerra programa com código 0
fim_programa:
    mov rax, 60                     ; syscall exit
    xor rdi, rdi                    ; código de saída 0
    syscall                         ; encerra o programa

; erro: encerra programa com código 1
erro:
    mov rax, 60                     ; syscall exit
    mov rdi, 1                      ; código de saída 1
    syscall                         ; encerra o programa
