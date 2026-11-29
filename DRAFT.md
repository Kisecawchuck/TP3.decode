# Esboço do Relatório

## Introdução

- Arquivo fonte está em `src/tarefa3-Grupo17.asm`
- Testes estão em `in` e as saídas esperadas em `esperado`
- Testes foram automatizados

## Métodos

- Compilar tudo com `make`
- Executar testes com `make test`.

### le_string

- A primeira lia até o final do `buffer`, não é tão simples assim
- Lê até encontrar LF, EOF ou o chegar no limite de `buffer`

### escreve_string

- Itera um loop até encontrar um caractere NULL para contar o tamanho.
- Imprime a string com o tamanho resultante do loop.

### abre_arquivo

- Abre com permissão 438 (rw-rw-rw-).
- Caller decide o modo de abertura.

### fecha_arquivo

- A função mais simples da tarefa.
- Apenas uma syscall close para fechar descritor_arquivo

### le_byte_arquivo

- Lê apenas um byte de descritor_arquivo e salve em byte_arq.
- Uma função importante e elegante.

### grava_string_arquivo

- Muito parecida com escreve_string.
- Em vez de imprimir na saída padrão grava em descritor_arquivo.

### gera_string_hexadecimal

- A função mais difícil da tarefa inteira e o coração do programa.
- Atua próxima de unir_code_points.

### unir_code_points

- Une os code_points e salve em `buffer`.

## Resultados

- Vale a pena criar uma seção para cada teste.

| ASCII | Multibyte | Misto | Nihongo | Coreano | Árabe | Russo | Emojis |
|-------|-----------|-------|---------|---------|-------|-------|--------|
| == 1 byte | > 1 byte | >= 1 byte | Kanji Hiragana Katakana | Hangul | Não é alfabeto | Cirílico | 😎🚀✨|

## Dificuldades

- Escrever em Assembly é uma desafio intransponível. Verificar o resultado das modificações é difícil. Usar GDB é indispensável para verificar os valores nos registradores.
- Usar um único arquivo gerou alguns conflitos de _merge_ durante o desenvolvimento que tiveram de ser resolvidos manualmente.
- A função gera_string_hexadecimal e unir_code_points são muito complexas e deveriam ter sido divididas em duas pessoas (ou mais).
- A forma de passar parâmetros no enunciado contradiz a convenção adotada pela disciplina. Escolhemos passar todos os parâmetros pela pilha, mesmo os 6 primeiros.

## Contribuição

### Ezequiel
- le_string
- escreve_string
### Igor
- abre_arquivo
- fecha_arquivo
- Makefile
- Loop de leitura byte a byte
### Lucas
-  le_byte_arquivo
-  gera_string_hexadecimal
### Miguel
- grava_string_arquivo
- Escrever relatório
