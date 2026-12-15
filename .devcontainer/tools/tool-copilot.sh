#!/bin/bash
#
# Instala o GitHub Copilot CLI (@github/copilot) via npm.
# Requer Node.js 22+.
#
set -Eeuo pipefail

readonly NODE_MIN_MAJOR=22
readonly COPILOT_PACKAGE="${COPILOT_PACKAGE:-@github/copilot}"

log() {
    echo "[copilot] $*"
}

copilot_install() {
    if command -v copilot >/dev/null 2>&1; then
        log "✅ Copilot já instalado: $(copilot --version | head -n 1)"
        return 0
    fi

    command -v node >/dev/null 2>&1 || {
        log "❌ node não encontrado (requer Node.js ${NODE_MIN_MAJOR}+)."
        return 1
    }

    command -v npm >/dev/null 2>&1 || {
        log "❌ npm não encontrado."
        return 1
    }

    local node_major
    node_major="$(node -p 'process.versions.node.split(".")[0]')"
    if (( node_major < NODE_MIN_MAJOR )); then
        log "❌ Node.js ${node_major} detectado; o Copilot CLI requer ${NODE_MIN_MAJOR}+."
        return 1
    fi

    log "🚀 Instalando Copilot CLI..."

    # Instalação global exige root; se não for root, tenta via sudo
    local SUDO=""
    if [[ "$(id -u)" -ne 0 ]] && command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    fi

    $SUDO npm install -g "${COPILOT_PACKAGE}@latest" || {
        log "❌ Falha ao instalar Copilot CLI."
        return 1
    }

    hash -r   # limpa o cache de comandos do bash

    if ! command -v copilot >/dev/null 2>&1; then
        log "❌ Executável copilot não encontrado no PATH."
        log "   prefix do npm: $(npm config get prefix)"
        return 1
    fi

    local version
    version="$(copilot --version | head -n 1)" || {
        log "❌ Falha ao validar Copilot CLI."
        return 1
    }

    [[ -n "$version" ]] || {
        log "❌ Versão do Copilot CLI vazia."
        return 1
    }

    log "✅ Copilot CLI instalado e validado: $version"
}

copilot_install