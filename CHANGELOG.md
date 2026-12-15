# CHANGELOG — Fish a Vehicle

## 2026-12-15 — Fase 3 (Pesca) + iscas
- **Varas (Blender, `blender/build_rods.py`)**: Basic (vermelha), Intermediate (azul), Advanced (preta/dourada), no estilo de `references/rod1.jfif` — vara telescópica com colares pretos, cabos EVA, anéis cromados, guias, molinete com carretel colorido, alça de arame e manivela. ~4,4k–5,4k tris cada. Exportadas em `exports/FAV_Rods.glb`, asset Open Cloud **105242985754001**. Montadas como Tools em `ServerStorage.Rods` (Handle invisível na mão, attachments `RodTip` e `Reel`, Grip calibrado).
- **Configs**: `BaitConfig` (4 iscas consumíveis em pacotes), `FishingConfig` (tempos, minigame, sorte, recompensa por raridade), `UIConfig` (tokens de design). Validador cobre iscas e tabelas por raridade.
- **Servidor**: `FishingService` (máquina de estados Idle→Casting→Waiting→Bite→Reeling→Success/Failed→Cooldown, validação de vara equipada, ponto de pesca, direção da água, tempo de reação, tempo mínimo de recolhimento; cancela ao morrer, guardar a vara ou sair do ponto; entrega a vara no Backpack), `CatchRoll` (sorteio ponderado + sorte + simulação), `EconomyService`, `InventoryService` (adicionar veículo + descoberta do Bestiário), `ShopService` (compra de varas e iscas no balcão, ProximityPrompt).
- **Perfil**: campos `Baits` e `EquippedBait` (10 Oil Worms iniciais). Snapshot do perfil enviado ao cliente por `ProfileChanged`.
- **Cliente**: `UI` (kit de componentes com escala automática), `State`, `HudController` (dinheiro, local, cartão da vara, seletor de iscas, notificações), `FishingController` (botão CAST/HOOK!/REEL, boia, linha Beam, respingos, minigame de tensão), `CatchRevealController` (cartão "YOU CAUGHT" por raridade), `ShopController`.
- Corrigidos durante os testes: `Radius` passado como propriedade de botão; glifos ✦/✕ inexistentes na fonte; ordem do selo NEW!.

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
