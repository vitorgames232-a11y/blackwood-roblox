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
