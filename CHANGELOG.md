# CHANGELOG — Fish a Vehicle


## 2026-12-16
- Inventário e Bestiário: nome, raridade, origem, descrição e status dos veículos maiores (status 13–14 → 19–20 px, barras mais grossas); botões Equip/Sell maiores; título e raridade dos cards maiores.
- Pesca no celular: segurar a tela carrega o lançamento e soltar lança. Antes o Roblox só disparava a ferramenta ao soltar o dedo, então só dava para tocar. Arrastar o dedo para girar a câmera cancela a carga.
- Janelas no celular: em vez de encolher a janela inteira (texto ~6 px), telas baixas tiram só altura da janela e o conteúdo rola. Painéis de detalhe (inventário, loja) rolam.
## 2026-12-15 — Sons, moedas voando, tutorial completo e ajuste para celular
- **Sons** (`UIConfig.Sounds` + `src/client/Sfx.luau`): só bibliotecas licenciadas pela Roblox. Moedas: ProSoundEffects "Coins Or Keys Jingle 6". Captura comum: APM "Spinning Around (b)". Epic / Legendary / Mythical: APM "Victorious Journey Sting", "Global Success StingA", "Winning Spirit". Tocados localmente com `PlayLocalSound` e pré-carregados.
- **Moedas voando**: ganhos (captura, venda, batalha, Robux) viram 3–8 moedas que voam até o contador; o número sobe quando a primeira chega, com som e um "pop" no ícone. Moedas de captura saem da linha "+N coins" do título (o servidor manda o saldo antes do Success, então o HUD segura o valor até o título aparecer; libera sozinho em 15 s). Gastos só atualizam o número.
- **Tutorial**: 4 passos com uma dica de "como fazer" embaixo do texto grande. Pegar um veículo (lançar, fisgar, recolher), equipar na garagem, vencer uma batalha, comprar uma melhoria na loja (por último, porque o dinheiro inicial não paga a melhoria mais barata). "Click" vira "Tap" em telas de toque. Jogadores antigos que nunca compraram melhoria vão ver o passo novo.
- **Celular**: `UIConfig.MinScale` 0,7 → 0,6 (a coluna da esquerda cortava o STORE no Galaxy A06). Em tela de toque, a coluna de teleporte fica no topo, menor, longe do botão de pulo. O título de captura encolhe nomes longos (`TextScaled`, máximo 64). Rótulos dos botões laterais 12 → 16, do teleporte → 18 e da vara 12 → 15 (antes ficavam com 7–9 px no celular). Dica do tutorial com texto de toque ("hold the screen").
- Temporizador de segurança das moedas ligado a cada captura (não libera as moedas de outra captura).

## 2026-12-15 — Chão, vara, viagem rápida, vendedor, produtos Robux e título de captura
- **Chão** (no place, não no git): `GrassTop` estava em Y 5,5 e deslocado; voltou para Y 10 alinhado com `GrassSide`. O plano `SeaWater` passava por baixo do lago (faixa verde/azul na borda): virou 4 faixas com um buraco sobre o lago. Peças de `Island` e `Sea` travadas (`Locked`) contra arrastos acidentais.
- **Vara torta depois da pesca**: `updateRod` usa `Tool.Grip` como ângulo de repouso em vez de um C1 guardado (que às vezes era anterior ao Grip do servidor).
- **Viagem rápida**: `TravelService` + remote `Travel` (só a chave do destino; servidor checa vivo, fora de batalha, 3 s de intervalo) e botões Lake / Shop / Garage / Battle na lateral direita (`WaypointConfig.Travel`). Ícones novos `Travel_garage` e `Travel_battle`.
- **Vendedor** atrás do balcão, com o tampo na cintura e camisa azul; o prompt alcança 15 studs.
- **Robux**: criados (fora de venda) os produtos Pocket Change 3746566010, Coin Bag 3746566063, Coin Chest 3746566067, Oil Baron 3746566071 e o passe 2x Coins 2124995444; IDs em `StoreConfig`.
- **Captura**: o cartão "YOU CAUGHT" virou um título grande no topo, "You caught <Nome>" com o nome na cor da raridade e "RARIDADE - 1/N" embaixo, com o N subindo como um contador. Some sozinho em 3,5 s.
- HUD da vara: nome em até duas linhas, sem passar por baixo do botão da isca.

## 2026-12-15 — Painéis no estilo da Store, placas do mapa e tutorial
- Inventory, Bestiary e Top Catches agora usam `UI.window` (moldura azul, título grande, X, abas com ícone). Textos sem "·" e maiores.
- Tokens `Panel`, `PanelDark` e `Stroke` passaram para a paleta azul da Store: HUD, pesca, revelação e batalha seguem o mesmo visual.
- `WaypointController` + `WaypointConfig`: placas gigantes flutuando sobre Fishing Lake, Fishing Shop, Garage e Battle Arena (nome com contorno + seta amarela, balançando).
- Tutorial: texto grande no topo (estilo `references/UI/Tutorial_signs.jpg`) e uma trilha de setas animada do pé do jogador até o lugar do passo atual. Passos: pegar um veículo → equipar na garagem → vencer uma batalha. O progresso vem do perfil (nada novo salvo). O texto some enquanto uma janela está aberta.
- Ícones `Arrow_down` e `Guide_chevrons` em `tools/draw_ui_icons.py`.

## 2026-12-15 — Loja de pesca redesenhada
- `ShopController` reescrito no estilo de `references/UI/Normal_shop_Rods.jpg`: moldura azul com toldo listrado, título grande, abas Rods / Bait / Upgrades, grade de cartões com ícone e etiqueta (preço, "Owned 3", "Level 1/5") e painel de detalhe com descrição, atributos em linhas e botão de compra.
- 11 ícones novos (3 varas, 4 iscas, 4 melhorias) desenhados em `tools/draw_ui_icons.py`, enviados como imagens e listados em `UIConfig.ShopIcons`.
- Textos sem "·" e sem linhas pequenas amontoadas (Melhorias.txt).
- `UI.window`, `UI.popOpen`, `UI.popClose`: moldura de loja compartilhada; `StoreController` passou a usá-la.

## 2026-12-15 — Loja de Robux
- `StoreConfig`: 4 pacotes de moedas (developer products) e o passe "2x Coins" (game pass). Id 0 = ainda não criado no Creator Dashboard → botão "SOON", nada é vendido.
- `StoreService` (servidor): `ProcessReceipt` concede moedas, grava o `PurchaseId` em `Profile.Receipts` (sem duplicar em retentativas) e só responde `PurchaseGranted` depois de salvar. Passes viram o atributo `Pass_<Key>` (checado com `UserOwnsGamePassAsync` ao entrar e em `PromptGamePassPurchaseFinished`).
- `EconomyService.reward`: o passe 2x dobra recompensas de pesca e batalha (não de venda nem de Robux).
- `StoreController` (cliente): janela azul no estilo de `references/UI/Shop_Robux.jpg` (título grande fora da moldura, X vermelho, abas à esquerda Coins/Passes, grade de cartões, botão verde com preço). Botão STORE no HUD, abaixo de TOP.
- Sem itens aleatórios pagos (regulados pela PolicyService).

## 2026-12-15 — Chão da ilha e código do place
- **Chão sumindo**: as 11 malhas da ilha (~600 studs cada) usavam `RenderFidelity = Automatic`, que reduz o detalhe pela distância ao centro da malha; agora `Precise`. O modelo `Map/Terrain/Island` ficou `ModelStreamingMode = Persistent` (StreamingEnabled não o descarrega).
- **UI e vara sumiram**: os contêineres de código (Shared/Server/Client) tinham sido removidos do place (provável Ctrl+Z que desfez a carga feita por `tools/load_in_studio.luau`). Recarregados e place salvo (versão 67).
- Modelo das manchas de óleo (renomeado para vazio) removido de `Map/Water`.

## 2026-12-15 — Lançamento estilo Fisch, pesca em volta do lago, silhueta e pose de captura rara, texto com stroke preto
- **Lançamento**: segurar ergue o braço e a vara para trás do ombro (e inclina o tronco para trás) conforme a força; soltar chicoteia para frente em 0,22 s e só então a boia sai da ponta da vara. Pose procedural (`Motor6D.Transform` no `Stepped`, por cima do Animator), só local. Animações Cast/Wait/Celebrate removidas de `FishingConfig.Anims` (ficam Hook e Reel).
- **Pescar em qualquer lugar do lago**: o servidor aceita o lançamento se a linha cair na água do lago (sem exigir ponto de pesca); andar mais de `LeaveRadius` (8 studs) de onde lançou cancela. Cliente mostra a dica só olhando para o óleo. As âncoras FishingSpot só nomeiam a área no HUD.
- **Silhueta**: o payload `Reeling` traz o `Icon` do veículo sorteado; ícone preto sobre a boia durante o recolhimento. Na captura o ícone ganha cor e voa até cima da cabeça do jogador.
- **Captura rara** (Rare+): jogador parado de braços para cima (controles pausados), ícone sobre a cabeça, câmera gira até a frente (sem atravessar o personagem), título da raridade + nome do veículo, feixe atrás do jogador, onda e faíscas.
- **UI**: todo texto claro ou colorido com stroke preto (2 px, títulos e botões 3 px); minigame sem "HOOKED!" e sem a frase de fisgada.
- **Mapa**: `Map.Water.OilSlicks` removido (pedido do dono); malha da ilha intacta.

## 2026-12-15 — Lançamento com barra de força, vara que inclina e treme
- **Segurar e soltar para lançar**: com a vara na mão num ponto de pesca, segurar clique/toque/R2 mostra uma barra vertical ao lado do personagem (BillboardGui `CastMeter`) que enche em `FishingConfig.ChargeCycle` (1,1 s) e volta (vai e volta). Soltar envia `FishingCast(power)`; o servidor limita a 0..1 e usa `CastMinDist + (CastMaxDist − CastMinDist) × power` (7–20 studs), caindo para `CastDistances` se o ponto não for água. A força só muda a distância, nunca a captura. Dica: "Hold and release to cast". Arco da boia proporcional à distância.
- **Vara "curvando"**: as malhas são rígidas, então a vara inteira gira na mão pelo `C1` da solda `RightGrip` (girar `Tool.Grip` no cliente não move a ferramenta equipada): para trás conforme a força carrega, para baixo e tremendo na fisgada, mais funda e trêmula quando o peixe sai da zona no recolhimento. Só local (outros jogadores não veem).
- **Mapa**: `Workspace.Map.Water.OilSlicks` apagado sem querer foi restaurado com Desfazer no Studio.

## 2026-12-15 — Correção da pesca, leaderboard em tela, vara guardável, animações e cutscene
- **Correção (pesca não lançava)**: `FishingController` só ligava `Tool.Activated` no `ChildAdded`; quando o servidor equipava a vara antes do script iniciar, o clique nunca lançava (o antigo botão CAST mascarava isso). Agora liga em `check()`.
- **Leaderboard em tela**: a placa 3D não recebe mais texto. Remote `GetLeaderboard` (top 10 da sessão por capturas) + `LeaderboardController`: botão de troféu (novo ícone, asset 96568910881743) abaixo do Bestiário abre o painel "Top Catches" com medalhas e "(you)". Escondido na batalha.
- **Guardar a vara**: botão da vara verde/cinza conforme está na mão, texto de estado no cartão, atalho tecla 1 / gamepad Y. Guardar cancela a pesca; o servidor já recusava lançar sem a vara.
- **Animações do personagem** (geradas com `generate_animation`, publicadas): lançar, esperar (loop), fisgar, recolher (loop), comemorar — `FishingConfig.Anims`, prioridade Action, aceleradas para caber nos tempos do jogo.
- **Cutscene de captura rara** (`CatchCutsceneController`, Rare+ via `FishingConfig.CutsceneMinOrder`): câmera no ponto da boia, faixas de cinema, título da raridade, erupção de óleo, feixe e onda na cor da raridade, tremor, ícone do veículo subindo; HUD escondido; volta suave da câmera e mostra o cartão.

## 2026-12-15 — Ícones de moeda/vara, Fase 7 (celular), leaderboard
- **Ícones moeda e vara**: `tools/draw_ui_icons.py` gera `Coin`/`Rod` (assets 135937132553673 / 102439220634014, `UIConfig.Icons`). HUD: moeda no dinheiro, vara no botão do cartão. `UI.button` troca "💰" no texto por ícone + texto centralizados (preços da loja, vender). Textos corridos usam "coins"; "🔒" da loja virou "Needs <vara>".
- **Celular (U-06 parcial)**: `MinScale` 0,55→0,7 (texto legível em telas pequenas). Novo `UI.fit(panel)`: Coleção, Loja, Captura e resultado de batalha encolhem para caber na altura da tela ao abrir. Em toque, botão FIRE da batalha sobe para o meio da direita (longe do pulo) e a dica de teclado some. Aba inativa do inventário com texto branco.
- **Leaderboard (A-01)**: `LeaderboardService` escreve top 5 (sessão, `Stats.TotalCatches`) nas 5 tábuas da placa TOP CATCHES, atualiza a cada 5 s. Superfície posicionada relativa ao pivô da placa.

## 2026-12-15 — Pesca mais fácil, UI legível, ícones do HUD
- **Minigame sem tempo**: cronômetro removido (cliente e payload). A rodada termina só em 100% (captura) ou 0% (fuga); `ReelMaxTime` (180 s) fica apenas como rede de segurança no servidor.
- **Mais fácil, dificuldade por raridade**: `HookWindow` 1,6→2,5 s, zona 0,22→0,30 (máx. 0,5), início 0,35, enchimento 0,2/s, dreno 0,1/s × `ReelDrain[raridade]` (0,8 Common → 1,45 Mythical); `FishSpeed`/`FishJitter` suavizados (Mythical ≈ 2× Common). Validador cobre `ReelDrain`.
- **Sem botão CAST**: lançar e fisgar clicando/tocando no mundo com a vara (Tool.Activated); segurar clique, toque na tela (fora do joystick/pulo/GUI) ou R2 para recolher. Dica "Click/Tap the oil to cast" só perto de um ponto de pesca. Botão **CANCEL** no centro inferior, acima do cartão da vara (longe do botão de pulo do celular). Status "HOOK IT!" em painel vermelho.
- **Contraste**: `UI.label` e `UI.button` adicionam contorno escuro (`TextOutline`) em texto claro; botões usam texto branco contornado no tom escuro da cor; `Text`/`Muted` mais claros; novo token `Outline`/`ButtonText`. A borda do botão agora se chama `Border`.
- **Ícones Inventário/Bestiário**: emojis trocados por ícones próprios (mochila e livro) no estilo de `references/UI` — `tools/draw_ui_icons.py` → `exports/icons/ui/`, assets 86744001877953 / 111734296795650 em `UIConfig.Icons`.

## 2026-12-15 — Fases 4 (arte), 5 e 6
- **Melhorias de vara (E-04)**: `UpgradeConfig` (4 melhorias × 5 níveis: custo, benefício por nível, limite, requisito de vara possuída; `apply()` aplica e limita a `RodConfig.StatLimits`). `FishingService` usa os atributos melhorados; `ShopService` aceita `ShopBuy("Upgrade", stat)`; seção "Upgrades" na loja. Validador cobre melhorias.
- **Simulação de progressão (E-05)**: `src/server/Systems/BalanceSim.luau` (não carregado pelo jogo; `require(...).report()` no Studio). Resultado em TEST_PLAN E5.
- **Modelos dos 6 veículos (V-02)**: `blender/build_vehicles.py` — Humvee, Military Truck, APC 8×8, IFV, Light Tank, Heavy Tank, low-poly estilizados, 1,3k–2,9k tris; peças Body/Turret/Cannon/Wheels ou LeftTrack/RightTrack; pivôs em `exports/vehicle_pivots.json`. Novas cores na paleta (`fav_lib.py`). GLB `exports/FAV_Vehicles.glb`, asset **117364752120172**.
- **Montagem no Studio**: `tools/assemble_vehicles.luau` gera `ServerStorage.VehicleModels.<Nome>` (Root invisível = PrimaryPart com pivô no chão, frente −Z; `TurretMotor`/`CannonMotor` Motor6D; anexo `Muzzle`; cores da paleta). Descoberto: o importador do Roblox entrega o GLB girado 180° (Blender (x,y,z) → Studio (−x,z,y)) e girado para a câmera — o script corrige ambos.
- **Ícones (V-03)**: `blender/render_icons.py` (512² transparente, 3/4 frontal, ortográfico) → `exports/icons/`, assets de imagem no catálogo (`Icon`). Inventário, Bestiário e cartão de captura mostram o ícone; não descobertos continuam "???" e não recebem o ícone.
- **Garagem 3D (V-05)**: `VehicleService` (clona modelos; cópia do veículo equipado no PlayerGui do próprio jogador, refeita ao equipar e ao renascer) + `GarageController` (mostra local girando no turntable).
- **Batalha PvE (B-01…B-04, U-05)**: `BattleConfig`; `BattleService` (prompt no portão, até 4 batalhas simultâneas com pares de spawn próprios, NPC da mesma raridade com vida/dano ×0,75 e cadência ×1,6, recompensa única por vitória, fim por vitória/derrota/tempo/sair/morrer/sair do jogo, retorno ao portão); `Systems/BattleVehicle` (movimento cinemático no servidor com Speed/Handling, blockcast contra paredes/coberturas, limites da arena, torre com velocidade de giro, tiro validado por cooldown/alinhamento/alcance/linha de visão, barra de vida, efeitos); `Systems/BattleAI` (aproxima, recua, circula, desencalha, mira e atira); `BattleController` (barras de vida, cronômetro, botão FIRE com cooldown, F/Espaço/R2, Leave, painel de resultado; esconde HUD de pesca/menus). Controle pelo `VehicleSeat` (teclado, gamepad e joystick de toque). Remotes `BattleFire`, `BattleLeave`, `BattleState`.

## 2026-12-15 — Fase 4 (código: inventário, bestiário, garagem)
- `VehicleCatalog` movido para `src/server/Config` (ServerScriptService): o cliente não consegue mais ler veículos não descobertos (§8.1). `Validate.checkAll(vehicleCatalog)` recebe o catálogo do Bootstrap do servidor.
- `InventoryService`: `equip`, `sell` (recusa equipado/inexistente, valor do catálogo, a descoberta permanece), remote `GetCatalog` (dados completos só dos descobertos; não descobertos só raridade e região), remotes `EquipVehicle` e `SellVehicle`, prompt "Open Garage" no `Garage_Turntable`.
- `InventoryController` (cliente): botões Inventory/Bestiary no HUD; painel com abas Inventory (só possuídos, agrupados com xN, filtro por raridade, detalhes, Equip/Unequip, Sell one) e Bestiary (todo o catálogo por região, silhuetas escuras "???", progresso por região e geral, primeira captura e total). A garagem abre o inventário até existir a vista 3D (V-05).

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
