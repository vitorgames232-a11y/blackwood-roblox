# Loop de jogo e regras

## Loop principal

1. O jogador entra no menu.
2. Escolhe e equipa uma arma no Arsenal.
3. Seleciona Jogar e entra na arena em primeira pessoa.
4. A onda inicia e os infectados aparecem ao redor das áreas de combate.
5. Dano, abates, assistência e suporte geram contribuição.
6. Ao concluir a onda, jogadores elegíveis recebem créditos.
7. O grupo compra armas, melhorias, encantamentos, suprimentos e relíquias.
8. A dificuldade cresce e, a cada 15 ondas, o cemitério recebe o Rei Zumbi.
9. O ciclo continua sem limite fixo.

## Regras cooperativas

- Suporte máximo planejado e balanceado: oito jogadores.
- Jogador caído permanece com 1 de vida, baixa mobilidade e sem salto.
- Um aliado precisa usar um kit médico e manter a interação por 2,6 segundos.
- Distância máxima da interação: 9 studs.
- Janela de reanimação: 20 segundos.
- O revivido retorna com 45% da vida máxima, no mínimo 45 de vida.
- Se a janela terminar, o jogador morre e aguarda retorno conforme o fluxo da onda.
- Reviver conta como contribuição de suporte.

## Vida e mobilidade

- Vida base: 100.
- Cada nível de Vitalidade adiciona 25 de vida.
- Vitalidade também reduz dano em 8% por nível, limitado a 16% no fluxo atual.
- Velocidade base restaurada após reanimação: 16.
- Cada nível de Velocidade adiciona 1,5.
- Corrida usa Left Shift ou Right Shift no computador e botão dedicado no touch.

## Contratos de cenário

O sistema de ondas possui relés/contratos, como gerador, bomba do poço e sinal de rádio. Ao completar, cada membro vivo recebe um bônus calculado por onda, limitado a 180 créditos.

## Ferramenta de teste

No Roblox Studio, apenas quando o usuário é o criador do jogo, o menu mostra um seletor temporário:

- aceita ondas entre 1 e 999;
- inicia diretamente na onda escolhida;
- o valor inicial é 15;
- não é uma função destinada à versão pública.
