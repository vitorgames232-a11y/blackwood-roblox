# Armas, ACS e melhorias

## Arsenal integrado

Valores abaixo vêm de ReplicatedStorage.BLACKWOOD_WeaponCatalog, a fonte atualmente usada pelo menu/fluxo principal.

| Arma | Classe | Carregador / reserva | Dano | Intervalo | Recarga |
|---|---|---:|---:|---:|---:|
| MP5 | Submetralhadora | 30 / 90 | 26 | 0,08 s | 1,65 s |
| HK416 | Fuzil de assalto | 30 / 90 | 34 | 0,09 s | 1,80 s |
| HK33 | Fuzil de assalto | 25 / 75 | 32 | 0,08 s | 1,90 s |
| M870 | Escopeta | 7 / 21 | 48 | 0,75 s | 3,60 s |
| USP | Pistola | 12 / 60 | 32 | 0,11 s | 1,50 s |
| R700 | Rifle de precisão | 10 / 30 | 105 | 1,00 s | 2,80 s |

Arma padrão: MP5.

## Integração ACS 2.0.1

- Mouse 1 ou gatilho direito: disparar.
- Mouse 2 ou gatilho esquerdo: mirar.
- R: recarregar.
- V: alternar modo de tiro.
- T: alternar ponto de mira.
- H: laser.
- J: lanterna.
- M: verificar carregador.
- C: agachar.
- X: levantar.
- Q/E: inclinar.
- Z: alternar caminhada.
- N: visão noturna, quando aplicável.

Algumas funções dependem do equipamento possuir o componente correspondente.

## Melhorias por arma

Cada melhoria possui cinco níveis e é comprada separadamente para cada arma.

### Efeito

| Melhoria | Nível 1 | Nível 2 | Nível 3 | Nível 4 | Nível 5 |
|---|---:|---:|---:|---:|---:|
| Dano | 1,10x | 1,20x | 1,30x | 1,40x | 1,50x |
| Recuo restante | 0,92x | 0,84x | 0,76x | 0,68x | 0,60x |
| Tempo de recarga | 0,94x | 0,88x | 0,82x | 0,76x | 0,70x |

O carregador estendido é calculado pelo sistema da arma e deve ser validado por arma durante testes.

### Preço base por nível

| Melhoria | N1 | N2 | N3 | N4 | N5 |
|---|---:|---:|---:|---:|---:|
| Dano | 250 | 500 | 900 | 1.500 | 2.500 |
| Carregador | 300 | 600 | 1.050 | 1.750 | 2.900 |
| Recuo | 200 | 450 | 800 | 1.350 | 2.200 |
| Recarga | 250 | 550 | 950 | 1.600 | 2.600 |

O preço final é arredondado após multiplicar pelo coeficiente da arma:

| Arma | Coeficiente |
|---|---:|
| USP | 0,85 |
| MP5 | 1,00 |
| M870 | 1,05 |
| HK416 | 1,10 |
| HK33 | 1,10 |
| R700 | 1,20 |

## Preços de desbloqueio na loja

| Arma | Créditos | Reputação |
|---|---:|---:|
| USP | 250 | 1 |
| MP5 | 450 | 1 |
| M870 | 850 | 2 |
| HK33 | 1.100 | 3 |
| HK416 | 1.400 | 4 |
| R700 | 1.900 | 6 |

## Problema técnico registrado

BLACKWOOD_HobgoblinCatalog contém estatísticas de exibição diferentes das do catálogo principal. Antes de novos ajustes de dano:

1. escolher um único ModuleScript como fonte canônica;
2. fazer menu, ACS, loja e HUD lerem a mesma tabela;
3. testar dano por projétil e por pellet;
4. confirmar carregador, reserva e recarga em todas as seis armas;
5. validar boss e inimigos comuns no servidor, não apenas em alvo local.
