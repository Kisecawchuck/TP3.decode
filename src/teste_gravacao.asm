; teste_gravacao.asm
; Programa de teste isolado para grava_string_arquivo.
; Gera resultado.txt com "Teste 123" seguido de LF.

default rel

global _start
extern grava_string_arquivo

section .data
    nome_arquivo db "resultado.txt", 0
    mensagem    db "Teste 123", 10, 0

section .bss
    descritor resq 1

section .text

_start:
    ; open(nome_arquivo, O_WRONLY|O_CREAT|O_TRUNC, 0666)
    mov  eax, 2
    lea  rdi, [rel nome_arquivo]
    mov  esi, 577
    mov  edx, 438
    syscall

    test rax, rax
    js   .falha
    mov  [rel descritor], rax

    ; A funcao recebe os argumentos pela pilha:
    ; empilha primeiro o segundo argumento (buffer),
    ; depois o primeiro argumento (descritor).
    lea  rax, [rel mensagem]
    push rax

    mov  rax, [rel descritor]
    push rax

    call grava_string_arquivo
    add  rsp, 16                ; caller limpa os 2 argumentos

    ; A funcao retorna valor negativo em caso de erro.
    test rax, rax
    js   .falha_ao_gravar

    ; close(descritor)
    mov  eax, 3
    mov  rdi, [rel descritor]
    syscall
    test rax, rax
    js   .falha

    ; exit(0)
    mov  eax, 60
    xor  edi, edi
    syscall

.falha_ao_gravar:
    ; Tenta fechar o arquivo antes de sair.
    mov  eax, 3
    mov  rdi, [rel descritor]
    syscall
    jmp  .falha

.falha:
    ; exit(1)
    mov  eax, 60
    mov  edi, 1
    syscall
