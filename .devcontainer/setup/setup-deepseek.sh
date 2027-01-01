#!/bin/bash
#
# Configura o GitHub Copilot CLI com provedor próprio (BYOK, ex.: DeepSeek).
#   - lê o .env SEM executá-lo (só as chaves permitidas)
#   - pergunta o que faltar quando há terminal
#   - abre o Copilot já configurado (quando há terminal)
#
# Uso:  bash .devcontainer/setup/setup-copilot.sh [--reconfigure] [argumentos do copilot]
#
set -Eeuo pipefail
set +x          # nunca rastrear: há segredos em variáveis
umask 077

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${ENV_FILE:-$SCRIPT_DIR/../.env}"
# se não houver .devcontainer/.env, usa o da raiz do projeto
[[ -f "$ENV_FILE" ]] || ENV_FILE="${WORKSPACE:-/workspace}/.env"

KEYS=(COPILOT_PROVIDER_TYPE COPILOT_PROVIDER_BASE_URL COPILOT_PROVIDER_API_KEY
      COPILOT_MODEL COPILOT_OFFLINE COPILOT_EFFORT)

log()  { echo "[copilot] $*"; }
warn() { echo "[copilot] AVISO: $*" >&2; }
die()  { echo "[copilot] ERRO: $*" >&2; exit 1; }

interactive() { [[ -t 0 && -t 1 ]]; }

# Lê uma chave do .env como texto puro (sem source/eval)
env_get() {
    [[ -f "$ENV_FILE" ]] || return 0
    local line value=""
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        [[ "$line" == "$1="* ]] && value="${line#*=}"
    done < "$ENV_FILE"
    if [[ "$value" == \"*\" || "$value" == \'*\' ]]; then
        value="${value:1:${#value}-2}"
    fi
    printf '%s' "$value"
}

# Grava/atualiza uma chave no .env preservando o restante
env_set() {
    local tmp line
    tmp="$(mktemp)"
    if [[ -f "$ENV_FILE" ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            [[ "$line" == "$1="* ]] || printf '%s\n' "$line"
        done < "$ENV_FILE" > "$tmp"
    fi
    printf '%s=%s\n' "$1" "$2" >> "$tmp"
    cat "$tmp" > "$ENV_FILE"
    rm -f "$tmp"
}

ask() {   # ask VARIAVEL "Pergunta" "padrão"
    local answer
    read -r -p "$2 [$3]: " answer
    printf -v "$1" '%s' "${answer:-$3}"
}

load_values() {
    local key value
    for key in "${KEYS[@]}"; do
        value="$(env_get "$key")"          # .env tem prioridade
        printf -v "$key" '%s' "${value:-${!key:-}}"
    done
    COPILOT_EFFORT="${COPILOT_EFFORT:-low}"
    [[ "$COPILOT_EFFORT" =~ ^(low|medium|high|xhigh|max)$ ]] \
        || die "COPILOT_EFFORT inválido (use low, medium, high, xhigh ou max)"
}

key_missing() {
    [[ -z "$COPILOT_PROVIDER_API_KEY" || "$COPILOT_PROVIDER_API_KEY" == "sk-sua-chave" ]]
}

configure() {
    local choice new_key save
    ask COPILOT_PROVIDER_TYPE "Tipo de provedor" "${COPILOT_PROVIDER_TYPE:-anthropic}"
    ask COPILOT_PROVIDER_BASE_URL "URL base" \
        "${COPILOT_PROVIDER_BASE_URL:-https://api.deepseek.com/anthropic}"

    echo "Modelo: 1) deepseek-flash  2) deepseek-v4-pro"
    ask choice "Escolha" "1"
    case "$choice" in
        2) COPILOT_MODEL=deepseek-v4-pro ;;
        *) COPILOT_MODEL=deepseek-flash ;;
    esac

    read -r -s -p "Chave de API (oculta; Enter mantém a atual): " new_key; echo
    [[ -z "$new_key" ]] || COPILOT_PROVIDER_API_KEY="$new_key"

    ask save "Salvar no .env? (s/n)" "s"
    if [[ "$save" == [sS] ]]; then
        local key
        for key in "${KEYS[@]}"; do
            [[ -z "${!key}" ]] || env_set "$key" "${!key}"
        done
        chmod 600 "$ENV_FILE" 2>/dev/null || warn "não consegui restringir o .env"
    fi
}

validate() {
    [[ "$COPILOT_PROVIDER_TYPE" =~ ^(anthropic|openai|azure)$ ]] \
        || die "COPILOT_PROVIDER_TYPE inválido"
    [[ "$COPILOT_PROVIDER_BASE_URL" == https://* ]] || die "a URL base precisa ser https://"
    [[ -n "$COPILOT_MODEL" ]] || die "COPILOT_MODEL não definido"
}

# Teste opcional da chave. O cabeçalho vai por stdin para não aparecer no 'ps'.
check_key() {
    [[ "$COPILOT_PROVIDER_BASE_URL" == https://api.deepseek.com/* ]] || return 0
    command -v curl >/dev/null 2>&1 || return 0
    local status
    status="$(printf 'Authorization: Bearer %s\n' "$COPILOT_PROVIDER_API_KEY" \
        | curl -s -o /dev/null -w '%{http_code}' --max-time 10 -H @- \
          https://api.deepseek.com/models)" || true
    case "$status" in
        200) log "chave do DeepSeek OK" ;;
        401) warn "o DeepSeek recusou a chave (rode com --reconfigure)" ;;
        *)   warn "não foi possível testar a chave (HTTP $status)" ;;
    esac
}

# Abre o Copilot com as variáveis do .env, sem criar outros arquivos
run_copilot() {
    local key
    for key in "${KEYS[@]}"; do
        [[ -z "${!key}" ]] || export "${key?}"
    done
    # o token do GitHub não é repassado ao agente
    unset GITHUB_TOKEN GH_TOKEN COPILOT_GITHUB_TOKEN
    exec copilot --effort "$COPILOT_EFFORT" "$@"
}

main() {
    trap 'echo "[copilot] ERRO na linha $LINENO" >&2' ERR
    log "usuário: $(id -un) | .env: $ENV_FILE"

    # no postStart o PATH pode não incluir os pacotes globais do npm
    if command -v npm >/dev/null 2>&1; then
        PATH="$(npm config get prefix 2>/dev/null)/bin:$PATH"
    fi

    local reconfigure=""
    if [[ "${1:-}" == "--reconfigure" ]]; then
        reconfigure=1
        shift
    fi

    load_values

    if [[ -n "$reconfigure" ]] || key_missing; then
        if interactive; then
            configure
        fi
    fi

    if key_missing; then
        warn "sem chave de API. Rode no terminal: bash $SCRIPT_DIR/setup-copilot.sh"
        exit 0       # não derruba o postStart
    fi

    validate
    check_key
    command -v copilot >/dev/null 2>&1 || die "copilot não encontrado (rode copilot-install.sh)"
    log "configuração OK (modelo: $COPILOT_MODEL, esforço: $COPILOT_EFFORT)"

    if interactive; then
        run_copilot "$@"
    fi
}

main "$@"
