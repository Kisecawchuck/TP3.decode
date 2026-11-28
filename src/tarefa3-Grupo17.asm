; Tarefa 3, decodificação de textos. Grupo 17

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    msg_saida   db "Digite o nome do arquivo de saída: ", 0
    mensagem    db "Tostando 123", 10, 0

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

    descr_teste resq 1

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
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; TODO: combinar bits para reconstruir o code point
    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo

    ; fechar arquivo de entrada
    push qword [descr_entrada]	    ; descritor do arquivo de entrada
    call fecha_arquivo		        ; fecha arquivo de entrada
    add rsp, 8                      ; limpamos a pilha

    ; fechar arquivo de saída
    push qword [descr_saida]        ; descritor do arquivo de saída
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

; grava_string_arquivo(int descritor_arquivo, char* buffer): grava string
; buffer no arquivo descritor_arquivo
grava_string_arquivo:
    mov rdi, [rsp + 8]              ; descritor_arquivo
    mov rsi, [rsp + 16]             ; buffer da mensagem
    xor rcx, rcx                    ; i = 0

.contar_tamanho:
    cmp byte [rsi + rcx], 0         ; compara o caractere atual com NULL
    je .fim_contagem                ; encontramos NULL, termina o loop
    inc  rcx                        ; próximo caractere
    jmp .contar_tamanho             ; loop continua

.fim_contagem:
    mov rax, 1                      ; syscall write
    mov rdx, rcx                    ; tamanho
    syscall                         ; escrevemos a mensagem no arquivo
    ret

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

