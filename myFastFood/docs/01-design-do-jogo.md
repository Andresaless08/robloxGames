# 01. My Fast Food: design do jogo (versão 25)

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
2. O botão **Construir** (ou a tecla B) abre a tela de construir, igual à do Vila Feliz: Paredes, Pisos, Mesas, Cozinha, Fazenda e Extras. O telhado some, a câmera se afasta e o **grid** aparece no chão [Dono].
3. O item segue o mouse: **azul** pode, **vermelho** não pode. Clique coloca; segurar e arrastar faz a parede em linha reta. No celular, um toque mira e **Colocar** confirma.
4. **Mover** muda de lugar de graça. **Guardar** devolve ao inventário; a próxima vez não custa nada. Nada se vende.
5. **Pintar** muda a cor de um móvel já colocado; também dá para escolher a cor antes de colocar. São 18 cores, em duas partes (Principal e Detalhe), como no Vila Feliz [Dono]. É grátis, e o que vai para o inventário volta à cor original [Proposta].
6. Se ninguém consegue chegar a pé em um item, ele ganha um **!** vermelho.

| Regra | Valor |
|---|---|
| Grid | 1 quadrado = 1 personagem (4 × 4 studs) [Dono] |
| Parede, janela e porta | De 1 ou de 2 quadrados: parede dupla, janela dupla e porta dupla [Dono] |
| Mesa com 4 cadeiras | 5 quadrados em cruz: 1 da mesa e 4 das cadeiras [Dono]. Os cantos ficam livres |
| Máquinas | 1 quadrado; a mesa de montagem ocupa 2 |
| Fazenda | Campo e moinho 3 × 3, curral 5 × 5. Giro de 90° |
| Passagem | Basta 1 quadrado livre |
| Portas | Abrem sozinhas quando alguém chega perto [Proposta] |
| Preço de parede, janela, porta | $10, $15, $20; a dupla custa o dobro [Proposta] |
| Piso | $5 [Proposta] |
| Balcão | $30, até 12 [Proposta] |
| Mesas | Preço e limite do simulador, pela fama |
| Máquinas, campos, moinho e currais do começo | Já vêm no lote; por enquanto não há outros para comprar |

O telhado, o letreiro, o toldo e as floreiras se refazem sozinhos conforme as paredes.

**Salvamento:** tudo é salvo a cada minuto, ao sair e quando o servidor fecha: construção, inventário, dinheiro, fama, níveis, equipe, skills, estoque, plantas e gado. Quem volta recebe o restaurante igual em qualquer lote livre; o que estava crescendo termina de crescer enquanto a pessoa está fora. Se a nuvem da Roblox falhar, o jogo espera e tenta de novo, sem deixar começar do zero por cima do salvo.

**Objetos que aumentam a renda** (aba Extras): lixeira (fama 0.3, $60), placa na calçada (0.6, $80) e pote de gorjetas (0.8, $100). Cada um dá +2% enquanto está no restaurante.

## Visual

O visual atual do Last Burguer: tijolo, madeira, luz quente, fazenda com capim e árvores realistas, telas de vidro escuro. Plano completo e origem de cada peça em `docs/02-visual-e-arte.md`.

- Layout bonito desde o começo, com a arte que já existe [Dono].
- O telhado some para quem está dentro.
- **Dia e noite [Dono]:** só enfeite, não muda clientes, plantas nem dinheiro. 12 horas passam em 2 minutos; é noite das 8pm às 5am. O relógio fica ao lado do dinheiro e mostra só a hora cheia ("01:00am"). Todos veem a mesma hora. Lampiões e lâmpadas de fora acendem ao anoitecer.
- **Tela de jogar [Dono]:** a do Último Hambúrguer. Dinheiro, relógio e fama no alto; estoque à esquerda; Construir, Melhorias e Equipe à direita, com um número vermelho quando dá para comprar algo; botão da ação no canto (tecla E). A lista de jogadores do Roblox fica escondida, porque cobriria o menu [Proposta].

## Como se joga

**1 minuto:** colher, cozinhar, entregar, receber.

**1 sessão (20 a 30 min)**
1. O jogo mostra o que está travando: "Faltam lugares" ou "A cozinha não dá conta".
2. O jogador compra e posiciona a solução.
3. Aguenta a **Hora do Movimento**: cerca de 90 s de casa cheia a cada 8 min.
4. Sobe a fama e libera algo novo.

**1 semana:** desafio semanal, ranking da semana e visita do crítico.

### Primeiros 10 minutos (pronto)

Cinco passos, uma seta por vez [Proposta]: servir um cliente ($10), fazer pão ($10), pôr a 2ª mesa ($30), fazer carne ($50) e contratar ($20). Quem já joga há tempo não vê o ensino.

- A linha **"O que está travando"** diz "Faltam lugares" ou "A cozinha não dá conta". Tocar nela abre o lugar certo.
- **Amigo ajudando:** amigos da Roblox no servidor já podem ajudar; o dono desliga, convida outra pessoa ou para a ajuda. Quem ajuda usa a própria força e velocidade, e não constrói, compra nem contrata. O que estiver levando volta para o lugar se sair.
- **Bônus de quem ajuda** [Hipótese]: 15% do preço de um hambúrguer da fama dele por trabalho, até 100 trabalhos por dia. O dinheiro não sai do dono.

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
| Sovar | 1 s, 2 massas por vez; elas vão sozinhas para o forno assim que ele esvazia |
| Assar | 10 s; 2 pães por fornada. O pão tirado vai direto para o armário |
| Colher milho | Igual ao trigo |
| Criar gado | Bezerro de $20; come 2 milhos e cresce em 3 min; com o cocho vazio, para de crescer. 3 por curral; cabem 20 milhos no cocho |
| Frigorífico | 8 s; 1 boi vira 5 carnes. Nada de abate à vista |
| Moer carne | 6 s por carne; vai sozinha para a geladeira |
| Fritar | 8 s; 2 carnes por vez; vão sozinhas para a montagem |
| Montar | 0,8 s; 1 pão e 1 carne; o hambúrguer voa para o balcão mais perto da montagem |
| Carregar | Até 5 de um tipo. O xis na tela joga fora o que está na mão |
| Servir | Um só do grupo vai ao **caixa** e os amigos já sentam [Dono]. No caixa se faz a fila, se entrega o pedido e se recebe. O jogador entrega até contratar um funcionário; depois, só ele atende. A pessoa leva a bandeja para a mesa. Não existe limpar mesa [Dono] |

Quem começa já tem 6 pães, 8 carnes, 1 hambúrguer e 2 bezerros. Guardar um campo ou curral guarda também as plantas e os bois, do jeito que estavam. Uma seta mostra sempre o próximo passo. Se um muro fechar o caminho, o boi chega ao frigorífico do mesmo jeito.

**Para o salão cheio** (10 mesas, 25 hambúrgueres por minuto): 3 canteiros de trigo, 2 de milho e 15 bois. Com 2 currais de 18×18, tudo cabe no lote de 120×120 e sobra espaço (ver o lote 1 da maquete).

**Funcionários [Dono]:** um por máquina, parado de frente para ela: moinho, mesa de massa, forno, moedor, fritadeira, montagem e caixa. **Com ele, só ele usa a máquina.** O que ele faz já vai para a máquina seguinte; o jogador só leva as coisas onde ainda não há ninguém. Outros dois andam pelo lote: o agricultor colhe e leva ao moinho e ao cocho, e o vaqueiro cuida dos bois e leva a carne ao moedor. São 9 ao todo, contratados na ordem que o dono quiser; o preço depende de quantos já tem.

**As máquinas não têm nível [Dono]:** quem evolui é o funcionário. O aparelho ganha peças novas quando ele chega aos níveis 4, 7 e 10. Segundos por unidade:

| Máquina | Sem ninguém | Nível 1 | Nível 4 | Nível 7 | Nível 10 |
|---|---|---|---|---|---|
| Moinho (trigo) | 4 s, tudo junto | 2,3 | 1,3 | 0,6 | 0,4 |
| Mesa de massa | na mão | 2,7 | 1,5 | 0,8 | 0,4 |
| Forno (pão) | 5 | 4,5 | 2,5 | 1,3 | 0,7 |
| Moedor (carne) | 6 | 4,5 | 2,5 | 1,3 | 0,7 |
| Fritadeira (carne) | 4 | 3,6 | 2 | 1 | 0,6 |
| Montagem (hambúrguer) | na mão | 2,7 | 1,5 | 0,8 | 0,4 |
| Caixa (pedido) | na mão | 6 | 3,8 | 2,7 | 2,1 |

**Quanto a equipe rende** (simulação, os 9 contratados e ninguém ajudando): 7 hambúrgueres por minuto no nível 1, 15 no nível 4 e 22 a 30 daí em diante. Com 10 mesas o salão vai até uns 25 por minuto; o resto da procura é do delivery.

**Equilíbrio:** as máquinas do começo são lentas de propósito, para cada contratação valer. Na simulação, uma pessoa sozinha que segue as setas faz uns 130 hambúrgueres em 40 min. Até 28/12/2026 eram 65: a seta só mandava repor quando tudo já tinha acabado, e a fila inteira ficava furiosa.

## Cartão de melhoria [Dono]

Clicar ou tocar numa máquina, no caixa, num campo, num curral ou no frigorífico abre um cartão com **o tempo que gasta agora, o tempo depois, o preço e o botão**. Nas máquinas o botão é **Contratar** e, depois, **Melhorar** o funcionário. Nos campos, currais e frigorífico, melhora o lugar. Com o mouse em cima, o que dá para melhorar ganha um contorno laranja. O tempo é o de cada unidade: o forno de 2 pães em 10 s mostra "5 s" por pão.

## Melhorias das plantações [Dono]

- Quantidade fixa de campos: 3 de trigo e 2 de milho. O que cresce é quanto cada um rende.
- Trigo por campo: 12 → 20 → 45 → 60 → 100. Cada colhida traz 5, até o limite que a pessoa carrega.
- A planta fica maior a cada nível, para a melhoria aparecer [Proposta].
- **Tempo para crescer de novo: 4 min** [Proposta]. Com os 2 min do Last Burguer, o campo de 12 já bastaria por muito tempo.
- Com a van e o caminhão, o 60 passa a ser necessário, e falta mais um nível: **100 por campo** [Proposta].
- Todas as quantidades são definidas no simulador.

## Compra de bezerros

- Até a fama 1.0, o jogador compra na mão, para aprender, mesmo que já tenha o vaqueiro. A seta avisa.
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
- Funcionários têm um nível só, comprado: nas máquinas melhora o tempo; no campo e no gado, carga e velocidade juntas.

## Simulador
Abrir `ferramentas/simulador.html` no navegador. Dá para mudar quantidades, preços, fama, delivery, skills, funcionários e amigos e ver o tempo de jogo, o que falta em cada fase e a ordem das compras. As contas ficam em `ferramentas/simulador-nucleo.js`. **As tabelas de economia abaixo saíram dele.**

## Sistemas

- **Produção:** a cadeia completa do hambúrguer, sem atalho (ver "A cadeia do hambúrguer"). Quem ficar sem gado e sem dinheiro para um bezerro ganha um de graça, para ninguém travar [Proposta].
- **Mesas:** sempre um jogo com 4 cadeiras, no máximo 10 por restaurante. Chegam grupos de 1 a 4 pessoas (média de 2,5), então 10 mesas dão uns 25 clientes sentados. Modelos simples, confortável e luxuoso; o luxo dá mais gorjeta.
- **Cozinha:** mesa de massa, forno, armário de pães, moedor, geladeira, fritadeira e montagem.
- **Decoração:** aumenta a gorjeta até um teto, para ninguém ser obrigado a encher a casa de vasos.
- **Funcionários:** 9, um por máquina, mais o do campo e o do gado. Paga-se uma vez e ficam para sempre. Sobem do nível 1 ao 10 (ver "Funcionários").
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
- A espera conta da fila na calçada até o pedido ser entregue no caixa. Com a fila cheia (2 grupos), ninguém novo chega.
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
| 0.1 | Cadeia do hambúrguer | 3 | 2; o 3º na 0.3 e o 4º na 0.7 | 2 |
| 1.0 | Primeiras melhorias de trigo e curral | 5 | 5; o 6º na 1.5 | 4 |
| **2.0** | **Bicicleta** e as últimas 5 mesas | **10** | 8; o 9º na 2.2 | 6 |
| **3.0** | **Van** | 10 | 9 | 8 |
| **4.0** | **Caminhão** | 10 | 9 | 10 |
| 4.5 a 4.9 | As 5 partes da Burger Factory | 10 | 9 | 10 |
| 5.0 | Estrela Dourada | 10 | 9 | 10 |

**Cardápio e eventos (prontos).** A cada fama inteira entra um item, sempre em volta do hambúrguer, e é o motivo de o cliente pagar mais: refrigerante (1.0), batata (2.0), cheeseburger (3.0), milk-shake (4.0) e duplo dourado (5.0) [Proposta].

| Evento | Quando | O que acontece |
|---|---|---|
| Hora do Movimento | A cada 8 min | 90 s com mais gente, gorjeta e um pouco mais de fama |
| Festa de aniversário | Depois de cada dois movimentos | O jogador aceita ou não, e leva os hambúrgueres à calçada |
| Crítico | Mais ou menos uma vez por hora, desde a fama 1.0 | Atendido feliz, dá um selo e muita fama |
| Desafio da semana | Toda segunda-feira | 3 metas e um prêmio |

Quem vai mal não perde nada, só deixa de ganhar o extra. Os eventos somam no máximo 8% da renda e da fama por hora.

### Delivery
O salão para em 10 mesas. **O delivery é o que continua crescendo.**

| Fama | Veículo | Leva por viagem | Viagem | Pedidos/min | Preço |
|---|---|---|---|---|---|
| 2.0 | Bicicleta | 10 | 2 min | 5 | $3,5 mil |
| 3.0 | Van | 40 | 4 min | 10 | $40 mil |
| 4.0 | Caminhão | 150 | 6 min | 25 | $250 mil |

A ordem, as famas e os 10 da bicicleta são do dono; os outros números são [Hipótese]. Os veículos se somam: com os três, são 40 pedidos por minuto no delivery contra 25 no salão.

**Como funciona (pronto)** [Proposta]
1. Os pedidos aparecem no quadro do delivery, na calçada, desde a fama 2.0. O segundo caminhão vem da Burger Factory.
2. A cozinha produz e o jogador ou a equipe embala.
3. Os pacotes vão para o veículo parado na vaga, ou para a prateleira quando não há veículo.
4. O veículo sai cheio, ou antes, se o jogador mandar. Vai pela estrada até a Central de Entregas, na praça, e volta com o dinheiro.

- Cada entrega vale um cliente feliz, e ninguém desiste.
- O salão tem prioridade: o delivery só leva o que sobra no balcão.
- Com a equipe no nível que a fama permite, a cozinha dá conta do salão e de todos os veículos liberados. Medido na simulação, sobram para o delivery 12 hambúrgueres por minuto na fama 2, 25 na 3 e 47 na 4 (os veículos pedem 5, 15 e 40).

Os outros jogadores veem o caminhão passar: é a forma mais visível de mostrar que você chegou longe.

**Produção maior sem travar**
- Pacote de 1 e **caixa de 10**. Ninguém carrega 150 hambúrgueres um por um.
- Canteiro, curral, frigorífico e máquinas sobem de nível e rendem mais no mesmo espaço. Com os níveis do simulador, a fazenda do lote dá conta dos três veículos.
- A renda cresce sem colocar mais clientes no mapa, o que ajuda o celular.

### A grande compra: Burger Factory
**Pronta.** Da fama 4.5 à 5.0 o restaurante ganha um segundo caminhão e **4 funcionários robôs, que fazem tudo, mas gastam bateria e às vezes estragam** [ideia do Dono; números são Hipótese]. Custa **$2,05 milhões** ao todo.

| Parte | Libera na fama | Preço | O que faz |
|---|---|---|---|
| 1. Segundo caminhão | 4.5 | $250 mil | +25 pedidos por minuto; sai meio vazio até os robôs chegarem |
| 2. Robô do campo | 4.6 | $300 mil | Colhe trigo e milho e abastece o moinho |
| 3. Robô do gado | 4.7 | $400 mil | Compra bezerros, alimenta, manda ao frigorífico e mói a carne |
| 4. Robô da cozinha | 4.8 | $500 mil | Sova, assa, frita e monta; +5 pedidos |
| 5. Robô do salão e delivery | 4.9 | $600 mil | Serve, embala e enche os caminhões; +5 pedidos |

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
- Com todos parados, a produção cai de 107 para cerca de 77 por minuto. Nada se perde: basta resolver.
- A bateria usada recarrega de graça no carregador. O robô nunca precisa ser comprado de novo.
- O amigo também pode resolver.
- Baterias melhores são compradas com dinheiro do jogo e aumentam o intervalo: 12 a 18 min, depois 16 a 24 [Proposta]. **Nunca vendidas por Robux.**

**Por que funciona:** o jogador vira o chefe da fábrica. O trabalho repetido some, mas ele continua necessário. E quem larga o jogo ligado para ganhar parado perde os robôs em até 13 minutos.

**Fora do jogo** os robôs não gastam bateria.

**Prêmio de quem completa:** hambúrguer dourado gigante, que se vê da praça, título em cima do nome, visual dourado para os caminhões e os robôs e um conjunto de móveis de luxo no inventário.

**Regras**
- Nada que o jogador construiu é trocado ou apagado. Os móveis de luxo vão para o inventário.
- O carregador ocupa 2 quadrados do grid, colocado pelo jogador. Os móveis de luxo são 10 mesas e 6 balcões.
- O caminhão que sai meio vazio não atrasa a fama.
- As partes aparecem apagadas no menu desde a fama 4.0, com o preço.
- Na Estrela Dourada, os robôs e o prêmio ficam.

### Estrela Dourada [Proposta]
Recomeço **opcional** depois da fama 5.0.

| Zera | Fica | Ganha |
|---|---|---|
| Dinheiro da carteira, níveis das máquinas, dos funcionários e do delivery | Prédio, móveis, máquinas, funcionários e suas especialidades, skills do personagem, pratos, veículos e total do ranking | +25% de ganho permanente e um visual exclusivo |

### O que mantém o desafio depois de automatizar
- A equipe sozinha cobre cerca de 60% do trabalho perto da fama 1.0 e 90% perto da 3.0 [Hipótese]. Os 4 robôs do fim somam produção, e o jogador passa a cuidar das baterias.
- Hora do Movimento, crítico e pedido especial precisam do jogador.
- O jogador escolhe quem contratar e melhorar primeiro, e em que cada um se especializa.
- Pedidos urgentes do delivery, que o jogador leva no próprio veículo, sozinho ou com amigos.
- As skills do personagem continuam subindo por muito tempo (ver "Skills do personagem").
- Coleções de decoração e datas festivas.

### Funcionários
Um por máquina, com nome e rosto, que evoluem junto com o restaurante [Dono]. Os números abaixo são [Hipótese].

**O que cada nível melhora [Proposta]**

| Melhoria | Como funciona |
|---|---|
| **Velocidade** | Nas máquinas, o tempo da tabela em "A cadeia do hambúrguer". No campo, no gado e no caixa, +20% por nível: no nível 10, 2,8 vezes mais rápido |
| **Quantidade** | Campo e gado: carrega 3 itens no nível 1 e 20 no nível 10 |
| **Especialidade** | Nos níveis 5 e 10, o jogador escolhe uma: **Rápido**, **Forte** (leva mais) ou **Caprichoso** (qualidade) |

**Qualidade:** um funcionário Caprichoso às vezes entrega um **prato perfeito**, que paga mais e deixa o cliente feliz. É uma escolha, não mais uma barra para encher. O jogador que cozinha bem também consegue pratos perfeitos.

O uniforme muda nos níveis 5 e 10, para a melhoria aparecer.

A quantidade de funcionários e o nível máximo dependem da fama (ver a tabela da fama). O resto do trabalho fica para o jogador e os amigos.

6 restaurantes cheios, com 25 clientes e 9 funcionários cada, dão 204 bonecos no servidor. **Ainda não foi testado num celular de verdade.**

### Ganho parado [Proposta]
Parado por mais de 10 min ou fora do jogo, a equipe rende 25% do normal, por no máximo 2 h por dia.

### Ranking na praça
- **Geral:** dinheiro ganho na vida, incluindo o já gasto [Dono].
- **Da semana:** vira segunda-feira, 0h UTC, e é separado por faixa de fama: 0, 1, 2, 3 e 4 ou mais [Proposta].
- Mostra 10 linhas e a sua. Os 3 primeiros do geral ficam no pódio.
- Dinheiro comprado com Robux nunca conta [Proposta].

### Veículos do jogador e pedidos urgentes (prontos)
- **Loja na praça:** bicicleta ($250, fama 0.5) e carro ($1.500, fama 1.5), 5 cores, compra para sempre. O botão Veículos chama e guarda.
- Só o dono dirige; o carro leva 3 passageiros. Nenhum veículo passa do estacionamento. Caído, virado ou largado, volta ao dono.
- **Pedidos urgentes:** a partir do primeiro veículo, um a cada 4 minutos: de 2 a 5 hambúrgueres do balcão até uma marca na praça ou no estacionamento de outro lote. Paga 2x, com até +50% por rapidez. A pé também dá.
- Sem castigo: se não chega a tempo, os hambúrgueres voltam ao balcão. O amigo pode levar; o dono recebe.

Os números são [Hipótese].

## Economia [Hipótese]

Resultado do simulador com os números iniciais. O simulador joga sem parar e sempre compra o melhor; uma pessoa demora mais.

### Tempo de jogo

A fama é o relógio do jogo: ela marca as fases, e o dinheiro serve para encher o tempo entre uma e outra [Dono].

| Fama | Tempo | Compras | Maior tempo sem comprar | Gasto | Mesas no fim |
|---|---|---|---|---|---|
| 0.1 a 1.0 | 1 h | 9 | 14 min | $1 mil | 3 |
| 1.0 a 2.0 | 1,4 h | 11 | 23 min | $3,3 mil | 5 |
| 2.0 a 3.0 | 1,9 h | 34 | 14 min | $84 mil | 10 |
| 3.0 a 4.0 | 3,2 h | 23 | 28 min | $365 mil | 10 |
| 4.0 a 5.0 | 5 h | 39 | 24 min | $3,6 milhões | 10 |

- Conferido com as regras do jogo: um robô que segue as setas e contrata chega à fama 1.0 em cerca de 1 h 20.
- Total de cerca de **12 h e 30 até a fama 5.0**.
- O número que mais muda a duração é quanto cada 0.1 de fama pede a mais (hoje 13,2%).
- A última parte da Burger Factory é comprada cerca de 10 minutos depois da fama 5.0.
- Não entram: gorjeta, movimento, pedidos especiais, erros.

### Objetos entre as famas
Regra: **nunca passar muito tempo sem novidade**. Meta: no máximo 15 min no começo e cerca de 30 min no fim [Proposta].

São 27 objetos, da lixeira ao hambúrguer gigante no telhado. Cada um aumenta a renda em 2% ou 5% e aparece no restaurante. Sem eles, a maior espera seria de quase 1 h. A lista com fama, preço e bônus é editável no simulador; os nomes são sugestão.

**Prontos.** É um de cada, e só rende enquanto está no restaurante. A aba Enfeites tem mais 16 peças: cada tipo diferente dá +1% de gorjeta, até 8%; repetida é só beleza. Tapete fica embaixo dos móveis e ninguém tropeça nele. A cobertura das vagas e o hambúrguer do telhado têm lugar certo. A cor da arara de uniformes é a cor da roupa da equipe.

### Preços

| Item | Preço |
|---|---|
| Paredes, piso, telhado, decoração, ingredientes, carro e bicicleta do jogador | Fixo por modelo |
| 2ª à 10ª mesa | 2ª e 3ª: 100 cada. 4ª e 5ª (fama 1.0): 300 cada. 6ª à 10ª (fama 2.0): 2 mil cada |
| 1º funcionário de cada ferramenta | $150, sempre igual [Dono, 28/12/2026] |
| 2ª ferramenta igual (moinho, massa, forno, moedor, fritadeira, montagem) | $500, a partir da fama 1.0 💡 |
| Funcionário da 2ª ferramenta | $1.500, com nível próprio [Dono, 28/12/2026] |
| Subir um funcionário do nível 1 ao 10 | 300, 1 mil, 3 mil, 8 mil, 18 mil, 38 mil, 70 mil, 120 mil, 220 mil |
| Trigo por campo (20, 45, 60, 100) | 400, 12 mil, 60 mil, 300 mil |
| Bicicleta, van, caminhão do delivery | 3,5 mil, 40 mil, 250 mil |

- Cada mesa custa de 2 a 4 minutos da renda que o jogador tem quando ela libera.
- A bicicleta ficou mais barata para continuar sendo a novidade da fama 2.0: a $6 mil, com as mesas baratas, só compensaria na 3.0.
- Nos itens que encarecem, vale o total comprado na vida. Guardar no inventário não barateia a próxima.
- O modelo luxuoso de mesa custa um valor fixo a mais.
- O botão mostra o preço e, se a próxima custar mais ou pedir mais fama, avisa.
- Os preços do milho e do gado estão no simulador. As máquinas não se compram nem se melhoram: melhora quem trabalha nelas.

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

**Entra:** mapa em círculo com 6 lotes, construção, hambúrguer, trigo, gado, frigorífico, moinho, massa, forno, moedor, fritadeira, montagem, 3 mesas de 4 cadeiras, um funcionário por máquina, salvamento, amigo ajudando.

**Fica para depois:** Estrela Dourada, especialidade dos funcionários, prato perfeito, Robux e ganho parado.

| Etapa | Entrega | Pronto quando |
|---|---|---|
| 1 | Mapa com a arte final (**pronto**), construção em lotes girados (**pronta**), clientes e caixa (**prontos**) | Funciona em 5 plantas diferentes e avisa quando algo ficou inacessível |
| 2 | Cadeia do hambúrguer em cada lote | 2 restaurantes ao mesmo tempo, sem misturar dinheiro nem estoque |
| 3 | Fama até 1.0, compras dessa fase, funcionários e salvamento (**prontos**; falta conferir o salvamento na versão publicada) | Sair e voltar mantém tudo |
| 4 | Primeiros 10 minutos, amigo ajudando (**prontos**; falta a criança) | Uma criança entende sozinha, no celular |
| 5 | Teste com 5 a 8 crianças | A maioria pede para jogar de novo |
| 6 | Fama até 3.0, delivery, veículos, eventos e ranking na praça (**prontos**) | |
| 7 | Fama até 5.0, caminhão e Burger Factory (**prontos**) | |

A lista de textos em inglês e português entra desde a etapa 1.
