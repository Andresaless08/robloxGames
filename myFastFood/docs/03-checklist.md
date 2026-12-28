# 03. My Fast Food: o que falta fazer

> Atualizado em 28/12/2026. `[x]` pronto, `[ ]` falta.
> 👤 = só você pode fazer ou decidir. 💡 = sugestão minha que você ainda não confirmou.
> Os detalhes e os números de cada item estão em `01-design-do-jogo.md`.

## Onde estamos

| Etapa | O que entrega | Situação |
|---|---|---|
| 1 | Mapa, construção, clientes e garçom | **Pronta** (falta testar em celular de verdade) |
| 2 | Fazer o hambúrguer, do campo ao balcão | **Pronta** (falta testar com 2 jogadores de verdade) |
| 3 | Fama até 1.0, compras, funcionários e salvamento | **Pronta** (falta conferir o salvamento na versão publicada) |
| 4 | Primeiros 10 minutos e amigo ajudando | Não começou |
| 5 | Teste com crianças | Não começou |
| 6 | Fama até 3.0, bicicleta, van, veículos e ranking | Não começou |
| 7 | Fama até 5.0, caminhão e robôs | Não começou |

**Próximo passo:** o dono jogar a versão publicada (já com a etapa 3), sair e voltar, para conferir o salvamento; depois, primeiros 10 minutos e amigo ajudando (etapa 4).

## Para você, agora 👤

- [ ] Jogar a versão de teste no computador: https://www.roblox.com/games/97794129170079
- [ ] Jogar no celular e ver se roda liso e se os botões são bons de apertar
- [ ] Dizer o que achou do visual e do jeito de construir
- [ ] Limitar o jogo a 6 jogadores por servidor, em create.roblox.com
- [x] Projeto enviado para o GitHub (28/12/2026)

## Decisões que faltam 👤

**Da etapa 3** (já no jogo do jeito sugerido; se não gostar, é fácil mudar)
- [ ] A fama nunca diminui? 💡 Está assim
- [ ] Preços da construção: parede $10, janela $15, porta $20, piso $5, balcão $30 💡
- [ ] O funcionário do Gado compra os bezerros sozinho a partir da fama 1.0? 💡 Está assim, com botão de ligar e desligar, e sempre deixa pelo menos $100
- [ ] Toldo, luminárias e letreiro: a lanchonete já começa com eles, mas estão na lista de compras. Tirar do começo ou trocar por outros objetos?

**Antes da etapa 6**
- [ ] Cardápio: só coisas em volta do hambúrguer (batata, refrigerante, milk-shake) ou também pizza, frango e hot dog?
- [ ] Qualidade: o "prato perfeito", que paga mais, entra no jogo? 💡
- [ ] Funcionário escolhe especialidade (Rápido, Forte ou Caprichoso) nos níveis 5 e 10? 💡

**Antes da etapa 7**
- [ ] Ganho parado: a equipe rende 25% com você fora, até 2 h por dia? 💡
- [ ] Estrela Dourada: recomeço opcional depois da fama 5.0, com +25% de ganho? 💡
- [ ] Robôs: de cada 4 paradas, 3 são bateria e 1 é defeito? 💡

## Etapa 1: mapa, construção e clientes

**Mapa**
- [x] Praça com ranking, loja de veículos e Central de Entregas (só o cenário)
- [x] 6 lotes iguais de 120 × 120, com uma estrada para cada um
- [x] Frigorífico atrás de cada lote e montanhas em volta
- [x] Estacionamento na frente, fora da área de construir
- [x] Cerca alta entre os lotes; nenhum veículo passa do estacionamento
- [x] Árvores realistas, nenhuma na área de construir
- [x] Placas em inglês e português
- [x] Dia e noite, só de enfeite: 12 horas em 2 minutos, noite das 8pm às 5am, relógio de hora em hora e lampiões que acendem no escuro (decisão do dono, 28/12/2026)

**Construção**
- [x] Pegar um lote livre e receber a lanchonete e a fazenda do começo
- [x] Colocar paredes, pisos, mesas e aparelhos
- [x] Mover, guardar no inventário e girar
- [x] Telhado que se refaz sozinho e some para quem está dentro
- [x] Aviso quando ninguém consegue chegar em um item
- [x] Dinheiro, preços e limites conferidos pelo servidor
- [x] Só o dono constrói no lote

**Clientes e garçom**
- [x] Clientes chegam pela estrada em grupos de 1 a 4
- [x] Entram, acham uma mesa livre, sentam e pedem; sem mesa, esperam na calçada
- [x] Garçom leva o pedido e limpa a mesa
- [x] Cliente come, paga e vai embora
- [x] Cliente não desiste: com a demora fica triste e depois furioso, de rosto vermelho e soltando fumaça (decisão do dono, 28/12/2026)
- [x] Paciência bem longa até a fama 0.9
- [x] Todos desviam de paredes e móveis
- [x] Testado em 6 plantas diferentes (simulação) e no Studio
- [x] Aviso quando falta mesa ou mesa de montagem

## Etapa 2: fazer o hambúrguer

**Pão**
- [x] Colher trigo; o campo cresce de novo
- [x] Moer o trigo no moinho
- [x] Sovar na mesa de massa
- [x] Assar no forno e guardar no armário de pães

**Carne**
- [x] Colher milho e encher o cocho
- [x] Comprar bezerro, que come e cresce
- [x] Boi vai sozinho ao frigorífico (nada de abate à vista)
- [x] Pegar as caixas de carne, moer e guardar na geladeira
- [x] Fritar

**Servir**
- [x] Montar o hambúrguer e pôr no balcão
- [x] Servir, receber o dinheiro e limpar a mesa (o garçom faz, e o jogador também pode)
- [x] Mostrar o que a pessoa está carregando: nas costas e na tela, até 5 de um tipo
- [x] Seta e frase com o próximo passo, e etiquetas com o estoque em cima das máquinas
- [x] Itens, ícones, gestos e sons do Último Hambúrguer
- [x] Bezerro de graça para quem ficou sem gado, sem carne e sem dinheiro 💡
- [x] 2 restaurantes ao mesmo tempo, sem misturar dinheiro nem estoque (simulação)
- [ ] O mesmo com 2 jogadores de verdade no servidor
- [ ] Ouvir os sons e dizer se algum está alto ou baixo 👤

## Etapa 3: fama até 1.0, compras e salvamento

**Salvar**
- [x] Salvar dinheiro, construção, inventário, fama e níveis
- [x] Sair e voltar mantém tudo, mesmo em outro lote
- [x] Tirar os $5.000 de teste e começar com $60

**Fama**
- [x] Fama sobe de 0.1 em 0.1 com o XP dos clientes: feliz dá inteiro, triste metade, furioso nada; mais fama dá mais XP (a conta já está pronta)
- [x] Mostrar a fama na tela e em cima do restaurante
- [x] Mais fama traz mais clientes

**Compras e melhorias**
- [x] Liberar as mesas pela fama: 3 no começo, 5 na 1.0 e 10 na 2.0, com preço fixo por fase
- [x] Níveis do forno, moedor e fritadeira
- [x] Níveis do trigo, do milho e do gado: poucos campos, que rendem mais
- [x] Os 3 primeiros objetos: lixeira, placa na calçada e caixa registradora

**Funcionários e personagem**
- [x] Contratar os 2 primeiros: um por área (Campo, Gado, Cozinha, Salão)
- [x] Subir o nível deles: mais rápidos e carregando mais
- [x] Strength: carregar mais itens
- [x] Agility: andar mais rápido
- [x] Garçom deixou de ser grátis: sem ele, o jogador serve e limpa, e as dicas ensinam isso
- [x] Funcionários desviam de paredes, param e recalculam quando o dono constrói
- [ ] Conferir o salvamento de verdade, na versão publicada: jogar, sair, voltar (no Studio ele só vale na memória)
- [ ] Ver no jogo quanto tempo leva até a fama 1.0 e ajustar os números

## Etapa 4: primeiros 10 minutos e amigos

- [ ] Ensinar com uma seta por vez: servir, fazer pão, pôr uma mesa, fazer carne, contratar
- [ ] Dizer o que está travando: "Faltam lugares", "A cozinha não dá conta"
- [ ] Convidar amigo para ajudar
- [ ] Amigo trabalha com as skills dele, mas não constrói
- [ ] Amigo ganha um bônus, sem tirar nada do dono 💡
- [ ] Uma criança consegue jogar sozinha no celular

## Etapa 5: teste com crianças

- [ ] Testar com vários jogadores no mesmo servidor
- [ ] Testar com 6 restaurantes cheios em celular fraco
- [ ] Chamar de 5 a 8 crianças para jogar 👤
- [ ] Anotar onde elas travam e corrigir
- [ ] A maioria pede para jogar de novo

## Etapa 6: fama até 3.0

**Delivery**
- [ ] Quadro de pedidos, embalar em pacote de 1 ou caixa de 10, levar ao veículo
- [ ] Bicicleta na fama 2.0 (10 pedidos por viagem)
- [ ] Van na fama 3.0 (40 pedidos por viagem)
- [ ] Veículo vai até a Central de Entregas e volta com o dinheiro
- [ ] Desenhar a bicicleta de entrega e a van

**Veículos do jogador**
- [ ] Comprar carro e bicicleta na loja da praça
- [ ] Dirigir pelas estradas e estacionar na vaga
- [ ] Pedidos urgentes, que o jogador entrega com o próprio veículo 💡

**Ranking**
- [ ] Ranking geral: todo o dinheiro ganho na vida, incluindo o já gasto
- [ ] Ranking da semana, separado por fama 💡

**Mais conteúdo**
- [ ] 3º e 4º funcionários
- [ ] Novidades do cardápio, uma por fama inteira
- [ ] Decoração que aumenta a gorjeta
- [ ] Mais 9 objetos, da máquina de refrigerante ao letreiro luminoso
- [ ] Hora do Movimento: casa cheia por 90 segundos 💡
- [ ] Crítico, desafio da semana e pedido especial 💡

## Etapa 7: fama até 5.0

- [ ] Caminhão na fama 4.0 (150 pedidos por viagem)
- [ ] Últimos níveis das máquinas, dos campos e dos funcionários
- [ ] Os últimos 15 objetos, dos bancos na calçada à estátua do dono

**Burger Factory, a compra enorme ($2,05 milhões)**
- [ ] Segundo caminhão
- [ ] Robô do campo
- [ ] Robô do gado
- [ ] Robô da cozinha
- [ ] Robô do salão e delivery
- [ ] Robô para em um momento sorteado, entre 8 e 13 minutos
- [ ] Carregador, troca de bateria e conserto
- [ ] Baterias melhores, compradas só com dinheiro do jogo 💡
- [ ] Desenhar os 4 robôs, o carregador e as baterias
- [ ] Prêmio final: hambúrguer dourado gigante, título e visual dourado 💡

## Antes de abrir para todo mundo

- [ ] Logo do My Fast Food
- [ ] Revisar todos os textos em inglês e português
- [ ] Repetir os testes em celular de verdade
- [ ] Tornar o jogo público 👤

**Ainda não conversamos sobre isto:** sons e música, imagem de capa e descrição na Roblox, e o que vender por Robux (se for vender algo).
