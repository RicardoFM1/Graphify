# CHANGELOG — Fish a Vehicle

## 2026-12-15 — Fase 1 (Fundação)
- Git inicializado (`.gitignore` ignora `*.blend1`).
- Projeto Rojo (`default.project.json`) mapeando só código: `src/shared` → ReplicatedStorage.Shared, `src/server` → ServerScriptService.Server, `src/client` → StarterPlayerScripts.Client. Workspace/ServerStorage não são gerenciados pelo Rojo.
- `tools/build_for_studio.sh` + `tools/load_in_studio.luau`: envio do código ao Studio sem o plugin Rojo (o Studio bloqueia HTTP local para o MCP).
- Configurações centrais: RarityConfig, RegionConfig, VehicleCatalog (6 veículos do MVP), RodConfig (3 varas), EconomyConfig.
- `Config/Validate`: autoverificação no boot (soma das chances = 1, ids únicos, referências válidas, atributos dentro dos limites, toda raridade sorteável tem veículo em cada região). Config inválida impede o servidor de iniciar.
- Rede: `Shared.RemoteList` (lista única) + `Server.Systems.Remotes` (validação de aridade/tipo, NaN/inf rejeitados, rate limit token-bucket por jogador) + `RateLimiter`.
- `PlayerDataService`: schema v1, dados padrão, migrações, reconciliação de campos faltantes, `UpdateAsync` com retentativas e backoff, trava de sessão por JobId (espera e assume após ~15 s; trava antiga >5 min é ignorada), autosave 60 s, salvar ao sair, `BindToClose` que espera todos os salvamentos. Remote `GetProfile` devolve um snapshot do próprio perfil.
- Bootstraps de servidor e cliente com ciclo Init/Start.
- Corrigido durante o teste: leitura proibida de `OnServerInvoke`; trava de sessão não liberada ao fechar o servidor (BindToClose não esperava os saves do PlayerRemoving).
