# Changelog

## Convenção de registro

- A documentação em `docs/` é a fonte de verdade do projeto.
- Cada alteração registrada aqui leva data, hora (horário de São Paulo) e autor: `Claude (chat)` ou `Claude Code`.
- Ao concluir uma etapa pedida, atualizar os documentos afetados e registrar a entrada antes de encerrar o trabalho.
- Divergências entre a documentação e o Studio são registradas aqui e nos documentos, não corrigidas em silêncio.

## Registro de alterações

### 2026-11-20 14:47 — Claude (chat)

- Leitura completa dos documentos 01 a 17 da pasta `docs/` (cópia local) e do clone do GitHub (commit `cd6382c`, 1º/11/2026).
- Confirmado que o GitHub não contém os documentos 13 a 17, nem `src/`, `place/` e `checkpoints/`.
- Nenhum documento de conteúdo foi alterado nesta entrada.
- Divergências abertas: catálogos de arma duplicados (`WeaponCatalog` e `HobgoblinCatalog`); os documentos 01, 04, 05 e 08 ainda descrevem seis armas e a curva de inimigos anterior, enquanto o documento 17 adiciona 15 armas e três variantes de inimigo.

### 2026-11-20 14:53 — Claude (chat)

- Sincronização com o GitHub: os commits `f03642b` e `3a87d93` foram enviados para `main` (`cd6382c..3a87d93`). O push foi feito a partir do clone da nuvem, usando um bundle gerado na pasta local, porque o git da máquina local não tinha credenciais para o GitHub.
- Pendências na pasta local: arquivos de trava em `.git` (`index.lock`, `HEAD.lock`, `maintenance.lock`) e o bundle `bw-sync-20261120.bundle`. A remoção depende de aprovação de exclusão na pasta.

### 2026-11-20 14:58 — Claude (chat)

- Auditoria de leitura das estatísticas de arma. O combate usa o `BLACKWOOD_WeaponCatalog`; a loja tinha uma tabela própria com dano, carregador e reserva diferentes em MP5, HK416, HK33, M870, USP e R700. A M870 aparecia com 92 de dano na loja e 48 no combate.
- Decisão: o `BLACKWOOD_WeaponCatalog` é a fonte única.
- Branch `fix/fonte-unica-armas`: a loja passa a ler dano, carregador, reserva, recarga e cadência do catálogo de combate. Alterado apenas `src/content-expansion/live/ReplicatedStorage__BLACKWOOD_HobgoblinCatalog.luau`.
- Pendente: aplicar essa mudança no Studio, testar a exibição e a compra das seis armas e só então fazer merge no `main`. A alteração não foi testada no Studio.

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
