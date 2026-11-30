# TP3.decode

Ferramente de decodificação para textos em UTF-8, implementada em Assembly. Lê arquivo de entrada, reconstrói code point Unicode, grava no arquivo de saída.

## Estrutura

- `src/tarefa3-Grupo17.asm`: Implementação da tarefa
- `in/`: Arquivos de entrada para execução do programa
- `relatorio/`: Relatório sobre o desenvolvimento da tarefa
- `esperado/`: Saídas esperadas do programa

## Compilando a ferramenta

A ferramenta tem as seguintes dependências:

- nasm
- ld

Instale as dependências e execute `make`.

## Uso da ferramenta

Se atente o nome do arquivo de entrada, o programa retorna código de erro `1` caso este não exista. Basta então executar:

    ./bin/tarefa3-Grupo17

## Testando

As entradas ficam no diretório `in` e as saídas esperadas de cada entrada ficam no diretório `esperado`. Os testes automatizados podem ser executados com:

    make test
