# UI_UX_AND_VFX.md
## Diretrizes de Interface e Efeitos Visuais — Fish a Vehicle

# 1. OBJETIVO

Criar interfaces e efeitos visuais de alta qualidade para Fish a Vehicle.

A interface e os VFX devem transmitir a sensação de um jogo Roblox profissional, com identidade visual própria, animações bem trabalhadas e feedback visual satisfatório.

Não criar interfaces genéricas ou efeitos visuais improvisados.

Toda tela e efeito deverá seguir uma direção artística consistente.

# 2. PRINCÍPIOS DE DESIGN

- Clareza antes de decoração.
- Hierarquia visual.
- Animações naturais.
- Feedback imediato.
- Consistência entre telas.
- Responsividade.
- Acessibilidade.
- Desempenho.

Toda interação deverá comunicar claramente o que aconteceu.

# 3. DESIGN SYSTEM

Criar um sistema centralizado de design.

Definir:
- Paleta de cores.
- Tipografia.
- Espaçamentos.
- Bordas.
- Raios.
- Sombras.
- Gradientes.
- Estados de botões.
- Estilos de cards.
- Ícones.
- Animações.

Paleta inicial sugerida:

Background: #171D25
Panels: #252F3B
Primary: #F2A541
Secondary: #40C5D8
Text: #E7E9ED
Success: #55C98B
Danger: #E65C58
Special: #A77BEB

As cores poderão ser refinadas durante o desenvolvimento.

Não espalhar valores visuais diretamente pelos scripts.

Criar módulos de configuração reutilizáveis.

# 4. DIRETRIZES DE UI

Todas as interfaces deverão ser construídas utilizando componentes nativos do Roblox.

Priorizar:
- ScreenGui.
- Frame.
- CanvasGroup quando adequado.
- UIListLayout.
- UIGridLayout.
- UIPadding.
- UICorner.
- UIStroke.
- UIGradient.
- UIScale.
- ImageLabel.
- ImageButton.
- TextLabel.
- TextButton.
- ViewportFrame.

Não utilizar uma imagem estática como substituta de uma interface dinâmica.

Imagens personalizadas poderão ser utilizadas para ícones, ilustrações e elementos decorativos.

## 4.1 Componentização

Criar componentes reutilizáveis:

- PrimaryButton.
- SecondaryButton.
- VehicleCard.
- RarityBadge.
- CurrencyDisplay.
- ProgressBar.
- StatDisplay.
- Modal.
- Tooltip.
- Notification.
- LoadingIndicator.

Cada componente deverá ter estados visuais bem definidos.

Exemplo de botão:
- Normal.
- Hover.
- Pressed.
- Disabled.
- Loading.

## 4.2 Interfaces necessárias

Criar e manter consistência entre:

- HUD.
- FishingUI.
- FishingMinigameUI.
- CatchRevealUI.
- InventoryUI.
- ShopUI.
- UpgradeUI.
- GarageUI.
- VehicleDetailsUI.
- BattleUI.
- NotificationUI.
- SettingsUI.

## 4.3 Animações

Utilizar TweenService para:

- Entrada e saída de telas.
- Abertura de painéis.
- Hover de botões.
- Feedback de clique.
- Progress bars.
- Revelação de recompensas.
- Notificações.
- Transições.

Evitar animações excessivamente longas.

Respeitar a configuração de redução de movimento quando implementada.

# 5. DIRETRIZES DE FISHING VFX

A pesca deve ser uma das experiências visuais mais bem trabalhadas do jogo.

Criar efeitos independentes para:

## Casting
- Animação da vara.
- Linha de pesca.
- Movimento do bobber.
- Splash de água.
- Ondulações.

## Waiting
- Bobber flutuando.
- Movimento suave.
- Bolhas.
- Pequenas partículas.
- Efeitos discretos no petróleo.

## Hooked
- Bobber afundando.
- Splash intenso.
- Vara reagindo.
- Tremor de câmera moderado.
- Feedback sonoro.
- Entrada do minigame.

## Reeling
- Linha tensionada.
- Partículas.
- Ondulações.
- Reações do bobber.
- Feedback progressivo.

## Catch Success
- Splash especial.
- Apresentação do veículo.
- Animação de revelação.
- Nome e raridade.
- Som de recompensa.
- Efeito de destaque.

## Catch Failure
- Efeito visual discreto.
- Som de falha.
- Feedback claro.
- Transição de volta ao estado de espera.

# 6. VFX POR RARIDADE

Criar um perfil visual independente para cada raridade.

Common:
- Efeitos discretos.
- Splash simples.
- Poucas partículas.

Uncommon:
- Partículas adicionais.
- Destaque sutil.

Rare:
- Ondulações maiores.
- Brilho azul.

Epic:
- Partículas orbitais.
- Energia roxa.
- Animação mais elaborada.

Legendary:
- Splash cinematográfico.
- Partículas douradas.
- Iluminação especial.
- Som exclusivo.
- Apresentação diferenciada.

Mythical:
- Sequência de revelação especial.
- Partículas exclusivas.
- Efeitos de energia.
- Animação de câmera controlada.
- Som exclusivo.
- Destaque visual máximo.

Não depender apenas da cor para diferenciar raridades.

# 7. ARQUITETURA DE VFX

Separar os efeitos em módulos.

Estrutura sugerida:

ReplicatedStorage
- Shared
  - Config
    - UIConfig
    - RarityConfig
    - VFXConfig
- Assets
  - VFX
    - Fishing
    - Water
    - Rarities
    - Vehicles
    - UI
  - Audio
  - UI

StarterPlayer
- StarterPlayerScripts
  - Client
    - Controllers
      - UIAnimationController
      - FishingVFXController
      - RarityVFXController
      - VehicleRevealController
      - SoundController
      - CameraEffectsController

Adaptar a estrutura conforme o projeto existente.

# 8. PERFORMANCE

Todos os efeitos devem considerar dispositivos móveis.

Regras:

- Evitar excesso de partículas simultâneas.
- Utilizar pooling quando apropriado.
- Limpar efeitos após sua utilização.
- Evitar conexões permanentes desnecessárias.
- Evitar loops sem necessidade.
- Evitar efeitos pesados para eventos comuns.
- Utilizar níveis de qualidade quando necessário.
- Não criar milhares de instâncias por captura.

Criar configurações para controlar a intensidade dos efeitos.

# 9. SEGURANÇA E SINCRONIZAÇÃO

O servidor determina o resultado da pesca e a raridade.

O cliente apresenta os efeitos correspondentes.

Nunca permitir que o cliente escolha a raridade ou veículo recebido.

Os eventos visuais devem ser disparados com informações validadas pelo servidor.

Não permitir que efeitos cosméticos alterem resultados de gameplay.

# 10. VERIFICAÇÃO VISUAL

Antes de aprovar uma interface:

- Verificar alinhamento.
- Verificar espaçamento.
- Verificar tipografia.
- Verificar contraste.
- Verificar hierarquia.
- Verificar resolução.
- Verificar estados de interação.
- Verificar animações.
- Verificar sobreposição de elementos.

Antes de aprovar um VFX:

- Verificar início e fim.
- Verificar duração.
- Verificar posição.
- Verificar intensidade.
- Verificar sincronização.
- Verificar limpeza das instâncias.
- Verificar desempenho.

# 11. TESTES

Testar as interfaces em:
- 1920x1080.
- 1366x768.
- Resoluções móveis.
- Diferentes proporções de tela.

Testar os VFX:
- Capturas comuns.
- Capturas raras.
- Capturas lendárias.
- Capturas míticas.
- Cancelamento da pesca.
- Falha na pesca.
- Vários jogadores simultaneamente.
- Efeitos repetidos em sequência.

Verificar se efeitos antigos são removidos corretamente.

# 12. PROCESSO DE CRIAÇÃO

Não implementar todas as interfaces simultaneamente.

Para cada interface:

1. Planejar a composição.
2. Criar uma referência visual.
3. Construir os componentes.
4. Implementar interações.
5. Adicionar animações.
6. Testar responsividade.
7. Corrigir problemas.
8. Validar integração com o gameplay.

Para cada VFX:

1. Definir o evento que o dispara.
2. Criar o efeito.
3. Implementar sincronização.
4. Implementar limpeza.
5. Testar diferentes situações.
6. Otimizar.
7. Validar visualmente.

# 13. CRITÉRIO DE QUALIDADE

Uma interface não está pronta apenas porque funciona.

Um efeito não está pronto apenas porque aparece.

O resultado deve ser visualmente agradável, consistente, responsivo e otimizado.

Priorizar acabamento e qualidade em vez de quantidade de efeitos.

O objetivo é que a experiência de Fish a Vehicle seja memorável tanto pela jogabilidade quanto pela apresentação visual.