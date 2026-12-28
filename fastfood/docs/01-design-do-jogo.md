# 01. Design do jogo

## Resumo

Até 4 amigos tocam uma hamburgueria inteira, do pasto ao balcão. Cada dia traz mais clientes e contas maiores. A equipe tenta bater seu recorde de dias antes de falir.

**O coração do jogo:** o gado leva 3 minutos para crescer. É preciso investir hoje para o movimento dos próximos dias, sem ficar sem dinheiro para as contas de hoje.

**Três regras de ouro**
1. O jogador sempre sabe *por que* perdeu um cliente.
2. Sempre há algo útil para fazer com as mãos. Menus servem só para comprar e contratar.
3. Crescer rápido demais é tão perigoso quanto crescer devagar.

## Cadeia de produção

```
Milho ──→ Gado ──→ Caminhão ──→ Câmara fria ──→ Fritadeira ─┐
                                                            ├─→ Montagem (no clique) ─→ Balcão ─→ Cliente ─→ $
Trigo ──→ Depósito (farinha) ──→ Forno ──→ Armário de pães ─┘
```

| Passo | O que o jogador faz | Regra |
|---|---|---|
| Trigo | Colhe e leva o fardo ao depósito de trigo | Cada campo dá 20 pães por colheita; o que foi colhido volta a ficar pronto em 2 min. Cada colheita (trigo ou milho) leva 2 s, com o jogador parado |
| Farinha | O depósito mói sozinho; alguém leva a farinha ao forno | 4 s; 1 fardo vira 1 farinha, que vira 1 pão |
| Milho | Colhe e leva ao cocho | Cada campo dá 12 milhos por colheita; o que foi colhido volta em 2 min. 1 milho vale 90 s de crescimento de um bezerro e vira 30 porções no cocho. **Cada pasto tem o seu cocho** |
| Gado | Compra o bezerro e enche o cocho | Pronto em 3 min (o que dá 2 milhos). Cada bezerro tira 1 porção do cocho a cada 3 s, e o cocho vai esvaziando à vista. A placa mostra a porcentagem; sem comida, para de crescer |
| Caminhão de gado | Clica na vaca pronta | Ela vai sozinha até o curral; o caminhão leva até 3 por viagem |
| Frigorífico | Espera o caminhão branco e tira as caixas | 5 carnes por vaca; ele só vai embora depois de vazio |
| Pão | Tira do forno e guarda no armário | Só o pão do armário vira sanduíche |
| Carne | Leva do caminhão (ou da câmara fria, onde pode guardar) à fritadeira | Frita junto tudo o que estiver dentro, em 4 s |
| Montagem | Clica na mesa | Cada clique junta 1 pão + 1 carne frita e o lanche vai para o balcão |
| Salão | Limpa a mesa usada | Limpar leva 1,2 s. Mesa suja não recebe ninguém até ser limpa |
| Balcão | Entrega o pedido ao cliente | O cliente espera até alguém servir (não há mais entrega automática no solo). Paga $12 por sanduíche |

- **Carregar:** cada pessoa leva **5 itens** por viagem, até 8 com as melhorias permanentes (uma para cada tipo de item).
- **Estoque:** a carne dura enquanto a partida durar. Sobram no máximo 20 pães de um dia para o outro.
- Se ninguém alimentar o gado, ele só atrasa. Vacas não morrem de fome, por causa da idade do público e para não punir demais.

## O dia

Dura cerca de 3 minutos.

| Fase | Tempo | O que acontece |
|---|---|---|
| Planejamento (noite) | 40 s (90 s na primeira) | Previsão de hoje **e de 2 dias à frente**, compras, contratações, plantio |
| Aberto (dia) | 90 s | Clientes chegam e a equipe produz, carrega e atende. O último cliente chega a tempo de a paciência dele acabar antes de fechar. Nos últimos 10 s anoitece |
| Fechamento (pré-noite) | 15 s | Não chega cliente; relatório do dia numa janela que se fecha. Dá para trabalhar, comprar e contratar (a diária só é cobrada na manhã, uma vez) |

**O planejamento corre inteiro** (24/12/2026, pedido do dono): não há botão para abrir antes, porque é o tempo de preparar as coisas. Na primeira noite o relógio para em 45 s enquanto alguém ainda está no guia, por no máximo 150 s (`Config.Guia`).

**Abertura** (13/12/2026, pedido do dono): antes da primeira noite, a equipe aparece na porta e o vovô passa o restaurante (cerca de 21 s, no ritmo de leitura de uma criança, com botão Pular). Textos e tempos em `Config.Abertura`.

**Noite para planejar, dia para servir:** amanhece quando o restaurante abre, o sol caminha durante o serviço e anoitece nos últimos 10 s, com lampiões acesos até a próxima abertura.

**Relatório do fechamento:** vendas, contas, salários, lucro, a conta da fama (atendidos, foram embora e caixa negativo) e clientes perdidos **por motivo** (faltou pão, faltou carne, demorou no balcão). Ele termina com uma dica, como "Amanhã chegam 21 pedidos e você só tem carne para 10".

## Clientes

- Cada pedido é de um **grupo**: de 1 a 3 pessoas no começo, até 6 com o restaurante cheio, um sanduíche para cada. Todos os números de "pedidos" deste documento contam **sanduíches**. Só uma pessoa vai ao balcão; as outras esperam na mesa. Atendida, ela leva a bandeja, todos comem por 6 s e vão embora; sem lugar, levam para viagem. Cada mesa recebe um grupo por vez. Quem come sentado deixa **$2 de gorjeta por sanduíche**.
- **Mesas:** começam 4, de 4 lugares; dá para comprar até 8 na loja ($40 cada; as duas últimas ficam na calçada). Depois que alguém come, a mesa fica suja: o botão limpa em 1,2 s, com o gesto do pano. À noite todas amanhecem limpas. Mesa suja não tira fama, só a gorjeta.
- Limite de **5 grupos na fila** ao mesmo tempo (13/12/2026, para não travar); os demais esperam fora e a paciência deles não conta. Os amigos sem mesa esperam ao lado de quem pede. No restaurante aparecem no máximo 30 bonecos (depois disso o grupo vem com menos gente desenhada, mas o pedido não muda).
- A paciência dura 30 s (solo: 38 s), com uma barra de verde a vermelho sobre a cabeça.
- Se a paciência acaba, o cliente vai embora bravo e o pedido inteiro conta como perdido.

## Economia

Valores escolhidos com o simulador. São o ponto de partida dos testes com pessoas, não a palavra final.

### Compras

| Item | Custo | Efeito |
|---|---|---|
| Campo de trigo | $100 | já vem completo: 20 pães a cada 2 min |
| Campo de milho | $100 | já vem completo: 12 milhos a cada 2 min |
| Pasto | $100 | já vem completo, com cocho próprio: 12 vacas |
| Bezerro | $20 | pronto em 3 min, vira 5 carnes |
| Mesa | $40 | +4 lugares no salão (até 8 mesas) |

**Comprar no próprio lugar** (13/12/2026, pedido do dono): campo ou pasto à venda, pasto com vaga (bezerro) e o lugar da próxima mesa têm um botão de **segurar por 1,5 s**. A loja continua valendo.

**Quando comprar:** no planejamento, a compra vale na hora. Com o restaurante aberto (botão "Loja"), **tudo chega na hora, menos o pasto**, que fica pronto no dia seguinte. O campo comprado nasce plantado e leva 2 min para a primeira colheita. O bezerro precisa de vaga no pasto que já existe.

**Crescimento por tempo** (13/12/2026, pedido do dono): trigo, milho e gado não esperam a virada do dia. O relógio deles anda de noite e de dia e para só na abertura e no fim de jogo (`Config.Terrenos.*.segundosParaCrescer`, `Config.Gado`). Como um dia tem 145 s de trabalho (15 de fechamento, 40 de noite, 90 aberto), a vaca fica pronta mais cedo do que antes (cerca de um dia e um terço): por isso o bezerro subiu de $15 para $20, para quem contrata todo mundo no começo continuar perdendo antes.

**Gestos** (13/12/2026, pedido do dono): o boneco do jogador e os funcionários fazem o movimento de cada ação (colher, moer, forno, armário, cocho, carne, fritadeira, montar, balcão, limpar, chamar o caminhão). **Parado até terminar** (13/12/2026, pedido do dono): colher, moer, pôr a farinha no forno, tirar o pão, guardar o pão no armário, colocar para fritar, montar o sanduíche, entregar no balcão, pôr milho no cocho, pegar carne na câmara fria e pegar a carne do caminhão tiram o andar e o pulo até a animação acabar, com barra em cima da cabeça (`Config.Parado`, tempos em `Config.Gestos` e `Config.Colheita`). Limpar a mesa não prende, mas sair andando cancela. **Entrega no balcão** (13/12/2026, pedido do dono): leva 1 s; o cliente estica os braços, puxa a bandeja do balcão e só então vai para a mesa, e a entrega seguinte espera isso acabar (`Config.Clientes.tempoRecebendo`). **Montar** (13/12/2026, pedido do dono): leva 1 s parado e o sanduíche só aparece no fim (`Config.Gestos.montar`); no simulador custa cerca de 1 dia de sobrevivência. Nos outros o gesto é só visual.

**Embarque** (mudou em 13/12/2026, pedido do dono): clicar na vaca pronta chama o caminhão. Ele sai do frigorífico, sobe de ré até o curral, as escolhidas sobem pela rampa e ele volta. Depois de 8 s de preparo, o caminhão do frigorífico encosta ao lado da cozinha e espera levarem a carne. Do clique à carne passam uns 30 s. Os dois caminhões não andam ao mesmo tempo.

**Começo da partida:** um terreno de cada tipo, campos prontos para colher, 2 vacas prontas e 2 pela metade (crescem quando houver milho no cocho).

**Terrenos sem ampliação** (24/12/2026, pedido do dono): cada tipo tem 5 lotes no mapa e a compra já entrega o terreno completo (`Config.Terrenos`). Conta: um campo completo sustenta cerca de 35 sanduíches por dia, e o maior dia antes do limite pede de 43 (solo) a 167 (4 jogadores, dia 17), então 5 campos bastam. O pasto leva 12 vacas, o que cabe de frente para o cocho.

**Despejar milho** (24/12/2026, pedido do dono): segurando o botão do cocho sai 1 milho a cada 0,4 s (um toque põe 1), e soltar ou sair andando para, para dividir a carga entre os cochos. Com pouco milho, **a vaca mais crescida come primeiro**, para alguma ficar pronta em vez de todas pela metade. O agricultor de milho contratado só alimenta as vacas que vão fazer falta para o que resta de hoje e mais 2 dias (`Config.Gado.diasDoAgricultor`).

**Montador** (24/12/2026): o funcionário só monta o que ainda falta entregar no dia, porque o sanduíche não dura.

### Pedidos e contas por dia (solo, com fama 50)

| Dia | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 a 16 | 17+ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Pedidos | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 14 | 16 | +10% ao dia | +26% ao dia |
| Contas ($) | 30 | 30 | 34 | 38 | 47 | 55 | 68 | 81 | 99 | 117 | +15% ao dia | +15% ao dia |

Toda partida acaba um dia, e o objetivo é ir mais longe que da última vez. Depois do **dia 16** os clientes disparam para qualquer equipe (mais 15% ao dia, somados ao crescimento normal): é o limite comum (`Config.Pedidos.limite`).

### Ajuste por equipe

| Jogadores | Pedidos | Contas | Dinheiro inicial |
|---|---|---|---|
| 1 | 70% | 90% | $200 |
| 2 | 120% | 115% | $280 |
| 3 | 150% | 125% | $360 |
| 4 | 170% | 135% | $440 |

**Presente da Mimosa:** se quem criou a equipe pegou o presente no lobby, o caixa começa com $100 a mais (`Config.Presente`, ver documento 02). No simulador isso rende no máximo 1 dia a mais.

- **O aumento entra aos poucos:** 0% nos dias 1 e 2, depois 20%, 40%, 60%, 80% e 100% do dia 7 em diante. Vale também para a redução do solo.
- **Em equipe, o ajuste continua crescendo** depois do dia 6 (mais 6% dele por dia): a equipe começa mais tranquila que o solo e vai ficando mais difícil, até todos pararem perto do mesmo dia (13/12/2026, regra do dono).
- **Solo** tem 25% mais paciência dos clientes. O caixa grátis saiu (13/12/2026): quem serve é uma pessoa ou o Atendente contratado.
- **Se alguém sair,** o ajuste cai na manhã seguinte.

### Fama

Vai de 0 a 100 e começa em 50. É o **único** jeito de perder (13/12/2026, pedido do dono).

- Muda **na hora**, com um "+1" ou "-2" na tela: **+1** por sanduíche atendido e **-2** por sanduíche de cliente que foi embora.
- **Caixa negativo** no fim do dia tira 1 de fama a cada $10 devidos, até 20 por dia. No dia em que o banco oferece o empréstimo ainda não há castigo.
- **Pedidos do dia** = `tabela × ajuste da equipe × (0,5 + fama / 100)`, e nunca menos que 70% do que a equipe vendeu ontem. Todo cliente que aparece conta: não há mais meta e folga.
- **Marketing** traz clientes a mais; os primeiros que forem embora, até essa quantidade, não tiram fama.
- O quadro, a loja e o relatório mostram um número só. A previsão de amanhã e depois pode mudar conforme a fama e o que for vendido hoje.

### Derrota e empréstimo

- **Derrota:** fama em 0, **na hora**: o dia fecha, o relatório aparece por 8 s e a partida acaba. Não há mais falência por dias no vermelho.
- **Empréstimo:** na primeira vez que o caixa fica negativo, o banco oferece $150 e cobra $180 três dias depois. Só uma vez por partida. No jogo a equipe pode recusar.

### O que o simulador mostra

Dias até a fama acabar, conforme quanto do tempo a equipe aproveita (13/12/2026):

| Jogadores | 40% | 55% | 70% | 85% | 100% |
|---|---|---|---|---|---|
| 1, contrata só o necessário (nível 1) | 9 | 11 | 13 | 15 | 16 |
| 2, contrata só o necessário | 12 | 13 | 13 | 15 | 16 |
| 3, contrata só o necessário | 12 | 13 | 15 | 16 | 17 |
| 4, contrata só o necessário | 12 | 14 | 16 | 16 | 17 |
| 1 a 4, os 8 desde o dia 2 | 10 a 12 | 9 a 13 | 9 a 13 | 9 a 15 | 9 a 17 |

Um grupo maior não perde antes de um menor, com uma exceção de um dia (a 85%, a dupla para no 15 e quem joga sozinho no 16). O simulador conta por dias, então o crescimento por tempo entra por aproximação (vaca pronta no dia seguinte; campo com 1,1 colheita por dia). Jogando bem, todos param entre o dia 16 e o 17. **Limite desta simulação:** ela planeja as compras muito bem e não anda pelo mapa, então pessoas reais devem durar menos, principalmente sozinhas. As melhorias permanentes não entram na conta. Só os testes com gente vão confirmar.

## Regras definidas no protótipo (Etapa 1)

Detalhes que este documento não dizia. Todos os números estão no `Config`.

| Regra | Valor |
|---|---|
| Vacas por viagem do caminhão de gado | 3; as outras esperam no curral |
| Preparo no frigorífico | 8 s. Números dos caminhões em `Config.Caminhoes` |
| Forno / fritadeira / montagem | 5 s por fornada / 4 s por leva / um sanduíche por clique (0,4 s entre cliques) |
| Montagem | Vale à noite e de dia. No fim do dia, o que sobrar volta a ser pão e carne frita |
| Botões no mapa | Cada um só aparece quando dá para usar |
| Entrega no balcão | Um cliente por toque: o primeiro da fila que dá para atender por inteiro |
| Caixa grátis do solo | Desligado (`Config.CaixaGratis.jogadores = 0`) |
| Chegada dos clientes | Espalhada pelo dia; o último chega a tempo de esgotar a paciência antes de fechar |
| Paciência | Só começa a contar quando o cliente chega ao lugar na fila |
| Maior pedido | 3 sanduíches; 4 no dia 5, 5 no dia 10, 6 no dia 15 |
| Ordem de compra dos terrenos | Enche os 3 níveis de um lote antes de abrir o próximo |
| Itens nas mãos | Um tipo por vez. No fim do dia vão sozinhos para o destino |

O simulador não mede caminhada: o peso real dos passos só aparece jogando.

## Funcionários

Feitos em 13/12/2026 (pedido do dono). Botão **Equipe**, a partir do dia 2. A diária é paga ao contratar e de novo a cada manhã, **mesmo sem dinheiro**: o caixa fica negativo e **não há demissão** (13/12/2026, pedido do dono): quem é contratado fica até a partida acabar, então quem não faz as contas quebra. Cada um tem uniforme e anda pelo mapa.

**Sem limite de contratação, mas contratar muito cedo faz perder** (13/12/2026, regra do dono para equilibrar o jogo): dá para contratar quantos quiser; a melhor rota é crescer a equipe aos poucos. Conferir sempre no simulador com `--cedo=8` (contrata os 8 no dia 2): tem de durar menos que a rota que contrata só o necessário.

**Níveis** (13/12/2026, pedido do dono): cada função sobe de nível pagando uma vez; vale a partida toda.

| Nível | Leva por viagem | Rapidez | Diária | Custo para subir |
|---|---|---|---|---|
| 1 | 2 | normal | 80% da tabela | (contratação) |
| 2 | 3 | +10% | 100% | $40 |
| 3 | 4 | +20% | 120% | $70 |
| 4 | 5 | +30% | 140% | $100 |

Atendente, limpeza e montador não carregam: para eles o nível só acelera. Números em `Config.Funcionarios.niveis`.

| Funcionário | Diária | Faz sozinho |
|---|---|---|
| Limpeza | $15 | Limpa as mesas |
| Atendente | $35 | Serve os clientes no balcão |
| Agricultor de trigo | $25 | Colhe e leva ao depósito |
| Padeiro | $30 | Farinha no forno, pão no armário |
| Agricultor de milho | $20 | Colhe e enche o cocho (junta até 20 milhos, mesmo sem vaca com fome) |
| Vaqueiro | $35 | Manda a vaca ao caminhão e guarda a carne |
| Chapeiro | $25 | Leva a carne à fritadeira |
| Montador | $30 | Monta os sanduíches |

A tabela mostra o preço cheio do nível 2 (o nível 1 paga 80% disso). A diária começa pela metade e sobe (13/12/2026, pedido do dono, porque os oito davam prejuízo no começo):

| Dia | 2 e 3 | 4 | 5 | 6 | 7 | 8 em diante |
|---|---|---|---|---|---|---|
| Parte da diária | 50% | 60% | 70% | 80% | 90% | 100% |
| Os oito juntos | $110 | $129 | $153 | $172 | $196 | $215 |

Eles são mais lentos que um bom jogador: compram tempo, não substituem a equipe. Números em `Config.Funcionarios`.

## Dificuldade por fase

| Dias | Fase | Novidade |
|---|---|---|
| 1 a 3 | Aprender | Cadeia básica, com tutorial na primeira partida |
| 4 a 6 | Crescer | Funcionários e primeiro evento |
| 7 a 10 | Apertar | Um evento a cada 2 dias |
| 11 em diante | Sobreviver | Evento quase todo dia, contas altas |

## Eventos

São **avisados 1 dia antes** pelo jornal da manhã, para premiar planejamento e não sorte.

| Evento | Efeito | Como se preparar |
|---|---|---|
| Seca | Campos rendem metade | Comprar saco de ração ou guardar pão |
| Excursão escolar | +50% de pedidos no dia | Estoque extra |
| Vaca resfriada | 1 vaca para de crescer até ser cuidada | Remédio de $20 ou cuidado manual |
| Crítico gastronômico | 1 cliente especial: fama +10 ou −10 | Atender primeiro |
| Concorrente na rua | −20% de pedidos por 2 dias | Promoção |
| Festa da cidade | Pedidos maiores, paciência menor | Contratar caixa |
| Geada | Plantio leva o dobro do tempo | Plantar cedo |

## Marketing e dilemas (Etapa 4)

**Marketing**
- **Panfletos ($40):** +15% de pedidos amanhã.
- **Promoção:** preço a $9, +30% de pedidos hoje.
- **Atração no salão ($150):** +20% de paciência para sempre.

**Dilemas leves.** Uma carta de escolha aparece às vezes e a equipe vota em 20 s. Empate: decide o líder.

| Carta | Opção A | Opção B |
|---|---|---|
| Ração barata | Milho rende o dobro hoje | 40% de chance de −10 de fama amanhã |
| Doação para a escola | Entrega 10 sanduíches, +8 de fama | Recusa, nada acontece |
| Funcionário cansado | Dá folga, perde a diária | Continua, trabalha na metade do ritmo |

Eles trazem o espírito do jogo original (o atalho tem um preço) num tom adequado a 10 anos, sem suborno nem política partidária.

## Guia do começo (24/12/2026, pedido do dono)

Aparece no dia 1, com uma frase no alto, a setinha e um risco no chão: milho → cocho → trigo → moinho → farinha → forno → pão → armário → mandar a vaca. Cada passo passa sozinho quando a pessoa faz a ação; dá para pular, e quem terminou ou pulou não vê mais (guardado no perfil). Não para o jogo. A primeira noite passou de 60 para 90 s. Passos em `Config.Guia`.
