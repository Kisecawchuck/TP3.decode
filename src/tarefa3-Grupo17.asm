
; Tarefa 3, decodificação de textos. Grupo 17

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    len_msg_entrada equ $ - msg_entrada
    msg_saida   db "Digite o nome do arquivo de saída: ", 0
    len_msg_saida equ $ - msg_saida

section .bss
    nome_entrada resb 256
    nome_saida   resb 256
    byte_arq     resb 1
    buffer_hex   resb 16
    descr_entrada resq 1
    descr_saida   resq 1
    code_point    resq 1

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
    syscall			; lê nome do arquivo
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
    mov rdx, 255                ; lê até 255 bytes, precisamos adicionar \0
    syscall			; lê nome do arquivo
    mov byte [nome_saida + rax - 1], 0
    ; abre arquivo de entrada
    mov rdi, nome_entrada       ; nome_arquivo
    mov rsi, 0                  ; modo_abertura: O_RDONLY
    call abre_arquivo		; abre arquivo de entrada com permissão 438
    mov [descr_entrada], al     ; guarda o descritor do arquivo
    ; abre arquivo de saída
    mov rdi, nome_saida         ; nome_arquivo
    mov rsi, 577                ; modo_abertura: O_WRONLY | O_CREAT | O_TRUNC
    call abre_arquivo		; abre arquivo de saída com permissão 438
    mov [descr_saida], al
    ; TODO: loop de leitura byte a byte
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; TODO: combinar bits para reconstruir o code point
    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
    ; fechar arquivo de entrada
    mov rdi, descr_entrada	; descritor do arquivo de entrada
    call fecha_arquivo		; fecha arquivo de entrada
    ; fechar arquivo de saída
    mov rdi, descr_saida	; descritor do arquivo de saída
    call fecha_arquivo		; fecha arquivo de saída
    ; encerra o programa
    jmp fim_programa		; encerra o programa com erro 0

abre_arquivo:
    mov rax, 2                  ; syscall open
    mov rdx, 438                ; permissões
    syscall			; abre arquivo
    cmp rax, 0                  ; verifica se ocorreu erro
    jl erro                     ; se rax < 0, encerra com erro
    ret

fecha_arquivo:
    mov rax, 3                  ; syscall close
    syscall			; fecha arquivo
    ret

fim_programa:
    mov rax, 60     ; syscall exit
    xor rdi, rdi    ; código de saída 0
    syscall         ; encerra o programa

erro:
    mov rax, 60     ; syscall exit
    mov rdi, 1      ; código de saída 1
    syscall         ; encerra o programa
