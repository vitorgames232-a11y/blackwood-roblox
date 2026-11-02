# BLACKWOOD — Sobreviva ao Desconhecido

BLACKWOOD é um FPS cooperativo de terror e sobrevivência para Roblox. Até oito operadores enfrentam ondas infinitas de infectados em uma fazenda cercada por floresta, exploram zonas escuras, administram munição e suprimentos, compram melhorias com um Hobgoblin comerciante e enfrentam um Rei Zumbi a cada 15 ondas.

> Estado da documentação: auditoria direta do projeto no Roblox Studio em 1 de novembro de 2026.
> Place auditado: BLACKWOOD SOBREVIVE AO APOCALIPSE — placeId 105689939073306.

## Visão rápida

| Área | Situação atual |
|---|---|
| Menu e arsenal | Implementado; seletor temporário de onda disponível apenas ao criador no Studio |
| Combate FPS | ACS 2.0.1 integrado e adaptado ao BLACKWOOD |
| Armas | MP5, HK416, HK33, M870, USP e R700 |
| Ondas | Infinitas, balanceadas por onda e por 1–8 jogadores |
| IA | Infectado comum, Torcedor BR e arquétipos especiais |
| Boss | Rei Zumbi a cada 15 ondas, arena no cemitério e introdução cinematográfica |
| Cooperativo | Estado caído, reanimação com kit médico e retorno na onda seguinte |
| Economia | Créditos temporários de combate e reputação Hobgoblin persistente |
| Loja | Armas, melhorias, encantamentos, suprimentos e relíquias |
| Atmosfera | Noite fria, luzes quentes, névoa, chão úmido e pós-processamento moderado |
| Persistência | Melhor onda, Dados e progresso Hobgoblin em DataStore |

## Documentação

- [Exportação integral, código e restauração](EXPORT.md)
- [Estado atual e escopo](docs/01-estado-atual.md)
- [Loop de jogo e regras](docs/02-gameplay.md)
- [Arquitetura técnica](docs/03-arquitetura.md)
- [Armas, ACS e melhorias](docs/04-armas-acs.md)
- [Ondas, dificuldade e economia](docs/05-ondas-balanceamento.md)
- [Inimigos, IA e animações](docs/06-inimigos-ia.md)
- [Boss e arena do cemitério](docs/07-boss-cemiterio.md)
- [Hobgoblin, loja e reputação](docs/08-hobgoblin-loja.md)
- [Mapa, arte e iluminação](docs/09-mapa-atmosfera.md)
- [Interface e controles](docs/10-ui-controles.md)
- [Dados, segurança e ativos externos](docs/11-dados-seguranca.md)
- [Testes, riscos e roadmap](docs/12-testes-roadmap.md)

## Princípios do projeto

1. Terror jogável: escuridão cria tensão, mas nunca impede a leitura de inimigos.
2. Servidor autoritativo: dano, compras, recompensas e progressão são validados no servidor.
3. Cooperação acima de competição: reanimação, contribuição e sobrevivência do grupo são valorizadas.
4. Progressão legível: cada onda aumenta a pressão sem depender apenas de multiplicar vida.
5. Identidade própria: BLACKWOOD usa referências do gênero, mas mantém nome, mundo, interface e criaturas originais.
6. Desempenho para oito jogadores: limite de inimigos ativos, VFX controlado e iluminação localizada.

## Código e cópia do Place

O repositório privado agora contém duas representações complementares do projeto auditado:

- `place/BLACKWOOD_SOBREVIVA_AO_APOCALIPSE.rbxl`: cópia integral restaurável do Place;
- `src/exported-place/`: todos os 392 `Script`, `LocalScript` e `ModuleScript` em arquivos `.luau` legíveis;
- `src/_manifest.json`: caminho original no DataModel, classe, referent, tamanho e hash de cada script;
- `tools/export_rbxl_scripts.py`: extrator reproduzível que lê o `.rbxl` sem executar código do jogo.

A cópia foi gerada em 1 de novembro de 2026 e validada pela contagem exata de 120 Scripts de servidor, 79 LocalScripts e 193 ModuleScripts. Consulte [EXPORT.md](EXPORT.md) para hashes, restauração e limitações.

## Fonte de verdade

O jogo ao vivo continua sendo mantido dentro do Roblox Studio. A cópia e os fontes deste repositório são um snapshot versionado, não uma sincronização automática. Quando um número divergir entre a documentação e um ModuleScript do Place publicado, o módulo em execução é a fonte técnica até que a divergência seja reconciliada e registrada no changelog.

## Licenciamento

O código e a documentação ainda não possuem licença pública definida. Modelos da Toolbox, ACS, áudios, animações e plugins devem passar por uma auditoria de origem e permissão antes de qualquer publicação ampla. Consulte [LICENSE-STATUS.md](LICENSE-STATUS.md).
