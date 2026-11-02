# Exportação integral do BLACKWOOD

Este repositório privado preserva o estado do Place `BLACKWOOD SOBREVIVE AO APOCALIPSE` (`placeId 105689939073306`) exportado diretamente do Roblox Studio em 1 de novembro de 2026.

## Conteúdo exportado

| Item | Local | Validação |
|---|---|---|
| Cópia integral do Place | `place/BLACKWOOD_SOBREVIVA_AO_APOCALIPSE.rbxl` | 6.873.703 bytes |
| Código legível | `src/exported-place/` | 392 arquivos `.luau` |
| Manifesto | `src/_manifest.json` | caminho, classe, referent, tamanho e SHA-256 |
| Extrator reproduzível | `tools/export_rbxl_scripts.py` | somente leitura; não executa Luau |

Contagem dos containers de código:

- 120 `Script` → `*.server.luau`;
- 79 `LocalScript` → `*.client.luau`;
- 193 `ModuleScript` → `*.module.luau`;
- 4.616.881 bytes de código-fonte no total.

SHA-256 da cópia do Place:

`2b63accf1ad74ec5874ad639dab575a12141b1921bc497f1f73ef63fbc1ce582`

## Como restaurar o jogo

1. Baixe ou clone este repositório privado.
2. Abra o Roblox Studio.
3. Use **File > Open from File** e selecione `place/BLACKWOOD_SOBREVIVA_AO_APOCALIPSE.rbxl`.
4. Confirme o Place antes de publicar; a abertura local não substitui automaticamente a versão online.

O arquivo `.rbxl` é a cópia restaurável. A pasta `src/exported-place/` existe para revisão, comparação e versionamento do código, mas não é sincronizada automaticamente com o Studio.

## Como reproduzir a extração do código

Requisitos:

- Python 3.14 ou superior para arquivos Zstandard como este snapshot;
- para Python anterior ou Place antigo com LZ4, instalar `tools/requirements-export.txt`.

Execute em uma pasta de saída vazia:

```powershell
python tools/export_rbxl_scripts.py `
  place/BLACKWOOD_SOBREVIVA_AO_APOCALIPSE.rbxl `
  src/exported-place `
  src/_manifest.json
```

O extrator lê somente `INST`, `PROP` e `PRNT`, não abre o Studio e não executa nenhum script. A organização usa nomes sanitizados e o referent original para evitar colisões; o caminho humano original permanece no campo `data_model_path` do manifesto.

## Verificações realizadas

- o arquivo começa com o cabeçalho binário oficial `<roblox!`;
- a hierarquia e os fontes foram decodificados sem executar Luau;
- a contagem extraída corresponde à auditoria feita diretamente no Studio: 392 scripts;
- a soma dos fontes corresponde à auditoria: 4.616.881 bytes;
- busca estática não encontrou `loadstring`, chamadas HTTP, webhooks do Discord, segredos por nomes comuns nem `require()` numérico nos arquivos exportados;
- hashes SHA-256 foram registrados para o Place e para cada fonte.

Essa busca é uma verificação inicial, não uma garantia de segurança. Componentes da Toolbox e sistemas de terceiros ainda precisam de revisão manual antes de uma publicação pública.

## Limitações importantes

- meshes, texturas, áudios, animações e outros itens hospedados no Roblox podem estar representados no Place por `assetId`; o snapshot preserva as referências, não necessariamente uma cópia redistribuível do arquivo hospedado;
- DataStores de produção e dados privados de jogadores não fazem parte do arquivo `.rbxl` e não foram exportados;
- plugins instalados no Studio pertencem ao ambiente do editor, não ao Place, e não são incluídos como plugins neste repositório;
- a cópia foi validada estruturalmente, mas não foi publicada sobre o jogo online nem usada para substituir o Place atual.

## Atualizações futuras

Ao concluir um conjunto importante de mudanças no Studio, gere um novo snapshot, extraia novamente para uma pasta limpa, compare o manifesto e registre a alteração no `CHANGELOG.md` antes de publicar no GitHub.
