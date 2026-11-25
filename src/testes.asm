section .data
    msg db "Ola, mundo!", 0Ah, 0

section .text
    global _start

_start:
    push msg
    call escreve_string
    add rsp, 8

    mov rax, 60
    mov rdi, 0
    syscall

escreve_string:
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
    