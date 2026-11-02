# Mapa, arte e iluminação

## Direção de arte

Regra visual central:

ambiente frio e escuro + luzes quentes localizadas + sombras profundas + superfícies úmidas + névoa azulada.

O mapa não deve parecer futurista nem completamente preto. A leitura de caminho, arma e inimigo precisa sobreviver em níveis gráficos diferentes.

## Fazenda rural

Núcleo auditado em Workspace.ZombieModeMap.RuralFarm:

- casa/fazenda central;
- celeiro;
- estruturas e cercas;
- floresta e folhagem;
- milharal seco;
- NorthField, BarnField, SouthMeadow e CentralYard;
- MudTrack1 a MudTrack4;
- RainPuddle1 a RainPuddle4;
- cemitério e arena do boss;
- elementos narrativos: fardos, tábuas caídas e ExtractionFlare.

## Spawn e direção de ameaça

EnvironmentExpansion.SpawnPortals contém Breach_Spawn1 a Breach_Spawn10, com sinais ambientais como brasas, solo perturbado e galhos quebrados. Eles devem comunicar origem da horda sem parecer portais genéricos de ficção científica.

## Iluminação auditada

| Propriedade | Valor atual |
|---|---|
| ClockTime | 0,5 |
| Brightness | 2 |
| Ambient | RGB aproximado 24, 33, 52 |
| OutdoorAmbient | RGB aproximado 80, 98, 132 |
| ExposureCompensation | 0,18 |
| EnvironmentDiffuseScale | 0,50 |
| EnvironmentSpecularScale | 0,58 |
| GlobalShadows | true |
| ShadowSoftness | 0,25 |
| FogStart / FogEnd | 0 / 100.000 |

### Pós-processamento

- BlackwoodGrade: ativo; brilho +0,05; contraste +0,045; saturação -0,08; tint azul frio.
- LanternBloom: ativo; intensidade 0,14; tamanho 18; threshold 1,35.
- ForestDepth: desativado durante gameplay.
- DawnRays: desativado.
- BlackwoodNightSky: ativo.
- BlackwoodAtmosphere: densidade 0,16; haze 1; glare 0; offset 0,09.

## Fontes práticas

O mapa possui RouteLamp, LampPost, BarnLantern e FoyerLamp. A recomendação vigente é:

- luz âmbar em construções;
- alcance moderado;
- sombra apenas nas fontes importantes;
- luz decorativa sem sombra quando o custo não se justifica;
- evitar uma única luz cobrindo área excessiva.

## Chão úmido

Reflexo deve vir de material, geometria e luz localizada, não de um “espelho” uniforme. Poças devem ser irregulares e raras, com brilho especular visível apenas em ângulos úteis.

## Orçamento visual

- limitar luzes móveis com sombras;
- limitar emissores por spawn e por boss;
- desativar profundidade de campo em combate;
- controlar bloom para preservar mira;
- avaliar iluminação nos níveis gráficos baixo, médio e alto;
- medir efeito de transparência, partículas e árvores densas sobre GPU.
