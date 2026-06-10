#!/usr/bin/env bash

if [[ -t 1 ]]; then
  nohup "$0" > /dev/null 2>&1 &
  exit 0
fi

command -v yad   >/dev/null 2>&1 || { echo "Erro: yad não instalado."   >&2; exit 1; }
command -v xclip >/dev/null 2>&1 || { echo "Erro: xclip não instalado." >&2; exit 1; }

readonly MAIUSCULAS="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
readonly MINUSCULAS="abcdefghijklmnopqrstuvwxyz"
readonly NUMEROS="0123456789"
readonly SIMBOLOS='!@#$%^&*()_+-=[]{}|;:,.<>?'

calcular_forca() {
    local senha="$1" charset_size=0

    [[ $senha =~ [A-Z]        ]] && (( charset_size += ${#MAIUSCULAS} ))
    [[ $senha =~ [a-z]        ]] && (( charset_size += ${#MINUSCULAS} ))
    [[ $senha =~ [0-9]        ]] && (( charset_size += ${#NUMEROS}    ))
    [[ $senha =~ [^A-Za-z0-9] ]] && (( charset_size += ${#SIMBOLOS}  ))

    (( charset_size == 0 )) && { echo "Muito fraca"; return; }

    awk -v len="${#senha}" -v cs="$charset_size" 'BEGIN {
        e = len * log(cs) / log(2)
        if      (e < 40)  print "Muito fraca"
        else if (e < 60)  print "Fraca"
        else if (e < 80)  print "Boa"
        else if (e < 100) print "Forte"
        else              print "Muito forte"
    }'
}

gerar_senha() {
    local comprimento=$1 maiusculas=$2 minusculas=$3 numeros=$4 simbolos=$5
    local charset=""

    [[ $maiusculas == "TRUE" ]] && charset+="$MAIUSCULAS"
    [[ $minusculas == "TRUE" ]] && charset+="$MINUSCULAS"
    [[ $numeros    == "TRUE" ]] && charset+="$NUMEROS"
    [[ $simbolos   == "TRUE" ]] && charset+="$SIMBOLOS"
    [[ -z $charset ]] && charset="$MAIUSCULAS$MINUSCULAS$NUMEROS$SIMBOLOS"

    # Garante pelo menos um caractere de cada tipo selecionado
    local obrigatorios=""
    [[ $maiusculas == "TRUE" ]] && obrigatorios+="$(tr -dc "$MAIUSCULAS" < /dev/urandom | head -c1)"
    [[ $minusculas == "TRUE" ]] && obrigatorios+="$(tr -dc "$MINUSCULAS" < /dev/urandom | head -c1)"
    [[ $numeros    == "TRUE" ]] && obrigatorios+="$(tr -dc "$NUMEROS"    < /dev/urandom | head -c1)"
    [[ $simbolos   == "TRUE" ]] && obrigatorios+="$(tr -dc "$SIMBOLOS"   < /dev/urandom | head -c1)"

    local restante=$(( comprimento - ${#obrigatorios} ))
    local senha="${obrigatorios}$(tr -dc "$charset" < /dev/urandom | head -c "$restante")"

    # Embaralha para não deixar os obrigatórios sempre no início
    senha=$(fold -w1 <<< "$senha" | shuf | tr -d '\n')

    echo "$senha"
}

mostrar_dicas() {
    yad --title="Dicas para Senhas Fortes" \
        --text="Práticas recomendadas:\n\n- Longa: Pelo menos 10 caracteres.\n- Complexa: Misture maiúsculas, minúsculas, números e símbolos.\n- Exclusiva: Use uma senha única por conta.\n\nEvite senhas comuns como '123456' ou 'senha'.\nCombine com antivírus e gerenciador de senhas." \
        --button="Fechar:1" >/dev/null 2>&1
}

while true; do
    opcoes=$(yad --title=" Password Generate" \
                  --text="Crie senhas fortes e seguras!" \
                  --form \
                  --field="Tamanho da Senha:NUM" 16 10 100 \
                  --field="Incluir Maiúsculas:CHK" TRUE \
                  --field="Incluir Minúsculas:CHK" TRUE \
                  --field="Incluir Números:CHK" TRUE \
                  --field="Incluir Símbolos:CHK" TRUE \
                  --button="Mostrar Dicas:2" \
                  --button=" Gerar Senha:0" \
                  --button=" Cancelar:1" 2>/dev/null)

    case $? in
        1) break ;;
        2) mostrar_dicas; continue ;;
    esac

    IFS='|' read -r comprimento incluir_maiusculas incluir_minusculas incluir_numeros incluir_simbolos <<< "$opcoes"

    if ! [[ $comprimento =~ ^[0-9]+$ ]] || (( comprimento < 10 )); then
        yad --error --text="Tamanho inválido. Use pelo menos 10 caracteres." 2>/dev/null
        continue
    fi

    senha_gerada=$(gerar_senha "$comprimento" "$incluir_maiusculas" "$incluir_minusculas" "$incluir_numeros" "$incluir_simbolos")
    forca=$(calcular_forca "$senha_gerada")

    yad --title="Senha Gerada" \
        --text="Senha: $senha_gerada\n\nForça: $forca" \
        --entry --entry-text="$senha_gerada" --entry-hidden \
        --button="Copiar para Clipboard:2" \
        --button="Gerar Nova:3" \
        --button="Fechar:1" 2>/dev/null

    case $? in
        1) break ;;
        2) printf '%s' "$senha_gerada" | xclip -selection clipboard 2>/dev/null
           yad --info --text="Senha copiada para o clipboard!" 2>/dev/null ;;
    esac
done
