# Boss e arena do cemitério

## Rei Zumbi

O Rei Zumbi aparece a cada 15 ondas. A onda é dedicada ao confronto e não mistura a fila normal de infectados.

## Escalonamento

- vida-base: 15.000;
- +22% por nível de boss;
- multiplicador de nível limitado a 3,20;
- multiplicador de jogadores = 1 + 0,75 × (P - 1)^0,82;
- velocidade configurada: 5,2 na fase inicial e 6,6 na fase 2;
- recarga de ataque: 1,8 s e 1,35 s na fase 2;
- stagger exige 6,5% da vida e possui cooldown de 9 s;
- raio da arena: 78 studs.

## Apresentação cinematográfica

- duração-base da introdução: 7,6 s;
- selo vermelho sobre o portão;
- barreira e VFX de abertura;
- câmera dedicada no cliente;
- arma deve ser escondida/desequipada durante a introdução;
- a entrada pode ser pulada com Espaço, Enter ou botão A;
- após a introdução, a autoridade da câmera retorna ao jogador.

## Estados e ataques observados

O controlador possui poses/estados procedurais:

- AwakenCrouch;
- Roar;
- SwingWindup;
- SwingImpact;
- SlamLift;
- SlamImpact;
- Charge;
- Burst;
- Stagger.

Cada ataque forte deve manter preparação legível, área de risco e impacto sincronizados sem delegar o dano ao cliente.

## HUD do boss

O confronto deve exibir:

- nome do boss;
- vida atual e máxima;
- fase;
- contribuição de dano por jogador;
- resultado final ordenado por dano.

CombatService mantém snapshot de contribuição com userId, nome, display name, dano e porcentagem.

## Portão e selo

Elementos encontrados no mapa:

- Workspace.ZombieModeMap.RuralFarm.Cemiterio;
- BLACKWOOD_BossSealVFX;
- BLACKWOOD_BossGate;
- KingBossSpawn;
- paredes/barreiras da arena.

O portão permanece bloqueado até a onda de boss. A abertura precisa ser idempotente: reconectar jogador ou repetir evento não pode duplicar VFX, mover o portão duas vezes nem iniciar duas cinematográficas.

## Testes obrigatórios

- 1, 2, 4 e 8 jogadores;
- dano de todas as seis armas;
- escopeta por pellet sem multiplicação indevida;
- morte do jogador durante introdução;
- jogador entrando atrasado;
- pular cinematográfica;
- boss sem alvo;
- boss fora da arena;
- fim da onda e limpeza do VFX.
