# TEST_PLAN — Fish a Vehicle

Legenda: **[Studio]** testado no Roblox Studio (Play, 1 jogador) · **[Insp]** inspeção · **[Pendente]**

## Fase 1 — Fundação (2026-12-15)

| # | Caso | Método | Resultado |
|---|---|---|---|
| F1 | Config real passa no validador | `Validate.checkAll()` no Edit | OK — 0 erros [Studio] |
| F2 | Config quebrada (chances 1.05, id duplicado, raridade inexistente, vara com Luck=5, sem veículo Mythical) | `Validate.check` com cópias alteradas | OK — 6 erros claros [Studio] |
| F3 | RateLimiter: burst 3, 2/s | relógio falso | OK — 3 aceitos, 2 recusados; 2 aceitos após 1 s [Studio] |
| F4 | Boot no Play | Output | OK — `PlayerDataService started`, `Server ready`, `Client ready`, sem erros de script [Studio] |
| F5 | Perfil novo criado | Play com DataStore vazio | OK — cash 50 (StartingCash) [Studio] |
| F6 | Remote `GetProfile` devolve snapshot | InvokeServer no cliente | OK [Studio] |
| F7 | Argumento extra é recusado | `InvokeServer("extra")` | OK — nil [Studio] |
| F8 | Spam é limitado | 8 chamadas seguidas | OK — 3 aceitas, 5 recusadas [Studio] |
| F9 | Validação de tipos (NaN, inf, tipo errado, aridade) | `_argsValid` | **[Pendente]** — o `require` via MCP cria cópia do módulo; coberto indiretamente por F7 |
| F10 | Salvamento ao parar e liberação da trava | Parar Play → ler DataStore | Falhou na 1ª execução (trava não liberada) → corrigido → OK [Studio] |
| F11 | Dados salvos são recuperados | Editar Cash offline = 777 → Play | OK — carregou 777 [Studio] |
| F12 | Campo faltante é reconciliado | Remover `Stats` → Play | OK — Stats recriado com padrões [Studio] |
| F13 | Trava de outro servidor | Lock `other-server` recente → Play | OK — esperou ~15 s, assumiu, carregou [Studio] |
| F14 | Mapa intacto após inserir código | contagem `Workspace.Map` | OK — 4.311 [Studio] |
| F15 | Dois servidores reais disputando o perfil | Start Server / publicado | **[Pendente]** |
| F16 | Falha do DataStore no Studio sem API → perfil temporário não salvo | API desligada | **[Pendente]** (API agora está ligada) |
| F17 | Saída do jogador durante o carregamento | — | **[Pendente]** |
| F18 | Multiplayer (2 jogadores) | Start Server | **[Pendente]** |

O perfil de teste (u_1497569296) foi apagado depois dos testes.

## Fase 3 — Pesca e iscas (2026-12-15)

| # | Caso (CLAUDE.md §17.3) | Método | Resultado |
|---|---|---|---|
| P1 | Pescar normalmente | Cast → Bite → Hook → ReelResult(true) após 4,2 s | OK — APC (Rare), +30, descoberta nova, isca 10→9 [Studio] |
| P2 | Cancelar antes da captura | FishingCancel em Waiting | OK — Cancelled → Idle [Studio] |
| P3 | Sair da área | mover 30 studs em Waiting | OK — "You left the fishing spot." [Studio] |
| P4 | Morrer durante a pesca | Health = 0 em Waiting | OK — "You were knocked out."; vara devolvida após renascer [Studio] |
| P5 | Pescar sem vara | Cast com vara guardada | OK — recusado ("Equip your rod first!") [Studio] |
| P6 | Duas pescas simultâneas | 6× Cast seguidos | OK — uma só sessão [Studio] |
| P7 | Solicitações excessivas | spam + rate limit | OK — extras ignorados [Studio] |
| P8 | Sucesso | ver P1 | OK [Studio] |
| P9 | Falha | ReelResult(false); sem Hook | OK — "The line snapped!" / "Too slow!" [Studio] |
| P10 | Recompensa | Cash 50→80 após Rare | OK [Studio] |
| P11 | Inventário / descoberta | snapshot após captura | OK — Vehicles["1"], Discoveries.apc, TotalCatches=1 [Studio] |
| P12 | Persistência após captura | reconectar | **[Pendente]** (persistência genérica coberta por F11) |
| P13 | Fisgar antes da fisgada (bot) | Hook em Waiting | OK — ignorado [Studio] |
| P14 | Recolher rápido demais (exploit) | ReelResult(true) imediato | OK — rejeitado e logado [Studio] |
| P15 | Lançar virado para a doca | Cast olhando para tábuas | OK — "Face the oil to cast!" [Studio] |
| P16 | Sorteio | 100k simulações, sorte 0 e 0,8 | OK — desvio ≤ 0,2 pp do esperado [Studio] |
| S1 | Comprar isca / vara | ShopBuy no balcão | OK — dinheiro debitado, pacote somado [Studio] |
| S2 | Comprar sem saldo | ShopBuy Spark Lure / vara | OK — "Not enough cash!", saldo intacto [Studio] |
| S3 | Item inexistente / tipo errado | ShopBuy("Bait","x") / (…,123) | OK — ignorado / recusado [Studio] |
| S4 | Comprar longe do balcão | 60 studs de distância | OK — ignorado [Studio] |
| S5 | Equipar isca não possuída | EquipBait("golden_bolt") | OK — ignorado [Studio] |
| S6 | Isca acaba | consumir a última | OK — volta para "No bait" com aviso [Studio] |
| U1 | HUD, minigame, loja, cartão de captura | capturas de tela no Play | OK visualmente em 1 resolução (janela do Studio) [Studio] |
| U2 | Minigame jogado por uma pessoa (segurar/soltar) | — | **[Pendente]** — as capturas usaram remotes; o equilíbrio de dificuldade precisa de teste humano |
| U3 | Celular / tablet / gamepad | Device Simulator | **[Pendente]** |
| U4 | Multiplayer (2 jogadores pescando) | Start Server | **[Pendente]** |

## Fase 4 — Inventário, Bestiário, Garagem (código) (2026-12-15)

| # | Caso (CLAUDE.md §17.4 / §8.1) | Método | Resultado |
|---|---|---|---|
| I1 | Equipar | EquipVehicle("1") | OK — EquippedVehicle = "1" [Studio] |
| I2 | Desequipar | EquipVehicle("") | OK — nil [Studio] |
| I3 | Vender | SellVehicle("2") | OK — +15 (SellValue do catálogo), instância removida [Studio] |
| I4 | Vender equipado | SellVehicle(uid equipado) | OK — recusado "Unequip it before selling" [Studio] |
| I5 | Veículo inexistente | Equip/Sell("9999") | OK — ignorado / recusado [Studio] |
| I6 | Venda duplicada (mesmo uid 2×) | dois SellVehicle seguidos | OK — paga uma vez, a 2ª recusada [Studio] |
| I7 | Duplicatas | inventário agrupa por veículo com xN | OK — Humvee x5 [Studio] |
| I8 | Atualizar interface | equipar pela UI | OK — selo EQUIPPED e botão Unequip [Studio] |
| I9 | Reconectar | stop/Play | OK — equipado, contagem e dinheiro preservados [Studio] |
| B1 | Descoberta permanece após venda | GetCatalog após vender | OK — Humvee Discovered, Count 6 [Studio] |
| B2 | Cliente não recebe dados de não descobertos | chaves de GetCatalog | OK — só Discovered/Order/Rarity/Region/RegionId; catálogo fora do ReplicatedStorage [Studio] |
| B3 | BestiaryUI | captura de tela | OK — silhuetas escuras "???", progresso 2/6 [Studio] |
| G1 | Prompt da garagem | GaragePrompt no Garage_Turntable | Criado [Studio]; acionar andando até lá **[Não testado]** |
| I10 | Celular / tablet | Device Simulator | **[Pendente]** |
| I11 | 2 jogadores (inventários independentes) | Start Server | **[Pendente]** |
| I12 | Captura nova pela pesca após a mudança do catálogo | pescar | **[Não testado]** nesta sessão (boot sem erros; só o caminho do require mudou) |

## Fases 4 (arte), 5 e 6 (2026-12-15)

| # | Caso | Método | Resultado |
|---|---|---|---|
| E1 | Config real com melhorias e batalha passa no validador | `Validate.checkAll()` | OK — 0 erros [Studio] |
| E2 | Config de batalha quebrada (recompensas faltando) | cópia alterada | OK — 5 erros claros [Studio] |
| E3 | Comprar melhoria | ShopBuy("Upgrade","FishingSpeed") no balcão | OK — 107→7, nível 0→1 [Studio] |
| E4 | Melhoria sem saldo / stat inexistente / tipo errado | ShopBuy Luck (150) com 7; "NotAStat"; 5 | OK — recusados, saldo intacto [Studio] |
| E5 | Simulação de progressão | `BalanceSim.report()` | Intermediate 2,6 min, Advanced 14,5 min, tudo maximizado 49 min; Mythical ~80 min no início, ~16 min no fim. **Progressão rápida demais — revisar com o Dono** |
| E6 | Limite das melhorias | `apply` com Luck 5, Speed 99 níveis | OK — limitado a 0,20 / 3,0 [Studio] |
| E7 | Nível máximo e requisito de vara pela UI | — | **[Pendente]** (lógica no servidor; não exercitado por falta de saldo) |
| V1 | Modelos: 3/4 frente e trás, frente, lateral, topo | renders Blender | OK — proporções, rodas no chão, canos à frente [Blender] |
| V2 | Escala e cores no mapa | 6 veículos no spawn | OK visualmente [Studio] |
| V3 | Pivôs: cano aponta −Z, base no chão | Muzzle.WorldPosition, extents | OK — todos [Studio] |
| V4 | Ícones no Bestiário / inventário | captura no Play | OK; não descobertos sem ícone [Studio] |
| G1 | Garagem mostra o equipado | Equip truck | OK — 1 instância, troca sem sobras [Studio] |
| G2 | Garagem após renascer | Health=0 | Falhou (PlayerGui limpo) → corrigido → OK [Studio] |
| BT1 | Entrar na arena | prompt E no portão | OK — sentado, 2 veículos [Studio] |
| BT2 | Controlar (W/D) | teclado | OK — Throttle/Steer chegam ao servidor, veículo anda e vira [Studio] |
| BT3 | Aplicar dano | 3 tiros em linha limpa | OK — 337→~262 [Studio] |
| BT4 | Receber dano | NPC atira | OK — barra e HUD atualizam [Studio] |
| BT5 | Cobertura bloqueia tiro | contêiner entre os veículos | OK — sem dano [Studio] |
| BT6 | Perder | vida a 0 | OK — DEFEAT, volta ao portão, sem recompensa, veículos removidos [Studio] |
| BT7 | Vencer + recompensa única | spam de BattleFire a cada 0,35 s | OK — Victory, +70 uma vez, BattlesWon 0→1; cadência limitada pelo cooldown [Studio] |
| BT8 | Sair no meio (Leave) | BattleLeave | OK — Defeat, +0 [Studio] |
| BT9 | Morrer na batalha | Health=0 | OK — encerra e limpa [Studio] |
| BT10 | Entrar sem veículo equipado | prompt | OK — recusado [Studio] |
| BT11 | Tempo esgotado / sair do jogo | — | **[Pendente]** (código existe) |
| BT12 | Duas batalhas simultâneas (2 jogadores) | Start Server | **[Pendente]** |
| BT13 | Celular (joystick + botão FIRE) e gamepad | Device Simulator | **[Pendente]** |
| BT14 | Equilíbrio da luta jogada por pessoa | — | **[Pendente]** — no teste parado o NPC venceu; cadência do NPC reduzida (×1,6) depois |

## Pesca fácil / UI legível / ícones (2026-12-15)
| Caso | Resultado |
|---|---|
| Configs validam (`ReelDrain` por raridade) e servidor/cliente iniciam sem erros | **[Studio]** OK (aviso pré-existente do asset 203785492, fora do `src/`) |
| Botão CAST não existe; dica aparece só no ponto de pesca | **[Studio]** OK |
| Clique real no mundo com a vara lança a linha | **[Studio]** OK |
| Cancel visível durante a pesca, no centro inferior | **[Studio]** OK (captura de tela) |
| Fluxo Casting → Waiting → Bite → Reeling; minigame sem cronômetro | **[Studio]** OK (fisgada via remote, ver limitação) |
| Clique segurado chega como entrada não processada (recolher) | **[Studio]** OK |
| Ícones mochila/livro renderizam nos botões do HUD | **[Studio]** OK |
| Simulação do minigame (400 rodadas/raridade): parado 3–18%; jogador desajeitado 100% até Epic, ~94% Legendary, ~68% Mythical; tempo 4,6 s → 17,7 s | **[Sim]** script Python fora do repo |
| Fisgar com clique real dentro da janela de 2,5 s | Pendente (latência das ferramentas MCP > janela) |
| Toque no celular (lançar, segurar para recolher, Cancel longe do pulo) | Pendente — não testado em dispositivo/emulador |

## Ícones moeda/vara, celular, leaderboard (2026-12-15)
| Caso | Resultado |
|---|---|
| Ícones de moeda (HUD) e vara (botão) aparecem | **[Studio]** OK |
| Preços da loja com ícone de moeda no meio do texto ("X5 · ● 15") | **[Studio]** OK |
| Simulação de tela de celular (500 px de design na altura): Coleção e Loja cabem, sem cobrir os botões laterais | **[Studio]** OK (escala forçada no cliente; não é o Device Emulator) |
| Cartão de captura e resultado de batalha com `UI.fit` | Não testado visualmente (mesmo helper) |
| FIRE fora do canto do pulo em toque | Não testado (sem toque/emulador) |
| Leaderboard mostra top 5 por capturas e "---" nas vagas | **[Studio]** OK, 1 jogador |
| Leaderboard com 2+ jogadores / ordem | Pendente (multiplayer) |

## Correção da pesca, leaderboard em tela, vara, animações, cutscene (2026-12-15)
| Caso | Resultado |
|---|---|
| Clique real com a vara já na mão ao entrar lança a linha (bug do Activated) | **[Studio]** OK (falhava antes da correção) |
| Tecla 1 guarda a vara: botão cinza, estado "Put away", pesca cancelada, lançar recusado | **[Studio]** OK |
| Botão TOP abre painel com ranking, medalha e "(you)" | **[Studio]** OK, 1 jogador |
| Animações tocam nos estados (Wait verificado tocando com prioridade Action; pose muda na tela) | **[Studio]** OK |
| Cutscene Legendary/Mythical (estado Success visual enviado pelo servidor de teste, sem alterar perfil): faixas, título, feixe, ícone, HUD escondido; câmera/HUD restaurados; cartão aparece | **[Studio]** OK |
| Cutscene em captura real rara | Pendente (depende do sorteio) |
| Animações vistas por outro jogador | Pendente (multiplayer) |

## Barra de força e vara inclinando (2026-12-15)
| Caso | Resultado |
|---|---|
| Segurar clique: barra aparece e enche; ponta da vara sobe/recua com a força (medida em espaço do personagem) | **[Studio]** OK |
| Soltar após ~1 s: lança a 17,3 studs; clique rápido: 8,6 studs | **[Studio]** OK |
| Olhando para o comprimento da doca: "Face the oil to cast!" | **[Studio]** OK |
| Fisgada: ponta treme; recolhimento: ponta abaixa e treme | **[Studio]** OK (medido; vídeo indisponível) |
| `FishingCast("abc")` e `FishingCast(NaN)` rejeitados; `FishingCast(99)` limitado a 20 studs | **[Studio]** OK |
| Captura completa até Success/cutscene com o código novo | Pendente (código de sucesso não mudou) |
| Barra visível na tela (o screen_capture não mostrou o BillboardGui) | Pendente — conferir a olho |
| Toque no celular (Activated/Deactivated) e R2 | Pendente |
| Inclinação vista por outro jogador | Não replica (decisão) |

## Lançamento estilo Fisch, lago inteiro, silhueta, pose rara (2026-12-15)
| Caso | Resultado |
|---|---|
| Lançar da margem do lago, longe das docas (−70, 10, −77) | **[Studio]** OK (10,2 studs) |
| Carregando: mão sobe e ponta da vara vai para trás da cabeça | **[Studio]** OK (medido) |
| Boia fica na ponta da vara (≤2,6 studs) durante o chicote e só depois voa | **[Studio]** OK (medido) |
| Boia não aparece na origem no 1º frame | Corrigido; não remedido |
| Reeling traz o ícone; silhueta preta criada sobre a boia | **[Studio]** OK |
| Sucesso: ícone fica colorido e chega sobre a cabeça em 0,55 s, some (Uncommon) | **[Studio]** OK (medido) |
| Minigame sem "HOOKED!"/frase; textos com stroke preto | **[Studio]** OK (screenshot) |
| Pose rara (payload visual Epic/Legendary/Mythical): braços para cima, jogador não se move, câmera ≥12 studs da cabeça, volta ao normal | **[Studio]** OK |
| Ícone e barra de força visíveis na tela (BillboardGui não aparece no screenshot do Studio) | Pendente — conferir a olho |
| Lançar do fim de uma doca | Pendente |
| Andar >8 studs cancela a linha | Pendente |
| Captura rara real ponta a ponta | Pendente (depende do sorteio) |
| Pose/vara vistas por outro jogador | Não replica (decisão) |

## Loja de Robux (2026-12-15)
| Caso | Resultado |
|---|---|
| Botão STORE abre a janela; aba Coins mostra 4 pacotes com "SOON" | ✅ Studio (screenshot) |
| Aba Passes mostra "2x Coins" com "SOON" | ✅ Studio (screenshot) |
| Output sem erros novos ao iniciar (StoreService started) | ✅ Studio |
| ProcessReceipt concede moedas uma vez e salva | ⏳ Não testado: precisa de IDs reais de produto (Studio permite compra de teste) |
| Passe 2x dobra pesca/batalha, não venda | ⏳ Só inspeção |
| Preço real via GetProductInfo | ⏳ Precisa de IDs reais |

## Loja de pesca redesenhada (2026-12-15)
| Caso | Resultado |
|---|---|
| Prompt do balcão abre a loja; aba Rods com 3 cartões e detalhe | ✅ Studio (screenshot) |
| Clicar num cartão seleciona e atualiza o detalhe | ✅ Studio (Advanced Rod) |
| Preço sem saldo fica cinza e não compra | ✅ Studio (visual, 5,000 com 689) |
| Comprar Oil Worm pelo detalhe: 689 → 674, Owned 5 | ✅ Studio |
| Aba Upgrades mostra nível, valor atual e próximo | ✅ Studio (screenshot) |
| Loja Robux continua abrindo após o refactor | ✅ Studio |
| Celular / telas pequenas | ⏳ Não testado |

## Painéis estilo Store, placas e tutorial (2026-12-15)
| Caso | Resultado |
|---|---|
| Inventory, Bestiary e Top Catches abrem no novo visual | ✅ Studio (screenshots) |
| Clicar na aba atual não fecha a janela | ✅ Inspeção |
| Banner do tutorial aparece com o passo certo e some com janela aberta | ✅ Studio (passo 1 forçado numa cópia local; desfeito) |
| Trilha de setas do jogador até o lago | ✅ Studio (screenshot) |
| 4 placas criadas e flutuando | ✅ Studio (propriedades); ⏳ visual: o screenshot não mostra BillboardGui |
| Conta nova faz os 3 passos em sequência | ⏳ Não testado de ponta a ponta |
| Celular | ⏳ Não testado |

## Chão, vara, viagem, vendedor, Robux, título de captura (2026-12-15)
| Caso | Resultado |
|---|---|
| Ilha verde, sem faixa na borda do lago | ✅ Studio (screenshots Edit e Play) |
| Vara volta ao ângulo certo após captura bem-sucedida (C1 = Tool.Grip) | ✅ Studio |
| Viagem para Garage, Arena, Lake, Shop pelo remote; chave inválida ignorada | ✅ Studio (posições conferidas) |
| Botão Shop da lateral teleporta | ✅ Studio (clique) |
| Viagem bloqueada durante batalha | ⏳ Só inspeção |
| Vendedor atrás do balcão | ✅ Studio (screenshot) |
| Loja de Robux mostra preços dos 4 pacotes; passe aparece | ✅ Studio (conta dona aparece como OWNED, esperado) |
| Compra real de pacote / ProcessReceipt com produto real | ⏳ Não testado (produtos fora de venda) |
| Título "You caught" com cor e 1/N após captura real | ✅ Studio (Military Truck, UNCOMMON - 1/4) |
| HUD da vara não sobrepõe a isca | ✅ Studio (screenshot) |
| Celular | ⏳ Não testado |

## Sons, moedas, tutorial, celular (2026-12-15)
| Caso | Resultado |
|---|---|
| Os 5 sons carregam (IsLoaded, TimeLength > 0) | ✅ Studio (1,2 s a 8 s) |
| Som tocando de verdade (ouvido) | ⏳ Não verificável pelo MCP; conferir jogando |
| Moedas de captura esperam o título e o contador chega ao saldo final | ✅ Studio (3 capturas, contador 423 = saldo) |
| Moedas voando ao vender | ✅ Studio (screenshot) |
| Tutorial com dica (texto de toque: "hold the screen", "Tap") | ✅ Studio no A06 (passos 1 e 4 forçados numa cópia local; desfeito) |
| Conta nova faz os 4 passos em sequência | ⏳ Não testado de ponta a ponta |
| Galaxy A06 (800×360): colunas inteiras, teleporte longe do pulo, título longo cabe | ✅ Device Simulator (screenshots depois das correções) |
| Galaxy A06: nenhum texto do HUD abaixo de 10 px na tela | ✅ Studio (medido: 14 rótulos visíveis, 0 abaixo de 10 px) |
| Galaxy A06: janela da loja | ✅ moldura cabe (screenshot); conteúdo só por inspeção. Texto dos cartões ~6 px (P11) |
| Janela de inventário no A06 só perde altura (960×376, escala 0,6) | ✅ Studio (medido + screenshot) |
| Painel de detalhes do inventário: textos/status maiores, todos ≥10 px no A06 | ✅ Studio (medido: só os selos dos cards abaixo de 10 px, depois aumentados 13 → 17) |
| Inventário no desktop: Equip e Sell visíveis sem rolar, números sem corte | ✅ Studio (screenshot, clique real) |
| Selos dos cards maiores (17) | ⏳ Não testado (Studio desconectou) |
| Celular: segurar carrega e soltar lança (antes só tocar lançava) | ✅ Studio, Device Simulator A06 com toque emulado (Casting → Waiting) |
| Celular: arrastar para girar a câmera cancela a carga sem lançar | ✅ Studio, Device Simulator (medidor desliga ao passar de 30 px) |
| Desktop: segurar e soltar com o mouse continua igual | ✅ Studio |
| Celular: fisgar com toque e recolher segurando | ⏳ Não testado (o tempo de reação não dá para simular pelo MCP); só por inspeção |
| Bestiário "???" e loja com o novo layout no celular | ⏳ Não testado |
| iPad 6ª geração (1024×768) | ✅ Device Simulator (screenshot) |
| Toque real em botões no simulador | ⏳ O clique do MCP não chega aos botões no simulador; janela aberta por código |
| Retrato (portrait) | ⏳ Não testado (o jogo é paisagem) |

