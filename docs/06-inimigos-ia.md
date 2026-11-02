# Inimigos, IA e animações

## Infectado comum V1

O Infectado Comum é a base das ondas iniciais. No estado auditado:

- modelo em ServerStorage.EnemyTemplates.InfectadoComum;
- controle em ServerScriptService.BLACKWOOD_AI.CommonInfectedController;
- animação local em StarterPlayer.StarterPlayerScripts.BLACKWOOD_CommonInfectedAnimator;
- sistema ProceduralMotor6D;
- autoridade de estado no servidor;
- versão de animação CommonV2.

### Estados de animação

- idle;
- caminhada/claudicação;
- investigação;
- perseguição;
- alerta;
- ataque direito;
- ataque esquerdo;
- preparação, contato e recuperação do ataque;
- stagger e reação conforme região atingida;
- três poses de morte;
- rastreamento de olhar;
- LOD para reduzir custo visual à distância.

### Comportamento esperado

O infectado percebe jogadores válidos na arena, ignora operadores caídos ou protegidos pelo celeiro, investiga estímulos e transita para perseguição e ataque. O dano real continua sendo decidido no servidor.

## Torcedor BR

Criatura temática com uniforme do Brasil, bandeira e comportamento próprio. O controlador dedicado e o animador local devem manter separados:

- navegação e alvo;
- estado de animação;
- pose da bandeira;
- dano e morte;
- efeitos de membro, caso o desmembramento seja ativado.

O balanceamento atual dá 15% mais vida e 10% mais dano que um Walker, com peso econômico 1,60.

## Arquétipos

- Walker: pressão básica e legibilidade.
- Runner: aproximação rápida, pouca vida.
- Brute: tanque lento, alto risco.
- Toxic: ameaça de controle/área.
- Torcedor BR: inimigo especial temático.
- Boss: comportamento cinematográfico e arena dedicada.

## Percepção

StimulusService centraliza estímulos e evita que cada NPC duplique toda a lógica de percepção. Sons, proximidade, visibilidade e estado do jogador devem alimentar decisões do servidor.

## Regras para novas animações

1. Não usar animação visual para aplicar dano diretamente.
2. O servidor abre a janela de dano; o cliente apenas representa.
3. Separar windup, contato e recuperação.
4. Aplicar telegraph claro antes de ataques fortes.
5. Usar LOD e limitar atualizações em NPCs distantes.
6. Manter fallback procedural quando uma animação publicada falhar.

## Estado de validação

O sistema CommonV2 foi verificado em playtest local com caminhada, transição de ataque e morte. Ainda falta:

- teste com múltiplos clientes;
- teste de alta densidade próximo do limite de 32 ativos;
- perfil de CPU e rede;
- validação de desmembramento e colisões por região.
