#!/bin/bash

set -Eeuo pipefail

# ============================================================
# Sequential Repository Initialization
# ============================================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Comandos são declarados como array (um item por argumento)
INITIALIZATION=(
    git -C "$ROOT_DIR" submodule update --init .ai
)


BOOTSTRAP="${ROOT_DIR}/.ai/tools/bootstrap.sh"

# Tempo máximo (segundos) aguardando outra inicialização terminar
LOCK_TIMEOUT="${INIT_LOCK_TIMEOUT:-900}"

LOCK_FILE=""
LOG_FILE=""

# ------------------------------------------------------------
# Logging (nunca derruba o script se o log não for gravável)
# ------------------------------------------------------------

log() {
    local msg
    msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"

    if [[ -n "$LOG_FILE" ]]; then
        echo "$msg" | tee -a "$LOG_FILE" || true
    else
        echo "$msg"
    fi
}

# ------------------------------------------------------------
# Error handling
# ------------------------------------------------------------

on_error() {
    local exit_code=$?
    local line=$1

    log "ERRO: execução interrompida na linha ${line} (exit=${exit_code})"
    exit "$exit_code"
}

trap 'on_error $LINENO' ERR

# ------------------------------------------------------------
# Escolhe um diretório onde lock e log possam ser gravados
# ------------------------------------------------------------

pick_state_dir() {
    local dir

    for dir in "$ROOT_DIR" "${HOME:-}" "/tmp"; do
        [[ -n "$dir" && -d "$dir" ]] || continue

        if ( : >> "${dir}/.init-sequence.lock" ) 2>/dev/null \
            && ( : >> "${dir}/.init-sequence.log" ) 2>/dev/null; then
            echo "$dir"
            return 0
        fi
    done

    return 1
}

if ! STATE_DIR="$(pick_state_dir)"; then
    echo "ERRO: nenhum diretório gravável para lock/log (testados: $ROOT_DIR, ${HOME:-}, /tmp)" >&2
    exit 1
fi

LOCK_FILE="${STATE_DIR}/.init-sequence.lock"
LOG_FILE="${STATE_DIR}/.init-sequence.log"

if [[ "$STATE_DIR" != "$ROOT_DIR" ]]; then
    echo "AVISO: ${ROOT_DIR} sem permissão de escrita, usando ${STATE_DIR}" >&2
fi

# ------------------------------------------------------------
# Lock: aguarda outra inicialização terminar
# ------------------------------------------------------------

exec 9>>"$LOCK_FILE"

if ! flock -n 9; then
    log "AGUARDANDO: outra inicialização em execução (limite: ${LOCK_TIMEOUT}s)"
    log "Lock: $LOCK_FILE"

    if ! flock -w "$LOCK_TIMEOUT" 9; then
        log "ERRO: tempo esgotado (${LOCK_TIMEOUT}s) aguardando a outra inicialização."
        exit 1
    fi

    log "Outra inicialização terminou. Prosseguindo."
fi

# O lock é liberado automaticamente quando o script termina.
# Não remover o arquivo de lock (evita condição de corrida).

# ------------------------------------------------------------
# Validate step (script ou comando)
# ------------------------------------------------------------

validate_step() {
    local target="$1"

    # Sem "/" é um comando (git, make, npm...): precisa estar disponível
    if [[ "$target" != */* ]]; then
        if ! command -v "$target" >/dev/null 2>&1; then
            log "ERRO: comando não encontrado: $target"
            exit 1
        fi
        return 0
    fi

    # Com "/" é um script: precisa existir e ser executável
    if [[ ! -f "$target" ]]; then
        log "ERRO: script não encontrado: $target"
        exit 1
    fi

    if [[ ! -x "$target" ]]; then
        log "ERRO: script não executável: $target"
        log "Execute: chmod +x \"$target\""
        exit 1
    fi
}

# ------------------------------------------------------------
# Execute one step
# Uso: run_step "Nome" comando_ou_script [argumentos...]
# ------------------------------------------------------------

run_step() {
    local name="$1"
    shift

    log "============================================================"
    log "INICIANDO: $name"
    log "EXECUTA:   $*"
    log "============================================================"

    validate_step "$1"

    # 9>&- impede que processos filhos herdem (e segurem) o lock
    "$@" 9>&-

    log "------------------------------------------------------------"
    log "CONCLUÍDO: $name"
    log "------------------------------------------------------------"
}

# ------------------------------------------------------------
# Inicializa o submódulo. Se falhar, libera o diretório no Git
# (erro "dubious ownership") e executa mais uma vez
# ------------------------------------------------------------

add_safe_directory() {
    local dir="$1"

    # Não duplica a entrada no ~/.gitconfig
    if ! git config --global --get-all safe.directory | grep -Fxq -- "$dir"; then
        git config --global --add safe.directory "$dir"
    fi
}

initialize_submodule() {
    if ! {
        git -C "$ROOT_DIR" fetch origin &&
        git -C "$ROOT_DIR" submodule update --init --recursive --remote .ai &&
        git -C "$ROOT_DIR" submodule status --recursive
    }; then
        log "FALHOU: liberando safe.directory e executando novamente"

        add_safe_directory "$ROOT_DIR"

        git -C "$ROOT_DIR" fetch origin &&
        git -C "$ROOT_DIR" submodule update --init --recursive --remote .ai &&
        git -C "$ROOT_DIR" submodule status --recursive
    fi
}

# ------------------------------------------------------------
# Main
# ------------------------------------------------------------

log ""
log "============================================================"
log " INICIALIZAÇÃO SEQUENCIAL"
log "============================================================"
log "ROOT:  $ROOT_DIR"
log "STATE: $STATE_DIR"
log ""

# 1. Submódulo .ai (comando)
run_step "Submódulo .ai" initialize_submodule

# 2. Bootstrap (script que vem de dentro do submódulo)
run_step "Repository Bootstrap" "$BOOTSTRAP"


# ------------------------------------------------------------
# Pause antes de encerrar
# ------------------------------------------------------------
log ""
#read -r -p "Pressione ENTER para encerrar..." _
log "============================================================"
log "============================================================"
log " INICIALIZAÇÃO CONCLUÍDA COM SUCESSO"
log "============================================================"