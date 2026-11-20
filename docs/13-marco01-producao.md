# BLACKWOOD 2.0 — Marco 01: inventário e ADS

Data da validação: 2026-11-02

## Implementado no Roblox Studio

- Inventário de combate com três slots:
  - Slot 1: arma primária escolhida no menu.
  - Slot 2: USP.
  - Slot 3: Knife.
- Troca por `1`, `2`, `3` e roda do mouse.
- Seleção circular com bloqueio durante a loja do Hobgoblin.
- Reutilização da mesma instância de cada `Tool`, preservando carregador, reserva e estado do módulo ACS.
- Bloqueio de dano e disparo durante a transição de arma.
- Validação no servidor de que a arma que causou dano está realmente equipada pelo jogador.
- Confirmação síncrona de cada disparo pelo servidor antes de criar projéteis ou consumir munição no cliente.
- Limite de cadência por arma e fila de projéteis autorizados, incluindo os oito pellets da M870.
- Distância de dano calculada pelo servidor e multiplicadores enviados pelo cliente limitados a uma faixa segura.
- Carregador e reserva autoritativos no servidor, armazenados na própria `Tool` para sobreviver às trocas de slot.
- Recarga de pente e recarga cartucho a cartucho confirmadas pelo servidor.
- ADS alterado de alternância para o comportamento correto de segurar o botão direito.
- Estado local `IsAiming` sincronizado e zerado ao desequipar ou renascer.
- Zoom próprio da USP ajustado para 62 graus; MP5 e M870 permanecem em 60 graus.

## Scripts alterados ou criados

- `ServerScriptService.BLACKWOOD_InventoryService` — criado.
- `StarterPlayer.StarterPlayerScripts.BLACKWOOD_WeaponInventoryClient` — entradas de teclado/roda/controle, botões móveis e HUD responsivo dos três slots.
- `StarterPlayer.StarterPlayerScripts.MainMenu` — reconstrução defensiva da interface caso o Roblox remova a `ScreenGui` durante um respawn.
- `StarterPlayer.StarterPlayerScripts.CreatureHUD` — fonte única local de corrida/estamina, trava de exaustão e aceleração suave.
- `ServerScriptService.CreatureShooterServer` — integrado ao inventário e ao reabastecimento autoritativo do ACS.
- `ServerScriptService.ACS_Server` — validação de arma equipada, estado de troca, cadência, autorização de disparos, consumo seguro de projéteis e autoridade de alcance/cadência da faca.
- `StarterPlayer.StarterCharacterScripts.ACS_Client.ACS_Framework` — ADS de segurar, estado `IsAiming`, bloqueio durante troca, confirmação do servidor antes do tiro e pose sincronizada com a corrida.
- `ReplicatedStorage.BLACKWOOD_WeaponCatalog` — classificação dos slots.
- `ServerStorage.WeaponTemplates.USP.ACS_Settings` — zoom ADS 62.
- `ServerStorage.WeaponTemplates.Knife` — template incorporado ao inventário.

## Checkpoint recuperável no Place

`ServerStorage.BLACKWOOD_Marco01_Backup_20261102_InventoryV1`

O checkpoint contém cópias dos scripts principais antes das alterações, incluindo o ACS Framework anterior ao ADS de segurar e a configuração anterior da USP.

## Testes realizados

### Inventário

- Entrada limpa: MP5 equipada; USP e Knife na mochila.
- Tecla `3`: Knife equipada; MP5 e USP mantidas.
- Tecla `1`: retorno à MP5.
- Roda do mouse: MP5 para USP.
- Loja aberta: tecla e roda não trocaram a USP.
- Nenhuma duplicação de `Tool` durante o fluxo normal.

### Munição independente

- MP5 iniciou com `30 / 90`.
- Foram disparados cinco tiros: `25 / 90`.
- Após trocar para USP e voltar, a MP5 continuou em `25 / 90`.

### Munição autoritativa e recarga

- MP5 iniciou sincronizada em `30 / 90` no servidor e no HUD.
- Cinco disparos automáticos resultaram em `25 / 90` nos dois lados.
- Troca MP5 → USP → MP5 preservou `25 / 90` na mesma instância da arma.
- Recarga tática da MP5 resultou em `31 / 84`; o disparo seguinte resultou em `30 / 84`.
- Carregador forçado a zero no teste permaneceu em zero no servidor e atualizou o HUD para zero quando o disparo foi recusado.
- Recarga vazia da MP5 resultou em `30 / 60` sem criação de munição.
- M870: dois disparos alteraram `7 / 21` para `5 / 21`; a recarga por cartucho retornou corretamente para `7 / 19`.
- Nenhum novo erro de munição ou recarga apareceu no console.

### ADS

- MP5: botão direito pressionado ativa ADS a 60 graus; soltar desativa.
- USP: ADS a 62 graus e retorno a 70 graus ao soltar.
- M870: ADS a 60 graus.
- MP5, USP, HK416, HK33, M870 e R700 foram medidos em execução.
- Todas as seis armas utilizam sua própria `AimPart` e apresentaram erro lateral/vertical inferior a `0,001` stud, com profundidade consistente de `-0,5` stud em relação à câmera.

### Escopeta M870

- Configuração confirmada: oito pellets.
- Um disparo consumiu um cartucho: `7` para `6`.
- Alvo controlado a curta distância, 1000 de vida:
  - oito impactos registrados;
  - 356,32 de dano total;
  - aproximadamente 44,54 por pellet;
  - nenhum pellet duplicado.

### Autoridade de disparo e dano

- O ACS agora solicita confirmação ao servidor antes de criar o projétil, tocar os efeitos e retirar munição.
- M870 em alvo R6 controlado:
  - um cartucho consumido;
  - seis dos oito pellets atingiram o alvo devido à dispersão;
  - 253,62 de dano total;
  - nenhum impacto acima do limite autorizado.
- MP5 automática em rajada curta de 350 ms:
  - seis impactos aceitos;
  - 156,35 de dano total.
- Uma chamada direta de dano, sem disparo previamente autorizado, foi recusada e não alterou a vida do alvo.
- A validação removeu uma condição de corrida entre o evento de tiro e os impactos enviados pelo ACS.

### Faca e autoridade corpo a corpo

- A faca continua usando sua animação, som e raycast do ACS para apresentação, mas o servidor agora decide se o impacto pode causar dano.
- O servidor exige a Knife realmente equipada, bloqueia dano durante troca de arma e limita o alcance a `BladeRange + 4` studs.
- A distância é medida contra a caixa espacial do alvo, evitando falsos negativos em criaturas grandes sem aceitar o `HumanoidRootPart` distante como prova de contato.
- Um golpe normal contra alvo controlado a `3,52` studs causou exatamente `32` de dano.
- Duas chamadas diretas e simultâneas ao evento de dano, sem respeitar a animação do cliente, causaram apenas `32` de dano total; a segunda foi recusada pela cadência de `0,55 s`.
- Uma nova chamada após o intervalo foi aceita e elevou o dano acumulado para `64`.
- Uma chamada forjada contra o mesmo alvo a `18,00` studs foi recusada e não alterou sua vida.
- Nenhum novo erro de combate corpo a corpo apareceu no console.

### Cancelamento de recarga durante a troca

- O servidor agora aceita somente a ação segura de cancelamento quando a arma gerenciada já foi movida do personagem para a mochila pelo inventário.
- O cancelamento apenas limpa o estado de recarga e devolve a munição autoritativa existente; ele não carrega munição nem aceita uma `Tool` externa.
- Interrupções ocorridas durante a espera de um cartucho ou do término da recarga também limpam o estado pendente no servidor.
- Teste real: MP5 em `29 / 90`, início de recarga, troca MP5 → USP → MP5; ao retornar, continuou em `29 / 90`.
- O disparo imediatamente após o retorno foi aceito e alterou o estado para `28 / 90`, sem a antiga janela de bloqueio de até dez segundos.

### Morte, espera cooperativa e nova entrada

- Antes da morte, o inventário controlado continha exatamente uma MP5, uma USP e uma Knife, com a MP5 equipada no slot 1.
- A morte removeu as três ferramentas, zerou o slot equipado e retirou o jogador da arena sem deixar duplicatas.
- O estado `AwaitingRespawn` permaneceu ativo de propósito: enquanto ele está verdadeiro, o menu fica bloqueado para respeitar a espera cooperativa definida pelo sistema de ondas.
- Ao simular a liberação do respawn (`AwaitingRespawn = false`), o menu foi reconstruído com o botão JOGAR disponível.
- Uma nova entrada criou exatamente uma MP5, uma USP e uma Knife; a MP5 voltou equipada no slot 1.
- `MainMenu` agora também limpa uma referência de `ScreenGui` órfã antes de reconstruir a tela, protegendo o fluxo contra remoções automáticas de interface no respawn.

### HUD dos três slots e controles

- Nova barra compacta acima da vida/estamina: `[1] primária`, `[2] secundária` e `[3] corpo a corpo`.
- O slot ativo recebe fundo vermelho escuro, contorno vermelho, tecla iluminada e linha de seleção; os outros permanecem discretos.
- A barra lê `BW_Slot1`, `BW_Slot2`, `BW_Slot3` e `BW_EquippedSlot`; não simula munição nem concorre com o HUD do ACS.
- A seleção da USP pela tecla 2 atualizou arma, slot e destaque visual; o direcional direito do controle alternou da USP para a Knife.
- Os próprios cartões são botões para toque; os botões automáticos genéricos do `ContextActionService` foram removidos.
- A escala se adapta à largura da câmera entre `0,70` e `1,00`.
- Ao abrir a loja do Hobgoblin, a barra ficou invisível e a troca permaneceu bloqueada; ao fechar, voltou automaticamente.
- Captura de validação em PC: `WeaponSlotsHUD_PC_v1`.
- Pendente: validação manual no emulador de dispositivo com toque real e safe areas de diferentes celulares.

### Animação de guardar e cancelamento por sessão

- Ao solicitar uma troca, `BW_WeaponSwitching` bloqueia o combate imediatamente, mas a arma antiga permanece na mão por aproximadamente `150 ms` para o movimento local de guardar.
- O ACS abaixa os dois braços, cancela ADS, restaura sensibilidade e inicia o retorno do FOV para 70 antes de remover o viewmodel antigo.
- Registro temporal MP5/USP/Knife: estado de troca ativo em `65 ms`, arma antiga removida em `215 ms`, nova arma adicionada em `216 ms`, slot atualizado em `220 ms` e combate liberado em `697 ms`.
- Durante ADS da MP5, uma troca marcou `IsAiming = false` e iniciou o retorno de FOV `60 → 70` antes da remoção; a USP terminou equipada com FOV 70.
- Cada montagem do ACS agora recebe uma sessão crescente. Uma recarga antiga não pode continuar escrevendo no HUD ou na arma depois de uma troca, mesmo se a mesma `Tool` voltar a ser equipada.
- Regressão reproduzida e corrigida: USP em `11 / 60`, recarga iniciada, USP → MP5 → USP antes do fim da animação. Após três segundos, continuou `11 / 60`, `BW_Reloading = false` e não houve erro do ACS.

### Corrida e estamina

- `CreatureHUD` publica `BW_Sprinting`, `BW_Stamina` e `BW_SprintExhausted` como estado local compartilhado.
- A velocidade transita suavemente entre caminhada e corrida em vez de saltar instantaneamente.
- Ao chegar a zero, a corrida para, a velocidade retorna a 16 e a pose da arma sai da corrida.
- Manter Shift pressionado não reinicia mais ciclos curtos de corrida durante a regeneração.
- O jogador precisa soltar o comando após a exaustão; uma nova pressão reinicia a corrida quando houver estamina suficiente.
- A pose de corrida do ACS acompanha o mesmo estado do HUD e também é reaplicada ao trocar de arma durante o movimento.
- Registro de execução: início da corrida em 100 de estamina e velocidade em transição (`17,1`); exaustão após aproximadamente `3,56 s`, estado de corrida falso, estamina `0` e velocidade retornando de `22,6` para `16`.

## Problemas externos observados

O console ainda registra problemas anteriores e não relacionados a esta etapa:

- sons sem permissão (`6671087664` e `424216234`);
- scripts quebrados em modelos da casa abandonada;
- API Services desativada durante o teste no Studio;
- `WeatherScript` externo com erro;
- chaves opcionais ausentes no `ConfigService`;
- avisos de encerramento prematuro de controladores de IA.

Nenhum novo erro do inventário, ADS, protocolo de disparo, M870, combate corpo a corpo, HUD de slots ou cancelamento de recarga foi observado após a correção por sessão.

## Próxima etapa

Validar os controles em dispositivo móvel e em teste multiplayer; depois avançar para impactos por material e sensação de disparo.
