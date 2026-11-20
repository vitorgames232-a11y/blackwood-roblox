# 15 — Operação FPS Feel: implementação e validação local
Período: 7–8 de novembro de 2026. Place: **105689939073306**. Estado final do Studio: **Edit**. A experiência não foi publicada.

## Resultado deste ciclo
O BLACKWOOD recebeu retícula de hip-fire baseada no muzzle e na dispersão do ACS, apresentação de câmera consolidada, sprint de aproximadamente dez segundos, controles de conforto, grupos de áudio e sinais sonoros contextuais. Foram corrigidos conflitos de câmera, FOV, rodinha e visibilidade do personagem durante interfaces.

Esta é uma entrega implementada e testada localmente, não uma certificação de console físico, celular ou oito jogadores. A direção artística do áudio ainda precisa de escuta comparativa. Animações mecânicas e sons das armas existentes foram reaproveitados; não foi criada uma nova biblioteca completa de animações e vozes.

## Checkpoint e preservação
- Checkpoint no Studio: `ServerStorage.BLACKWOOD_FPSFeel_Checkpoint_20261107_185318`.
- Cópia local: [checkpoints/fps-feel-20261107](../checkpoints/fps-feel-20261107/metadata.json).
- Doze fontes originais, seus caminhos, classes e estados de ativação foram preservados como ModuleScripts inertes. Não executar esses módulos com `require`.
- Quatro configurações originais de Sound foram preservadas; os registros têm nomes repetidos no Studio, mas o arquivo local mantém todos em uma lista.
- O código de **ACS_Server** foi comparado diretamente ao checkpoint e permaneceu idêntico. Dano, autorização de disparos, munição, economia, progressão e dados permanentes não foram reimplementados.
- **BallisticsFX** e **BLACKWOOD_CombatHUD** também permaneceram com a fonte original.
- A geometria do mapa não foi alterada. Plataformas, paredes e criaturas de diagnóstico existiram apenas durante Play e foram removidas ao parar.
- Não houve geração paga, troca de framework ou publicação.

As fontes atuais estão em [src/fps-feel](../src/fps-feel/manifest.json). Esse diretório é uma fotografia dos componentes instalados no Studio; não substitui o export completo do place nem modifica automaticamente o projeto Rojo antigo.

## Auditoria e decisões

| Área | Conflito encontrado | Resultado |
|---|---|---|
| Câmera/FOV | ACS, FPSMovementAnimation e efeitos legados disputavam atualizações | ACS concentra a apresentação em Camera + 60; o controlador antigo de movimento foi desativado |
| FOV | Tweens antigos do ACS impediam chegar ao FOV de sprint | Removidos os seis escritores antigos; uma interpolação aplica a prioridade ADS → corrida → normal |
| Retícula | HUD antigo oculto e configuração CrossHair desativada nas armas | Novo observador visual usa direção nominal e dispersão reais |
| Recuo | Acumulação por frame e conversão angular incorreta na apresentação | Resposta direta da mola existente; recuperação dependente do tempo |
| Troca | Rodinha também acionava a antiga postura/trava de segurança do ACS | Rodinha pertence ao inventário quando BW_WeaponInventoryReady está ativo |
| Interfaces | Braços congelavam no espaço e a cabeça podia aparecer dentro da câmera | Viewmodel suspenso por transparência local; cabeça oculta quando a câmera está em primeira pessoa |
| Passos | Script padrão era reinserido e concorria com o personalizado | Novo proprietário BLACKWOOD_CharacterSounds desativa o duplicado e troca o som por material |
| Áudio | Assets inválidos e ausência de grupos de volume | Reparos pontuais, categorias independentes e biblioteca de efeitos carregáveis |
| Carregamento | Som de ondas dependia de um objeto distante; NPC podia chegar antes do Humanoid | Template em ReplicatedStorage e registro de criaturas tolerante à chegada tardia de partes |
| Compatibilidade | Watermark do ACS chamava ChatMakeSystemMessage indisponível | Crédito preservado com fallback no console, sem abortar os demais eventos |

## Implementação

### A — Mira e câmera
`ReplicatedStorage.BLACKWOOD_FPSFeel` usa a mesma expressão de direção nominal utilizada pelo ACS em CreateBullet, incluindo a compensação de zero existente. A retícula projeta o muzzle e os limites angulares da dispersão em pixels; não movimenta o indicador aleatoriamente. O raycast de profundidade é limitado a 30 Hz e a projeção acompanha cada quadro.

A retícula é pequena, de cor branca envelhecida, desaparece suavemente no ADS e indica estados bloqueados de forma discreta. O espaço visual mínimo das linhas não é uma garantia de precisão. A direção nominal não prevê a queda balística inteira nem garante acerto no ponto exato de um alvo distante.

As seis armas inspecionadas tinham WalkMult igual a zero. Por isso não foi inventada dispersão adicional de caminhada apenas para abrir a mira. Sprint, troca e recarga respeitam os estados reais do ACS.

### B — Movimento
- Caminhada base: **16 studs/s**; sprint base: **26 studs/s**.
- Estamina: 100; consumo durante sprint: **10/s**; recuperação existente: **20/s**.
- Exaustão mantém a regra de recuperação mínima e liberação do comando antes de voltar a correr.
- FOV base **70**, sprint **80**, ADS conforme a arma. A ampliação da corrida pode ser reduzida/desligada.
- Aceleração e desaceleração suaves; oscilação responde à velocidade horizontal, contato com o chão e aterrissagem.
- Botão L3 para alternar corrida e controle de toque próprio. L2 cancela corrida e solicita ADS.
- Opções de balanço de câmera, inclinação/tremores, ampliação de visão e balanço da arma. Preferências são da sessão; não foi adicionado armazenamento permanente.

### C — Gunplay
A apresentação do recuo reaproveita as molas e os valores específicos de cada arma. Foi retirada a duplicação de som/recuo legado para personagens ACS. A recuperação foi ajustada para depender do tempo e a oscilação visual é atenuada durante ADS.

Respostas atrasadas da autorização de tiro são descartadas quando pertencem a outra sessão/arma. O servidor continua autorizando os disparos. O teste local mediu uma resposta de aproximadamente **48 ms**; isso não representa um servidor com latência real. Não foi implantada predição local de disparos.

Recargas, bombeamento/ferrolho, impactos e muzzle flash existentes foram mantidos. Não há uma nova animação publicada nem garantia de sincronismo de todos os marcadores por arma.

### D — Áudio
Categorias: Weapons, Movement, Creatures, Ambient, Interface, Music e Supernatural. Os volumes são ajustáveis em **Configurações → Conforto e áudio**, ou por **F8 / botão Visão**.

Passos usam os materiais existentes, velocidade real, distância espacial e atualização limitada a 20 Hz. A implementação usa loops de passos com mudança de ritmo; **não está sincronizada a marcadores individuais de contato dos pés**.

Respiração aparece com estamina baixa; uma camada discreta de fazenda acompanha a partida. Criaturas usam voz espacial, variação de altura por tipo e prioridade por proximidade/ataque, com limite de seis vozes simultâneas na categoria. A biblioteca vocal ainda é pequena; não equivale a gravações exclusivas para percepção, dano, morte e cada espécie.

Avisos de onda, caçada final, conclusão, loja e magia observam eventos existentes. O som do selo é compartilhado por referência para evitar depender do streaming do cemitério. Reverb/oclusão ambiental completa e camadas exclusivas por região continuam pendentes.

### E — Integração
Loja, configurações, morte, estado derrubado, respawn e cinematográfica são considerados pela apresentação. O inventário recebe bloqueios de interface/cinematográfica. A cinematográfica declara seu estado e respeita intensidade de tremor reduzida.

A arma continua equipada nos dados enquanto o painel de configurações está aberto, mas o viewmodel fica invisível e os comandos de tiro/troca ficam bloqueados. Ao fechar, os valores originais de transparência são restaurados.

## Scripts
Os caminhos completos e os estados Enabled estão em [manifest.json](../src/fps-feel/manifest.json).

| Componente | Mudança |
|---|---|
| BLACKWOOD_FPSFeel | Novo módulo de retícula, câmera, FOV e movimento |
| ACS_Framework | Integração de apresentação; FOV único; proteção de resposta de disparo; rodinha; suspensão visual |
| CreatureHUD | Sprint, estamina, aceleração e entrada L3/toque; dados antigos mantidos |
| FPSMovementAnimation | Desativado, preservado no projeto e checkpoint |
| CODCombatPolish | Evita duplicar apresentação de armas ACS; remove dica V obsoleta |
| FPSFeedback | Estados de interface; evita disputa de câmera; transparência de cabeça coerente |
| BLACKWOOD_WeaponInventoryClient | Bloqueios de configurações e cinematográfica |
| BLACKWOOD_KingBossCinematicClient | Estado explícito e tremor reduzível |
| ACS_EventHandler | Compatibilidade da mensagem de crédito |
| RbxCharacterSounds | Versão antiga desativada e preservada |
| BLACKWOOD_CharacterSounds | Novo controlador de sons de locomoção |
| BLACKWOOD_AudioMixClient | Grupos e limite de vozes |
| BLACKWOOD_ContextAudioClient | Respiração e ambiente discreto |
| BLACKWOOD_CreatureAudioClient | Voz espacial de criaturas, registro tolerante ao streaming |
| BLACKWOOD_CueAudioClient | Sinais de UI/onda/magia |
| BLACKWOOD_FeelSettingsClient | Painel funcional de conforto e volumes |

## Recursos de áudio

| Recurso | Origem | Verificação |
|---|---|---|
| Respiração | [ProSoundEffects — Breath Exhale 20](https://create.roblox.com/store/asset/9113586280) | IsLoaded verdadeiro; 2,229 s |
| Ambiente rural | [ProSoundEffects — Farmland Presence 1](https://create.roblox.com/store/asset/9112777807) | IsLoaded verdadeiro; 36,011 s |
| Criatura | [ProSoundEffects — Creature Vocal Huge Groan Spider Screech 3](https://create.roblox.com/store/asset/9113987787/Creature-Vocal-Huge-Groan-Spider-Screech-3-SFX) | IsLoaded verdadeiro; 3,435 s |
| Selo e avisos sobrenaturais | 5540424854, já usado em BossSealVFX.SealRoot.SealBreakSound | Reutilizado; carregou no cliente |
| Mecânica/UI | MagIn, MagOut, SafetyClick e Click da MP5 existente | Reutilizados e carregados |
| Passos | Biblioteca existente SoundService.Footsteps | Seis materiais testados |

Os três recursos novos foram consultados no Creator Store como gratuitos da ProSoundEffects. Não foram usados reuploads de Call of Duty/PvZ encontrados na busca. As permissões do Creator Store são voltadas ao uso na plataforma; nenhum direito de redistribuição independente de áudio foi presumido. Não foram baixados arquivos de áudio para este repositório.

Os Themes antigos 6671087664, indisponíveis, foram silenciados em dois objetos do cemitério. Não foi colocada uma música nova em seu lugar. Marble 424216234 foi substituído pelo Concrete existente 277067660, inclusive na cópia em quarentena que ainda era pré-carregada. As quatro propriedades anteriores estão no checkpoint.

## Testes realmente executados

Ambiente: Play local no Roblox Studio, um jogador, janela de jogo **1620 × 841** nas capturas. Parte dos testes utilizou plataforma isolada criada apenas durante Play para impedir que ataques interrompessem as medições. Houve também observação de criaturas no mapa real.

| Teste | Resultado observado |
|---|---|
| Retícula hip-fire | Visível e pequena; MP5 0,25° e M870 2° conforme configuração |
| Parede a cinco studs do muzzle | Profundidade nominal registrada em 4,900 studs na face da parede |
| ADS MP5/USP/HK416/HK33/M870/R700 | AimPart centralizado nas seis armas na inspeção de gameplay |
| ADS final MP5 | Ponto projetado (810; 420,5), FOV 60 e hip-reticle oculta |
| ADS USP | Ponto aproximadamente (810; 420,6), FOV 62 e hip-reticle oculta |
| Sprint completo | Exaustão após aproximadamente 10,14 s; retorno à caminhada e recuperação |
| FOV de sprint após correção | Aproximadamente 80; velocidade aproximadamente 26 |
| ADS após sprint | Sprint desativado, FOV 60, retícula hip-fire oculta |
| Controle simulado | L3 correu, L2 mirou, R2 disparou; não é teste em console físico |
| Recarga | 26/90 → 31/85: total preservado, incluindo a regra de munição na câmara já existente |
| M870 | Oito projéteis observados; um cartucho consumido |
| Rodinha, teste final | MP5 → USP; disparo 12 → 11. Volta para MP5; disparo 30 → 29; sem trava indevida |
| Configurações abertas | Bloqueio de disparo/troca; retícula escondida |
| Configurações, teste final | 21/21 partes do viewmodel escondidas e 21/21 restauradas; arma disparou e entrou em ADS depois |
| Cabeça/acessórios em primeira pessoa | Permaneceram ocultos com painel aberto; captura limpa |
| Loja/derrubado/cinematográfica | Guardas de apresentação testadas por alteração temporária de atributos; não é fluxo completo de cada sistema |
| Morte/respawn | Morte real observada no Play; HUD reduzido/retícula oculta e nova entrada funcionaram |
| Passos | Concreto, grama, madeira, metal, terra e mármore: recurso carregado e Playing verdadeiro |
| Vozes de criaturas | Ataques e caminhada de NPCs reais com sons carregados; ensaio com nove modelos limitou concorrência |
| Streaming de criatura | Modelo criado antes do root/Humanoid recebeu voz após chegada tardia dos componentes |
| Avisos | Onda real e sinais de caçada final/conclusão/magia/recusa observados; alguns disparados por ensaio de eventos |
| Console final | Sem erro listado dos novos componentes; erros preexistentes do mapa/serviços permanecem |
| Integridade | Cópias locais comparadas aos scripts do Studio por tamanho e Adler-32; servidor ACS idêntico ao backup |

O ensaio de velocidade inicial de projétil retornou vetor zero antes do avanço da física e foi descartado como inconclusivo. Não foi usado para afirmar precisão de impacto. A coerência nominal foi validada pelo cálculo compartilhado e pela projeção/oclusão; agrupamentos reais por arma/distância ainda precisam de medição.

## Capturas
Estas imagens mostram o teste isolado. O piso de teste não faz parte do mapa salvo.

![Hip-fire e retícula](assets/fps-feel/hipfire-20261108.jpg)

![ADS físico sem segunda retícula](assets/fps-feel/ads-20261108.jpg)

![Configurações sem braços ou cabeça bloqueando a tela](assets/fps-feel/settings-20261108.jpg)

Capturas anteriores apareceram na conversa, mas não foram todas recuperadas como arquivos locais. Não foi produzido vídeo nem um comparativo visual controlado antes/depois de toda a movimentação.

## Pesquisa aplicada
- [Camera / Creator Hub](https://create.roblox.com/docs/workspace/camera) e [referência Camera](https://create.roblox.com/docs/reference/engine/classes/Camera): separação entre câmera, projeção e viewmodel; uso de um proprietário de FOV.
- [Viewmodels — tutorial do autor no DevForum](https://devforum.roblox.com/t/fps-using-viewmodels-the-improved-version-parts-2-out-of-3/1129877): comparação com os AimParts e transformação de câmera já existentes.
- [Fraktality/spr](https://github.com/Fraktality/spr): referência de movimento dependente do tempo. Nenhum código ou dependência desse repositório foi incorporado; as molas do ACS foram reutilizadas.
- [Sound objects](https://create.roblox.com/docs/sound/objects) e [Audio assets](https://create.roblox.com/docs/audio/assets): grupos, origem espacial e seleção de áudio disponível no Creator Store.
- [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack): marcadores são uma opção para sincronizar contato, mas ainda não foram implantados na locomoção desta entrega.
- [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler): referência para o próximo ensaio de desempenho. Não houve captura/análise de MicroProfiler neste ciclo.
- Uma demonstração no YouTube foi localizada, mas o conteúdo de vídeo não foi reproduzido/analisado por uma ferramenta disponível. Não foi tratada como prova técnica.

## Pendências e limites
1. Teste com dois clientes e depois oito, console físico, Android/iOS, diferentes resoluções e taxas de quadros.
2. MicroProfiler com horda e comparação equivalente antes/depois. Não há benchmark de ganho de FPS.
3. Escuta e mixagem artística; áudio de curta/longa distância, reverb/oclusão, novas vozes por espécie/ação e camadas por região.
4. Sincronização dos passos com contato/markers e revisão das recargas específicas de cada arma.
5. Agrupamento de impactos, alinhamento sob movimento e teste com latência artificial. Predição visual de tiro permanece uma proposta.
6. Fluxos completos de compra, cura, reanimação, chefe e proteção do celeiro. A tentativa de abrir a loja pelo prompt não concluiu; nenhum teste de compra real foi certificado. Perfil não carregou porque APIs de DataStore estão desabilitadas no Studio; isso foi observado, mas não prova a causa da falha de abertura.
7. Console existente: scripts da Abandoned House/pia com referências inválidas, WeatherScript de plugin e texturas MossyRock indisponíveis. Esses componentes não foram removidos nem reparados fora do escopo.

O [console final](assets/fps-feel/console-20261108.txt) conserva os avisos observados.

## Reversão
Parar Play, salvar uma cópia do estado atual e usar as fontes/estados de [metadata.json](../checkpoints/fps-feel-20261107/metadata.json) para restaurar os objetos correspondentes. Há um [utilitário de restauração](../checkpoints/fps-feel-20261107/restore-in-studio.luau) preparado para a Command Bar em Edit; ele **não foi executado**.

O utilitário restaura as doze fontes e quatro sons, remove somente os sete componentes novos desta operação e a biblioteca de templates. Revisar antes de usar se houver alterações posteriores. O checkpoint permanece guardado.

Salvar o place com Ctrl+S no Studio; esta operação não publicou uma versão online nem realizou push no GitHub.

