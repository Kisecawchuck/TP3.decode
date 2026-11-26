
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
    push msg_entrada
    call escreve_string
    add rsp, 8                  ; limpamos a pilha
    ; ler nome do arquivo de entrada
    push 256
    push nome_entrada
    call le_string
    add rsp, 16                     ; limpamos a pilha
    ; solicitar nome do arquivo de saída
    push msg_saida
    call escreve_string
    add rsp, 16
    ; ler nome do arquivo de saída
    push 256
    push nome_saida
    call le_string
    add rsp, 16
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

; funções de escrever e le mensagens
le_string:                      ; os parÂmetros devem ser passados pela pilha
    mov rax, 0                  ; numero da syscall
    mov rdi, 0                  ; descritor de leitura (entrada padrao)
    mov rsi, [rsp+8]            ; endereço do buffer a onde a leitura sera salva
    mov rdx, [rsp+16]           ; tamanho maximo
    dec rdx                     ; necessário pois precismaos terminar a linha lida com 0
    syscall

    cmp byte [rsi + rax - 1], 0Ah   ; se ultimo byte terminar com Enter, rax precisa ser decrementado
    jne grava_nul
    dec rax
grava_nul:
    mov byte [rsi + rax], 0
    ret


escreve_string:             ; o parÂmetro deve ser passado pela pilha
    mov rsi, [rsp+8]        ; rsi recebe o ponteiro da msg
    xor r9, r9              ; r9 guardará o tamanho da msg
    jmp contar_tamanho      ; irei percorrer a msg ate achar o 0

escreve:
    mov rax, 1
    mov rdi, 1
    mov rsi, [rsp+8]        ; temos que passar novamemte, pois ele foi alterado no contar_tamanho
    mov rdx, r9             ; valor atualizado do tamanho da msg obtido pelo contar_tamanho 
    syscall

    ret

contar_tamanho:
    cmp byte [rsi], 0
    je escreve

    inc rsi                 ; se o valor lido atual não for 0, pulamos para o próximo caractere
    inc r9                  ; O tamanho aumenta em um byte
    jmp contar_tamanho      ; O loop continua, mas agora comparando o próximo caracetere da msg
    