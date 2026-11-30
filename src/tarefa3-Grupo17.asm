; Tarefa 3, decodificação de textos. Grupo 17

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    msg_saida   db "Digite o nome do arquivo de saída: ", 0

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 20
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

section .text
    global _start

_start:
    ; solicitar nome do arquivo de entrada
    push msg_entrada                    ; parâmetro buffer
    call escreve_string                 ; pede o nome do arquivo de entrada
    add rsp, 8                          ; limpamos a pilha

    ; ler nome do arquivo de entrada
    push 256                            ; parâmetro tam_max
    push nome_entrada                   ; parâmetro buffer
    call le_string                      ; lê o nome do arquivo de entrada
    add rsp, 16                         ; limpamos a pilha

    ; solicitar nome do arquivo de saída
    push msg_saida                      ; parâmetro buffer
    call escreve_string                 ; pede o nome do arquivo de saída
    add rsp, 8                          ; limpamos a pilha

    ; ler nome do arquivo de saída
    push 256                            ; parâmetro tam_max
    push nome_saida                     ; parâmetro buffer
    call le_string                      ; lê o nome do arquivo de saída
    add rsp, 16                         ; limpamos a pilha

    ; abre arquivo de entrada
    push 0                              ; modo_abertura: O_RDONLY
    push nome_entrada                   ; nome_arquivo
    call abre_arquivo		            ; abre arquivo de entrada com permissão 438
    add rsp, 16                         ; limpamos a pilha
    mov [descr_entrada], rax            ; guarda descritor do arquivo de entrada

    ; abre arquivo de saída
    push 577                            ; modo_abertura: O_WRONLY | O_CREAT | O_TRUNC
    push nome_saida                     ; nome_arquivo
    call abre_arquivo		            ; abre arquivo de saída com permissão 438
    add rsp, 16                         ; limpamos pilha
    mov [descr_saida], rax              ; guarda descritor do arquivo de saída

    ; loop de leitura byte a byte
    ler_byte_a_byte:
        lea rax, [rel byte_arq]         ; byte_arq
        push rax
        push qword [rel descr_entrada]  ; descritor_arquivo
        call le_byte_arquivo            ; lê do arquivo e salva em byte_arq
        add rsp, 16

        test rax, rax                   ; verifica a quantidade de bytes lidos
        js erro                         ; RAX < 0, erro na leitura
        jz fim_da_leitura               ; RAX = 0, EOF

        ; determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
        mov al, [rel byte_arq]          ; move o byte para RAX 
        mov [rel code_point], al        ; salve o primeiro byte
        mov r12, 1                      ; i = 1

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

        lea rdx, [rel code_point]       ; aponta RDX para code_point
        mov [rdx + r12], al             ; RDX[i] = byte_arq
        inc r12                         ; i += 1

        loop .salva_char

    .fim_char:
        ; combinar bits para reconstruir o code point
        push code_point                 ; parâmetro buffer
        call unir_code_points           ; une o code point no buffer
        add rsp, 8

        ; chamar gera_string_hexadecimal e grava_string_arquivo
        push buffer_hex                 ; parâmetro buffer
        push rax                        ; parâmetro valor
        call gera_string_hexadecimal    ; transforma a string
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
    push qword [rel descr_entrada]	    ; descritor do arquivo de entrada
    call fecha_arquivo		            ; fecha arquivo de entrada
    add rsp, 8                          ; limpamos a pilha

    ; fechar arquivo de saída
    push qword [rel descr_saida]        ; descritor do arquivo de saída
    call fecha_arquivo		            ; fecha arquivo de saída
    add rsp, 8                          ; limpamos a pilha

    ; encerra o programa
    jmp fim_programa		            ; encerra o programa com erro 0

; le_string(char *buffer, int tam_max): lê até ENTER, EOF ou o limite,
; termina com NUL e devolve a quantidade de caracteres lidos
le_string:
    mov rsi, [rsp + 8]                  ; posição atual no buffer

.proximo:
    mov rax, rsi                        ; cópia temporária do buffer
    sub rax, [rsp + 8]                  ; caracteres já armazenados
    mov rdx, [rsp + 16]                 ; tam_max
    dec rdx                             ; reserva espaço para o NUL
    cmp rax, rdx                        ; CMP N TAM_MAX
    jae .fim                            ; buffer cheio (RAX >= RDX, sem sinal)

    xor eax, eax                        ; syscall read
    xor edi, edi                        ; stdin (entrada padrão)
    mov edx, 1                          ; um byte
    syscall                             ; lê um byte da entrada padrão

    test rax, rax                       ; RAX & RAX
    js .erro                            ; RAX < 0, erro na leitura
    jz .fim                             ; RAX == 0, encontramos EOF
    cmp byte [rsi], 10
    je .fim                             ; o NUL substitui o LF
    inc rsi
    jmp .proximo

.fim:
    mov byte [rsi], 0
    mov rax, rsi
    sub rax, [rsp + 8]                  ; tamanho efetivamente lido

.erro:
    ret

; escreve_string(char *buffer): escreve na saída padrão uma string 
;                               terminada em NUL
escreve_string:
    mov rsi, [rsp + 8]                  ; buffer da mensagem
    xor rcx, rcx                        ; n = 0

.contar_tamanho:
    cmp byte [rsi + rcx], 0             ; compara o caractere atual com NUL
    je .fim_contagem                    ; encontramos NUL, termina o loop
    inc rcx                             ; n += 1 
    jmp .contar_tamanho                 ; loop continua

.fim_contagem:
    mov rax, 1                          ; syscall write
    mov rdi, 1                          ; stdout (saída padrão)
    mov rdx, rcx                        ; tamanho da mensagem
    syscall                             ; escrevemos a mensagem na saída padrão
    ret

; abre_arquivo(char* nome_arquivo, int modo_abertura): abre um arquivo
; com modo de permissões 438 e modo de abertura modo_abertura
abre_arquivo:
    mov rax, 2                          ; syscall open
    mov rdx, 438                        ; permissões
    mov rdi, [rsp + 8]                  ; buffer do arquivo
    mov rsi, [rsp + 16]                 ; modo de abertura do arquivo
    syscall			                    ; abre arquivo

    cmp rax, 0                          ; verifica se ocorreu erro
    jl erro                             ; se RAX < 0, encerra com erro
    ret

; fecha_arquivo(int descritor_arquivo): fecha arquivo em descritor_arquivo
fecha_arquivo:
    mov rax, 3                          ; syscall close
    mov rdi, [rsp + 8]                  ; descritor do arquivo
    syscall			                    ; fecha arquivo
    ret

; le_byte_arquivo(int descritor_arquivo, char* byte_arq): lê um byte do
; arquivo, guarda em byte_arq, devolve a quantidade de bytes lidos
le_byte_arquivo:
    mov rax, 0                          ; syscall read
    mov rdi, [rsp + 8]                  ; descritor do arquivo
    mov rsi, [rsp + 16]                 ; buffer de destino
    mov rdx, 1                          ; número de bytes a serem lidos 
    syscall                             ; lê do arquivo, salve em byte_arq
    ret
; grava_string_arquivo(int descritor_arquivo, char* buffer): grava string
; buffer no arquivo descritor_arquivo
grava_string_arquivo:
    mov rdi, [rsp + 8]                  ; descritor_arquivo
    mov rsi, [rsp + 16]                 ; buffer da mensagem
    xor rcx, rcx                        ; n = 0

.contar_tamanho:
    cmp byte [rsi + rcx], 0             ; compara o caractere atual com NUL
    je .fim_contagem                    ; encontramos NUL, termina o loop
    inc  rcx                            ; n += 1
    jmp .contar_tamanho                 ; loop continua

.fim_contagem:
    mov rax, 1                          ; syscall write
    mov rdx, rcx                        ; tamanho
    syscall                             ; escrevemos a mensagem no arquivo
    ret

; unir_code_points(char* buffer): buffer é um caractere UTF-8, retorna
; o code point devidamente unido
unir_code_points:
    mov rsi, [rsp + 8]
    movzx eax, byte [rsi]               ; primeiro byte
    cmp al, 0x80
    jb .fim                             ; 0xxxxxxx: já é o code point
    mov ecx, 1                          ; bytes de continuação
    mov edx, 0x1F                       ; máscara de 110xxxxx
    cmp al, 0xE0                        ; 11100000
    jb .primeiro                        ; al < 11100000 (sem sinal)
    mov ecx, 2
    mov edx, 0x0F                       ; máscara de 1110xxxx
    cmp al, 0xF0
    jb .primeiro
    mov ecx, 3
    mov edx, 0x07                       ; máscara de 11110xxx

.primeiro:
    and eax, edx                        ; remove o prefixo

.continua:
    inc rsi
    movzx edx, byte [rsi]
    and edx, 0x3F                       ; 6 bits úteis de 10xxxxxx
    shl eax, 6                          ; eax << 6
    or eax, edx
    dec ecx
    jnz .continua

.fim:
    ret

; gera_string_hexadecimal(int valor, char* buffer): grava "0x", os dígitos
; hexadecimais maiúsculos, LF e NUL (buffer precisa ter >= 20 bytes)
gera_string_hexadecimal:
    mov rax, [rsp + 8]                  ; valor
    mov rdi, [rsp + 16]                 ; buffer
    mov word [rdi], '0x'
    add rdi, 2
    xor ecx, ecx                        ; n = 0
    mov rdx, rax

; percorrer os bytes do buffer
.conta:
    inc rcx                             ; n += 1
    shr rdx, 4                          ; move nibble alto para baixo (rdx >> 4)
    jnz .conta                          ; continua loop
    mov byte [rdi + rcx], 10            ; escreve LF
    mov byte [rdi + rcx + 1], 0         ; escreve NUL

; preenche de zeros da direita para a esquerda
.digito:
    mov rdx, rax                        ; valor temporário para comparação
    and edx, 0x0F                       ; valor & 1111
    cmp dl, 10                          ; verifica se há continuação
    jb .numero                          ; dl < 10 (sem sinal)
    add dl, 'A' - '0' - 10              ; A: 10, B: 11, C: 12, D: 13, E: 14, F: 15

.numero:
    add dl, '0'                         ; converter para ASCII
    mov [rdi + rcx - 1], dl
    shr rax, 4
    dec rcx                             ; n -= 1
    jnz .digito
    ret

; fim programa: encerra programa com código 0
fim_programa:
    mov rax, 60                         ; syscall exit
    xor rdi, rdi                        ; código de saída 0
    syscall                             ; encerra o programa

; erro: encerra programa com código 1
erro:
    mov rax, 60                         ; syscall exit
    mov rdi, 1                          ; código de saída 1
    syscall                             ; encerra o programa
