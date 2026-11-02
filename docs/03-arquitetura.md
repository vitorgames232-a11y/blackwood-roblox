# Arquitetura técnica

## Serviços principais

### ServerScriptService

| Caminho | Responsabilidade |
|---|---|
| CreatureShooterServer | Entrada na arena, entrega de armas, fluxo de jogador e integração de upgrades |
| ZombieWaveServer | Ondas, spawn, estado caído, reanimação, contratos e progressão |
| ZombieSectorServer | Regras de setor e presença dos jogadores |
| PlayerDataServer | Carregamento, autosave e persistência |
| ACSWeaponPoseServer | Pose replicada da arma |
| ACS_Server | Serviços do ACS no servidor |
| BLACKWOOD_BossSealController | Barreira, selo e abertura da arena |
| BLACKWOOD_AI.CommonInfectedController | Lógica do infectado comum |
| BLACKWOOD_AI.TorcedorController | Lógica do Torcedor BR |
| BLACKWOOD_AI.StimulusService | Estímulos e percepção compartilhada |
| BLACKWOOD_Hobgoblin.CombatService | Dano autoritativo, contribuição e créditos |
| BLACKWOOD_Hobgoblin.MerchantServer | Sessão da loja, compra, uso e validação |

### ReplicatedStorage

| Caminho | Responsabilidade |
|---|---|
| BLACKWOOD_WeaponCatalog | Armas do menu e parâmetros principais |
| BLACKWOOD_HobgoblinCatalog | Loja, preços, upgrades, reputação e itens |
| ACS_Engine | Framework, HUD e recursos compartilhados do ACS |

### ServerStorage

| Caminho | Responsabilidade |
|---|---|
| BLACKWOOD_BalanceConfig | Fórmulas de ondas, inimigos, economia e boss |
| BLACKWOOD_KingBossController | Comportamento do Rei Zumbi |
| WeaponTemplates | MP5, HK416, HK33, M870, USP e R700 |
| EnemyTemplates | Infectado Comum, Torcedor BR, Rei Zumbi e outros arquétipos |
| Pastas de backup | Recuperação de etapas anteriores; não executam em runtime |

### StarterPlayer

Principais scripts locais:

- MainMenu
- CreatureHUD
- ZombieModeHUD
- FPSFeedback
- FPSMovementAnimation
- BallisticsFX
- CODCombatPolish
- HobgoblinShopClient
- BLACKWOOD_CommonInfectedAnimator
- BLACKWOOD_TorcedorAnimator
- BLACKWOOD_BossSealCinematicClient
- BLACKWOOD_KingBossCinematicClient
- ACS_EventHandler
- StarterCharacterScripts.ACS_Client.ACS_Framework

## Autoridade e confiança

- O cliente apresenta interface, câmera, animação e feedback.
- O servidor valida dano, compras, moeda, itens, contribuição e progressão.
- A loja aplica limitação de requisições e mantém preços no catálogo compartilhado.
- O cliente nunca deve conceder créditos, confirmar dano ou aumentar upgrade sozinho.

## Configuração ao vivo

BLACKWOOD_BalanceConfig tenta usar ConfigService. Se a configuração online não estiver disponível, valores locais seguros são usados. Isso permite balancear ondas e boss sem reescrever o sistema, desde que as chaves publicadas sejam compatíveis.

Versão auditada: 2026.10.23.kingboss.cinematic.v2.
