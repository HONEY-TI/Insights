#!/bin/bash

set -Eeuo pipefail

# ============================================================
# Sequential Repository Initialization
# ============================================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Comandos são declarados como array (um item por argumento)
# --recursive garante que submodules aninhados também sejam inicializados
INITIALIZATION=(git -C "$ROOT_DIR" submodule update --init --recursive)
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

# Em containers o workspace pode pertencer a outro usuário; o curinga
# evita que a IDE (git status) falhe antes mesmo deste script rodar.
allow_all_safe_directories() {
    add_safe_directory '*'
}

# Configura um repositório Git para rodar dentro do container:
# - safe.directory (diretórios de outro dono)
# - core.filemode=false (o filesystem pode não preservar o bit executável,
#   o que deixaria submodules "sujos" apenas por mudança de modo)
configure_repository() {
    local repo="$1"

    add_safe_directory "$repo"

    # Só existe repositório Git para configurar após a inicialização
    if git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
        git -C "$repo" config core.filemode false
    fi
}

# Aplica configure_repository no repositório e em todos os
# submodules já existentes (inclusive aninhados)
configure_repositories() {
    local repo="$1"
    local path

    configure_repository "$repo"

    while IFS= read -r path; do
        [[ -n "$path" ]] || continue
        path="${repo}/${path}"

        configure_repository "$path"

        if [[ -d "$path" && -f "${path}/.gitmodules" ]]; then
            configure_repositories "$path"
        fi
    done < <(
        git -C "$repo" config -f .gitmodules \
            --get-regexp '^submodule\..*\.path$' 2>/dev/null \
            | awk '{print $2}'
    )
}

initialize_submodules() {
    # Configura antes de qualquer operação do Git: em containers os
    # submodules costumam pertencer a outro usuário e perder o bit executável.
    allow_all_safe_directories
    configure_repositories "$ROOT_DIR"

    if ! "${INITIALIZATION[@]}"; then
        log "FALHOU: reconfigurando todos os submodules e executando novamente"

        configure_repositories "$ROOT_DIR"

        "${INITIALIZATION[@]}"
    fi

    # Submodules aninhados recém-inicializados também precisam de ajuste
    configure_repositories "$ROOT_DIR"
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

# 1. Submódulos (comando)
run_step "Submódulos" initialize_submodules

# 2. Bootstrap em modo seguro para a tarefa automática do VS Code:
# não publica ponteiros do repositório raiz nem guarda/descarta alterações locais.
run_step "Repository Bootstrap" "$BOOTSTRAP" --no-root --ask

log ""
log "============================================================"
log " INICIALIZAÇÃO CONCLUÍDA COM SUCESSO"
log "============================================================"