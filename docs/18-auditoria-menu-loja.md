# 18 — Auditoria do menu (Arsenal) e da loja (Hobgoblin)

Registro: 2026-11-20 15:19 (horário de São Paulo) — Claude (chat)

## Escopo

Auditoria somente leitura feita no Roblox Studio (`BLACKWOOD SOBREVIVE AO APOCALIPSE`, placeId 105689939073306, modo Edit). Nenhum script, catálogo ou objeto do Place foi alterado.

## Duas telas, dois catálogos

| Tela | Função | Script cliente | Script servidor | Catálogo lido |
|---|---|---|---|---|
| Arsenal (menu principal) | Escolher e equipar armas; armas bloqueadas mostram "REPUTAÇÃO n" | `StarterPlayerScripts.MainMenu` | — | `ReplicatedStorage.BLACKWOOD_WeaponCatalog` |
| Hobgoblin (mercador) | Comprar armas e itens | `StarterPlayerScripts.HobgoblinShopClient` | `ServerScriptService.BLACKWOOD_Hobgoblin.MerchantServer` | `ReplicatedStorage.BLACKWOOD_HobgoblinCatalog` |

O Arsenal não vende nada. A loja não equipa armas. O problema é que as duas telas mostram as mesmas armas com valores diferentes.

## Divergência de valores (estado atual no Studio)

Valores do combate (`WeaponCatalog`) comparados com a loja (`HobgoblinCatalog`):

| Arma | Dano combate | Dano loja | Carregador combate/loja | Reserva combate/loja |
|---|---|---|---|---|
| MP5 | 26 | 24 | 30 / 30 | 90 / 90 |
| HK416 | 34 | 34 | 30 / 30 | 90 / 120 |
| HK33 | 32 | 38 | 25 / 25 | 75 / 100 |
| M870 | 48 | 92 | 7 / 8 | 21 / 32 |
| USP | 32 | 31 | 12 / 12 | 60 / 60 |
| R700 | 105 | 118 | 10 / 5 | 30 / 25 |

A correção já existe no branch `fix/fonte-unica-armas` (ver CHANGELOG, entrada 14:58), mas ainda não foi aplicada no Studio.

## Bagunça no projeto

- `ServerStorage` tem cerca de 16 pastas de backup de nível superior, datadas de 17/10 a 08/11/2026, com muitos scripts dentro. Elas guardam cópias antigas de menu, catálogo, loja e HUD. Não são replicadas ao jogador, mas dificultam entender o projeto.
- `StarterPlayer.StarterPlayerScripts.MainMenuLegacy_Olive` está desativado (`Enabled=false`) e não é usado. Ele é um resto da versão anterior do menu.
- `ServerStorage.BLACKWOOD_Expansion_Checkpoint_20261108` e `ServerStorage.BLACKWOOD_WeaponExpansion_Final_20261019` têm catálogos e menus próprios, que não são os ativos.

## Decisões propostas (ainda não executadas)

1. `BLACKWOOD_WeaponCatalog` é a fonte única de dados de arma. A loja lê dele, sem tabela própria.
2. Arsenal = equipar, Hobgoblin = comprar. Manter essa separação e deixar explícito na interface.
3. Arquivar ou remover backups e o script desativado somente com aprovação explícita, porque a remoção é irreversível.

## Pendências

- Testar a loja em partida (Play): exibição e compra das seis armas.
- Verificar se os preços da loja também precisam de rebalanceamento, porque a auditoria mediu dano, carregador e reserva, não preço.
- Atualizar os documentos 01, 04, 05 e 08 com a divergência, quando a correção for aplicada.

## Aplicação da fonte única (2026-11-20 15:2x — Claude (chat))

- Aplicado no Studio, na sessão atual, o bloco de `fix/fonte-unica-armas` em `ReplicatedStorage.BLACKWOOD_HobgoblinCatalog`.
- Cópia do catálogo anterior guardada em `ServerStorage.BLACKWOOD_Backup_20261120_HobgoblinCatalog_AntesFonteUnica` para reversão.
- Conferido com um clone temporário do módulo (o `require` do módulo original estava em cache). Dano, carregador, reserva e recarga das seis armas passaram a bater com o combate.
- Mudança de cadência (campo `FireRate`, derivado do intervalo de combate): MP5 800→750, HK416 700→667, HK33 650→750, USP 360→545, R700 48→60. M870 segue em 80.
- O Place ainda não foi salvo. A mudança vale só nesta sessão do Studio até ser salva.
- Não testado em partida (Play) nem na tela da loja.
