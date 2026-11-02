# Dados, segurança e ativos externos

## Persistência

DataStore atual: ContainmentProfile_v1.

Chave por jogador: prefixo u_ seguido do UserId.

Dados persistidos:

- containmentData;
- bestWave;
- reputação Hobgoblin em meia unidade;
- total de abates de zumbis;
- total de assistências;
- abates de boss;
- updatedAt.

## Salvamento

- carrega ao entrar;
- autosave a cada 120 segundos;
- salva ao sair;
- BindToClose aguarda até 8 segundos;
- UpdateAsync preserva o maior valor já salvo para progressos cumulativos e melhor onda;
- ProfileLoaded impede salvar um perfil que falhou ao carregar.

## Segurança de combate

- dano final é processado no servidor;
- contribuição é associada ao atacante validado;
- compras não confiam no preço enviado pelo cliente;
- uso de item verifica inventário e estado;
- upgrades ficam por arma e por tipo;
- boss usa proteção e regras próprias;
- requisições da loja são limitadas por janela.

## Riscos técnicos

1. Dois catálogos de arma divergentes.
2. Grande volume de backups e ativos de demonstração no Place.
3. Conteúdo da Toolbox pode carregar scripts não auditados.
4. ACS possui módulos antigos/quarentena que não devem executar acidentalmente.
5. Alguns elementos de arma aparecem soltos sob StarterPlayer e precisam de inventário.
6. DataStore ainda não possui migração versionada além de compatibilidade manual.

## Política para Toolbox e plugins

Antes de manter um ativo:

1. registrar nome, autor, assetId e licença;
2. inspecionar todos os Scripts, LocalScripts e ModuleScripts;
3. procurar require por asset remoto, HTTP, teleporte, compra e código ofuscado;
4. mover demos e pacotes originais para quarentena não executável;
5. manter apenas o necessário no runtime;
6. testar após remoção de resíduos.

## Segredos

Nunca enviar para o GitHub:

- cookies;
- chaves de API;
- tokens;
- credenciais;
- arquivos de sessão;
- dados exportados de jogadores;
- identificadores privados desnecessários.

O arquivo .gitignore deste repositório bloqueia formatos comuns de segredo e arquivos temporários.
