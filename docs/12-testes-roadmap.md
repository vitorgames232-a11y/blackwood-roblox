# Testes, riscos e roadmap

## Estado de teste conhecido

Verificações já realizadas em etapas recentes:

- spawn do Infectado Comum na onda 1;
- caminhada procedural;
- transição Windup → Attack → Recover;
- poses de morte;
- entrada de armas ACS;
- HUD e fluxo básico de onda.

Essas verificações locais não substituem teste multiplayer.

## Matriz mínima antes de publicar

### Dispositivos

- computador com teclado/mouse;
- controle;
- mobile touch;
- tela 16:9, ultrawide e resolução baixa.

### Jogadores

- 1, 2, 4 e 8 clientes;
- jogador entrando atrasado;
- jogador desconectando durante compra, revive e boss;
- todos os jogadores caídos;
- respawn na mudança de onda.

### Armas

- dano comum, headshot e boss;
- M870 com múltiplos pellets;
- recarga parcial e vazia;
- munição ao trocar arma;
- melhorias níveis 0–5;
- encantamentos e cooldown;
- compra/equipamento após morte.

### IA

- navegação por cercas, casa, celeiro e cemitério;
- alvo protegido ou caído;
- limite de 32 ativos;
- sem alvo válido;
- NPC preso;
- reação à luz, som e distância quando aplicável.

### Boss

- abertura do portão;
- selo e VFX;
- cinematográfica e skip;
- arma escondida;
- dano de todas as armas;
- fase 2;
- stagger;
- contribuição final;
- limpeza completa após morte.

### Dados

- falha simulada de carregamento;
- saída durante autosave;
- servidor fechando;
- perfil antigo sem Hobgoblin;
- compra simultânea;
- crédito insuficiente;
- requisição repetida.

## Prioridade recomendada

### P0 — antes do próximo teste fechado

- unificar estatísticas de arma;
- confirmar dano da M870 e do boss;
- teste multiplayer de revive;
- auditar scripts da Toolbox ativos;
- confirmar que o seletor de onda nunca aparece ao público.

### P1 — qualidade de jogo

- perfil de desempenho com 32 inimigos;
- remapeamento/acessibilidade;
- feedback de hit por região;
- telegraphs de inimigos especiais;
- tutorial curto do Hobgoblin e da reanimação.

### P2 — conteúdo

- novas regiões fixas de boss;
- missões;
- personalização;
- armas ocultas;
- eventos especiais de noite;
- variações ambientais e objetivos de exploração.

## Critério de pronto

Uma função só muda de “em desenvolvimento” para “implementada” quando:

1. existe no runtime atual;
2. possui caminho de servidor seguro;
3. foi testada no dispositivo relevante;
4. não gera novos erros no console;
5. tem documentação atualizada;
6. possui plano de rollback ou backup.
