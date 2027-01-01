---
name: feature-10-documentar-atualizacoes-das-pull-requests
file: feature-10-documentar-atualizacoes-das-pull-requests.md
type: feature
pr: 22
description: >
  Documentar as atualizações das PRs #13–#21 e registrar a entrega atual de documentação e ajustes do workspace.
---

# Documentar atualizações das pull requests

## Contexto / Problema

### Relatado

Foi solicitada a documentação local e remota das atualizações das pull requests existentes, além da correção da inicialização automática do workspace.

### Confirmado

Há documentos locais para as PRs #13–#21, e a PR #22 registra as alterações de documentação e workspace. O script `.vscode/init-tasks.sh` inicializa submodules recursivamente e chama o bootstrap com `--no-root --ask`, para evitar publicar o ponteiro do repositório raiz ou guardar/descartar alterações locais.

## Objetivo

Manter documentação local e remota coerente para as PRs abrangidas e tornar explícito o comportamento esperado da inicialização do workspace.

## Escopo

### Incluído

- Documentos de feature e PR em `.backlog`.
- Inicialização do workspace em `.vscode/init-tasks.sh`.
- Configuração e scripts do Dev Container relacionados à inicialização.
- Ajuste do exemplo de usuário em `playbooks/linux/jail-configurations.md`.

### Fora de escopo

- Alterações de domínio/API, Angular, Application, Repository ou AppHost.
- Alterações de conteúdo ou histórico nos submodules.
- Atualização dos quatro ponteiros de submodule enquanto faltarem referências externas verificáveis.

## Critérios de aceite

- [ ] Os documentos locais das PRs #13–#21 mantêm metadados e referências correspondentes às PRs remotas.
- [ ] A documentação da PR #22 e seu corpo remoto apresentam título, commits e estatísticas coerentes, sem frontmatter no corpo remoto.
- [ ] A tarefa de inicialização do VS Code inicializa submodules recursivamente e chama o bootstrap com `--no-root --ask`.
- [ ] Se o bootstrap estiver ausente/não executável ou uma etapa obrigatória falhar, a inicialização registra o erro e termina sem anunciar sucesso.
- [ ] Os ponteiros de submodule permanecem fora da PR enquanto suas referências externas não forem verificadas.

## Questões em aberto

- Identificar referências externas verificáveis para os commits atualmente apontados por `projects/app-ai-assistants`, `projects/prj-estacio-despesas-pessoais` e `projects/prj-pix-charge`; esses ponteiros foram preservados fora da PR #22.
