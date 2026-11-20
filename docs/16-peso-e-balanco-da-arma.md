# Peso e balanço da arma — 08/11/2026

Referência solicitada: https://pastebin.com/VRqvk46x. O exemplo contém apenas deslocamento do viewmodel por mouse e exige um módulo Spring externo. Sua ideia foi adaptada com implementação própria ao renderizador e à mola já existentes do ACS; não foi instalado um segundo controlador nem dependência.

- Inércia lateral/vertical ao olhar, usando rotação real da câmera (compatível com diferentes entradas).
- Oscilação conjunta de arma e braços, mais visível andando/correndo; resposta a aceleração, parada, salto e aterrissagem.
- Respiração discreta parado. Atenuação forte no ADS e durante recarga/troca. Respeita o ajuste de balanço reduzido.
- Recuo mecânico, tiro, dano e munição do ACS preservados.

Alterados somente BLACKWOOD_FPSFeel e ACS_Framework. Backup anterior: ServerStorage.BLACKWOOD_WeaponWeight_Checkpoint_20261108.

Testes locais: caminhada e corrida no mapa; amplitude vertical medida na MP5 de aproximadamente 0,064 e 0,128 studs, respectivamente. Um ataque de NPC interrompeu o primeiro teste de tiro/ADS; essas partes foram repetidas em plataforma temporária isolada. MP5 30→24 na rajada, recarga 24/90→31/83, troca para USP e tiro 12→11. ADS andando: desvio máximo observado de 1,88 pixels em 1620×841. Sem erro de ACS_Framework/BLACKWOOD_FPSFeel no console consultado. Os erros antigos do mapa permanecem.

Saúde ampliada e plataforma foram somente instrumentos de Play; removidos ao parar. Não houve alteração de mapa, balanceamento permanente ou publicação. Validação desta mudança: PC local com MP5 e USP; não certifica todos os armamentos, celular ou console físico.
