; grava_string_arquivo.asm
;
; Estrutura: grava_string_arquivo(int descritor_arquivo, char *buffer)
;
; Argumentos passados pela pilha (8 bytes cada):
;   [rbp + 16] = descritor do arquivo
;   [rbp + 24] = endereco de uma string terminada em NUL
;
; Retorno:
;   RAX >= 0 : total de bytes gravados
;   RAX <  0 : codigo de erro negativo retornado pelo kernel
;
; Obs:
;   A string deve conter o LF (0x0A) se ele fizer parte da saida.
;   O NUL (0x00) e usado apenas como terminador e nunca e gravado.

section .data
    nome_arquivo db "resultado.txt", 0
    mensagem    db "Teste 123", 10, 0

section .bss
    descritor resq 1

section .text
    global _start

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

grava_string_arquivo:
    ; estabelece quadro de pilha.
    push rbp
    mov  rbp, rsp

    ; preserva registradores callee-saved que esta funcao utiliza.
    push r12
    push r13
    push r14
    push r15

    ; recupera os dois argumentos.
    mov  r12, [rbp + 16]       ; descritor
    mov  r13, [rbp + 24]       ; ponteiro para o buffer

    ; conta os bytes ate o primeiro NUL, o NUL nao faz parte da contagem
    xor  r14, r14              ; quantidade de bytes = 0

.conta:
    cmp  byte [r13 + r14], 0
    je   .contagem_concluida
    inc  r14
    jmp  .conta

.contagem_concluida:
    mov  r15, r14              ; preserva o tamanho original para o retorno

.escreve:
    test r14, r14
    jz   .sucesso              ; string vazia: nenhum byte a escrever

    ; write(fd, endereco_atual, bytes_restantes)
    mov  eax, 1                ; __NR_write em Linux x86-64
    mov  rdi, r12              ; argumento 1 da syscall: fd
    mov  rsi, r13              ; argumento 2: endereco
    mov  rdx, r14              ; argumento 3: quantidade
    syscall

    ; Linux retorna -EINTR (-4) se a chamada foi interrompida
    ; antes de gravar qualquer byte. Nesse caso, tentamos novamente.
    cmp  rax, -4
    je   .escreve

    ; Qualquer outro retorno negativo representa erro.
    test rax, rax
    js   .erro

    ; write nao deve retornar zero quando ainda ha bytes pendentes.
    ; Evita um loop infinito e sinaliza EIO (-5).
    jz   .erro_escrita_zero

    ; Pode ocorrer escrita parcial: avanca o ponteiro e reduz a quantidade restante, repetindo ate concluir.
    add  r13, rax
    sub  r14, rax
    jmp  .escreve

.sucesso:
    mov  rax, r15              ; retorna o total originalmente solicitado
    jmp  .finaliza

.erro_escrita_zero:
    mov  rax, -5               ; -EIO

.erro:
    ; Em caso de erro do kernel, RAX ja contem o errno negativo.

.finaliza:
    ; Restaura os registradores e o quadro de pilha.
    pop  r15
    pop  r14
    pop  r13
    pop  r12
    mov  rsp, rbp
    pop  rbp
    ret

