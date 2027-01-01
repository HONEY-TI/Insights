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
- Alterações de conteúdo ou histórico nos submodules; somente os gitlinks do repositório pai são atualizados.

## Critérios de aceite

- [x] Os documentos locais das PRs #13–#21 mantêm metadados e referências correspondentes; os corpos locais correspondem aos remotos após normalizar linhas em branco nas extremidades.
- [x] A documentação da PR #22 e seu corpo remoto apresentam título, commits e estatísticas coerentes, sem frontmatter no corpo remoto.
- [x] A tarefa de inicialização do VS Code inicializa submodules recursivamente e chama o bootstrap com `--no-root --ask`.
- [ ] Se o bootstrap estiver ausente/não executável ou uma etapa obrigatória falhar, a inicialização registra o erro e termina sem anunciar sucesso.
- [x] Os SHAs apontados pelos três submodules estão publicados em `origin/main`, têm URLs externas de commit verificáveis e foram consultados na API de PRs.
- [x] Os quatro gitlinks do repositório pai usam os últimos SHAs de `origin/main` confirmados pela API do GitHub.
- [x] Para os três SHAs sem PR externa associada, o ponteiro foi atualizado para o último commit de `main` conforme autorização explícita do usuário; o ponteiro de `jail-container` mantém a referência da PR externa #7.
- [ ] O item da PR #22 está sincronizado no GitHub Project; o documento usa `pr: 22` e não mantém um Draft paralelo.

## Referências externas verificadas

- `projects/app-ai-assistants`: [`3f079f3ae605e90a85bb1adea805e0c5fff72e59`](https://github.com/HONEY-TI/app-ai-assistants/commit/3f079f3ae605e90a85bb1adea805e0c5fff72e59), alcançável por `origin/main`. A consulta de PRs associadas ao commit não retornou resultados. A PR #1 existente aponta para outro head (`37b3e2fce85450c1daa56b24538f1f6800b46df6`).
- `projects/prj-estacio-despesas-pessoais`: [`7702cfc81479fac656bd2d724c59f1d818996dd0`](https://github.com/HONEY-TI/prj-estacio-despesas-pessoais/commit/7702cfc81479fac656bd2d724c59f1d818996dd0), alcançável por `origin/main`. A consulta de PRs associadas ao commit não retornou resultados. A PR #22 aberta aponta para outro head (`1c88b963c90a6937a853f404b95629881799622e`).
- `projects/prj-pix-charge`: [`94cf288735c72e92e66efbf3d41313940a9438d4`](https://github.com/HONEY-TI/prj-infnet-pix-charge/commit/94cf288735c72e92e66efbf3d41313940a9438d4), alcançável por `origin/main`. A consulta de PRs associadas ao commit e a listagem de PRs não retornaram resultados.
- `projects/jail-container`: [`6c9a2ce8195ea238b6413939b2db7d82088fdad8`](https://github.com/HONEY-TI/jail-container/commit/6c9a2ce8195ea238b6413939b2db7d82088fdad8), alcançável por `origin/main` e associado à PR mesclada [HONEY-TI/jail-container#7](https://github.com/HONEY-TI/jail-container/pull/7).

## Questões em aberto

- Não foi encontrada PR externa associada aos três SHAs; por autorização explícita, os gitlinks foram atualizados para os últimos commits de `origin/main`, sem alegar que existam PRs para esses commits.
- O item do GitHub Project não foi sincronizado: o `gh` instalado não tem o comando `project` e o `GITHUB_TOKEN` não tem escopo `read:project`.
