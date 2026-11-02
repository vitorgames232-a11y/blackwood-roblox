# Estado atual e escopo

## Objetivo do jogo

BLACKWOOD é um FPS cooperativo de ondas infinitas para até oito jogadores. A fantasia central é sobreviver durante uma noite sobrenatural em uma fazenda isolada, progredir com recursos temporários durante a partida e construir reputação permanente com o comerciante Hobgoblin.

## Implementado e verificado no Studio

- Menu cinematográfico com as áreas Jogar, Arsenal, Personalização, Missões e Configurações.
- Personalização e Missões permanecem como entradas visuais sem sistema completo.
- Arsenal com pré-visualização do operador e das armas.
- Entrada na arena em primeira pessoa.
- Integração ACS 2.0.1 com seis armas jogáveis.
- HUD de combate BLACKWOOD, munição, vida, estamina, créditos e estado da onda.
- Corrida com estamina e animações de arma.
- Sistema de ondas escalável para até oito jogadores.
- Infectado comum com animação procedural Motor6D.
- Torcedor BR e fila de inimigos especiais.
- Rei Zumbi com arena, selo, cinematografia, barra de vida e registro de contribuição.
- Estado caído, janela de 20 segundos e reanimação consumindo um kit médico.
- Hobgoblin comerciante com catálogo e transações validadas no servidor.
- Persistência de melhor onda, Dados, reputação, abates, assistências e bosses.
- Fazenda rural, celeiro, cemitério, trilhas, floresta, milho seco, poças e iluminação noturna.

## Em desenvolvimento ou incompleto

- Armas ocultas estão listadas, mas sem Tools ACS aprovadas.
- Granada M67 e mina de proximidade aparecem na loja como indisponíveis.
- Personalização de personagem e Missões ainda não possuem fluxo final.
- Reanimação está implementada com 20 segundos e kit; ainda precisa de teste multiplayer amplo.
- Sistema de desmembramento e dano visual por região foi planejado, mas não deve ser considerado completo sem novo teste.
- Chefes adicionais e regiões fixas além do Rei Zumbi permanecem no roadmap.
- A publicação e licenças dos ativos externos ainda precisam de auditoria.

## Divergências conhecidas

Existem dois catálogos de arma com números diferentes:

- ReplicatedStorage.BLACKWOOD_WeaponCatalog: usado pelo menu/fluxo principal de combate.
- ReplicatedStorage.BLACKWOOD_HobgoblinCatalog: usado pela loja, preços, descrições e estatísticas exibidas.

Exemplos: MP5 aparece com dano 26 no catálogo principal e 24 no catálogo da loja; M870 usa carregador 7 no principal e 8 na loja. Isso deve ser unificado em uma única fonte de verdade antes do balanceamento final.

## Não alterar sem auditoria

- Backups datados em ServerStorage registram etapas importantes de ACS, HUD, iluminação, Hobgoblin, boss, Torcedor e Infectado Comum.
- Conteúdo vindo da Toolbox pode conter scripts úteis, demos, resíduos ou código de terceiros. Remover em massa sem inspeção pode quebrar modelos.
- O pacote ACS original e a versão integrada não devem ser sobrescritos um pelo outro.
