#!/usr/bin/env bash

if [[ -t 1 ]]; then
  nohup "$0" > /dev/null 2>&1 &
  exit 0
fi

command -v yad >/dev/null 2>&1 || { echo "Erro: Yad não instalado." >&2; exit 1; }
command -v xclip >/dev/null 2>&1 || { echo "Erro: xclip não instalado." >&2; exit 1; }

calcular_forca() {
    local senha="$1"
    local comprimento=${#senha}
    local charset_size=0
    local maiusculas="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    local minusculas="abcdefghijklmnopqrstuvwxyz"
    local numeros="0123456789"
    local simbolos="!@#$%^&*()_+-=[]{}|;:,.<>?"
    
    [[ $senha =~ [A-Z] ]] && ((charset_size += ${#maiusculas}))
    [[ $senha =~ [a-z] ]] && ((charset_size += ${#minusculas}))
    [[ $senha =~ [0-9] ]] && ((charset_size += ${#numeros}))
    [[ $senha =~ [^A-Za-z0-9] ]] && ((charset_size += ${#simbolos}))
    
    if (( charset_size > 0 )); then
        awk "BEGIN {
            e = $comprimento * log($charset_size) / log(2)
            if (e < 40) print \"Muito fraca\"
            else if (e < 60) print \"Fraca\"
            else if (e < 80) print \"Boa\"
            else if (e < 100) print \"Forte\"
            else print \"Muito forte\"
        }"
    else
        echo "Muito fraca"
    fi
}

gerar_senha() {
    local comprimento=$1
    local incluir_maiusculas=$2
    local incluir_minusculas=$3
    local incluir_numeros=$4
    local incluir_simbolos=$5
    
    local maiusculas="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    local minusculas="abcdefghijklmnopqrstuvwxyz"
    local numeros="0123456789"
    local simbolos="!@#$%^&*()_+-=[]{}|;:,.<>?"
    
    local charset=""
    [[ $incluir_maiusculas == "TRUE" ]] && charset+="$maiusculas"
    [[ $incluir_minusculas == "TRUE" ]] && charset+="$minusculas"
    [[ $incluir_numeros == "TRUE" ]] && charset+="$numeros"
    [[ $incluir_simbolos == "TRUE" ]] && charset+="$simbolos"
    
    if [[ -z $charset ]]; then
        charset="$maiusculas$minusculas$numeros$simbolos"
    fi
    
    local senha=$(head -c "$((comprimento * 2))" /dev/urandom | tr -dc "$charset" 2>/dev/null | head -c "$comprimento")
    
    if (( ${#senha} < comprimento )); then
        senha=$(echo "$charset" | fold -w1 | shuf | tr -d '\n' | head -c "$comprimento")
    fi
    
    if [[ $incluir_maiusculas == "TRUE" && ! $senha =~ [A-Z] ]]; then
        senha=$(echo "${senha:0:-1}$(echo "$maiusculas" | fold -w1 | shuf -n1)")
    fi
    if [[ $incluir_minusculas == "TRUE" && ! $senha =~ [a-z] ]]; then
        senha=$(echo "${senha:0:-1}$(echo "$minusculas" | fold -w1 | shuf -n1)")
    fi
    if [[ $incluir_numeros == "TRUE" && ! $senha =~ [0-9] ]]; then
        senha=$(echo "${senha:0:-1}$(echo "$numeros" | fold -w1 | shuf -n1)")
    fi
    if [[ $incluir_simbolos == "TRUE" && ! $senha =~ [^A-Za-z0-9] ]]; then
        senha=$(echo "${senha:0:-1}$(echo "$simbolos" | fold -w1 | shuf -n1)")
    fi
    
    senha=$(echo "$senha" | fold -w1 | shuf | tr -d '\n')
    
    echo "$senha"
}

mostrar_dicas() {
    yad --title="Dicas para Senhas Fortes" \
        --text="Práticas recomendadas:\n\n- Longa: Pelo menos 10 caracteres.\n- Complexa: Misture maiúsculas, minúsculas, números e símbolos.\n- Exclusiva: Use uma senha única por conta.\n\nEvite senhas comuns como '123456' ou 'senha'.\nCombine com antivírus e gerenciador de senhas." \
        --button="Fechar:1" >/dev/null 2>&1
}

while true; do
    opcoes=$(yad --title=" Password Generate" \
                  --text="Crie senhas fortes e seguras!" \
                  --form --field="Tamanho da Senha:NUM" 16 10 100 \
                  --field="Incluir Maiúsculas:CHK" TRUE \
                  --field="Incluir Minúsculas:CHK" TRUE \
                  --field="Incluir Números:CHK" TRUE \
                  --field="Incluir Símbolos:CHK" TRUE \
                  --button="Mostrar Dicas:2" \
                  --button=" Gerar Senha:0" \
                  --button=" Cancelar:1" 2>/dev/null)

    yad_exit=$?

    if [[ $yad_exit == 2 ]]; then
        mostrar_dicas
        continue
    fi

    if [[ $yad_exit != 0 ]]; then
        break
    fi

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
        2) echo -n "$senha_gerada" | xclip -selection clipboard 2>/dev/null
           yad --info --text="Senha copiada para o clipboard!" 2>/dev/null ;;
        3) continue ;; 
    esac
done
