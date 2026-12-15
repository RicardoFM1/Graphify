# FISH A VEHICLE
## Documento Central de Desenvolvimento — CLAUDE.md

**Projeto:** Fish a Vehicle  
**Plataforma:** Roblox  
**Engine:** Roblox Studio  
**Modelagem 3D:** Blender 4.5.17  
**Linguagem:** Luau  
**Status:** Planejamento e desenvolvimento do MVP

---

# 1. MISSÃO DO PROJETO

Desenvolver um jogo Roblox chamado Fish a Vehicle.

O conceito é um jogo de pesca e coleção em que os jogadores utilizam equipamentos de pesca para encontrar veículos escondidos em um lago de petróleo.

Em vez de pescar peixes, o jogador encontra veículos militares e especiais, que podem ser armazenados em uma coleção, melhorados e utilizados em batalhas.

O jogo deverá apresentar:

- Uma identidade visual própria.
- Mecânicas simples de compreender e divertidas de dominar.
- Progressão satisfatória.
- Sistema de raridades.
- Coleção de veículos.
- Equipamentos melhoráveis.
- Diferentes regiões de pesca.
- Batalhas utilizando veículos.
- Possibilidade de atualizações frequentes.

O projeto deve ser desenvolvido como um jogo Roblox real, com arquitetura organizada, sistemas reutilizáveis, persistência de dados e desempenho adequado para computadores e dispositivos móveis.

## Regra fundamental

Não desenvolver funcionalidades apenas para aumentar a quantidade de código.

Toda funcionalidade deve ter uma finalidade dentro da experiência do jogador.

Priorizar qualidade, consistência, estabilidade e diversão.

---

# 2. REGRAS DE TRABALHO DO CLAUDE

Estas regras são obrigatórias durante todo o desenvolvimento.

## 2.1 Antes de modificar qualquer coisa

Sempre:

1. Inspecionar a estrutura atual do projeto.
2. Identificar os sistemas existentes.
3. Verificar os arquivos relacionados à tarefa.
4. Verificar as dependências.
5. Identificar possíveis funcionalidades já implementadas.
6. Verificar se existem alterações não salvas ou trabalho em andamento.
7. Identificar como a tarefa poderá afetar outros sistemas.

Nunca substituir arquivos ou sistemas inteiros sem entender sua função.

Não recriar algo que já funciona apenas por preferência pessoal.

## 2.2 Planejamento antes da implementação

Antes de uma funcionalidade:

1. Explicar brevemente o objetivo.
2. Identificar os componentes afetados.
3. Planejar a implementação.
4. Identificar riscos.
5. Definir como será testada.
6. Implementar em etapas pequenas.

Não realizar grandes refatorações sem necessidade.

## 2.3 Não inventar resultados

Nunca afirmar que algo foi testado quando apenas foi analisado estaticamente.

Diferenciar claramente:

- Implementado.
- Verificado por inspeção.
- Testado no Roblox Studio.
- Testado em multiplayer.
- Testado em dispositivo móvel.
- Ainda não testado.

Se uma ferramenta MCP estiver indisponível, informar isso e utilizar apenas os métodos alternativos realmente disponíveis.

## 2.4 Preservação do projeto

- Não apagar conteúdo sem autorização.
- Não sobrescrever assets sem verificar dependências.
- Não remover funcionalidades existentes sem justificativa.
- Salvar frequentemente.
- Manter organização no Explorer.
- Manter controle das alterações.
- Não deixar código experimental misturado com funcionalidades definitivas.

## 2.5 Comunicação

Ao concluir cada etapa, apresentar:

- O que foi implementado.
- Arquivos e objetos modificados.
- Decisões técnicas.
- Testes executados.
- Resultados dos testes.
- Problemas encontrados.
- Pendências.
- Próxima etapa recomendada.

---

# 3. VISÃO GERAL DA JOGABILIDADE

O ciclo principal deverá ser:

1. Entrar no jogo.
2. Receber os equipamentos iniciais.
3. Ir até o lago de petróleo.
4. Escolher um ponto de pesca.
5. Lançar a linha.
6. Esperar uma captura.
7. Executar uma mecânica de fisgada e recolhimento.
8. Descobrir o veículo capturado.
9. Adicionar o veículo à coleção.
10. Utilizar, equipar ou vender capturas duplicadas.
11. Melhorar equipamentos.
12. Desbloquear regiões de pesca.
13. Participar de batalhas.
14. Obter recompensas.
15. Continuar evoluindo.

O jogador deve perceber constantemente que está progredindo.

A pesca precisa ser o principal meio de obtenção de veículos.

A coleção precisa ser o principal incentivo de longo prazo.

As batalhas precisam dar utilidade aos veículos obtidos.

---

# 4. MVP — PRODUTO MÍNIMO VIÁVEL

O MVP deverá ser pequeno o suficiente para ser concluído, mas completo o suficiente para demonstrar a experiência principal do jogo.

Não tentar desenvolver todas as ideias simultaneamente.

## 4.1 Funcionalidades obrigatórias do MVP

### Sistema de jogadores

- Entrada e saída de jogadores.
- Spawn no mapa.
- Identificação do jogador.
- Dados persistentes.
- Inicialização de perfil.
- Recuperação dos dados salvos.

### Sistema de pesca

- Equipar vara.
- Selecionar ponto de pesca.
- Lançar linha.
- Iniciar processo de captura.
- Aguardar evento de fisgada.
- Executar minigame simples.
- Determinar sucesso ou falha.
- Sortear veículo com base nas probabilidades.
- Apresentar resultado visual da captura.

### Sistema de veículos

Começar com uma coleção reduzida:

1. Light Tank.
2. Heavy Tank.
3. APC.
4. Military Truck.
5. Humvee.
6. IFV.

Todos os veículos devem possuir:

- Identificador único.
- Nome.
- Categoria.
- Raridade.
- Modelo 3D.
- Ícone.
- Valor econômico.
- Atributos de combate.
- Informações de exibição.

### Sistema de raridade

Criar inicialmente:

- Common.
- Uncommon.
- Rare.
- Epic.
- Legendary.
- Mythical.

As probabilidades deverão ser configuráveis em um módulo central.

Não distribuir probabilidades aleatoriamente pelo código.

A soma das probabilidades deverá ser validada automaticamente.

### Inventário

- Exibir veículos obtidos.
- Mostrar raridade.
- Mostrar quantidade.
- Exibir informações.
- Equipar veículo.
- Desequipar veículo.
- Identificar duplicatas.
- Impedir itens inexistentes.
- Atualizar a interface corretamente.

O inventário mostra **somente** os veículos que o jogador possui. Veículos não descobertos não aparecem no inventário (nada de "???" ou cartões bloqueados): isso é papel do Bestiário.

### Bestiário

Catálogo de todos os veículos existentes no jogo, separado do inventário.

- Listar todos os veículos do catálogo, agrupados por região e/ou categoria.
- Veículos não descobertos aparecem como silhueta escura com "???" e apenas a raridade e a região de origem como dica.
- Veículos descobertos mostram modelo, nome, raridade, categoria, atributos, descrição e região.
- Registrar por veículo: data da primeira captura e total de capturas.
- Mostrar progresso de coleção (descobertos / total), por região e geral.
- Um veículo continua descoberto mesmo depois de vendido.
- A descoberta é registrada pelo servidor no momento da captura e salva no perfil.

### Sistema de equipamentos

Criar inicialmente:

- Vara básica.
- Vara intermediária.
- Vara avançada.

Cada vara poderá possuir:

- FishingSpeed.
- Luck.
- ReelStrength.
- FishingPower.

Os atributos deverão possuir limites e fórmulas configuráveis.

### Economia

Implementar:

- Moeda principal.
- Recompensa por pesca.
- Venda de veículos.
- Compra de equipamentos.
- Melhorias.

Não criar diversas moedas no MVP.

### Mapa inicial

- Spawn.
- Lago de petróleo.
- Docas.
- Pontos de pesca.
- Loja.
- Garagem.
- Área de batalha.
- Leaderboard.

### Batalha inicial

Implementar uma arena simples de batalha PvE.

O jogador deverá:

- Selecionar um veículo.
- Entrar na arena.
- Controlar o veículo.
- Enfrentar um adversário NPC.
- Receber recompensas ao vencer.

Começar com combate simples e atributos bem definidos.

Não implementar PvP competitivo no primeiro MVP.

### Interface

Consulte UI_UX_VFX_GUIDE.md

Criar interfaces para:

- HUD.
- Dinheiro.
- Equipamento selecionado.
- Pesca.
- Resultado da captura.
- Inventário.
- Loja.
- Garagem.
- Melhorias.
- Informações de veículos.
- Batalha.

Todas as interfaces devem funcionar em diferentes resoluções.

---

# 5. FUNCIONALIDADES FUTURAS

Não implementar antes de o MVP estar estável.

## 5.1 Novas regiões

- Margem do lago.
- Plataforma offshore.
- Abismo de petróleo.
- Base militar submersa.

Cada região poderá possuir:
- Veículos exclusivos.
- Probabilidades próprias.
- Requisitos de acesso.
- Decoração específica.
- Pontos especiais de pesca.

## 5.2 Novas categorias

- Tanques.
- Blindados.
- Caminhões.
- Helicópteros.
- Aviões.
- Navios.
- Veículos experimentais.
- Veículos fictícios especiais.

Aeronaves e navios deverão ser introduzidos quando existirem sistemas de combate e movimentação adequados para suas categorias.

## 5.3 Sistemas adicionais

- PvP.
- Troca entre jogadores.
- Eventos temporários.
- Missões diárias.
- Conquistas.
- Leaderboards globais.
- Veículos secretos.
- Sistema de coleção completa.
- Novas áreas.
- Atualizações sazonais.

---

# 6. SISTEMA DE PESCA

O sistema de pesca é a principal mecânica do jogo.

Deverá ser responsivo, intuitivo e divertido.

## 6.1 Fluxo da pesca

Estados sugeridos:

Idle
- PlayerReady
- Casting
- Waiting
- Hooked
- Reeling
- Success
- Failed
- Cooldown

Utilizar uma máquina de estados para evitar transições inválidas.

Exemplos:

- Não permitir lançar outra linha enquanto uma captura estiver ativa.
- Não permitir pescar sem equipamento.
- Não permitir pescar fora de um ponto válido.
- Cancelar corretamente a pesca quando o jogador morrer ou sair da área.
- Limpar conexões e estados ao encerrar a captura.

## 6.2 Mecânica inicial

1. Jogador escolhe um ponto de pesca.
2. Executa o lançamento.
3. A linha permanece na água.
4. Um evento de fisgada ocorre.
5. A interface apresenta um minigame.
6. O jogador executa a ação necessária.
7. O servidor valida o resultado.
8. O veículo é sorteado.
9. O resultado é apresentado.

O minigame deverá ser simples no MVP.

Posteriormente poderá receber variações de dificuldade.

## 6.3 Segurança

O cliente nunca poderá determinar sozinho:

- Qual veículo foi capturado.
- Qual raridade foi obtida.
- Quanto dinheiro recebeu.
- Se a captura foi válida.
- Qual equipamento possui.

O servidor será responsável por todas essas decisões.

O cliente apenas solicita ações e apresenta informações visuais.

Aplicar validações de distância, tempo, estado e frequência das solicitações.

---

# 7. SISTEMA DE VEÍCULOS E RARIDADES

Criar um catálogo central de veículos.

Cada veículo deverá possuir dados estruturados.

Exemplo conceitual:

VehicleId
Name
Category
Rarity
Model
Icon
SellValue
MaxHealth
Damage
Speed
Handling
UnlockRegion

Os valores são exemplos de estrutura, não valores definitivos.

## 7.1 Raridades

Cada raridade deverá possuir:

- Cor identificadora.
- Nome.
- Probabilidade.
- Efeitos visuais.
- Animação de revelação.
- Identidade visual.

A raridade não deve ser determinada exclusivamente pela aparência.

## 7.2 Balanceamento

Criar ferramentas de simulação para:

- Calcular distribuição esperada.
- Simular grandes quantidades de capturas.
- Verificar probabilidades.
- Estimar tempo médio de obtenção.
- Detectar raridades excessivamente fáceis ou difíceis.

Não balancear apenas por intuição.

---

# 8. SISTEMA DE INVENTÁRIO

O inventário deve suportar crescimento futuro.

Cada veículo obtido deverá possuir uma instância identificável.

Separar:

- Definição do veículo.
- Instância do veículo.
- Propriedade do jogador.
- Veículo equipado.

Funcionalidades:

- Adicionar veículo.
- Remover veículo.
- Equipar.
- Desequipar.
- Vender.
- Consultar detalhes.
- Ordenar.
- Filtrar.
- Identificar duplicatas.

Impedir que um veículo seja vendido enquanto estiver equipado, salvo se houver uma regra explícita para isso.

Não confiar em dados enviados pelo cliente.

O inventário contém apenas veículos possuídos. Veículos ainda não descobertos pertencem ao Bestiário (§8.1).

## 8.1 Bestiário

O Bestiário é o registro de descobertas do jogador e o principal indicador de progresso da coleção.

Separar:

- Catálogo (definições, compartilhado).
- Descobertas do jogador (persistidas no perfil: VehicleId → primeira captura, total capturado).

Regras:

- A descoberta é gravada pelo servidor quando a captura é confirmada.
- Vender ou perder um veículo não remove a descoberta.
- Veículos não descobertos não revelam nome, modelo nem atributos ao cliente; apenas silhueta, raridade e região.
- Recompensas por marcos de coleção (ex.: completar uma região) podem ser adicionadas depois, sempre validadas no servidor.

---

# 9. PROGRESSÃO E ECONOMIA

Criar progressão com objetivos claros.

O jogador deve ter motivos para:

- Pescar mais.
- Melhorar equipamentos.
- Buscar veículos raros.
- Expandir a coleção.
- Explorar regiões.
- Participar de batalhas.

## Equipamentos

Cada melhoria deverá possuir:

- Custo.
- Nível.
- Benefício.
- Limite.
- Requisito.

A economia deve evitar inflação excessiva.

Criar funções centralizadas para:

- Comprar.
- Vender.
- Melhorar.
- Recompensar.
- Validar saldo.

Todas as operações financeiras devem acontecer no servidor.

---

# 10. SISTEMA DE BATALHA

O MVP deverá utilizar uma arena PvE.

## 10.1 Requisitos

- Seleção de veículo.
- Entrada na arena.
- Spawn do veículo.
- Controle.
- Vida.
- Dano.
- Adversário NPC.
- Condição de vitória.
- Condição de derrota.
- Recompensas.
- Encerramento da partida.

## 10.2 Atributos

Cada veículo poderá possuir:

- Health.
- Damage.
- Speed.
- Handling.
- AttackCooldown.

Não criar atributos sem utilização real.

## 10.3 Arquitetura

Separar:

- Controle do veículo.
- Movimento.
- Combate.
- Vida.
- IA.
- Arena.
- Recompensas.

Não misturar toda a lógica em um único Script.

---

# 11. MAPA E AMBIENTE 3D

O mapa deverá apresentar uma ilha industrial construída ao redor de um grande lago de petróleo.

## Distribuição

Sul:
- Spawn.
- Entrada.
- Leaderboard.

Centro:
- Lago de petróleo.
- Docas.
- Pontos de pesca.

Norte:
- Plataformas petrolíferas.
- Áreas especiais.

Oeste:
- Fishing Shop.

Leste:
- Vehicle Garage.

Área lateral:
- Battle Arena.

A distribuição poderá ser ajustada conforme os testes de circulação e proporção.

## 11.1 Direção artística

- Low-poly estilizado.
- Identidade visual Roblox.
- Formas simples.
- Materiais bem definidos.
- Cores equilibradas.
- Iluminação de fim de tarde.
- Vegetação estilizada.
- Construções industriais.
- Cenário visualmente interessante.

Evitar aparência genérica ou excessivamente artificial.

## 11.2 Props

Criar uma biblioteca reutilizável:

Natureza:
- PineTree.
- Bush.
- Grass.
- SmallRock.
- LargeRock.
- CliffRock.

Industrial:
- OilBarrel.
- OilTank.
- OilPipeline.
- OilPump.
- OilDerrick.
- Crane.
- MetalContainer.
- IndustrialLamp.
- WarningSign.

Madeira:
- WoodenCrate.
- WoodenBarrel.
- WoodenFence.
- WoodenPlatform.
- WoodenBridge.
- DockPillar.

Pesca:
- FishingBuoy.
- FishingPlatform.
- FishingSign.
- FishingEquipmentDisplay.

Todos os objetos deverão compartilhar a mesma linguagem visual.

---

# 12. BLENDER E ROBLOX STUDIO

Utilizar as ferramentas de acordo com suas vantagens.

## Roblox Studio

Preferir para:

- Terreno.
- Lago.
- Caminhos.
- Montagem do mapa.
- Posicionamento de objetos.
- Colisões.
- Iluminação.
- Scripts.
- Interações.
- Testes.

## Blender

Preferir para:

- Veículos.
- Plataformas petrolíferas detalhadas.
- Guindastes.
- Construções personalizadas.
- Props.
- Modelos complexos.
- Assets reutilizáveis.

## Regras de modelagem

- Low-poly.
- Geometria otimizada.
- Origem corretamente posicionada.
- Escala consistente.
- Transformações aplicadas.
- Nomes organizados.
- Peças móveis separadas.
- Materiais simples.
- Preparação para FBX.

Veículos deverão ter peças separadas quando necessário.

Exemplo para tanque:

- Body.
- Turret.
- Cannon.
- LeftTrack.
- RightTrack.
- Wheels.

A torre deverá permitir rotação.

O canhão poderá possuir movimento independente quando necessário.

---

# 13. ARQUITETURA DE SOFTWARE

Priorizar uma arquitetura modular.

Utilizar Luau com tipagem progressiva.

Separar responsabilidades entre servidor, cliente e módulos compartilhados.

Estrutura de referência:

ReplicatedStorage
- Shared
  - Config
  - Types
  - Constants
  - Utilities
- Remotes
- Assets
  - Vehicles
  - UI
  - Effects

ServerScriptService
- Server
  - Services
    - PlayerDataService
    - FishingService
    - VehicleService
    - InventoryService
    - EconomyService
    - UpgradeService
    - BattleService
    - RegionService
  - Systems
  - Bootstrap

StarterPlayer
- StarterPlayerScripts
  - Client
    - Controllers
      - FishingController
      - InventoryController
      - UIController
      - VehicleController
      - BattleController

StarterGui
- Interface
  - HUD
  - FishingUI
  - InventoryUI
  - ShopUI
  - GarageUI
  - BattleUI

Workspace
- Map
- FishingPoints
- Buildings
- BattleArena
- SpawnLocations
- Runtime

Esta estrutura é uma referência.

Antes de adotá-la, verificar a organização existente e adaptar sem quebrar o projeto.

## Regras arquiteturais

- Não criar scripts gigantes.
- Não duplicar lógica.
- Não misturar interface com regras de negócio.
- Não misturar persistência com gameplay.
- Centralizar configurações.
- Utilizar módulos reutilizáveis.
- Evitar dependências circulares.
- Utilizar nomes consistentes.
- Documentar APIs internas importantes.

---

# 14. PERSISTÊNCIA DE DADOS

Utilizar DataStoreService com uma camada de serviço própria.

O perfil deverá contemplar:

- Dinheiro.
- Veículos.
- Equipamentos.
- Melhorias.
- Progresso.
- Região desbloqueada.
- Veículo equipado.
- Estatísticas.

## Requisitos

- Versionamento de schema.
- Dados padrão.
- Migração de versões.
- Tratamento de falhas.
- Tentativas controladas.
- Salvamento periódico.
- Salvamento ao sair.
- Proteção contra sobrescrita.
- Uso correto de UpdateAsync.
- Controle de sessões quando necessário.

Não salvar continuamente a cada pequena alteração.

Utilizar operações seguras e consistentes.

Não assumir que uma chamada ao DataStore sempre terá sucesso.

O jogador não deve perder dados silenciosamente.

Nunca utilizar dados do cliente como fonte oficial do perfil.

---

# 15. SEGURANÇA

O servidor é a autoridade do jogo.

Validar toda ação que possa alterar:

- Dinheiro.
- Inventário.
- Veículos.
- Raridades.
- Melhorias.
- Progresso.
- Resultados de batalhas.

Verificar:

- Distância.
- Estado atual.
- Permissões.
- Frequência.
- Valores.
- Propriedade.
- Integridade dos dados.

Implementar rate limiting para RemoteEvents e RemoteFunctions.

Não confiar em:

- Preços enviados pelo cliente.
- Raridades enviadas pelo cliente.
- Resultados de minigames enviados pelo cliente.
- Dano calculado exclusivamente pelo cliente.
- Quantidade de dinheiro enviada pelo cliente.

---

# 16. INTERFACE E EXPERIÊNCIA DO USUÁRIO

A interface deverá ter identidade visual própria.

Direção:

- Moderna.
- Divertida.
- Colorida.
- Limpa.
- Inspirada na estética Roblox.
- Fácil de utilizar.

Evitar interfaces genéricas e excesso de elementos.

## Interfaces necessárias

HUD:
- Dinheiro.
- Equipamento atual.
- Acesso ao inventário.
- Indicadores de progresso.

Pesca:
- Estado da pesca.
- Indicador de fisgada.
- Minigame.
- Resultado.

Inventário:
- Grade de veículos.
- Raridade.
- Nome.
- Quantidade.
- Filtros.
- Detalhes.
- Apenas veículos possuídos.

Bestiário:
- Todos os veículos do catálogo.
- Silhuetas para os não descobertos.
- Progresso de coleção por região.
- Detalhes e estatísticas de captura dos descobertos.

Loja:
- Equipamentos.
- Preços.
- Melhorias.
- Requisitos.

Garagem:
- Veículo selecionado.
- Estatísticas.
- Equipar.
- Visualização 3D.

Batalha:
- Vida.
- Informações do veículo.
- Indicadores de combate.
- Resultado.

## Responsividade

Testar:
- Computador.
- Tablet.
- Celular.

Utilizar layouts que se adaptem às resoluções.

Não assumir que todos os jogadores utilizam mouse e teclado.

---

# 17. TESTES E VERIFICAÇÕES OBRIGATÓRIAS

Esta seção deve ser consultada continuamente.

Não considerar uma funcionalidade concluída sem executar os testes aplicáveis.

## 17.1 Verificação estática

Sempre verificar:

- Sintaxe Luau.
- Referências inexistentes.
- Dependências.
- Nomes de objetos.
- Caminhos de módulos.
- Erros de tipagem.
- Uso incorreto de APIs.
- Conexões não encerradas.
- Possíveis vazamentos de memória.

Quando disponíveis, utilizar ferramentas de análise e validação do projeto.

## 17.2 Testes no Roblox Studio

Utilizar Play e Start Server quando necessário.

Verificar:

- Inicialização.
- Spawn.
- Scripts.
- Interfaces.
- Interações.
- Colisões.
- Movimentação.
- Animações.
- RemoteEvents.
- DataStore em ambiente apropriado.
- Erros no Output.

Não utilizar somente inspeção visual.

## 17.3 Testes de pesca

Cenários obrigatórios:

1. Pescar normalmente.
2. Cancelar antes da captura.
3. Sair da área durante a pesca.
4. Morrer durante a pesca.
5. Tentar pescar sem vara.
6. Tentar iniciar duas pescas simultaneamente.
7. Tentar enviar solicitações excessivas.
8. Testar sucesso.
9. Testar falha.
10. Verificar recompensa.
11. Verificar inventário.
12. Verificar persistência.

## 17.4 Testes de inventário

- Adicionar veículo.
- Adicionar duplicata.
- Equipar.
- Desequipar.
- Vender.
- Tentar vender veículo equipado.
- Tentar utilizar veículo inexistente.
- Atualizar interface.
- Reconectar e verificar persistência.

## 17.5 Testes de economia

- Comprar equipamento.
- Comprar sem saldo suficiente.
- Melhorar equipamento.
- Tentar ultrapassar o nível máximo.
- Vender veículo.
- Verificar valores.
- Verificar transações simultâneas.
- Impedir saldo negativo.

## 17.6 Testes de batalha

- Entrar na arena.
- Selecionar veículo.
- Iniciar combate.
- Receber dano.
- Aplicar dano.
- Vencer.
- Perder.
- Sair durante a batalha.
- Impedir recompensas duplicadas.
- Verificar retorno ao mapa.

## 17.7 Testes multiplayer

Testar com pelo menos dois jogadores.

Verificar:

- Inventários independentes.
- Dinheiro independente.
- Pesca simultânea.
- Interações simultâneas.
- Batalhas independentes.
- Sincronização.
- Remotes.
- Dados.
- Ausência de interferência entre jogadores.

## 17.8 Testes de desempenho

Verificar:

- Tempo de carregamento.
- FPS.
- Memória.
- Quantidade de objetos.
- Quantidade de polígonos.
- Quantidade de partículas.
- Quantidade de luzes.
- Física.
- Rede.
- Desempenho móvel.

Não otimizar apenas olhando para o Explorer.

Utilizar ferramentas de profiling disponíveis no Roblox Studio.

---

# 18. VERIFICAÇÃO VISUAL

A aparência do jogo é tão importante quanto a implementação técnica.

Sempre inspecionar visualmente:

- Mapa completo.
- Área de pesca.
- Loja.
- Garagem.
- Veículos.
- Interfaces.
- Animações.
- Iluminação.
- Colisões.

Ao construir modelos no Blender:

1. Inspecionar a perspectiva 3/4.
2. Inspecionar frente.
3. Inspecionar traseira.
4. Inspecionar laterais.
5. Inspecionar topo.
6. Verificar proporções.
7. Verificar geometria.
8. Verificar materiais.
9. Verificar escala no Roblox.

Não aprovar um modelo apenas porque ele aparece corretamente em uma única perspectiva.

---

# 19. DEFINITION OF DONE

Uma tarefa só poderá ser considerada concluída quando:

- A implementação estiver finalizada.
- Os arquivos estiverem organizados.
- Não houver erros conhecidos introduzidos pela alteração.
- Os testes aplicáveis forem executados.
- Os resultados forem documentados.
- A integração com sistemas existentes estiver verificada.
- O comportamento esperado estiver confirmado.
- A documentação estiver atualizada quando necessário.

Se não for possível testar alguma parte, registrar explicitamente a limitação.

---

# 20. CONTROLE DE PROGRESSO

Manter os documentos:

- PROJECT_STATUS.md
- TASKS.md
- CHANGELOG.md
- TEST_PLAN.md

## PROJECT_STATUS.md

Registrar:
- Estado atual.
- Funcionalidades concluídas.
- Funcionalidades em andamento.
- Problemas conhecidos.
- Próxima etapa.

## TASKS.md

Separar:
- MVP.
- Melhorias.
- Futuras atualizações.
- Bugs.
- Pendências.

## CHANGELOG.md

Registrar alterações importantes.

## TEST_PLAN.md

Registrar:
- Testes existentes.
- Casos de teste.
- Resultados.
- Falhas.
- Testes pendentes.

Atualizar esses documentos após mudanças significativas.

---

# 21. FASES DO DESENVOLVIMENTO

FASE 1 — Fundação
- Inspecionar projeto.
- Preparar estrutura.
- Verificar MCP.
- Configurar arquitetura.
- Criar configurações.
- Criar sistema de dados.

FASE 2 — Ambiente
- Terreno.
- Lago.
- Docas.
- Plataformas.
- Loja.
- Garagem.
- Arena.
- Props.
- Iluminação.

FASE 3 — Pesca
- Equipamentos.
- Pontos de pesca.
- Máquina de estados.
- Minigame.
- Sorteio.
- Resultado.

FASE 4 — Veículos
- Catálogo.
- Modelos.
- Raridades.
- Inventário.
- Garagem.
- Equipamento.

FASE 5 — Economia
- Moeda.
- Venda.
- Loja.
- Melhorias.
- Balanceamento.

FASE 6 — Batalha
- Arena PvE.
- Controle.
- NPC.
- Combate.
- Recompensas.

FASE 7 — Interface
- HUD.
- Inventário.
- Loja.
- Garagem.
- Pesca.
- Batalha.
- Responsividade.

FASE 8 — Validação
- Testes funcionais.
- Multiplayer.
- Persistência.
- Segurança.
- Desempenho.
- Polimento visual.

FASE 9 — Preparação para publicação
- Testes finais.
- Configuração de experiência.
- Ícone.
- Thumbnails.
- Descrição.
- Diretrizes Roblox.
- Publicação controlada.

---

# 22. PRIORIDADES

A ordem de prioridade deve ser:

1. Estabilidade.
2. Funcionamento correto.
3. Segurança.
4. Experiência do jogador.
5. Qualidade visual.
6. Desempenho.
7. Expansibilidade.

Não adicionar funcionalidades futuras antes de estabilizar as anteriores.

Não sacrificar estabilidade para acelerar o desenvolvimento.

---

# 23. INSTRUÇÃO FINAL AO CLAUDE

Você é responsável por auxiliar no desenvolvimento técnico e artístico de Fish a Vehicle.

Trabalhe como um desenvolvedor experiente de Roblox, com atenção à arquitetura, segurança, modelagem 3D, experiência do usuário e desempenho.

Antes de qualquer alteração:

- Leia este documento.
- Inspecione o projeto.
- Entenda o estado atual.
- Planeje a implementação.

Durante o desenvolvimento:

- Trabalhe em etapas.
- Preserve o que funciona.
- Utilize ferramentas adequadas.
- Verifique visualmente.
- Execute testes.
- Corrija problemas encontrados.

Ao terminar:

- Atualize a documentação.
- Informe o que realmente foi testado.
- Informe limitações.
- Informe pendências.

Não declare o projeto pronto apenas porque os scripts foram escritos.

O objetivo é entregar um jogo Roblox funcional, divertido, visualmente consistente, seguro e preparado para receber atualizações.

**Fish a Vehicle deve ser tratado como um produto em desenvolvimento, não como um protótipo descartável.**
