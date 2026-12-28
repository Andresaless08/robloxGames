# 09. Progressão: chegar ao dia 10 e passar do 17 (planejamento)

Escrito em 24/12/2026. **Nada daqui está no jogo.** É a proposta para o dono decidir.

## O pedido

Chegar ao dia 16–17 está fácil demais, e passar dele é quase impossível. Pode continuar sendo o limite, mas: difícil até o dia 10; do 10 ao 17, são as melhorias que fazem ir mais longe.

## O que o simulador mostra

Testes com 24/12/2026 (campo e pasto completos), dias sobrevividos:

| Mudança testada | Efeito |
|---|---|
| Sem o "disparo" de clientes do dia 16 | quase nada (+0 a +1) |
| Sanduíche a $15 (melhoria de preço no máximo) | +1 |
| Sanduíche a $24 (o dobro) | +1 a +2 |
| Sem disparo e $15 | até +4, só para quem joga muito bem em grupo |
| 30% mais pedidos nos dias 6 a 10 | −1 |
| Contas mais altas no começo, crescendo menos depois | −2 a −3 (precisa de ajuste) |

Conclusão: **a parede não é o dinheiro, é a capacidade de produzir**. No fim, os pedidos crescem 10% ao dia e as contas 15% ao dia, e a equipe não consegue fazer mais sanduíches. Por isso as melhorias permanentes de hoje quase não mudam o dia alcançado.

## Proposta

### 1. Três trechos, com marcos visíveis

| Dias | Sensação | Marco |
|---|---|---|
| 1 a 4 | aprender | |
| 5 a 10 | apertar; a maioria cai aqui | dia 5 e dia 10: festa, estrela no restaurante, Fichas extras |
| 11 a 17 | só passa quem montou um bom restaurante | dia 15: terceira estrela |
| 18 a 20 | placar: quem está no máximo | |

Metas para calibrar (jogando direito, sozinho ou em grupo): jogador novo cai entre o dia 6 e o 9; bom sem melhorias, 11 a 13; bom com melhorias, 16 a 17; máximo, perto de 20.

### 2. Trocar a parede por rampa
Depois do dia 10, pedidos crescendo menos (cerca de 6% em vez de 10%) e contas 8% em vez de 15%; antes do dia 10, subir um pouco. O disparo passa do dia 16 para o 20.

### 3. Melhorias dentro da partida que aumentam a capacidade (principal)
Nos dias 7, 10 e 13, a equipe escolhe **1 de 3 cartas** (vale até o fim da partida):
- Forno e fritadeira duplos (metade do tempo)
- Montagem em dobro
- Bandeja grande: entrega 2 pedidos de uma vez
- Caminhão maior (mais vacas por viagem)
- Clientes pacientes (+30% de paciência)
- Combo da casa (+$4 por sanduíche)
- Fornecedor amigo (contas −20%)

Cada partida fica diferente, e é o padrão dos jogos de "sobreviva o máximo" (escolhas a cada poucos dias).

### 4. Melhorias permanentes que pesam no fim
As atuais ficam. Entram poucas que só valem do dia 10 em diante (exemplo: começar com uma carta extra no dia 10). Teto somado: **+3 a +4 dias**, para o novato ainda conseguir jogar junto e o ranking ter sentido. Robux continua sem comprar dias direto.

### 5. Medir antes de ajustar
Registrar no painel do Roblox (AnalyticsService) o dia em que cada partida acabou e o motivo que mais fez perder. Sem isso, o equilíbrio é chute: o simulador não anda pelo mapa.

## Ordem sugerida
1. Registro do dia de queda (pequeno).
2. Cartas nos dias 7, 10 e 13, com simulador atualizado.
3. Nova curva de pedidos e contas, ajustada com o simulador.
4. Marcos e estrelas.
5. Melhorias permanentes de fim de jogo.

## Para decidir
- As cartas são escolhidas por quem criou a equipe ou por voto?
- O máximo (dia 20) está bom como teto?
- Sozinho e em grupo continuam parando no mesmo ponto? (a proposta mantém)

## Referências
- [Roblox: core loops](https://create.roblox.com/docs/production/game-design/core-loops)
- [Roblox: onboarding](https://create.roblox.com/docs/production/game-design/onboarding)
- [Roblox: retenção](https://create.roblox.com/docs/en-us/production/analytics/retention.md)

## Ideias do dono em 24/12/2026 (ainda em discussão, nada construído)

| Ideia | Proposta |
|---|---|
| Placa no pasto com botão de comprar vaca (como no Vila Feliz) | Fazer. A placa mostra quantas vacas há e quando ficam prontas, para comprar em levas e planejar o dia |
| Pesos (gramas, quilos) | Sem conta de unidade na tela. Cada item com sua capacidade de carregar (farinha leve, milho pesado) |
| Boi com pesos diferentes | O peso vem de quanto comeu (escolha do jogador), não de sorte; mais peso rende mais carne |
| Carne moída | Moedor entre a câmara fria e a fritadeira, moendo tudo de uma vez; o que não fecha um hambúrguer fica guardado |
| Massa de pão | Deixar para depois: é mais uma caminhada sem decisão nova |
| Funcionários por setor | Campo, Gado, Cozinha e Salão; cada um faz o que mais faz falta; dá para contratar vários. As 8 classes dos jogadores ficam como estão |
| Mesas com pratos | Cada refeição deixa um prato, que acumula de um dia para o outro (com teto). Mais pratos, mais tempo para limpar. Cliente escolhe a mais limpa: limpa dá gorjeta maior, suja não aumenta a fama |

Simulador: moedor e massa juntos (cerca de 11% mais trabalho) tiram no máximo 1 a 2 dias, compensável no tempo de cada máquina. Limpeza mais demorada pesa parecido.

Ordem sugerida: 1) placa do pasto; 2) mesas e pratos; 3) setores; 4) carne por peso e moedor. As cartas (acima) continuam sendo o que resolve a parede do dia 17.

### Mais ideias (mesmo dia, em discussão)

| Ideia | Proposta |
|---|---|
| Fazenda e cozinha maiores | Crescer só o necessário (andar é trabalho); refazer a planta uma vez só, já com tudo |
| Moedor ao lado da geladeira | Caixa de carne → moedor → o hambúrguer vai sozinho para a geladeira → fritadeira |
| Refrigerante | Opcional: parte dos clientes pede, entrega-se na mesa, dá dinheiro a mais, não tira fama se não vier; o cliente ocupa a mesa por mais tempo |
| Mais mesas | Hoje são 4, até 8. Passar para 12 com salão maior |
| Mais funcionários | Até 3 por setor, cada um mais caro que o anterior; ninguém pega a mesma tarefa que outro; sem tarefa, procura a próxima. Conferir desempenho no celular |

Ordem sugerida agora: 1) placa do pasto; 2) desenho da planta nova para aprovar e depois construir; 3) mesas e pratos; 4) funcionários por setor; 5) moedor e peso da carne; 6) refrigerante.

## Decisões do dono (24/12/2026, segunda rodada) — valem sobre as tabelas acima; nada construído

- **Pão:** trigo → moinho (continua) → farinha → mesa de massa ao lado do forno: um clique sova e a massa entra sozinha no forno. Forno assa 4 por fornada (5 s) e cresce para 8 e 12.
- **Carne:** ordem na parede: fritadeira / geladeira / moedor. A carne que chega vai para o moedor, que mói sozinho (cerca de 3 s cada, melhorável) e guarda na geladeira. Um clique na fritadeira (cerca de 1 s) pega da geladeira e frita. Fritadeira com 2 espaços, para duas pessoas. Não há etapa de moldar o hambúrguer; a sobra fica para a próxima moagem.
- **Funcionários:** 4 áreas (Campo, Gado, Cozinha, Salão), até 3 em cada, cada um mais caro que o anterior, sem dois na mesma tarefa. Salão atende e limpa. Sem serviço, dão uma andadinha calma por perto.
- **Fila:** duas filas, quem estiver livre atende; só o primeiro de cada fila perde a paciência; fila para o lado da calçada, sem lotar o salão.
- **Boi:** $25; quanto mais tempo comendo, mais carne, acelerando no fim, com mínimo e máximo; vender antes é possível, com prejuízo, só para aperto.
- **Mesas:** até 16, com preço que sobe.
- **Refrigerante:** entra junto (lugar da máquina e trabalho do Salão), opcional, sem tirar fama.
- **Planta:** desenhar só depois de fechar o plano todo.

Proposta de curva do boi (a testar no simulador): 1 min = 1 carne, 2 min = 2, 3 min = 4, 4 min = 7 (máximo). Hoje: $20, 3 min, 5 carnes.
Contas de capacidade (dia de 145 s de trabalho): moedor a 3 s = no máximo 48 carnes por dia; a 2 s, 72; a 1 s, 145.

Em aberto: rendimento do clique da fritadeira (proposto 4 por espaço); o que acontece com quem ainda está na fila ao fechar; cartas dos dias 7, 10 e 13.

### Calibragem (24/12/2026, `node ferramentas/simulador-plano.js`; estimativa, nada no jogo)

- **Moedor:** 3 s → 2 s → 1 s por carne. **Forno:** 4 → 8 → 12 por fornada (decidido pelo dono).
- **Boi:** $25; 1 min = 1 carne, 2 = 2, 3 = 4, 4 = 7 (máximo). Média de 14,9 dias, contra 14,4 com as regras de hoje no mesmo simulador. Vender sempre aos 3 min: 11,9; aos 2 min: 8,9. Milho no ritmo de hoje (1 a cada 90 s).
- **Preço das melhorias:** $80 e $160 em cada máquina, ponto de partida. A $300/$600 quase não compensam.
- **Achado:** com os funcionários de hoje o que limita é o trabalho, não a máquina; as melhorias quase não mudam os dias. Só valem com a equipe por área rendendo cerca do dobro (4 jogadores bons: 17 → 20 ou 21). Sozinho, moedor e forno básicos bastam. Funcionários por área e máquinas têm de ser calibrados juntos.
- Suposições a medir no jogo: menos trabalho para fritar, limpeza maior com os pratos, ciclo do forno de 9 s. Fora da conta: 16 mesas, refrigerante, duas filas e só o primeiro perder a paciência.

### Plano fechado pelo dono (24/12/2026) e números do simulador completo

Aprovado: 4 carnes por clique em cada espaço da fritadeira; quem está na fila ao fechar vai embora e tira fama; montar pão e carne na mesa continua; cartas nos dias 7, 10 e 13. Novo: com os dias, **cada pessoa pede mais hambúrgueres** e fica mais tempo comendo; quem já foi atendido termina de comer nos 15 s de fechamento. Meta: dia 20 para equipe boa, até o 30 para profissional todo evoluído.

`node ferramentas/simulador-final.js` (estimativa; nada no jogo; `--busca=N` procura outros números):

| Quem joga | 1 | 2 | 3 | 4 jogadores |
|---|---|---|---|---|
| Novato | 9 | 11 | 10 | 11 |
| Médio | 12 | 13 | 14 | 13 |
| Bom, meio evoluído | 19 | 17 | 18 | 18 |
| Muito bom, evoluído | 22 | 21 | 22 | 23 |
| Profissional com tudo | 27 | 27 | 28 | 30 |
| Profissional sem evoluir | 18 | 17 | 17 | 18 |

Números usados: pedidos +7% ao dia depois do dia 10 e +10% depois do 20; contas +12% ao dia; pedidos por pessoa 1, 1,5 (dia 8), 2 (14), 2,5 (20), 3 (25); funcionário de área rende cerca do dobro do de hoje, diárias de $35 a $40, 2º +25% e 3º +50%; classe e melhorias juntas até +30% de trabalho e +$3; cada carta +5% de trabalho. Sem os pedidos maiores por pessoa, 2 a 4 dias a menos. Trigo: 5 campos bastam até perto do dia 25; um profissional em 4 usa 7 (deixar lugar para 8).
Fora da conta: caminhada, mesas ocupadas, pratos, refrigerante, paciência só do primeiro da fila.

## Planta revisada pelo dono (24/12/2026)

A referência é a maquete `arte/plantas/maquete/index.html` (as posições estão no código dela). O desenho `arte/plantas/restaurante-novo.png` ficou desatualizado. Nada construído no jogo.

- **Balcão** virado para o salão, ao lado da **porta de entrada**; outra **porta só de saída**. Duas filas começam no balcão e saem pela entrada até a calçada (as janelas de pedido na rua deixaram de existir).
- **Vagas de trabalho ao mesmo tempo:** mesa de massa 2; forno 1; moedor 1 (os dois melhoram); fritadeira 2; montagem 4 (2 de cada lado, mesa na horizontal); armário de pães sem limite, é só entregar.
- **Caminhão da carne** estaciona de ré na porta da cozinha, em vaga própria fora da estrada; o **caminhão do gado** passa livre, dá a volta e para ao lado do curral, junto do pasto.
- **Prédio de um andar só**, com pé-direito alto, janelas grandes e altas e portas altas. Sem andar de cima e sem escada de ferro.
- Sugestão do agente, ainda sem resposta do dono: prédio 10 studs mais comprido (salão), para caber a entrada com as filas e as 16 mesas.

### Terceira rodada (24/12/2026)

Decidido pelo dono:
- Funcionário pode ser contratado **desde o primeiro dia** (hoje só a partir do dia 2).
- A equipe **escolhe quais mesas comprar**, em qualquer ordem.
- Mesa de montagem **de pé, no centro da cozinha** (2 vagas de cada lado).
- **Duas máquinas de refrigerante, as duas compradas**; a segunda no fundo do salão.
- **Mesa suja:** o cliente procura uma limpa; se só houver suja, reclama e senta mesmo assim. Mesa limpa dá fama e gorjeta; mesa suja não dá fama nem gorjeta. (Hoje, no jogo, mesa suja não recebe ninguém: `partida/Salao.luau`.)

Sugestão do agente, sem resposta do dono: campos mais perto (trigo atrás do moinho, milho ao norte do pasto, cocho no lado norte do pasto).

Preços propostos: refrigerante $100 a primeira e $300 a segunda, copo a $5, metade dos clientes pede; mesa $40 e +$10 a cada compra (as 12 somam $1.140).

`node ferramentas/simulador-mapa.js` (`--comparar`, `--refri`, `--dias`, `--busca=N`) conta caminhada, mesas, refrigerante e limpeza. **Os pedidos e contas foram recalibrados nele e valem no lugar dos do `simulador-final.js`.** Dias sobrevividos com 1/2/3/4 jogadores:

| Quem joga | Dias |
|---|---|
| Novato | 11/11/10/10 |
| Médio | 13/15/10/13 |
| Bom, meio evoluído | 14/17/15/16 |
| Muito bom, evoluído | 23/27/22/22 |
| Profissional com tudo | 33/26/28/28 |

- Campos onde estão hoje: média de 16,6 dias, contra 17,8 com eles perto.
- Contratar 4 no dia 1: 17,0; 8 no dia 1: 7,9; 12 no dia 1: 5,5.
- Primeira máquina: cerca de $15 a $45 por dia no começo. Segunda comum: $0 a $2 a mais por dia (falta braço, não copo). Segunda de autoatendimento: as duas juntas dão $50 a $80 na maioria dos casos. As máquinas quase não mudam os dias sobrevividos.
- No simulador ninguém passou de 9 mesas: as 16 ficam como luxo, a não ser que o cliente demore mais comendo.
- Estimado, a medir no jogo: funcionário trabalha de fato 40% do tempo; 15% do tempo do jogador some trocando de área; mesa ocupada 20 s por grupo de 2; tempo de cada gesto. Diferenças de 1 ou 2 dias entre linhas são ruído.

### Refrigerante self-service (24/12/2026) — vale no lugar do que está acima sobre a segunda máquina

Decidido pelo dono: a primeira máquina ($100) é servida pelo garçom. A segunda vira a **melhoria self-service** ($300): todo cliente já paga o copo no pedido e se serve quanto quiser, sem ocupar ninguém da equipe.

Simulador (copo a $5, cliente fica 3 s a mais na mesa): rende $60 a $130 por dia nos dias 3 a 7 e $100 a $290 nos dias 8 a 13, contando jogadores medianos a profissionais. Dias sobrevividos com 1/2/3/4: novato 11/11/10/10; médio 13/15/13/13; bom 14/28/21/16; muito bom 23/28/22/21; profissional 33/28/27/28 (média 19,0, contra 18,1 sem refrigerante).
- Conta simples: clientes do dia x $5. Com 12 clientes paga em 5 dias; com 25, em 2 a 3 dias. Comprada sem caixa no dia 5, o novato sozinho cai no dia 8 em vez do 11.
- **Alerta:** ajuda demais algumas equipes do meio (bom com 2 jogadores: 17 para 28 dias). Recalibrar as contas junto com a construção.
- Sugestão do agente, sem resposta: a placa da melhoria mostrar quanto ela renderia por dia com os clientes de hoje.

### Preço das máquinas e contas (24/12/2026) — números finais desta calibragem

Aprovado pelo dono: sozinho, **$50 + $150**; equipes pelo mesmo critério (pagar-se em uns 3 dias olhando o caixa). Resultado: **$100 + $300 para 2, 3 e 4 jogadores**. A $400 ou mais, várias equipes nunca juntam o dinheiro.
Para compensar, as contas sobem um pouco mais a partir do dia 8, somando por dia: 6% sozinho, 8% com 2, 4% com 3, 0% com 4 (`contasTarde`; no dia 10: +18%, +24%, +12%, 0%). Dias 1 a 7 iguais.

| Quem joga (1/2/3/4 jogadores) | Dias |
|---|---|
| Novato | 12/11/10/10 |
| Médio | 15/14/12/13 |
| Bom, meio evoluído | 19/20/17/16 |
| Muito bom, evoluído | 23/24/22/21 |
| Profissional com tudo | 28/29/27/28 |

Quem completa as duas máquinas recupera o self-service em 2 a 3 dias. Não completam: novato em 2 e em 3, médio em 2 e em 4 (o dinheiro vai para outras coisas ou acaba). Sem refrigerante a média cai de 18,3 para 16,4 dias. Contratar 8 no dia 1: 7,9.

## Partida sem fim (24/12/2026) — decisão do dono; substitui o "todos perdem perto do dia 30"

Como em 99 Noites na Floresta: até o dia 30 cresce e aperta, igual para todos; depois **pedidos e contas param de subir** e a partida só acaba quando a pessoa cansa. Até o dia 30, mesas, campos e gado têm de virar todos úteis. Os funcionários fazem quase tudo, mas a partida ainda depende do jogador.

Números propostos (`node ferramentas/simulador-mapa.js`; estimativa, nada no jogo):
- **Teto no dia 30, igual de 1 a 4 jogadores:** cerca de 180 hambúrgueres por dia (72 clientes, 2,5 cada) e $1.200 de contas por dia.
- **Funcionários:** até 5 no Campo, 5 na Cozinha, 4 no Salão, 3 no Gado (17); nível 5 novo (leva 7, 50% mais rápido, $300).
- **Moedor** com 4º nível (0,7 s, $320): a 1 s ele só dá 145 carnes por dia.
- Cliente fica mais tempo comendo quando pede mais: 14 s o primeiro hambúrguer, 12 s cada um a mais.
- **Só o jogador compra bezerro** (cerca de 26 por dia no teto): é o que faz a partida depender dele.
- No dia 35 o profissional usa as 16 mesas, 7 ou 8 campos de trigo, os 5 de milho e 4 pastos (o 5º sobra).

| Quem joga (1/2/3/4 jogadores) | Dias |
|---|---|
| Novato | 12/11/10/11 |
| Médio | 14/14/10/12 |
| Bom, meio evoluído | 26/26/19/22 |
| Muito bom, evoluído | 30/32/56/sem fim |
| Profissional com tudo | sem fim |
| Profissional sem evoluir | 23/24/20/21 |

Cansaço (profissional que diminui o ritmo no dia 35): largando tudo, perde entre o dia 35 e o 37; trabalhando metade do tempo, chega ao 68/50/74/passa do 100. Contratar 8 no dia 1 continua perdendo entre os dias 6 e 11.
Com 3 e 4 jogadores sobra muito dinheiro depois do dia 20 ($19 mil no dia 35 com 4): falta em que gastar.
A decidir: Fichas por dia param de subir no dia 30 (hoje são 5 + o dia; sem teto, uma partida longa daria Fichas demais); o ranking de dias passa a medir resistência; desempenho no celular com 17 funcionários e 72 clientes por dia. Cada dia dura 145 s: dia 30 = 1h12, dia 100 = 4h.
