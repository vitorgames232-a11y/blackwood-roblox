# Como contribuir

## Fluxo recomendado

1. Descreva o problema ou a melhoria.
2. Identifique os caminhos do Studio afetados.
3. Faça backup apenas dos scripts/modelos relevantes.
4. Implemente a menor mudança segura.
5. Teste em Edit e em Play.
6. Para rede, teste com pelo menos servidor + dois clientes.
7. Atualize a documentação e o CHANGELOG.

## Convenções

- Prefixo BLACKWOOD_ para sistemas próprios compartilhados.
- Dano, economia e progressão permanecem no servidor.
- Interface e VFX não concedem resultados de gameplay.
- Valores ajustáveis devem ficar em catálogos/configurações centralizadas.
- Não copiar scripts da Toolbox para runtime sem auditoria.
- Não apagar backups históricos até confirmar uma versão estável publicada.

## Commits sugeridos

- docs: descrição
- feat: nova função
- fix: correção
- balance: valores de jogo
- art: mapa, iluminação ou VFX
- refactor: reorganização sem mudar comportamento
- test: testes e ferramentas de validação
