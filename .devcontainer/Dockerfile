FROM alexfariakof/node-base:latest AS base
USER root
ARG USERNAME=node
ENV USERNAME=${USERNAME}
ARG WORKSPACE=/workspace
ENV WORKSPACE=${WORKSPACE}

# ==========================================
# Dependências do sistema
# ==========================================
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
    xterm \
    gh \
    openssh-client \
    jq \
    xauth \
    xclip \
    xsel \
    bubblewrap \
    wget \
    procps \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*



# =============================================================================
# SSH, VS Code e chaves do ADB
# =============================================================================
RUN mkdir -p /home/${USERNAME}/.ssh /home/${USERNAME}/.vscode-server /home/${USERNAME}/.android \
    && chown -R ${USERNAME}:${USERNAME} /home/${USERNAME}/.ssh /home/${USERNAME}/.vscode-server /home/${USERNAME}/.android \
    && chmod 700 /home/${USERNAME}/.ssh /home/${USERNAME}/.vscode-server /home/${USERNAME}/.android


RUN mkdir -p /home/${USERNAME}/.vscode-server  \
    && chown -R ${USERNAME}:${USERNAME} /home/${USERNAME}/.vscode-server  \
    && chmod 700 /home/${USERNAME}/.vscode-server

# =============================================================================
# STEP 4 Scripts de configuração
# =============================================================================
#COPY .devcontainer/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
COPY .devcontainer/setup /usr/local/bin/setup
COPY .devcontainer/tools /usr/local/bin/tools

#RUN chmod +x /usr/local/bin/docker-entrypoint.sh \
RUN  chmod +x /usr/local/bin/setup/*.sh \
    && chmod +x /usr/local/bin/tools/*.sh
ENV PATH="/usr/local/bin/tools:${PATH}"
ENV PATH="/usr/local/bin/setup:${PATH}"

# =============================================================================
#  STEP 5 - Permissões
# =============================================================================
RUN echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers
RUN echo "${USERNAME} ALL=(root) NOPASSWD: /usr/local/bin/tools/tool-install.sh,  /usr/local/bin/setup/start.sh \
    /usr/local/bin/setup/setup-shell.sh" \
    > /etc/sudoers.d/${USERNAME}-dev \
    && chmod 0440 /etc/sudoers.d/${USERNAME}-dev

    RUN sudo useradd -D -s /bin/bash

# =============================================================================
# 🔄 AUTO SWITCH — ROOT ➜ node
# =============================================================================
#  📌 false = DESATIVADO | true = ATIVADO
#=============================================================================
ARG ENABLE_SWITCH_USER=true
ENV ENABLE_SWITCH_USER=${ENABLE_SWITCH_USER}

RUN if [ "${ENABLE_SWITCH_USER}" = "true" ]; then \
        echo "🔄 Configurando auto switch: root ➜ node"; \
        printf '%s\n' \
            'if [ "${AUTO_SWITCHED}" != "1" ]; then' \
            '    export AUTO_SWITCHED=1' \
            '    exec su --whitelist-environment=VSCODE_IPC_HOOK_CLI,REMOTE_CONTAINERS_IPC,BROWSER,GIT_ASKPASS,VSCODE_GIT_ASKPASS_NODE,VSCODE_GIT_ASKPASS_MAIN,VSCODE_GIT_IPC_HANDLE -l node' \
            'fi' \
            > /root/.switch_user; \
        echo "source /root/.switch_user" >> /root/.bashrc; \
        echo "source /root/.switch_user" >> /root/.bash_profile; \
        echo ". /root/.switch_user" >> /root/.profile; \
    else \
        echo "⏭️  Auto switch root ➜ node: DESATIVADO"; \
    fi

WORKDIR ${WORKSPACE}
ENTRYPOINT [".devcontainer/docker-entrypoint.sh"]
