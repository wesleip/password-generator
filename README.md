# Password Generator

Gerador de senhas com interface gráfica para Linux, feito em Bash usando [yad](https://github.com/v1cont/yad).

## Dependências

- `yad` — interface gráfica
- `xclip` — copiar senha para o clipboard

```bash
# Arch/Manjaro
sudo pacman -S yad xclip

# Debian/Ubuntu
sudo apt install yad xclip
```

## Como usar

```bash
chmod +x password.sh
./password.sh
```

## Funcionalidades

- Define o tamanho da senha (mínimo 10 caracteres)
- Escolhe quais tipos de caracteres incluir: maiúsculas, minúsculas, números e símbolos
- Exibe a força da senha gerada
- Copia a senha diretamente para o clipboard
- Dicas integradas para criação de senhas seguras
