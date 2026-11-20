# BLACKWOOD — Expansão de armamentos, inimigos e progressão
Implementação e verificação local: 8–9 de novembro de 2026.

## Resultado no Studio
15 novos equipamentos integrados ao ACS existente: cinco primárias, cinco secundárias e cinco armas de corpo a corpo. Total: 22 templates ativos. Arsenal, prévias 3D, HUD, inventário de três slots e loja reconhecem os novos itens. Nenhum framework novo foi instalado.

As armas utilizam geometria selecionada do Creator Store e configurações/animações adaptadas dos templates confiáveis HK416, USP e Knife do projeto. Scripts recebidos nos imports permanecem desativados; nenhum script dos packs foi transplantado para as armas ativas. Isso não constitui auditoria de licença de cada recurso interno de terceiros.

## Armamentos e desbloqueios
Dano abaixo é o valor-base de torso/golpe, antes de distância, aprimoramentos e modificadores. Os disparos novos usam 1,8× na cabeça e 0,8× nos membros. Os valores apresentados são a configuração desta expansão, não uma alteração dos sete equipamentos anteriores.

| Slot | Equipamento | Dano | Carregador / reserva | RPM ou intervalo | Recarga | Reputação | Preço CR |
|---|---|---:|---:|---:|---:|---:|---:|
| Primária | MP7A2 | 34 | 40 / 120 | 900 RPM | 2,4 s | 2 | 900 |
| Primária | STG44 | 60 | 30 / 90 | 500 RPM | 2,6 s | 3 | 1.250 |
| Primária | SIG MCX | 54 | 30 / 90 | 720 RPM | 2,4 s | 5 | 1.650 |
| Primária | HK417 | 95 | 20 / 80 | 300 RPM, semi | 2,8 s | 6 | 2.000 |
| Primária | MG42 | 46 | 50 / 150 | 1.000 RPM | 4,2 s | 8 | 2.600 |
| Secundária | M1911A1 | 48 | 7 / 42 | 300 RPM | 1,8 s | 1 | 300 |
| Secundária | Beretta 92FS | 36 | 15 / 75 | 420 RPM | 1,9 s | 2 | 450 |
| Secundária | Glock 18C | 24 | 20 / 100 | 1.000 RPM, auto | 2 s | 4 | 750 |
| Secundária | S&W Model 36 | 82 | 5 / 30 | 180 RPM | 3 s | 4 | 700 |
| Secundária | Desert Eagle | 95 | 7 / 35 | 200 RPM | 2,6 s | 6 | 1.000 |
| Corpo a corpo | Pé de cabra | 44 | — | 0,72 s | — | 1 | 300 |
| Corpo a corpo | Taco de beisebol | 50 | — | 0,85 s | — | 1 | 350 |
| Corpo a corpo | Facão | 62 | — | 0,70 s | — | 2 | 550 |
| Corpo a corpo | Machado de incêndio | 90 | — | 1,05 s | — | 4 | 800 |
| Corpo a corpo | Marreta | 120 | — | 1,35 s | — | 6 | 1.100 |

Alcance corpo a corpo: 6,5 / 7 / 7 / 7 / 7,5 studs, na ordem da tabela. O contato dos golpes novos ocorre depois da preparação, com validação da arma/sessão no cliente e intervalo mínimo validado pelo servidor. A Knife anterior mantém seu comportamento.

A reputação usa HobgoblinProfile.ReputationHalfUnits e os patamares existentes. Não há novo DataStore nem reset de perfil. Ao alcançar o nível, o equipamento pode ser escolhido para seu slot no arsenal inicial, seguindo o modelo atual de loadout. Durante a partida, compras custam os créditos indicados e são temporárias. A compra de secundária/corpo a corpo preserva a primária selecionada.

A loja tem 42 produtos no catálogo total, incluindo produtos antigos ainda indisponíveis. Ganhou a categoria Corpo a corpo. Dano e encantamentos aceitam as novas armas; carregador, recuo e recarga só aceitam armas de fogo. Preços antigos dos aprimoramentos foram preservados; novos equipamentos usam coeficiente padrão 1.

## Inimigos e hordas
São variantes do rig e do controlador do Infectado Comum já existente, com silhuetas, atributos e detalhes próprios; não são três rigs externos novos.

| Variante | Entrada | Vida relativa ao comum | Dano relativo | Característica |
|---|---:|---:|---:|---|
| Espreitador / Stalker | 4 | 0,80× | 0,95× | Mais rápido, faixas e lenço escuro |
| Devastador / Ravager | 8 | 2,20× | 1,35× | Mais resistente e lento, placas enferrujadas |
| Lamentador / Wailer | 11 | 1,25× | 0,80× | Aviso sobrenatural e pulso em área |

As placas do Devastador são visuais; a resistência vem da vida, não de uma regra adicional de redução de dano.

O Lamentador procura jogadores a 18 studs, avisa durante 1,2 s e atinge um raio fixo de 10 studs, com linha de visão, validação de estado e recarga de 12 s. O pulso usa 0,8× do dano já calculado para o Lamentador. Morrer/desaparecer cancela o ataque. O centro anunciado permanece fixo, permitindo ao jogador sair da área.

A primeira aparição é garantida nas ondas 4, 8 e 11; depois entram na seleção ponderada. Chefes continuam em ondas múltiplas de 15, com fila exclusiva e os parâmetros anteriores de vida.

Aumento moderado: CountLinear 1,10 → 1,22, multiplicador gradual adicional até 8%, ActiveCapBase 10 → 11, teto simultâneo 32 preservado. Vida e escalonamento básico dos inimigos antigos foram preservados. A quantidade total da onda não significa que todos estarão ativos simultaneamente.

| Onda | Total solo | Ativos solo | Total para 8 | Ativos para 8 |
|---|---:|---:|---:|---:|
| 1 | 10 | 10 | 21 | 18 |
| 4 | 18 | 14 | 37 | 18 |
| 8 | 25 | 14 | 53 | 18 |
| 11 | 31 | 15 | 64 | 19 |
| 15 | 1 chefe | 1 | 1 chefe | 1 |
| 25 | 55 | 16 | 115 | 20 |
| 50 | 94 | 18 | 195 | 22 |
| 100 | 167 | 23 | 348 | 27 |

Valores do plano padrão executado em Edit; oito clientes reais não foram executados. ConfigService pode substituir os defaults em outro ambiente.

Cada quinta onda comum concede bônus adicional de conclusão de min(250, 75 + onda × 3), usando o fluxo de recompensa e contribuição existente. Ondas de chefe não recebem esse adicional. Armários aleatórios filtram primárias pelo desbloqueio do jogador.

## VFX e apresentação
- Muzzle flash âmbar curto nas armas novas, acionado pelo ACS.
- Rastros curtos de golpes e impacto cosmético após dano confirmado no servidor.
- Aviso circular vermelho e pulso do Lamentador.
- Reutilização de Specs, Shockwave e Wind de Workspace["vfx pack"].Explosion.Hit; pack original preservado.
- Efeitos temporários com limpeza, distância máxima de 160 studs e teto de 12 efeitos ativos no cliente.
- HUD mostra nome/calibre/munição reais; corpo a corpo mostra GOLPE e não inventa munição.
- Prévia usa o mesmo cenário; o enquadramento agora considera cabeça, tronco, braços e arma, excluindo acessórios muito grandes do cálculo.
- Modelos de prévia sincronizados com os ajustes finais de geometria. Interface da loja mantém suas ilustrações genéricas existentes.

## Testes realmente executados
Play local com um cliente no Studio; os dados de teste foram aplicados somente à sessão com ProfileLoaded=false e descartados ao parar.

1. As dez armas de fogo dispararam por entrada de mouse real, produziram dano no Humanoid-alvo e consumiram munição no servidor. Tecla R recompôs carregador consumindo reserva.
2. Model36 apresentou dependência ausente de Shell; corrigida com componentes do template confiável. Model36 e DesertEagle passaram no reteste. Um áudio sem permissão foi substituído na arma e removido do import inativo, com ID original guardado em atributo.
3. Os cinco golpes produziram 44 / 50 / 62 / 90 / 120 de dano. Repetidos após mudar o contato para o momento da animação, todos passaram.
4. ADS observado com HK417 e M1911, usando a mira física atual.
5. Seleção bloqueada por reputação rejeitada pelo servidor. Seleção de secundária/corpo a corpo no menu manteve a primária.
6. Transações reais pelos remotes existentes: 2.500 → 1.400 CR na compra da marreta; 1.400 → 1.100 na M1911; slots finais MP5 / M1911 / Sledgehammer. Compra duplicada retornou ITEM_JA_POSSUIDO e carregador para marreta retornou ARMA_INCOMPATIVEL, sem débito.
7. Categoria Corpo a corpo aberta por clique real; sete categorias cabem na captura de 1620×842. Arsenal mostra as secundárias novas, reputação e modelos; alternância Personagem/3D observada.
8. Espreitadores apareceram na onda 4 e percorreram aproximadamente 18–20 studs. Devastador apareceu na onda 8 com 244 HP. Lamentador apareceu na onda 11 com 162 HP; seis pares de aviso/pulso observados. Isso não substitui teste prolongado de dificuldade.
9. Planos das ondas 1, 4, 8, 11, 15, 25, 50 e 100 verificados para 1 e 8 jogadores: comprimento da fila igual ao total, teto simultâneo respeitado.
10. Templates e módulos carregados; modelos ativos sem scripts importados; imports com zero BaseScripts habilitados. Nenhum objeto temporário de teste ficou no Edit.
11. 61 fontes exportadas (47 atuais e 14 anteriores), tamanho UTF-8 conferido contra o Source do Studio, sem divergências.

Capturas exibidas na conversa: expansion-HK417-ADS, expansion-M1911-ADS, expansion-shop-melee-verified, expansion-final-secondary-avatar e expansion-final-secondary-3D. Não são arquivos PNG entregues nesta pasta.

### Pendências e limites
- Multiplayer real com 2–8 clientes, console, celular e desempenho em sessão longa não foram validados nesta rodada.
- Precisão de todas as miras, animações de cada arma em movimento, morte/reanimação/respawn com todas as combinações e todos os encantamentos ainda requerem QA ampliado.
- O teste do Lamentador verificou ativação/avisos; esquiva, paredes e atribuição de dano em multiplayer ainda precisam de teste específico.
- Persistência não testada: acesso a APIs/DataStore está desativado no Studio. Não foi habilitado.
- Erros preexistentes: README executável e componentes ausentes na pia da Abandoned House; WeatherScript externo; defaults de configuração ausentes em algumas sessões. Não foram reescritos nesta expansão.
- Testes finais não mostraram erro novo da expansão. Isso não significa console geral limpo.
- A loja ainda usa ilustração genérica para corpo a corpo; as prévias reais estão no arsenal.
- Não houve publicação online, compra de assets nem geração paga.

## Arquivos e recuperação
Código final: src/content-expansion/live/. Os nomes usam "__" para representar os pontos do caminho no DataModel. Manifesto: src/content-expansion/manifest.json. Resultados: src/content-expansion/qa-results.json.

Checkpoint original no Studio: ServerStorage.BLACKWOOD_Expansion_Checkpoint_20261108, com Source e OriginalPath. Cópia local: checkpoints/content-expansion-20261108/. Imports inativos: ServerStorage.BLACKWOOD_Expansion_Imports_20261108.

Principais integrações alteradas: WeaponCatalog, HobgoblinCatalog, BalanceConfig, InventoryService, CreatureShooterServer, ZombieWaveServer, MerchantServer, CombatService, MainMenu, HobgoblinShopClient, CombatHUD e dois pontos pequenos do ACS (intervalo de golpe no servidor e contato animado no cliente). PlayerDataServer foi incluído no checkpoint/exportação.

Novos componentes: BLACKWOOD_ContentExpansion, BLACKWOOD_AI.ExpansionEnemies, BLACKWOOD_ExpansionVFXClient, BLACKWOOD_ExpansionVFX e ExpansionFX; 15 templates, 15 GunModels e 15 WeaponPreviewModels.

restore-checkpoint.luau é uma reversão manual desta etapa, não foi executada. Use somente em Edit e confira alterações posteriores antes de restaurar Sources inteiros. Os modelos finais estão no place aberto; o pacote de fontes não é um arquivo .rbxl nem um instalador completo de meshes. initial-model-bootstrap.luau é registro do primeiro bootstrap, não reproduz sozinho os refinamentos finais.

