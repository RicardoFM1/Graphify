# TASKS — Fish a Vehicle

Atualizado: 2026-12-15. Fonte: CLAUDE.md + auditoria (PROJECT_STATUS.md).

Cada tarefa é pequena (≈ uma sessão), tem **dependências** e **critérios de aceitação (CA)**.
Estado: `[ ]` a fazer · `[~]` em andamento · `[x]` concluída (só com os testes aplicáveis executados — CLAUDE.md §19).
Responsável: **Dono** = só o dono do jogo pode fazer; demais = Claude.

---

## Arquitetura recomendada (resumo)

- **Código em arquivos, mapa no place.** Scripts Luau ficam em `src/` versionados com git e sincronizados por **Rojo** (já instalado). O mapa, os props e as malhas continuam no place (Team Create) e no pipeline Blender existente — o Rojo **não** gerencia o Workspace.
- **Servidor autoritativo.** Cliente só pede ações e mostra resultado. Todas as decisões (sorteio, dinheiro, inventário, dano) no servidor.
- **Serviços com ciclo `Init/Start`** carregados por um único Bootstrap, sem `_G`. Controladores no cliente com o mesmo padrão.
- **Configuração centralizada e validada** em `Shared/Config` (raridades, veículos, varas, economia), com autoverificação ao iniciar.
- **Remotes declarados num único módulo** com validação de tipos e rate limit por jogador.
- **Dados:** um `PlayerDataService` com schema versionado, `UpdateAsync`, trava de sessão, autosave e `BindToClose`; os outros serviços nunca tocam no DataStore.

```
src/
  shared/            -> ReplicatedStorage.Shared
    Config/          RarityConfig, VehicleCatalog, RodConfig, EconomyConfig, UIConfig
    Types/           tipos Luau (Profile, VehicleDef, VehicleInstance, ...)
    Util/            Signal, Maid/Trove, Random ponderado, formatação
    Net/             Remotes (definição única)
  server/            -> ServerScriptService.Server
    Bootstrap.server.luau
    Services/        PlayerData, Inventory, Economy, Fishing, Vehicle, Upgrade, Battle, Region
    Systems/         RateLimiter, Validation
  client/            -> StarterPlayer.StarterPlayerScripts.Client
    Bootstrap.client.luau
    Controllers/     UI, Fishing, FishingVFX, Inventory, Shop, Garage, Battle, Sound
    UI/Components/   PrimaryButton, VehicleCard, RarityBadge, CurrencyDisplay, ProgressBar, Modal, Notification
Workspace (place):   Map, InteractiveLocations -> FishingPoints (tags CollectionService), BattleArena, Runtime
ServerStorage:       PropLibrary, VehicleModels
```

---

## MVP

### Fase 1 — Fundação

**[x] F-01 · Habilitar API Services no Studio** — Dono
- Dep: —
- Game Settings → Security → *Enable Studio Access to API Services* (ON). Reiniciar o Studio (o plugin Assistant pediu).
- CA: um `GetAsync` de teste no servidor durante o Play não retorna erro 502/StudioAccessToApisNotAllowed.

**[x] F-02 · Controle de versão**
- Dep: —
- `git init` em `D:\Fish_a_Vehicle`, `.gitignore` (`*.blend1`, `exports/*.glb` opcional, arquivos temporários), commit inicial com docs + `blender/`.
- CA: `git status` limpo após o commit; nenhum arquivo do projeto apagado ou movido.

**[x] F-03 · Projeto Rojo (somente código)**
- Dep: F-02
- `default.project.json` mapeando `src/shared`, `src/server`, `src/client` para os serviços acima; **sem** mapear Workspace/ServerStorage.
- CA: `rojo serve` conecta pelo plugin; os 3 containers aparecem no Studio; o mapa e a PropLibrary permanecem intactos (contagem de descendentes do `Workspace.Map` igual antes/depois: 4.311).

**[x] F-04 · Bootstrap e esqueleto de serviços/controladores**
- Dep: F-03
- Bootstrap servidor/cliente que carrega módulos com `Init()` e `Start()`; serviços vazios com log de inicialização.
- CA: Play mostra no Output a inicialização de todos os serviços, sem erros/avisos; parar o Play não deixa erros.

**[x] F-05 · Configurações centrais + autoverificação**
- Dep: F-04
- `RarityConfig` (Common→Mythical: nome, cor, peso/probabilidade, ordem), `VehicleCatalog` (6 veículos do MVP com todos os campos de §4.1/§7), `RodConfig` (3 varas: FishingSpeed, Luck, ReelStrength, FishingPower com limites), `EconomyConfig`.
- Validador executado no boot: soma de probabilidades = 1 (tolerância), ids únicos, raridade existente, atributos dentro dos limites.
- CA: config válida inicia sem aviso; uma config propositalmente quebrada (teste) gera erro claro no boot.

**[x] F-06 · Camada de rede segura**
- Dep: F-04
- Módulo único de Remotes, validação de argumentos por tipo e faixa, `RateLimiter` por jogador/remote.
- CA: chamar um remote com tipo errado ou acima do limite é recusado e registrado; chamadas válidas passam.

**[x] F-07 · PlayerDataService**
- Dep: F-01, F-05
- Schema v1 (moeda, veículos, varas, melhorias, região, veículo equipado, estatísticas), dados padrão, migração por versão, `UpdateAsync` com tentativas e backoff, trava de sessão, autosave periódico, salvar ao sair e em `BindToClose`.
- CA (Studio): perfil novo é criado; alterar moeda → sair → entrar recupera o valor; falha simulada de DataStore não apaga dados e é logada; dois servidores não sobrescrevem o mesmo perfil (teste de trava).

### Fase 3 — Pesca

**[x] P-01 · Pontos de pesca**
- Dep: F-04
- Converter as 3 âncoras `FishingSpot_*` em pontos marcados por CollectionService (raio, região, ModelStreamingMode Persistent); adicionar pontos nas plataformas se desejado.
- CA: servidor lista os pontos no boot; jogador dentro do raio é detectado, fora não.

**[x] P-02 · Vara de pesca (modelo + Tool)**
- Dep: F-05
- 3 varas modeladas no Blender (estilo low-poly do mapa), exportadas e importadas; Tool sem lógica de cliente decisiva.
- CA: inspeção 3/4, frente, lateral e topo no Blender; escala correta na mão do personagem no Studio.

**[x] P-03 · FishingService (máquina de estados)**
- Dep: F-06, F-07, P-01, P-02
- Estados Idle → Casting → Waiting → Hooked → Reeling → Success/Failed → Cooldown; validação de distância, estado, frequência; cancelamento ao morrer, sair da área ou sair do jogo; limpeza de conexões.
- CA: cenários 1–7 de CLAUDE.md §17.3 passam no Studio.

**[x] P-04 · Sorteio de veículo**
- Dep: F-05, P-03
- Sorteio ponderado no servidor usando raridade + Luck da vara; ferramenta de simulação (100k capturas) que imprime a distribuição e o tempo médio por raridade.
- CA: distribuição simulada dentro de ±1% do esperado; o cliente nunca envia raridade/veículo.

**[x] P-05 · Lançamento, boia e linha (cliente, visual)**
- Dep: P-03
- Animação do lançamento, Beam da linha, boia flutuando, splash; tudo dirigido pelos eventos do servidor.
- CA: visual sincronizado com os estados; nenhuma instância sobra após 20 pescas seguidas.

**[x] P-06 · Minigame de recolhimento**
- Dep: P-03, U-01
- Minigame simples (barra de tensão/zona-alvo) que funciona com mouse, toque e gamepad; o servidor valida tempo/resultado de forma plausível.
- CA: sucesso e falha funcionam; respostas impossíveis (tempo zero, spam) são rejeitadas.

**[x] P-07 · Revelação da captura**
- Dep: P-04, P-06, V-02
- Tela de resultado com modelo/ícone, nome, raridade (cor + rótulo + efeito, não só cor) e recompensa.
- CA: resultado exibido = resultado do servidor; testar Common, Rare, Legendary e Mythical forçados em modo de teste.

**[x] P-08 · Sistema de iscas** — BaitConfig, consumo por lançamento, bônus de sorte/velocidade, seletor no HUD, compra na loja.

### Fase 4 — Veículos e inventário

**V-01 · Referências faltantes** — Dono (opcional)
- Dep: —
- Adicionar referências para Military Truck e Humvee em `references/`.
- CA: pelo menos uma imagem de cada.

**[x] V-02 · Modelos dos 6 veículos (Blender)** (`blender/build_vehicles.py`, asset 117364752120172; ver TEST_PLAN V1–V3)
- Dep: F-05 (e V-01 para caminhão/Humvee)
- Light Tank, Heavy Tank, APC, Military Truck, Humvee, IFV. Low-poly estilizado, genérico, peças separadas (Body, Turret, Cannon, LeftTrack/RightTrack ou Wheels), origem no chão, escala em studs. **Um veículo por tarefa** (V-02a…V-02f).
- CA (cada): inspeção 3/4, frente, traseira, laterais, topo; torre gira em torno do eixo certo no Studio; tris dentro do orçamento definido em F-05.

**[x] V-03 · Ícones dos veículos** (`blender/render_icons.py`; legibilidade em 64×64 não medida)
- Dep: V-02
- Ícones gerados (ViewportFrame ou render) consistentes com o estilo dos ícones de referência.
- CA: ícone legível em 64×64 e 128×128.

**[x] V-04 · InventoryService**
- Dep: F-07, F-05
- Instâncias com ID único (definição × instância × posse × equipado), adicionar/remover/equipar/desequipar/vender, duplicatas, proibir vender equipado.
- CA: cenários de CLAUDE.md §17.4 passam, incluindo reconexão.

**[x] V-05 · Garagem (exibição 3D)** (VehicleService + GarageController)
- Dep: V-02, V-04, U-01
- Veículo equipado aparece no turntable da garagem (por jogador, no cliente) e a GarageUI mostra estatísticas e equipar.
- CA: trocar o veículo equipado atualiza a garagem sem sobrar instâncias.

**[x] V-06 · Bestiário (serviço)**
- Dep: F-07, F-05, P-04
- Descobertas no perfil (VehicleId → primeira captura, total), gravadas pelo servidor na captura; o cliente recebe só silhueta/raridade/região dos não descobertos.
- CA: captura nova marca descoberta; vender o veículo não remove a descoberta; persiste após reconectar; cliente não recebe nome/atributos de veículos não descobertos.

**[~] V-07 · BestiaryUI** (ícones feitos; falta celular)
- Dep: V-06, U-01, V-03
- Grade de todo o catálogo por região, silhuetas "???" para não descobertos, progresso X/Y, detalhes com estatísticas de captura. O inventário (U-03) mostra só veículos possuídos.
- CA: progresso confere com o perfil; funciona em PC e celular.

### Fase 5 — Economia

**[~] E-01 · EconomyService** (reward/trySpend feitos) — Dep: F-07. Moeda única; funções centrais de recompensa, compra, venda e validação de saldo. CA: §17.5 (sem saldo negativo, transações simultâneas consistentes).
**[x] E-02 · Venda de veículos** — Dep: E-01, V-04. CA: valor vem do catálogo; vender equipado é recusado.
**[x] E-03 · Loja de varas** (varas, iscas e melhorias) — Dep: E-01, P-02, U-01. Interação no balcão (`Shop_Counter`) + ShopUI. CA: compra sem saldo recusada; compra válida persiste.
**[x] E-04 · Melhorias** (UpgradeConfig + loja; nível máximo/requisito pela UI ainda não exercitados) — Dep: E-01, F-05. Custo, nível, benefício, limite, requisito. CA: não passa do nível máximo; efeito aparece no sorteio/minigame.
**[~] E-05 · Simulação de balanceamento** (BalanceSim feito; **revisão com o Dono pendente**: progressão completa em ~49 min) — Dep: P-04, E-04. Script de simulação de progressão (tempo até cada vara/raridade). CA: relatório gerado e revisado com o Dono.

### Fase 6 — Batalha PvE

**[x] B-01 · Controle de veículo** (VehicleSeat; celular/gamepad não testados) — Dep: V-02, F-06. Dirigir (teclado/toque/gamepad), girar torre. CA: dirigir na arena sem atravessar paredes ou cair do mapa.
**[x] B-02 · Vida e dano** — Dep: B-01. Projéteis/dano validados no servidor; cooldown por veículo. CA: dano do cliente nunca é aceito diretamente.
**[x] B-03 · NPC adversário** (equilíbrio por pessoa pendente) — Dep: B-02. IA simples (patrulha, mira, atira). CA: NPC derrota e é derrotável.
**[~] B-04 · Fluxo da arena** (falta: tempo esgotado, sair do jogo, 2 jogadores) — Dep: B-03, V-04. Selecionar veículo → entrar → combate → vitória/derrota → recompensa única → retorno ao mapa. CA: §17.6 completo, inclusive sair no meio e recompensas duplicadas.

### Fase 7 — Interface

**U-01 · Design system** — Dep: F-04. `UIConfig` (cores, fontes, raios, bordas, tempos de animação) e componentes base (PrimaryButton, Modal, CurrencyDisplay, RarityBadge, ProgressBar, Notification). Decidir com o Dono a paleta (UI_UX_VFX_GUIDE escuro × referência saturada estilo simulator). CA: página de teste com todos os componentes em 1920×1080, 1366×768 e celular.
**U-02 · HUD** — Dep: U-01, E-01. Dinheiro, vara atual, botões de inventário/loja. CA: atualiza em tempo real; não cobre controles móveis.
**[~] U-03 · InventoryUI** (grade, raridade, quantidade, filtro, detalhes feitos; falta celular e ícones) — Dep: U-01, V-03, V-04. Grade, raridade, quantidade, filtros, detalhes. CA: §17.4 "atualizar interface".
**U-04 · ShopUI / UpgradeUI** — Dep: U-01, E-03, E-04.
**[x] U-05 · BattleUI** (1 resolução) — Dep: U-01, B-04.
**[~] U-06 · Responsividade** (MinScale 0,7 + `UI.fit` nos modais; FIRE longe do pulo; falta teste no Device Emulator/aparelho) — Dep: U-02…U-05. CA: todas as telas testadas nas resoluções de UI_UX_VFX_GUIDE §11.

### Fase 2 — Ambiente (pendências)

**[x] A-01 · Leaderboard funcional** (painel na interface com botão; sessão; global depois) — Dep: F-07. SurfaceGui na placa TOP CATCHES (sessão no MVP; global depois). CA: mostra os 5 melhores e atualiza.
**A-02 · Sons ambientes** — Dep: F-04. Vento, água, maquinário perto da instalação. CA: volumes balanceados; sem loops sobrepostos.
**A-03 · Medição de desempenho** — Dep: —. MicroProfiler/estatísticas em PC e emulação de celular. CA: números registrados no PROJECT_STATUS; ações de otimização listadas se FPS < 60 no PC.

### Fase 8 — Validação

**[x] Q-01 · CHANGELOG.md e TEST_PLAN.md** — Dep: F-02. Criar os dois documentos exigidos por CLAUDE.md §20.
**Q-02 · Teste multiplayer (2+ jogadores, Start Server)** — Dep: P-07, V-04, E-03, B-04. CA: §17.7.
**Q-03 · Teste de persistência completo** — Dep: F-07 e todos os serviços com dados.
**Q-04 · Revisão de segurança dos Remotes** — Dep: todos os remotes.

---

## Melhorias (pós-MVP estável)
- Pontos de pesca especiais nas plataformas offshore.
- Mar nadável ao redor da ilha (hoje é superfície sólida).
- Níveis de qualidade de VFX.

## Futuras atualizações (CLAUDE.md §5 — não iniciar antes do MVP)
- Regiões: margem, plataforma offshore, abismo de petróleo, base submersa.
- Categorias: helicópteros, aviões (referências `image_plane*` já existem), navios, experimentais.
- PvP, trocas, eventos, missões diárias, conquistas, leaderboards globais.

## Bugs / pendências conhecidas
- [ ] Revisar com o Dono a economia (TEST_PLAN E5) e a dificuldade do NPC (BT14) — ajustar só `EconomyConfig`/`FishingConfig`/`UpgradeConfig`/`BattleConfig`
- [ ] Veículos espelhados pelo importador: `LeftTrack` fica à direita no Studio (só nome; visual simétrico)
- [ ] Batalhas simultâneas compartilham a arena: veículos de batalhas diferentes atravessam-se (sem colisão entre batalhas)
- [ ] Pesca: teste humano do minigame (equilíbrio), celular/gamepad, 2 jogadores (TEST_PLAN U2–U4)
- [x] Mover VehicleCatalog para o servidor (§8.1) junto com V-06
- [ ] Fase 1: testar dois servidores disputando o mesmo perfil e saída durante o carregamento (TEST_PLAN F15–F17)
- [x] P1 API Services desligado (→ F-01) — ligado
- [ ] P3 Reiniciar o Studio (aviso do plugin Assistant)
- [ ] P4 Investigar `rbxassetid://203785492` no Play
- [ ] P5 Definir política de StreamingEnabled para pontos interativos (→ P-01)
- [ ] P8 Desempenho não medido (→ A-03)
- [ ] Atualizar CLAUDE.md: Blender 5.3, exportação GLB (decisão do Dono)
