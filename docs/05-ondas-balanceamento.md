# Ondas, dificuldade e economia

## Estrutura

- Ondas infinitas.
- Cálculo aceita entre 1 e 8 jogadores.
- Boss a cada 15 ondas.
- Ondas de boss são duelos dedicados: a fila contém apenas o boss.
- Ondas normais sempre incluem pelo menos um Torcedor BR no estado auditado.
- Inimigos especiais começam a aparecer a partir da onda 6.

## Quantidade de inimigos

Para uma onda W e P jogadores:

- deslocamento da onda = W - 1;
- quantidade-base = 10 + 1,10 × deslocamento + 2,40 × raiz do deslocamento;
- multiplicador de jogadores = 1 + 0,22 × (P - 1)^0,82;
- total normal = arredondamento da quantidade-base × multiplicador;
- em onda de boss, o total é 1.

## Limite simultâneo

- base: 10;
- +1 a cada dez ondas;
- +2,20 × raiz do número de jogadores;
- máximo absoluto: 32;
- nunca ultrapassa o total da onda.

## Ritmo de spawn

- intervalo-base: 1,15 s;
- redução: 0,008 s por onda após a primeira;
- redução: 0,035 s por jogador adicional;
- mínimo: 0,28 s.

## Vida e dano dos comuns

Vida-base: 68.

- Ondas 1–20: +9% por avanço, usando até 19 incrementos.
- Ondas 21–50: +3,5% por onda adicional.
- Ondas 51–100: +1,2% por onda adicional.
- Acima da onda 100, o multiplicador dessa fórmula deixa de crescer.

Dano-base: 8.

- Até a onda 30: +2,5% por avanço, usando até 29 incrementos.
- Ondas 31–100: +0,8% por onda adicional.

## Inimigos especiais

A proporção começa em 4% na onda 6, cresce 0,5 ponto percentual por onda e fica limitada a 35%.

| Tipo | Desbloqueio | Peso | Vida | Dano | Velocidade |
|---|---:|---:|---:|---:|---:|
| Runner | 6 | 40 | 0,72x | 0,80x | 15,0 |
| Torcedor BR | 6 | 25 | 1,15x | 1,10x | 8,8 |
| Brute | 6 | 20 | 2,80x | 1,55x | 7,9 |
| Toxic | 7 | 15 | 1,40x | 1,05x | 10,0 |
| Walker | início | — | 1,00x | 1,00x | 9,5 |

Pesos econômicos de ameaça: Walker 1,00; Runner 1,15; Torcedor 1,60; Toxic 1,75; Brute 2,50.

## Economia de combate

Créditos de combate são recursos da partida. O plano por jogador é:

- 180 + 22 × raiz da onda + 2,5 × onda;
- em boss, o valor de combate é multiplicado por 0,60;
- bônus de conclusão = 40 + 6 × onda, limitado a 220;
- bônus de boss = 500 + 70 × nível do boss, limitado a 1.200;
- 20% da recompensa do inimigo é reservada ao golpe final;
- participação mínima: 15% em comum e 5% em boss;
- 70% dos tokens da onda de boss são tratados como participação do boss.

O servidor também considera suporte. Um jogador pode se qualificar por dano mínimo, reanimação ou cura relevante.

## Configuração ao vivo

As principais constantes possuem chaves ConfigService com fallback local. Alterações de produção devem ser publicadas e auditadas; o fallback evita interromper a partida quando a configuração online não estiver disponível.
