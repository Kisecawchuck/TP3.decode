
; Esqueleto NASM x86-64 Linux

global _start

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
    mov rdx, 256                ; lê até 256 bytes
    syscall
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
    mov rdx, 256                ; lê até 256 bytes
    syscall
    ; TODO: abrir arquivos usando abre_arquivo
    ; TODO: loop de leitura byte a byte
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; TODO: combinar bits para reconstruir o code point
    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
    ; TODO: fechar os arquivos e encerrar com sys_exit
    jmp fim_programa

fim_programa:
    mov rax, 60     ; número da syscall exit
    xor rdi, rdi    ; código de saída 0
    syscall         ; encerra o programa
