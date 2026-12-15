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
