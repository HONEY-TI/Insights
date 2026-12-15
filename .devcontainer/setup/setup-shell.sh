#!/bin/bash

# ==========================================================
# Usuário atual
# ==========================================================

USERNAME="${USERNAME:-node}"

if id "$USERNAME" >/dev/null 2>&1; then
    CURRENT_USER="$USERNAME"
else
    CURRENT_USER="$(id -un 2>/dev/null || id -u)"
fi

readonly CURRENT_USER

# ==========================================================
# Terminal
# ==========================================================

export TERM="${TERM:-xterm-256color}"
export COLORTERM="${COLORTERM:-truecolor}"

# ==========================================================
# Escolhe o shell (bash tem prioridade)
# ==========================================================

configured_shell="$(getent passwd "$CURRENT_USER" 2>/dev/null | cut -d: -f7)"

for candidate in \
    /bin/bash \
    /usr/bin/bash \
    "$(command -v bash 2>/dev/null)" \
    "$configured_shell" \
    "${SHELL:-}" \
    "$(command -v sh 2>/dev/null)"; do

    case "$candidate" in
        ""|*/nologin|*/false) continue ;;
    esac

    if [ -x "$candidate" ]; then
        user_shell="$candidate"
        break
    fi
done

if [ -z "$user_shell" ]; then
    echo "[open-user-shell] Nenhum shell encontrado para $CURRENT_USER." >&2
    exit 127
fi

shell_name="${user_shell##*/}"

if [ "$shell_name" != "bash" ]; then
    echo "[open-user-shell] bash não encontrado, usando $shell_name" >&2
fi

# ==========================================================
# Título e início do shell
# ==========================================================

export SHELL_TITLE="$shell_name"

if [ "$shell_name" = "bash" ]; then
    # Reaplica o título a cada prompt (vence o PS1 do ~/.bashrc)
    export PROMPT_COMMAND='printf "\033]0;%s\007" "$SHELL_TITLE"'
fi

[ -t 1 ] && printf '\033]0;%s\007' "$SHELL_TITLE"

exec "$user_shell" -l