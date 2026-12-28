# 01. My Fast Food: design do jogo (versão 20)

> Atualizado em 28/12/2026. Substitui o rascunho 1 (franquias e andares saíram).
> Nome: **My Fast Food** [Dono, 28/12/2026].
> **[Dono]** = você decidiu. **[Proposta]** = recomendação ainda sem o seu ok. **[Hipótese]** = só teste de jogo confirma.

## A ideia

**Construa o restaurante do seu jeito, plante e crie o que vai no prato, e transforme uma portinha com uma mesa no lugar mais famoso da praça, com seus amigos.**

Junta a construção do Vila Feliz com a cadeia de produção e o visual do fastfood.

## O que já está decidido [Dono]

- Tycoon/simulador: plantar, colher, criar gado, cozinhar, servir, melhorar e automatizar com funcionários.
- Construção igual à do Vila Feliz: paredes, objetos e ícones.
- **O hambúrguer é feito igual ao do Last Burguer**, com a cadeia completa: criar gado, frigorífico, moer e fritar; plantar trigo, moer, sovar e assar; montar.
- **Poucos campos, que rendem mais a cada melhoria**, em vez de comprar campos sem fim. Exemplo: 3 campos de trigo, com 12 em cada e 5 por colhida; as melhorias levam a 20, 45 e 60.
- **Personagem e funcionários também melhoram**, principalmente quanto carregam. No personagem, em forma de skills, como Strength e Agility.
- **O amigo ajuda com as próprias skills, mas não constrói nada no lote do dono.**
- **Um andar só.**
- **6 jogadores por servidor**, com lotes do mesmo tamanho.
- **Mapa em círculo:** praça no meio com o ranking e uma estrada para cada lote.
- **Frigorífico no fundo de cada lote**, que já vem no mapa. Montanhas em volta. Nada sofisticado.
- **Gráfico no estilo do fastfood.**
- O restaurante é salvo. Nada se vende: o que se compra fica no inventário.
- Amigos podem visitar e ajudar. Carro e bicicleta são comprados.
- Ranking pelo dinheiro ganho na vida, incluindo o que já foi gasto.
- **Só mesas de 4 cadeiras, com limite de cerca de 10 por restaurante.**
- **Poucos funcionários, que recebem melhorias** para produzir mais e mais rápido. Qualidade ainda em aberto.
- **Fama de 0.1 a 5.0.** Define quanta gente chega, marca as fases do jogo e libera as novidades. Entre uma fama e outra há objetos para comprar.
- **Delivery pela fama:** 2.0 libera a bicicleta (até 10 pedidos), 3.0 a van e 4.0 o caminhão. No fim, a produção é enorme e o salão atende pouca gente.
- **As 10 mesas ficam liberadas na fama 2.0, com preço fixo em cada fase**: a fama segura a compra, e o preço é o que o jogador costuma ter naquela hora.
- Nos outros itens, cada unidade ou melhoria custa mais que a anterior, em ritmos diferentes.
- Jogo feito em inglês, com tradução para português do Brasil.

## Mapa

```
              montanhas e árvores (fundo)

         [frigorífico]        [frigorífico]
            LOTE 1               LOTE 2
                 \               /
                  \             /
 [frig.] LOTE 6 ----  PRAÇA  ---- LOTE 3 [frig.]
                  /   ranking   \
                 /               \
            LOTE 5               LOTE 4
         [frigorífico]        [frigorífico]

              montanhas e árvores (fundo)
```

| Parte | Como é |
|---|---|
| **Praça** | Redonda, com o quadro do ranking no centro, a loja de carros e bicicletas e a **Central de Entregas**. É onde o jogador nasce se ainda não tem lote |
| **Estradas** | Seis, retas, da praça à frente de cada lote. Por elas chegam clientes e visitas |
| **Lote** | O único lugar onde se constrói: salão, cozinha, canteiros e curral. A frente olha para a praça. **Sem árvore nenhuma dentro** [Dono] |
| **Frigorífico** | Fixo, atrás do lote e fora da área de construção. Não ocupa espaço do jogador e não pode ser bloqueado por parede |
| **Estacionamento** | Na frente de cada lote, **fora da área de construir** [Dono]. 5 vagas de carro, vaga do delivery e lugar para bicicletas |
| **Entre os lotes** | Grama, árvores e uma **cerca alta que não dá para pular** [Dono]. Para ir a outro lote, só pela estrada e pela praça; de carro é bem mais rápido |
| **Montanhas** | Anel de fundo, só cenário. Escondem o fim do mapa |

### Medidas para começar [Hipótese]

| Medida | Valor | Resultado |
|---|---|---|
| Lote | 120 × 120 studs, todo ele para construir | O dobro da área de 84 × 84, que o dono achou pequena (28/12/2026). Com tudo comprado, uns 70% ficam livres |
| Centro da praça até a frente do lote | 170 studs | 11 s a pé |
| De um lote a outro, pela praça | 340 studs | 21 s a pé, uns 7 s de carro |
| Espaço entre as frentes de dois lotes vizinhos | cerca de 65 studs | Cabem árvores e o quintal do frigorífico |

O carro ganha tempo de verdade, mas sozinho isso é pouco para justificar a compra. Por isso existem as cercas entre os lotes, e o jogador também pode usar o próprio veículo para fazer **pedidos urgentes** do delivery.

### Caminho da carne
1. O boi pronto vai sozinho até a porteira do fundo do lote.
2. Entra no frigorífico. Nada de abate à vista, como no fastfood.
3. As caixas de carne saem numa doca voltada para o lote.
4. O jogador ou o funcionário leva as caixas para a cozinha.

Com o frigorífico colado no lote, os dois caminhões do fastfood deixam de ser necessários. Se quiser, um caminhão pode ficar parado ali como enfeite.

### Maquete
`maquete.rbxlx` é o mapa em blocos, para andar e aprovar as medidas. É gerado por `ferramentas/montar-maquete.py`: as medidas ficam no começo do arquivo. A vista de cima sai em `arte/plantas/maquete.png`.

- Lote 1: exemplo cheio, com 10 mesas, cozinha, as máquinas da cadeia, 3 canteiros de trigo, 2 de milho, moinho e 2 currais com 16 bois. Lote 2: começo do jogo. Os outros estão vazios.
- **Vaga do delivery** no estacionamento, fora da área de construir, para o caminhão nunca ficar bloqueado [Proposta].
- **Nenhum veículo entra no lote nem passa do estacionamento** [Dono]. Vale para carro, moto e bicicleta; a pessoa entra a pé.

## Construção (pronta em 28/12/2026)

1. O jogador chega na placa do lote livre e aperta **Pegar**. A lanchonete e a fazenda do começo aparecem prontas.
2. O botão **Construir** abre a barra: Paredes, Pisos, Mesas, Cozinha e Fazenda. O telhado some e a câmera se afasta.
3. O item segue o mouse: **verde** pode, **vermelho** não pode. Clique coloca; segurar e arrastar faz a parede em linha reta. No celular, um toque mira e **Colocar** confirma.
4. **Mover** muda de lugar de graça. **Guardar** devolve ao inventário; a próxima vez não custa nada. Nada se vende.
5. Se ninguém consegue chegar a pé em um item, ele ganha um **!** vermelho.

| Regra | Valor |
|---|---|
| Encaixe | Paredes e pisos de 4 em 4 studs; móveis de 1 em 1, giro de 90° |
| Parede, janela, porta | $10, $15, $20 [Proposta] |
| Piso | $5 [Proposta] |
| Balcão | $30, até 12 [Proposta] |
| Mesas | Preço e limite do simulador, pela fama |
| Máquinas, campos, moinho e currais do começo | Já vêm no lote; por enquanto não há outros para comprar |

O telhado, o letreiro, o toldo e as floreiras se refazem sozinhos conforme as paredes.

**Salvamento:** tudo é salvo a cada minuto, ao sair e quando o servidor fecha: construção, inventário, dinheiro, fama, níveis, equipe, skills, estoque, plantas e gado. Quem volta recebe o restaurante igual em qualquer lote livre; o que estava crescendo termina de crescer enquanto a pessoa está fora. Se a nuvem da Roblox falhar, o jogo espera e tenta de novo, sem deixar começar do zero por cima do salvo.

**Objetos que aumentam a renda** (aba Extras): lixeira (fama 0.3, $60), placa na calçada (0.6, $80) e caixa registradora (0.8, $100). Cada um dá +2% enquanto está no restaurante.

## Visual

O visual atual do Last Burguer: tijolo, madeira, luz quente, fazenda com capim e árvores realistas, telas de vidro escuro. Plano completo e origem de cada peça em `docs/02-visual-e-arte.md`.

- Layout bonito desde o começo, com a arte que já existe [Dono].
- O telhado some para quem está dentro.
- **Dia e noite [Dono]:** só enfeite, não muda clientes, plantas nem dinheiro. 12 horas passam em 2 minutos; é noite das 8pm às 5am. O relógio fica ao lado do dinheiro e mostra só a hora cheia ("01:00am"). Todos veem a mesma hora. Lampiões e lâmpadas de fora acendem ao anoitecer.

## Como se joga

**1 minuto:** colher, cozinhar, servir, receber, limpar.

**1 sessão (20 a 30 min)**
1. O jogo mostra o que está travando: "Faltam lugares" ou "A cozinha não dá conta".
2. O jogador compra e posiciona a solução.
3. Aguenta a **Hora do Movimento**: cerca de 90 s de casa cheia a cada 8 min.
4. Sobe a fama e libera algo novo.

**1 semana:** desafio semanal, ranking da semana e visita do crítico.

### Primeiros 10 minutos

| Minuto | O que acontece |
|---|---|
| 0 a 1 | Recebe o lote com a cadeia inteira em tamanho pequeno, 1 mesa, e alguns pães e carnes já prontos |
| 1 a 3 | Monta e serve o primeiro cliente, com uma seta por vez. Depois aprende o pão: trigo, moinho, massa, forno |
| 3 a 5 | Compra e coloca a segunda mesa: aprende a construir |
| 5 a 7 | Aprende a carne: milho, boi, frigorífico, moedor, fritadeira |
| 7 a 10 | Contrata o primeiro funcionário |

## A cadeia do hambúrguer [Dono]

```
Milho → cocho → BOI → frigorífico → caixa de carne → MOEDOR → geladeira → FRITADEIRA ─┐
                                                                                      ├→ MONTAGEM → balcão → cliente
Trigo → MOINHO → farinha → MESA DE MASSA (sovar) → FORNO → armário de pães ───────────┘
```

**Pronta em 28/12/2026.** As regras estão em `Tarefas.luau` e `Cozinha.luau`; os números vêm do simulador. Valores do nível 1:

| Passo | Regra de partida |
|---|---|
| Colher trigo | 12 por canteiro, 5 por colhida (2 s); cada pé volta em 4 min |
| Moer trigo | 4 s, tudo junto; 1 trigo vira 1 farinha, que vira 1 pão |
| Sovar | 1 s, e até 2 massas vão para o forno, que precisa estar vazio |
| Assar | 10 s; 2 pães por fornada. O pão tirado vai direto para o armário |
| Colher milho | Igual ao trigo |
| Criar gado | Bezerro de $20; come 2 milhos e cresce em 3 min; com o cocho vazio, para de crescer. 3 por curral; cabem 20 milhos no cocho |
| Frigorífico | 8 s; 1 boi vira 5 carnes. Nada de abate à vista |
| Moer carne | 6 s por carne; vai sozinha para a geladeira |
| Fritar | 8 s; 2 carnes por vez; vão sozinhas para a montagem |
| Montar | 0,8 s; 1 pão e 1 carne; o hambúrguer voa para o balcão mais perto da montagem |
| Carregar | Até 5 de um tipo. O xis na tela joga fora o que está na mão |
| Servir | O jogador serve e limpa até contratar o garçom, que pega no balcão para várias mesas de uma vez |

Quem começa já tem 6 pães, 8 carnes, 1 hambúrguer e 2 bezerros. Guardar um campo ou curral guarda também as plantas e os bois, do jeito que estavam. Uma seta mostra sempre o próximo passo. Se um muro fechar o caminho, o boi chega ao frigorífico do mesmo jeito.

**Para o salão cheio** (10 mesas, 25 hambúrgueres por minuto): 3 canteiros de trigo, 2 de milho e 15 bois. Com 2 currais de 18×18, tudo cabe no lote de 120×120 e sobra espaço (ver o lote 1 da maquete).

**Funcionários:** Campo cuida de trigo, milho e moinho. Gado cuida do cocho, dos bois e da carne até o moedor. Cozinha sova, assa, frita e monta. Salão serve e limpa. O dono escolhe a área de cada contratação; o preço depende de quantos já tem. Cada nível dá +20% de velocidade (o andar para em 22 studs por segundo) e, de tempos em tempos, mais carga. O que já tem funcionário deixa de aparecer nas dicas.

**Quanto a equipe rende** (simulação, os 4 contratados e ninguém ajudando): 6 hambúrgueres por minuto no nível 1, 13 no nível 4, 21 no nível 6 e 22 no nível 10. Com 10 mesas o salão vai até uns 25 por minuto; o resto da procura é do delivery.

**Equilíbrio:** as máquinas do começo são lentas de propósito, para cada melhoria valer. Na simulação, uma pessoa sozinha faz uns 65 hambúrgueres em 40 min.

## Melhorias das plantações [Dono]

- Quantidade fixa de campos: 3 de trigo e 2 de milho. O que cresce é quanto cada um rende.
- Trigo por campo: 12 → 20 → 45 → 60 → 100. Cada colhida traz 5, até o limite que a pessoa carrega.
- A planta fica maior a cada nível, para a melhoria aparecer [Proposta].
- **Tempo para crescer de novo: 4 min** [Proposta]. Com os 2 min do Last Burguer, o campo de 12 já bastaria por muito tempo.
- Com a van e o caminhão, o 60 passa a ser necessário, e falta mais um nível: **100 por campo** [Proposta].
- Todas as quantidades são definidas no simulador.

## Compra de bezerros

- Até a fama 1.0, o jogador compra na mão, para aprender.
- **A partir da fama 1.0, o funcionário do Gado compra sozinho** e mantém o curral cheio [Proposta]. No fim do jogo são cerca de 6 bezerros por minuto; na mão seria impossível.
- Um botão liga e desliga a compra automática, e ele nunca deixa menos de $100 no caixa. Com carne sobrando no frigorífico, para de comprar.

## Skills do personagem

| Skill | O que faz | Valor de partida [Hipótese] |
|---|---|---|
| **Strength** | Carrega mais itens por viagem | Começa com 5; +1 a cada 4 níveis (17 no nível 50) |
| **Agility** | Anda um pouco mais rápido | +1% por nível (até +49%) |

- Sobem **usando**: carregar dá Strength, andar trabalhando dá Agility [Proposta]. Assim não se compram com Robux nem com dinheiro.
- Hoje: Strength ganha 8 XP por item entregue; Agility, 1 XP por stud andado entre um trabalho e outro, até 60 [Hipótese].
- Nível máximo 50, com curva própria: 300 XP para o primeiro nível e 12% a mais a cada nível.
- As skills são da pessoa. Valem também quando ela ajuda no lote de um amigo.
- Funcionários têm um nível só, comprado, que melhora carga e velocidade juntas.

## Simulador
Abrir `ferramentas/simulador.html` no navegador. Dá para mudar quantidades, preços, fama, delivery, skills, funcionários e amigos e ver o tempo de jogo, o que falta em cada fase e a ordem das compras. As contas ficam em `ferramentas/simulador-nucleo.js`. **As tabelas de economia abaixo saíram dele.**

## Sistemas

- **Produção:** a cadeia completa do hambúrguer, sem atalho (ver "A cadeia do hambúrguer"). Quem ficar sem gado e sem dinheiro para um bezerro ganha um de graça, para ninguém travar [Proposta].
- **Mesas:** sempre um jogo com 4 cadeiras, no máximo 10 por restaurante. Chegam grupos de 1 a 4 pessoas (média de 2,5), então 10 mesas dão uns 25 clientes sentados. Modelos simples, confortável e luxuoso; o luxo dá mais gorjeta.
- **Cozinha:** mesa de massa, forno, armário de pães, moedor, geladeira, fritadeira e montagem, cada um com níveis.
- **Decoração:** aumenta a gorjeta até um teto, para ninguém ser obrigado a encher a casa de vasos.
- **Funcionários:** só 4, um por área: Campo, Gado, Cozinha e Salão. Paga-se uma vez e ficam para sempre. Sobem do nível 1 ao 10 (ver "Funcionários").
- **Caminho bloqueado:** se ninguém alcança uma mesa ou um aparelho, o jogo avisa e aponta onde.
- **Apagar uma peça** devolve ao inventário, nunca em dinheiro.
- **Amigos:** só o dono constrói. O amigo trabalha com a força e a velocidade dele, então um amigo avançado carrega mais e mais rápido [Dono]. O ajudante recebe um bônus do jogo, com teto diário, sem tirar nada do dono, e também ganha XP nas skills dele [Proposta].

## Progressão longa

### Fama, de 0.1 a 5.0
A fama substitui as estrelas compradas: ninguém paga pela próxima fase, conquista.

**Como sobe**
- Sobe de 0.1 em 0.1 com o XP de fama que cada cliente dá. O primeiro 0.1 pede 200 XP (20 clientes felizes), e cada um pede 13,2% a mais que o anterior [Hipótese].
- Quanto maior a fama, mais XP cada cliente dá [Dono]: 10, 12, 15, 20 e 25 com fama 0, 1, 2, 3 e 4 [Hipótese].
- **O cliente não desiste por demora: a espera muda o humor, e o humor muda o XP** [Dono]. Ele sempre paga o preço inteiro [Proposta].

| Fama | Fica triste em | Fica furioso em |
|---|---|---|
| 0.1 a 0.9 | 2 min | 4 min |
| 1.0 a 1.9 | 1 min 15 | 2 min 30 |
| 2.0 a 2.9 | 1 min | 2 min |
| 3.0 a 3.9 | 50 s | 1 min 40 |
| 4.0 a 5.0 | 40 s | 1 min 20 |

- Feliz dá o XP inteiro, triste dá metade e furioso não dá nada [Dono]. O furioso fica com o rosto vermelho e solta fumaça [Dono]. Até a fama 0.9 a paciência é bem longa [Dono]; os tempos são [Hipótese].
- A espera conta da fila na calçada até o hambúrguer chegar. Com a fila cheia (2 grupos), ninguém novo chega.
- Só vai embora sem comer quem está em um restaurante que não tem como servir (sem mesa de montagem ou com o caminho fechado), depois de 20 s.
- **O que foi conquistado não se perde.** Uma criança não pode entrar no jogo e ver o caminhão bloqueado de novo.

**O que muda com a fama**

| O quê | Como |
|---|---|
| Clientes no salão | De 5 por minuto no começo a 25 perto da fama 2.0, que é o que enche as 10 mesas. Depois disso o salão não cresce mais |
| Delivery | Libera bicicleta, van e caminhão |
| Preço do hambúrguer | Cliente paga mais em restaurante famoso [Proposta] |
| Preço das compras | **Não sobe com a fama** [Proposta]. Melhorias já custam mais que a anterior, e as mesas têm preço fixo por fase |
| Aparência | Fachada, letreiro e a nota em cima do restaurante, para todos verem da estrada |

**O que cada fama libera**

| Fama | Libera | Mesas até | Funcionários | Nível máximo deles |
|---|---|---|---|---|
| 0.1 | Cadeia do hambúrguer | 3 | 2 | 2 |
| 1.0 | Primeiras melhorias de trigo, forno, moedor, fritadeira e curral | 5 | 3 | 4 |
| **2.0** | **Bicicleta** e as últimas 5 mesas | **10** | 4 | 6 |
| **3.0** | **Van** | 10 | 4 | 8 |
| **4.0** | **Caminhão** | 10 | 4 | 10 |
| 4.5 a 4.9 | As 5 partes da Burger Factory | 10 | 4 | 10 |
| 5.0 | Estrela Dourada | 10 | 4 | 10 |

Cardápio: uma novidade por fama inteira. Em aberto se fica só em volta do hambúrguer (refrigerante, batata, cheeseburger, duplo, milk-shake) ou se inclui pizza, frango e hot dog.

### Delivery
O salão para em 10 mesas. **O delivery é o que continua crescendo.**

| Fama | Veículo | Leva por viagem | Viagem | Pedidos/min | Preço |
|---|---|---|---|---|---|
| 2.0 | Bicicleta | 10 | 2 min | 5 | $3,5 mil |
| 3.0 | Van | 40 | 4 min | 10 | $40 mil |
| 4.0 | Caminhão | 150 | 6 min | 25 | $250 mil |

A ordem, as famas e os 10 da bicicleta são do dono; os outros números são [Hipótese]. Os veículos se somam: com os três, são 40 pedidos por minuto no delivery contra 25 no salão.

**Como funciona [Proposta]**
1. Os pedidos aparecem no quadro do delivery, ao lado do restaurante.
2. A cozinha produz e o jogador ou a equipe embala.
3. Os pacotes vão para o veículo parado na doca.
4. O veículo sai cheio, ou antes, se o jogador mandar. Vai pela estrada até a Central de Entregas, na praça, e volta com o dinheiro.

Os outros jogadores veem o caminhão passar: é a forma mais visível de mostrar que você chegou longe.

**Produção maior sem travar**
- Pacote de 1 e **caixa de 10**. Ninguém carrega 150 hambúrgueres um por um.
- Canteiro, curral, frigorífico e máquinas sobem de nível e rendem mais no mesmo espaço. Com os níveis do simulador, a fazenda do lote dá conta dos três veículos.
- A renda cresce sem colocar mais clientes no mapa, o que ajuda o celular.

### A grande compra: Burger Factory
Da fama 4.5 à 5.0 o restaurante ganha um segundo caminhão e **4 funcionários robôs, que fazem tudo, mas gastam bateria e às vezes estragam** [ideia do Dono; números são Hipótese]. Custa **$2,05 milhões** ao todo.

| Parte | Libera na fama | Preço | O que faz |
|---|---|---|---|
| 1. Segundo caminhão | 4.5 | $250 mil | +25 pedidos por minuto; sai meio vazio até os robôs chegarem |
| 2. Robô do campo | 4.6 | $300 mil | Colhe trigo e milho e abastece o moinho |
| 3. Robô do gado | 4.7 | $400 mil | Compra bezerros, alimenta, manda ao frigorífico e mói a carne |
| 4. Robô da cozinha | 4.8 | $500 mil | Sova, assa, frita e monta; +5 pedidos |
| 5. Robô do salão e delivery | 4.9 | $600 mil | Serve, limpa, embala e enche os caminhões; +5 pedidos |

Cada robô trabalha como um funcionário de nível 10 e deixa as máquinas 10% melhores. **Os funcionários humanos continuam**: ninguém perde o que comprou.

**Quando o robô para**
- Cada robô para em um momento sorteado, **entre 8 e 13 minutos** de trabalho [Dono]. Depois de resolvido, sorteia de novo.
- De cada 4 paradas, 3 são bateria e 1 é defeito [Proposta].

| | Bateria | Defeito |
|---|---|---|
| Aviso | 1 min antes: fica lento e pisca | Nenhum: solta fumacinha e para |
| Como resolver | Pegar a bateria cheia no carregador e segurar o botão no robô | Brincadeira curta: apertar 3 parafusos |
| Tempo, com a caminhada | uns 12 s | uns 12 s |

- Com 4 robôs, há uma parada a cada 2 min e meio, em média.
- **Nunca param dois ao mesmo tempo:** o sorteio deixa pelo menos 1 min entre uma parada e outra [Proposta].
- Com todos parados, a produção cai de 100 para cerca de 70 por minuto. Nada se perde: basta resolver.
- A bateria usada recarrega de graça no carregador. O robô nunca precisa ser comprado de novo.
- O amigo também pode resolver.
- Baterias melhores são compradas com dinheiro do jogo e aumentam o intervalo: 12 a 18 min, depois 16 a 24 [Proposta]. **Nunca vendidas por Robux.**

**Por que funciona:** o jogador vira o chefe da fábrica. O trabalho repetido some, mas ele continua necessário. E quem larga o jogo ligado para ganhar parado perde os robôs em até 13 minutos.

**Fora do jogo** os robôs não gastam bateria.

**Prêmio de quem completa:** hambúrguer dourado gigante, que se vê da praça, título em cima do nome, visual dourado para os caminhões e os robôs e um conjunto de móveis de luxo no inventário.

**Regras**
- Nada que o jogador construiu é trocado ou apagado. Os móveis de luxo vão para o inventário.
- O carregador ocupa 6×2 studs, colocado pelo jogador.
- O caminhão que sai meio vazio não atrasa a fama.
- As partes aparecem apagadas no menu desde a fama 4.0, com o preço.
- Na Estrela Dourada, os robôs e o prêmio ficam.

### Estrela Dourada [Proposta]
Recomeço **opcional** depois da fama 5.0.

| Zera | Fica | Ganha |
|---|---|---|
| Dinheiro da carteira, níveis das máquinas, dos funcionários e do delivery | Prédio, móveis, máquinas, funcionários e suas especialidades, skills do personagem, pratos, veículos e total do ranking | +25% de ganho permanente e um visual exclusivo |

### O que mantém o desafio depois de automatizar
- A equipe sozinha cobre cerca de 45% do trabalho no começo e 80% perto da fama 4.0. Com os 4 robôs chega a 100%, e o jogador passa a cuidar das baterias [Hipótese].
- Hora do Movimento, crítico e pedido especial precisam do jogador.
- Com poucos funcionários, o jogador escolhe quem melhorar primeiro e em que cada um se especializa.
- Pedidos urgentes do delivery, que o jogador leva no próprio veículo, sozinho ou com amigos.
- As skills do personagem continuam subindo por muito tempo (ver "Skills do personagem").
- Coleções de decoração e datas festivas.

### Funcionários
Poucos, com nome e rosto, que evoluem junto com o restaurante [Dono]. Os números abaixo são [Hipótese].

**O que cada nível melhora [Proposta]**

| Melhoria | Como funciona |
|---|---|
| **Velocidade** | +20% por nível. No nível 10, trabalha 2,8 vezes mais rápido |
| **Quantidade** | Carrega 3 itens no nível 1 e 20 no nível 10 |
| **Especialidade** | Nos níveis 5 e 10, o jogador escolhe uma: **Rápido**, **Forte** (leva mais) ou **Caprichoso** (qualidade) |

**Qualidade:** um funcionário Caprichoso às vezes entrega um **prato perfeito**, que paga mais e deixa o cliente feliz. É uma escolha, não mais uma barra para encher. O jogador que cozinha bem também consegue pratos perfeitos.

O uniforme muda nos níveis 5 e 10, para a melhoria aparecer.

A quantidade de funcionários e o nível máximo dependem da fama (ver a tabela da fama). O resto do trabalho fica para o jogador e os amigos.

Também ajuda o celular: 6 restaurantes cheios, com 25 clientes e 4 funcionários cada, dão 174 bonecos no servidor.

### Ganho parado [Proposta]
Parado por mais de 10 min ou fora do jogo, a equipe rende 25% do normal, por no máximo 2 h por dia.

### Ranking na praça
- **Geral:** dinheiro ganho na vida, incluindo o já gasto [Dono].
- **Da semana:** zera toda semana e é separado por fama, para quem começou agora também aparecer [Proposta].
- Dinheiro comprado com Robux nunca conta [Proposta].

## Economia [Hipótese]

Resultado do simulador com os números iniciais. O simulador joga sem parar e sempre compra o melhor; uma pessoa demora mais.

### Tempo de jogo

A fama é o relógio do jogo: ela marca as fases, e o dinheiro serve para encher o tempo entre uma e outra [Dono].

| Fama | Tempo | Compras | Maior tempo sem comprar | Gasto | Mesas no fim |
|---|---|---|---|---|---|
| 0.1 a 1.0 | 1,1 h | 9 | 17 min | $1,5 mil | 3 |
| 1.0 a 2.0 | 1,5 h | 19 | 20 min | $10 mil | 5 |
| 2.0 a 3.0 | 2,3 h | 28 | 15 min | $99 mil | 9 |
| 3.0 a 4.0 | 3,3 h | 21 | 28 min | $390 mil | 10 |
| 4.0 a 5.0 | 5,3 h | 29 | 33 min | $3,7 milhões | 10 |

- Total de cerca de **13 h e meia até a fama 5.0**.
- O número que mais muda a duração é quanto cada 0.1 de fama pede a mais (hoje 13,2%).
- A última parte da Burger Factory é comprada cerca de 20 minutos depois da fama 5.0.
- Não entram: gorjeta, movimento, pedidos especiais, erros.

### Objetos entre as famas
Regra: **nunca passar muito tempo sem novidade**. Meta: no máximo 15 min no começo e cerca de 30 min no fim [Proposta].

São 27 objetos, da lixeira ao hambúrguer gigante no telhado. Cada um aumenta a renda em 2% ou 5% e aparece no restaurante. Sem eles, a maior espera seria de quase 1 h. A lista com fama, preço e bônus é editável no simulador; os nomes são sugestão.

### Preços

| Item | Preço |
|---|---|
| Paredes, piso, telhado, decoração, ingredientes, carro e bicicleta do jogador | Fixo por modelo |
| 2ª à 10ª mesa | 2ª e 3ª: 100 cada. 4ª e 5ª (fama 1.0): 300 cada. 6ª à 10ª (fama 2.0): 2 mil cada |
| 1º ao 4º funcionário | 150, 600, 2.500, 12 mil |
| Subir um funcionário do nível 1 ao 10 | 150, 330, 730, 1.600, 3.500, 7.700, 17 mil, 37 mil, 82 mil |
| Trigo por campo (20, 45, 60, 100) | 400, 12 mil, 60 mil, 300 mil |
| Bicicleta, van, caminhão do delivery | 3,5 mil, 40 mil, 250 mil |

- Cada mesa custa de 2 a 4 minutos da renda que o jogador tem quando ela libera.
- A bicicleta ficou mais barata para continuar sendo a novidade da fama 2.0: a $6 mil, com as mesas baratas, só compensaria na 3.0.
- Nos itens que encarecem, vale o total comprado na vida. Guardar no inventário não barateia a próxima.
- O modelo luxuoso de mesa custa um valor fixo a mais.
- O botão mostra o preço e, se a próxima custar mais ou pedir mais fama, avisa.
- Os preços das máquinas, do milho e do gado estão no simulador.

## Idioma

- Cada texto tem um código, como `shop.buy_table`, com uma lista em inglês e outra em português. Se faltar tradução, aparece o inglês.
- O servidor manda o código, e cada jogador vê no seu idioma.
- O nome interno de um item é separado do nome na tela, desde o primeiro salvamento.
- Nenhum texto dentro de imagem, exceto o logo.
- Botões com cerca de 40% de folga, porque o português costuma ser mais comprido.

## O que se aproveita e o que é refeito

| Aproveita | Refaz |
|---|---|
| Vila Feliz: construção, telhado, catálogo de móveis, salvamento, veículos | Textos das telas (hoje só em português, dentro do código) |
| Fastfood: visual, regras e tempos da produção, funcionários por área, ranking | A produção: o código só conhece um restaurante por servidor |
| Fastfood: configuração num arquivo só, simuladores de economia | Clientes e funcionários: precisam andar numa planta que o jogador inventou |

**Conferido (28/12/2026):** o código de construção do Vila Feliz só serve para lotes retos. As regras dele foram refeitas aqui, e funcionam nos lotes girados.

## Primeira versão jogável

**Entra:** mapa em círculo com 6 lotes, construção, hambúrguer, trigo, gado, frigorífico, moinho, massa, forno, moedor, fritadeira, montagem, 3 mesas de 4 cadeiras, máquinas com níveis, 2 funcionários, salvamento, amigo ajudando.

**Fica para depois:** delivery, veículos, fama acima de 1.0, Estrela Dourada, ranking, crítico, eventos, Robux e ganho parado.

| Etapa | Entrega | Pronto quando |
|---|---|---|
| 1 | Mapa com a arte final (**pronto**), construção em lotes girados (**pronta**), clientes e um garçom andando (**prontos**) | Funciona em 5 plantas diferentes e avisa quando algo ficou inacessível |
| 2 | Cadeia do hambúrguer em cada lote | 2 restaurantes ao mesmo tempo, sem misturar dinheiro nem estoque |
| 3 | Fama até 1.0, compras dessa fase, funcionários e salvamento (**prontos**; falta conferir o salvamento na versão publicada) | Sair e voltar mantém tudo |
| 4 | Primeiros 10 minutos, amigo ajudando | Uma criança entende sozinha, no celular |
| 5 | Teste com 5 a 8 crianças | A maioria pede para jogar de novo |
| 6 | Fama até 3.0, bicicleta do delivery, veículos e ranking na praça | |
| 7 | Fama até 5.0, van, caminhão e Burger Factory | |

A lista de textos em inglês e português entra desde a etapa 1.
