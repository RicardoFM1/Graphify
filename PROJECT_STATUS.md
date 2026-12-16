# PROJECT_STATUS — Fish a Vehicle

**Data da auditoria:** 2026-12-15
**Fase atual (CLAUDE.md §21):** Fases 1–6 implementadas e testadas no Studio com 1 jogador (2026-12-15). Fase 4 completa (6 modelos, ícones, garagem 3D); Fase 5 (melhorias, simulação — revisão de balanceamento com o Dono pendente); Fase 6 (arena PvE: controle, NPC, combate, recompensas). Próximas: Fase 7 (responsividade/celular, U-01 componentes, U-06) e Fase 8 (multiplayer, persistência, segurança, desempenho). Pendências antigas: teste humano do minigame, celular e 2 jogadores.

Legenda de verificação (CLAUDE.md §2.3):
**[Insp]** verificado por inspeção · **[Studio]** testado no Roblox Studio · **[Não testado]**

---

## 1. Resumo

| Área | Estado |
|---|---|
| Mapa 3D (ilha, lago, docas, loja, garagem, arena, props, iluminação) | Construído e inspecionado visualmente |
| Scripts / gameplay | Fundação + pesca completa (estados, sorteio, minigame, captura), iscas, loja, economia básica [Studio] |
| RemoteEvents / RemoteFunctions | `GetProfile` (RemoteFunction) com validação e rate limit [Studio] |
| Interface (UI) | HUD, pesca/minigame, revelação da captura, loja (código em `src/client`) [Studio, 1 resolução] |
| Persistência (DataStore) | PlayerDataService com trava de sessão, autosave, BindToClose [Studio]. Acesso de API do Studio **ligado** |
| Modelos de veículos | 6 modelos em `ServerStorage.VehicleModels` (asset 117364752120172), ícones no catálogo [Studio] |
| Vara de pesca (ferramenta) | 3 varas Blender → Tools em `ServerStorage.Rods` (asset 105242985754001) [Studio] |
| Controle de versão | git (local, sem remoto) |
| Documentos de controle | PROJECT_STATUS, TASKS, CHANGELOG, TEST_PLAN |

---

## 2. Estrutura de arquivos (D:\Fish_a_Vehicle)

```
CLAUDE.md                 especificação central (lida integralmente)
UI_UX_VFX_GUIDE.md        guia de UI/VFX
references/               16 imagens .jfif (JPEG): tanques, IFV/APC, aviões, UI de loja, ícones
blender/
  fav_lib.py              biblioteca de modelagem (paleta, primitivas, texto, placas, ícones, finish)
  build_props.py          ~40 props (natureza, industrial, madeira, pesca)
  build_terrain.py        ilha, lago, caminhos, ilhota da arena + colisores
  build_shop.py           Fishing Shop
  build_garage.py         Vehicle Garage
  build_signs.py          placas (texto branco + ícones), flora pequena
  build_lamp.py           poste de luz
  build_oil_facility.py   instalação petrolífera
  build_oil_platform.py   plataforma offshore
  preview.py              render de pré-visualização
  Fish_a_Vehicle_Assets.blend (+ .blend1 backup automático)
exports/                  GLBs enviados ao Roblox + terrain_colliders.json
```

- Total de código Python de modelagem: ~2.080 linhas. **[Insp]**
- Nenhum arquivo Luau no disco. Nenhum `default.project.json`, `wally.toml`, `selene.toml`, `.gitignore`. **[Insp]**
- **Rojo 7.7.1** está instalado (`~/.local/bin/rojo.exe`) e o plugin `RojoManagedPlugin.rbxm` está nos plugins do Studio, mas ainda não é usado. **[Insp]**

## 3. Conexões MCP

| Ferramenta | Estado |
|---|---|
| Roblox Studio MCP | **Conectado** [Studio]. Edição, captura de tela, Play/Stop, Open Cloud (upload de assets) funcionando. Aviso no Output: *"Assistant plugin version changed… Please restart Roblox Studio"* — recomendável reiniciar o Studio. |
| Blender MCP | **Conectado** [Insp]. Blender **5.3.0** (o CLAUDE.md cita 4.5.17 — divergência de documentação, sem impacto prático). Arquivo salvo, sem alterações pendentes. |

## 4. Estado do place no Roblox Studio

- PlaceId 134466947863977, GameId 10788070880, Team Create, última versão salva: 30. **[Insp]**
- `Workspace.StreamingEnabled = true` (afeta como o cliente acessa peças do mapa — ver Riscos). **[Insp]**
- **Teste de Play [Studio]:** o jogador nasce na praça do spawn (0, 14.5, 170), sobre a área pavimentada, sem erros de script (não há scripts). Mapa renderiza corretamente no Play.

### Workspace
| Pasta | Conteúdo |
|---|---|
| `Map/Terrain` | Island (malhas Blender), Colliders (283 partes invisíveis), Sea (mar sólido), Mountains (104 rochas), Bounds (paredes invisíveis) |
| `Map/Water` | Vazio (OilSlicks removidas a pedido do dono). O lago é **Terrain Water** (nadável); pesca vale em qualquer ponto que lance nele |
| `Map/Docks` | Docas Sul/Leste/Oeste + ponte para a arena |
| `Map/OilPlatforms` | Plataformas Norte e Centro + passarela |
| `Map/Buildings` | Fishing_Shop, Vehicle_Garage, Oil_Facility |
| `Map/Vegetation` | 380 instâncias (pinheiros, árvores, arbustos, pedras, flores…) |
| `Map/Decoration` | Spawn, PathLights, Docks, Lake, Shop, Garage, OilFacility |
| `Map/BattleArena` | Walls, Cover, Decoration (arena apenas visual) |
| `InteractiveLocations` | 7 âncoras: Shop_Counter, Garage_Turntable, Garage_Pad_Left/Right, FishingSpot_South/East/West |
| `SpawnLocations` | 1 SpawnLocation |

- Contagens [Insp]: 2.031 MeshParts, 1.526 Parts, 14 luzes (0 com sombra), 0 partículas, 0 partes não ancoradas. `GlobalShadows = false`.
- `ServerStorage/PropLibrary`: 53 modelos-modelo reutilizáveis. `ServerStorage/Archimedes_Storage`: pasta vazia (deixada por plugin; inofensiva).
- `ReplicatedStorage`, `ServerScriptService`, `StarterGui`, `StarterPack`, `ReplicatedFirst`, `SoundService`: **vazios**.

### Assets publicados (Open Cloud, conta 1497569296)
| Asset | ID | Observação |
|---|---|---|
| FAV_Map | 87885987704170 (rev. 5) | ilha, placas, flora, loja, garagem |
| FAV_Props | 121327567753389 | biblioteca de props |
| FAV_Buildings | 93048818632810 | versão antiga dos prédios |
| OilPlatform | 113344950096671 | plataforma |
| FAV_LampPost | 96969296505226 | poste de luz |
| FAV_Garage | 110436388157323 | garagem corrigida |

## 5. Sistemas implementados (verificado)

**Nenhum sistema de gameplay existe.** Checado por varredura de todo o DataModel: 0 `LuaSourceContainer`, 0 Remotes. **[Insp]**

O que existe e serve ao MVP:
- Mapa completo com todas as áreas do MVP (§4.1 "Mapa inicial"): spawn, lago, docas, 3 pontos de pesca (âncoras), loja, garagem, arena, leaderboard (só a placa física). **[Insp + visual]**
- Lago nadável com rampas de saída. **[Insp]** — nado em si **[Não testado]**.
- Pipeline Blender → GLB → Open Cloud → Studio funcionando e documentado nos scripts `blender/`.

## 6. Problemas técnicos conhecidos

| # | Problema | Severidade |
|---|---|---|
| P1 | ~~Acesso de API do Studio desligado~~ **Resolvido** (perfil salvo e lido no Play em 2026-12-15). — DataStore falha com *"Studio access to APIs is not allowed"* [Studio]. Bloqueia testes de persistência. Ação do dono: Game Settings → Security → *Enable Studio Access to API Services*. | Alta |
| P2 | ~~Sem controle de versão.~~ **Resolvido** (git). Nenhum histórico além das versões do place. Código novo não deve ser escrito sem git. | Alta |
| P3 | Plugin Assistant mudou de versão durante a sessão — o Output pede reinício do Studio; houve um episódio de viewport preta em modo Edit. | Média |
| P4 | `rbxassetid://203785492` falha no Play ("Asset type does not match") — não está no place em modo Edit; provavelmente vem do avatar/plugin. | Baixa |
| P5 | `StreamingEnabled = true`: pontos de pesca e prédios podem não existir no cliente quando longe. Lógica de interação deve ser validada no servidor e âncoras importantes devem ser `ModelStreamingMode = Persistent`. | Média (design) |
| P6 | Mar ao redor da ilha é uma superfície sólida (anda-se sobre ela); só o lago é água real. Decisão consciente, registrar. | Baixa |
| P7 | 1.814 partes com `CastShadow = true` — irrelevante enquanto `GlobalShadows = false`; limpar se as sombras forem religadas. | Baixa |
| P8 | Desempenho (FPS, memória, celular) **nunca medido**. ~3.500 peças e malhas até 18k tris cada. | Média |
| P9 | Arena: colisores e limites existem, mas nunca foi testado dirigir um veículo nela. | — |
| P11 | ~~Janelas grandes encolhiam para ~0,5 no celular (texto ~6 px).~~ **Corrigido (2026-12-16):** em telas baixas a janela perde só altura (mín. 340) e o conteúdo rola. No A06 o painel de detalhes fica todo ≥10 px; Equip/Sell ficam abaixo da dobra (é preciso rolar). Loja no celular e Bestiário "???" ainda sem screenshot. | Baixa |
| P12 | Os sons nunca foram ouvidos nos testes (o MCP não reproduz áudio); o som de captura comum dura ~5 s, mais que o título (3,5 s). | Baixa |
| P13 | No Device Simulator os cliques do MCP não chegam aos botões; interações em celular só foram testadas por código. | Baixa (ferramenta) |
| P10 | Divergências de documentação: Blender 5.3 (não 4.5.17); exportação em GLB (não FBX); iluminação atual é "tarde clara cartoon" (14:48) e não "fim de tarde". | Baixa |

## 7. Referências visuais (pasta `references/`)

- **UI_LOJA / BUTTONS_ICONS:** estilo "simulator" Roblox — painéis com cantos arredondados e borda grossa escura, cabeçalho colorido, botões verdes de preço, ícones 3D brilhantes com selos ("NEW", "!", contadores), botão de fechar vermelho redondo. Paleta mais saturada que a sugerida no UI_UX_VFX_GUIDE (fundos escuros #171D25) — **decisão de direção pendente**.
- **image_tank1–6:** tanque de batalha principal (vistas ortográficas), tanque estilo soviético, tanque super-pesado, IFV de esteira, IFV moderno, APC 8×8 de rodas. Bons para Light Tank, Heavy Tank, IFV e APC do MVP.
- **image_plane*:** caças (vistas superior/frontal/lateral) — **categoria futura** (§5.2), fora do MVP.
- Faltam referências para **Military Truck** e **Humvee**.
- Várias imagens têm marca d'água de banco de imagens: usar só como referência de forma, nunca como textura. Os modelos devem ser estilizados e genéricos (sem cópia de veículos com marca).

## 8. Funcionalidades concluídas / em andamento

- Concluído: Fase 2 (Ambiente), exceto sons ambientes e medição de desempenho.
- Concluído: Fase 1 (Fundação) — testado no Studio com 1 jogador; multiplayer e dois servidores reais ainda não testados (TEST_PLAN F15–F18).
- Concluído (2026-12-15, Fase 7 parcial): janelas no estilo da Store, placas flutuantes no mapa, viagem rápida (Lake/Shop/Garage/Battle, validada no servidor), vendedor atrás do balcão, título de captura "You caught" com raridade e 1/N, sons licenciados (ProSoundEffects/APM), moedas voando até o contador, tutorial de 4 passos com dicas (pegar, equipar, batalhar, comprar melhoria). [Studio]
- Concluído: loja de Robux com produtos reais (fora de venda): Pocket Change 3746566010, Coin Bag 3746566063, Coin Chest 3746566067, Oil Baron 3746566071, passe 2x Coins 2124995444. Compra real **[Não testado]**.
- Celular: Galaxy A06 (800×360) e iPad 6ª geração testados no Device Simulator [Studio, screenshots]; toque real, retrato e aparelho físico **[Não testado]**.
- Em andamento: nada.

### Fluxo de código
- Fonte da verdade: `src/` (git). O Studio recebe o código por `sh tools/build_for_studio.sh` + `tools/load_in_studio.luau` (Edit), ou pelo plugin Rojo com `rojo serve` (clique em Connect).
- **Não editar scripts direto no Studio**: a próxima sincronização sobrescreve `Shared`, `Server` e `Client`.
- Novos serviços: ModuleScript em `src/server/Services` com `Init()`/`Start()`; carregado automaticamente pelo Bootstrap.
- Limitação de teste: `require` executado pelo MCP cria uma cópia separada dos módulos — testes de estado em jogo devem passar por remotes ou pelo DataStore.

### Decisões e limitações das Fases 4–6
- Modelos só em ServerStorage; o cliente recebe uma cópia apenas do veículo equipado (PlayerGui) para a garagem.
- Pipeline de veículos: `build_vehicles.py` → GLB → Open Cloud → `insert_asset` como `ServerStorage.FAV_Vehicles_Import` → `tools/assemble_vehicles.luau` (empacotado como ModuleScript em `content/fav_tool.rbxmx` e chamado por `require`).
- Batalha: veículos ancorados e movidos pelo servidor (sem física); torre mira sozinha; o jogador só dirige e pede o tiro. Arena compartilhada por até 4 batalhas.

### Decisões e limitações da Fase 3
- Minigame roda no cliente; o servidor só valida plausibilidade de tempo (marcado `shortcut:` no FishingService).
- Outros jogadores não veem a boia/linha de quem pesca (efeitos só locais).
- Catálogo de veículos agora só no servidor (`ServerScriptService.Server.Config.VehicleCatalog`); o cliente recebe a vista filtrada por `GetCatalog`.
- Arte do veículo no cartão é um emblema provisório até os ícones (V-03).
- Asset de varas inserido como pacote e desvinculado (as Tools em ServerStorage são cópias locais).

## 9. Próxima etapa

1. Revisão de balanceamento com o Dono (TEST_PLAN E5, BT14): a simulação mostra progressão completa em ~49 min.
2. Fase 8 parcial já possível: teste com 2 jogadores (Start Server) cobrindo pesca, garagem e duas batalhas simultâneas.
3. Fase 7: teste real no Device Emulator/aparelho (pesca por toque, Cancel/FIRE longe do pulo, modais com `UI.fit`); leaderboard A-01 feito (sessão).
