# BLACKWOOD 2.0 — HUD oficial de combate

Data da implementação: 2026-11-03  
Atualização visual ForgeGUI V1: 2026-11-04

Estado do Studio: alterações salvas com **Save to Roblox**. Não foi executado **Publish**, portanto a versão pública não foi atualizada nesta etapa.

## Resultado

Foi criado um HUD funcional, modular e responsivo inspirado na referência oficial do BLACKWOOD. A implementação usa componentes reais do Roblox e dados dos sistemas existentes; não é uma imagem única sobreposta ao jogo.

Identidade aplicada: preto/grafite, vermelho-sangue, branco envelhecido, cinza metálico, dourado discreto para créditos e verde-oliva para estamina. O centro da tela permanece livre para o FPS e o ADS do ACS.

## Checkpoint recuperável

Checkpoint no projeto:

`ServerStorage.BLACKWOOD_HUD2_Backup_20261103_OfficialHUDV1`

Checkpoint adicional criado imediatamente antes da integração ForgeGUI:

`ServerStorage.BLACKWOOD_HUD2_Backup_20261104_ForgeGUI_V1`

Itens preservados no checkpoint:

- `CreatureHUD_BeforeOfficialHUD`
- `ZombieModeHUD_BeforeOfficialHUD`
- `WeaponInventoryClient_BeforeOfficialHUD`
- `FPSFeedback_BeforeOfficialHUD`
- `HobgoblinShopClient_BeforeOfficialHUD`
- `ACS_GunHUD_BeforeOfficialHUD`
- `MainMenu_BeforeOfficialHUD`
- `ACS_MedSysFX_BeforeOfficialHUD`

## Fontes de dados preservadas

- Créditos: `leaderstats.Pontos`.
- Onda, ameaças, chefe e contribuições: `CreatureGameRemotes.ZombieHUD`.
- Feedback de compras/ações: `CreatureGameRemotes.PurchaseFeedback`.
- Vida: `Humanoid.Health` e `Humanoid.MaxHealth`.
- Estamina: atributos `BW_Stamina` e `BW_SprintExhausted`.
- Arma e munição: atributos reais `BW_*` escritos no `ACS_Engine.HUD.StatusUI.GunHUD`.
- Slots 1/2/3: atributos `BW_Slot1`, `BW_Slot2`, `BW_Slot3`, `BW_EquippedSlot` e o remoto existente `EquipWeaponSlot`.
- Consumíveis 4/5/6: quickbar e lógica existentes do `HobgoblinShopClient`.

Nenhum segundo sistema de vida, estamina, inventário, munição ou economia foi criado.

## Interface implementada

- Créditos no topo esquerdo, com ganho temporário e animação curta.
- Onda compacta no topo central, com pulso de início.
- Ameaças no topo direito, incluindo estado de caçada final.
- Vida e estamina agrupadas no canto inferior esquerdo.
- Arma, calibre, modo, munição, recarga, travamento e aviso de munição baixa no canto inferior direito.
- Preview 3D real por arma usando `WeaponPreviewModels` e orientação individual.
- Consumíveis reais acima do painel da arma.
- Seletor temporário lateral de slots 1/2/3, com entrada, destaque, saída automática e botões de toque.
- Feedback temporário central superior.
- Barra especial de chefe e contribuições de dano.
- Estado reduzido de derrubado, morte e espera de reaparecimento.
- Escala responsiva e posições ancoradas para telas menores.

## Consolidação visual

- A GUI antiga do `CreatureHUD` foi ocultada; sua lógica de sprint/estamina continua ativa.
- A GUI antiga do `ZombieModeHUD` foi ocultada; seus listeners continuam ativos.
- A antiga `BLACKWOOD_WeaponSlots` foi ocultada; a lógica de teclas/rodinha continua ativa.
- A apresentação antiga `BLACKWOOD_HUDController` do ACS foi desativada; o ACS continua sendo a fonte da arma e munição.
- A hotbar padrão do Backpack foi desativada no menu e no `MedSys_FX`, evitando reaparecimento durante equipar/desequipar.
- O quickbar verdadeiro do Hobgoblin foi reposicionado acima do painel de arma e continua executando a lógica original.

## Arquivos de código

- `src/official-hud/BLACKWOOD_CombatHUD.client.luau`
- `src/exported-place/StarterPlayer__24488/LocalScript/MainMenu__24500.client.luau`
- `src/exported-place/StarterPlayer__24488/LocalScript/MedSys_FX__24508.client.luau`

No Studio, o controlador principal está em:

`StarterPlayer.StarterPlayerScripts.BLACKWOOD_CombatHUD`

## Testes executados no Roblox Studio

Passou:

- Entrada pelo menu e ativação do HUD em arena.
- Créditos reais e animação de ganho.
- Onda e ameaças recebidas pelo evento real.
- Vida e estamina conectadas aos sistemas atuais.
- MP5 e USP equipadas pelos slots reais.
- Atualização de nome, calibre, modo, carregador e reserva do ACS.
- Seletor lateral temporário com três slots reais.
- Remoção do hotbar permanente duplicado.
- Consumíveis existentes preservados.
- Console sem erro novo originado pelo HUD.
- Validação visual em viewport de desktop do Studio, aproximadamente equivalente a notebook/1366×768 após os painéis do editor.

Parcial ou pendente de sessão dedicada:

- Rodinha do mouse e gamepad foram conectados ao mesmo fluxo, mas precisam de teste manual completo em dispositivo físico.
- Layout móvel possui escala, safe positioning e botões de toque; falta validação final no Device Emulator e em Android/iOS reais.
- Multiplayer com dois a oito clientes precisa de sessão local multipla ou servidor publicado.
- Boss, derrubado, espectador e reanimação estão conectados aos estados existentes, mas precisam ser exercitados em uma partida longa controlada.

## Erros antigos observados no console

Não foram introduzidos por este HUD:

- Áudios `6671087664` e `424216234` sem permissão para a experiência.
- Scripts quebrados do modelo `Abandoned House`/pia da Toolbox.
- `WeatherScript` chamando valor nulo.
- DataStore indisponível porque API Services está desativado no Studio.
- `ChatMakeSystemMessage` ainda não registrado pelo CoreScript durante o teste.

## Ferramentas criativas

O ForgeGUI foi utilizado para gerar um kit visual modular, sem transformar o HUD em uma imagem única. Cinco assets foram importados no Roblox e conectados à camada visual existente:

- Moldura compacta reutilizada em créditos, onda e ameaças.
- Moldura individual para as linhas de vida e estamina.
- Painel de arma e munição.
- Cartão do seletor temporário de armas.
- Ícone médico aplicado ao indicador de vida.

IDs, jobs, arquivos-fonte e pendências estão registrados em `assets/official-hud/forgegui/asset-ledger.csv`. A lógica e os dados reais não foram substituídos.

Ficaram pendentes os ícones de munição, granada/item rápido e o separador ocultista porque os créditos ForgeGUI terminaram durante a geração. Os elementos nativos existentes continuam como fallback funcional.

Validação executada após a integração:

- Os cinco IDs retornaram `IsLoaded = true` durante a partida.
- Créditos, onda, ameaças, vida, estamina, arma e munição continuaram atualizando pelos sistemas reais.
- MP5 e USP mantiveram a troca por slots do inventário existente.
- O seletor lateral recebeu a moldura nova e permaneceu temporário.
- Em viewport compacto, o quickbar de consumíveis é ocultado somente durante os 1,5 segundos da seleção, evitando sobreposição, e depois retorna ao estado anterior.
- Nenhum erro novo originado pelo `BLACKWOOD_CombatHUD` apareceu no console.

O run ForgeGUI foi encerrado como parcial porque cinco dos oito assets planejados foram concluídos. Manifesto: `3624532a395f268297924d00682dcc00b3a70d5defb0ce88e89fd1befb7d06b8`.

