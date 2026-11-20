# Changelog

## Convenção de registro

- A documentação em `docs/` é a fonte de verdade do projeto.
- Cada alteração registrada aqui leva data, hora (horário de São Paulo) e autor: `Claude (chat)` ou `Claude Code`.
- Ao concluir uma etapa pedida, atualizar os documentos afetados e registrar a entrada antes de encerrar o trabalho.
- Divergências entre a documentação e o Studio são registradas aqui e nos documentos, não corrigidas em silêncio.

## Registro de alterações

### 2026-11-20 15:19 — Claude (chat)

- Auditoria somente leitura do menu (Arsenal) e da loja (Hobgoblin) no Studio. Nenhum objeto do Place foi alterado.
- Constatado que o Arsenal equipa armas e a loja vende; as duas leem catálogos diferentes (`BLACKWOOD_WeaponCatalog` e `BLACKWOOD_HobgoblinCatalog`) e mostram valores divergentes.
- Constatado lixo no projeto: cerca de 16 pastas de backup em `ServerStorage` e o script desativado `StarterPlayerScripts.MainMenuLegacy_Olive`.
- Novo documento `docs/18-auditoria-menu-loja.md` com tabelas, decisões propostas e pendências.
- Nenhuma remoção feita. A remoção dos backups depende de aprovação explícita.
- Branch `docs/auditoria-menu-loja`, a partir de `main`. O branch `fix/fonte-unica-armas` não foi alterado.
- Enviado ao GitHub: `docs/auditoria-menu-loja` (commit `8a4734b`).
- Aplicada no Studio, nesta sessão, a fonte única da loja (`BLACKWOOD_HobgoblinCatalog` lendo `BLACKWOOD_WeaponCatalog`). Backup do catálogo anterior em `ServerStorage.BLACKWOOD_Backup_20261120_HobgoblinCatalog_AntesFonteUnica`. Dano, carregador, reserva e recarga das seis armas passaram a bater com o combate. Cadência mudou em MP5, HK416, HK33, USP e R700. Place não salvo; partida não testada.

### 2026-11-20 14:47 — Claude (chat)

- Leitura completa dos documentos 01 a 17 da pasta `docs/` (cópia local) e do clone do GitHub (commit `cd6382c`, 1º/11/2026).
- Confirmado que o GitHub não contém os documentos 13 a 17, nem `src/`, `place/` e `checkpoints/`.
- Nenhum documento de conteúdo foi alterado nesta entrada.
- Divergências abertas: catálogos de arma duplicados (`WeaponCatalog` e `HobgoblinCatalog`); os documentos 01, 04, 05 e 08 ainda descrevem seis armas e a curva de inimigos anterior, enquanto o documento 17 adiciona 15 armas e três variantes de inimigo.

### 2026-11-20 14:53 — Claude (chat)

- Sincronização com o GitHub: os commits `f03642b` e `3a87d93` foram enviados para `main` (`cd6382c..3a87d93`). O push foi feito a partir do clone da nuvem, usando um bundle gerado na pasta local, porque o git da máquina local não tinha credenciais para o GitHub.
- Pendências na pasta local: arquivos de trava em `.git` (`index.lock`, `HEAD.lock`, `maintenance.lock`) e o bundle `bw-sync-20261120.bundle`. A remoção depende de aprovação de exclusão na pasta.

## Não publicado

### Documentação

- Criada a documentação inicial completa a partir de auditoria direta do Place.
- Registradas arquitetura, armas, upgrades, ondas, IA, boss, loja, mapa, dados e testes.
- Registrada divergência entre BLACKWOOD_WeaponCatalog e BLACKWOOD_HobgoblinCatalog.
- Exportada uma cópia integral restaurável do Place em formato `.rbxl`.
- Exportados 392 scripts para uma árvore `.luau` legível, acompanhada de manifesto e hashes.
- Adicionadas instruções de restauração, reprodução da exportação e aviso sobre ativos de terceiros.

### Estado recente do jogo

- Infectado Comum V1 com animação procedural CommonV2.
- Rei Zumbi e arena do cemitério a cada 15 ondas.
- Seletor temporário de onda exclusivo do criador no Studio.
- Integração ACS com seis armas.
- Sistema Hobgoblin com reputação, suprimentos, relíquias e melhorias.
