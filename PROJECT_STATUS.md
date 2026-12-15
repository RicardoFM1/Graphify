# PROJECT_STATUS — Fish a Vehicle

**Data da auditoria:** 2026-12-15
**Fase atual (CLAUDE.md §21):** fim da Fase 2 (Ambiente). A Fase 1 (Fundação) **não** foi feita: nenhum código existe.

Legenda de verificação (CLAUDE.md §2.3):
**[Insp]** verificado por inspeção · **[Studio]** testado no Roblox Studio · **[Não testado]**

---

## 1. Resumo

| Área | Estado |
|---|---|
| Mapa 3D (ilha, lago, docas, loja, garagem, arena, props, iluminação) | Construído e inspecionado visualmente |
| Scripts / gameplay | **Inexistente** — 0 scripts no place |
| RemoteEvents / RemoteFunctions | **Inexistente** |
| Interface (UI) | **Inexistente** — StarterGui vazio |
| Persistência (DataStore) | **Inexistente**, e o acesso de API do Studio está **desligado** |
| Modelos de veículos | **Inexistente** (só referências em `references/`) |
| Vara de pesca (ferramenta) | **Inexistente** (há apenas displays decorativos de varas na loja) |
| Controle de versão | **Não há** (pasta não é repositório git) |
| Documentos de controle | Este arquivo e TASKS.md; faltam CHANGELOG.md e TEST_PLAN.md |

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
| `Map/Water` | OilSlicks (manchas decorativas). O lago é **Terrain Water** (nadável) |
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
| P1 | **Acesso de API do Studio desligado** — DataStore falha com *"Studio access to APIs is not allowed"* [Studio]. Bloqueia testes de persistência. Ação do dono: Game Settings → Security → *Enable Studio Access to API Services*. | Alta |
| P2 | **Sem controle de versão.** Nenhum histórico além das versões do place. Código novo não deve ser escrito sem git. | Alta |
| P3 | Plugin Assistant mudou de versão durante a sessão — o Output pede reinício do Studio; houve um episódio de viewport preta em modo Edit. | Média |
| P4 | `rbxassetid://203785492` falha no Play ("Asset type does not match") — não está no place em modo Edit; provavelmente vem do avatar/plugin. | Baixa |
| P5 | `StreamingEnabled = true`: pontos de pesca e prédios podem não existir no cliente quando longe. Lógica de interação deve ser validada no servidor e âncoras importantes devem ser `ModelStreamingMode = Persistent`. | Média (design) |
| P6 | Mar ao redor da ilha é uma superfície sólida (anda-se sobre ela); só o lago é água real. Decisão consciente, registrar. | Baixa |
| P7 | 1.814 partes com `CastShadow = true` — irrelevante enquanto `GlobalShadows = false`; limpar se as sombras forem religadas. | Baixa |
| P8 | Desempenho (FPS, memória, celular) **nunca medido**. ~3.500 peças e malhas até 18k tris cada. | Média |
| P9 | Arena: colisores e limites existem, mas nunca foi testado dirigir um veículo nela. | — |
| P10 | Divergências de documentação: Blender 5.3 (não 4.5.17); exportação em GLB (não FBX); iluminação atual é "tarde clara cartoon" (14:48) e não "fim de tarde". | Baixa |

## 7. Referências visuais (pasta `references/`)

- **UI_LOJA / BUTTONS_ICONS:** estilo "simulator" Roblox — painéis com cantos arredondados e borda grossa escura, cabeçalho colorido, botões verdes de preço, ícones 3D brilhantes com selos ("NEW", "!", contadores), botão de fechar vermelho redondo. Paleta mais saturada que a sugerida no UI_UX_VFX_GUIDE (fundos escuros #171D25) — **decisão de direção pendente**.
- **image_tank1–6:** tanque de batalha principal (vistas ortográficas), tanque estilo soviético, tanque super-pesado, IFV de esteira, IFV moderno, APC 8×8 de rodas. Bons para Light Tank, Heavy Tank, IFV e APC do MVP.
- **image_plane*:** caças (vistas superior/frontal/lateral) — **categoria futura** (§5.2), fora do MVP.
- Faltam referências para **Military Truck** e **Humvee**.
- Várias imagens têm marca d'água de banco de imagens: usar só como referência de forma, nunca como textura. Os modelos devem ser estilizados e genéricos (sem cópia de veículos com marca).

## 8. Funcionalidades concluídas / em andamento

- Concluído: Fase 2 (Ambiente), exceto sons ambientes e medição de desempenho.
- Em andamento: nada.

## 9. Próxima etapa

Fase 1 — Fundação: controle de versão + projeto Rojo + estrutura de pastas + módulos de configuração (tarefas F-01 a F-05 em TASKS.md).
