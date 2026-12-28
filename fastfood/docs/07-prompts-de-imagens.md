# 07. Prompts de imagens

Textos prontos para colar numa IA que gera imagens (ChatGPT, Gemini ou outra).

## Como usar

1. Abra **uma conversa só** e faça tudo nela, para o estilo não mudar.
2. Cole o **Prompt 0** primeiro. Depois os outros, **um por mensagem**, na ordem.
3. Gere a **mascote (Prompt 1)** até gostar. Ela é a referência: se precisar abrir outra conversa, cole o Prompt 0 e anexe a imagem da mascote.
4. Baixe no maior tamanho, em PNG, e salve em `arte/originais/` com o nome indicado.
5. Avise o Claude. Ele recorta os ícones, tira o fundo, envia ao Roblox e coloca nas telas.

**O fundo rosa forte é de propósito.** Muitas IAs desenham um xadrez falso quando se pede fundo transparente. O rosa liso é fácil de remover depois.

| Prompt | Arquivo | Quando o jogo usa |
|---|---|---|
| 1. Mascote | `mascote.png` | Referência de estilo, tutorial |
| 2. Ícones da partida | `icones-partida.png` | **Já dá para usar** |
| 3. Rostos e sinais | `icones-sinais.png` | **Já dá para usar** |
| 4. Fazenda e loja | `icones-loja.png` | **Já dá para usar** (parte) |
| 5. Progressão | `icones-progressao.png` | Etapa 3 |
| 6. Profissões | `profissoes.png` | Etapa 3 |
| 7. Eventos | `icones-eventos.png` | Etapa 4 |
| 8. Texturas | `textura-toldo.png`, `textura-piso.png`, `textura-madeira.png` | Etapa 5 |
| 9. Emblema do restaurante | `emblema.png` | Etapa 5 |
| 10. Ícone do jogo | `icone-jogo.png` | Etapa 6 |
| 11. Capas | `capa-1.png`, `capa-2.png`, `capa-3.png` | Etapa 6 |

**Comece pelos prompts 1 a 4.** O resto pode esperar a etapa correspondente.

---

## Prompt 0: estilo (cole primeiro)

```
Você vai criar as imagens de um jogo cooperativo para crianças de 10 anos ou mais. Nele, até 4 amigos cuidam de uma hamburgueria, da fazenda até o balcão. Todas as imagens desta conversa precisam parecer feitas pelo mesmo artista.

ESTILO: "fazendinha de brinquedo no fim da tarde". Ilustração 3D de desenho animado, como brinquedo de vinil: formas gordinhas e simples, cantos arredondados, proporções exageradas, superfícies lisas e quase sem textura. Luz quente vinda do alto à esquerda, sombra suave. Nada realista.

CORES:
- Verde-azulado #1F8A84 (cor principal da marca)
- Laranja queijo #F4A63A (destaque)
- Creme #FFF6E5
- Marrom-escuro #3A2A20 (contornos)
- Verde #4CAF50 (coisas boas)
- Coral #E4573D (perigo)
- Verde-grama #8CC665 e dourado trigo #E8C15A (natureza)
Use no máximo 3 cores fortes em cada desenho.

REGRAS PARA TODAS AS IMAGENS:
- Nenhum texto, letra, número, assinatura ou marca-d'água.
- Tudo original. Não imite logo, mascote, arcos, embalagem ou combinação de cores de nenhuma rede de fast-food. Evite vermelho junto com amarelo.
- Não use personagens ou logos de outros jogos.
- Sem sangue, armas, álcool ou cigarro. Os animais estão sempre felizes e saudáveis.

REGRAS PARA FOLHAS DE ÍCONES (quando eu pedir uma "folha"):
- Imagem quadrada, 2048 x 2048 ou o maior tamanho possível.
- Grade invisível de 3 colunas por 3 linhas, um desenho no centro de cada espaço, todos do mesmo tamanho visual.
- Bastante espaço vazio entre os desenhos. Nenhum encosta no outro nem na borda.
- Fundo totalmente liso na cor magenta #FF00FF, sem degradê, sombra no chão, linhas de grade ou molduras. Não use magenta dentro dos desenhos.
- Contorno marrom-escuro uniforme e grosso em volta de cada desenho.
- Cada desenho precisa ser reconhecido mesmo com 48 pixels, na tela de um celular.

Entendeu? Responda só "ok" e espere meu próximo pedido. Não gere imagem ainda.
```

## Prompt 1: mascote

```
Crie a mascote do jogo: Dona Mimosa, uma vaca cozinheira simpática e um pouco atrapalhada.

Corpo redondo e baixinho, cabeça grande, em pé sobre duas patas. Pelo creme com manchas marrons arredondadas, focinho rosa-claro, chifres pequenos, orelhas caídas, olhos grandes e expressivos. Usa avental verde-azulado #1F8A84 com um bolso laranja e um chapéu de cozinheiro creme, levemente torto. Sem úbere.

Pose: corpo inteiro, de frente, levemente virada para a direita, uma mão acenando e a outra na cintura, sorriso aberto.

Imagem quadrada, personagem inteira e centralizada, sem cortar chapéu nem patas. Fundo totalmente liso magenta #FF00FF, sem sombra no chão. Contorno marrom-escuro uniforme.
```

## Prompt 2: ícones da partida

```
Crie uma folha de ícones 3 x 3, seguindo as regras de folha e o mesmo estilo da mascote. Nesta ordem, da esquerda para a direita e de cima para baixo:

1. Pão de hambúrguer fechado, com gergelim
2. Disco de carne de hambúrguer, simples e limpo
3. Hambúrguer montado, só pão e carne (sem queijo, alface ou tomate)
4. Cabeça de vaca feliz, de frente, sem chapéu
5. Recibo de pedido em papel creme, com riscos no lugar do texto
6. Moeda laranja-dourada grossa, com um hambúrguer em relevo no lugar de cifrão
7. Estrela gordinha laranja (fama do restaurante)
8. Relógio redondo de parede, verde-azulado, só com os ponteiros
9. Triângulo de aviso coral, com um ponto de exclamação (única exceção à regra de não usar texto)
```

## Prompt 3: rostos e sinais

```
Crie uma folha de ícones 3 x 3, seguindo as regras de folha e o mesmo estilo da mascote. Os três primeiros são rostos redondos simples, do mesmo tamanho, e precisam ser diferentes pela expressão, não só pela cor. Nesta ordem, da esquerda para a direita e de cima para baixo:

1. Rosto verde feliz, sorriso grande
2. Rosto laranja sério, boca reta, sobrancelha levantada
3. Rosto coral bravo, sobrancelhas franzidas, fumacinha saindo pelos lados
4. Coroa laranja-dourada (líder da equipe)
5. Lâmpada acesa (dica)
6. Sinal de "certo" verde, bem grosso
7. Cadeado fechado marrom e laranja
8. Engrenagem verde-azulada (configurações)
9. Cone de festa soltando confete
```

## Prompt 4: fazenda e loja

```
Crie uma folha de ícones 3 x 3, seguindo as regras de folha e o mesmo estilo da mascote. Nesta ordem, da esquerda para a direita e de cima para baixo:

1. Feixe de trigo dourado amarrado
2. Espiga de milho com folhas verdes
3. Pedacinho de pasto com cerca de madeira
4. Bezerro fofo, corpo inteiro, de lado
5. Caminhão de fazenda verde-azulado, com caçamba de madeira
6. Forno de pão de tijolinhos, com brilho quente dentro
7. Caixa de papelão fechada, com o desenho simples de um disco de carne
8. Boné e crachá de funcionário, sem nada escrito
9. Megafone laranja e verde-azulado (propaganda)
```

## Prompt 5: progressão

```
Crie uma folha de ícones 3 x 3, seguindo as regras de folha e o mesmo estilo da mascote. Nesta ordem, da esquerda para a direita e de cima para baixo:

1. Ficha redonda verde-azulada com borda creme e uma cabeça de vaca em relevo (precisa ser bem diferente de uma moeda dourada e não lembrar ficha de cassino)
2. Mochila cheia, laranja
3. Par de botas de fazenda com pequenas asas de vento
4. Luva de trabalho com riscos de movimento (mãos rápidas)
5. Cofrinho em forma de vaca
6. Chapéu de cozinheiro com uma estrela (nível do jogador)
7. Troféu com um hambúrguer no topo
8. Camiseta em um cabide (loja de roupas)
9. Caminhonete antiga verde-azulada com caçamba aberta (formar equipe)
```

## Prompt 6: profissões

```
Crie uma folha com 6 personagens, em 3 colunas por 2 linhas, imagem na horizontal (3:2), no maior tamanho possível. Fundo totalmente liso magenta #FF00FF, sem sombra no chão, com bastante espaço entre eles.

São bonecos de brinquedo humanos, originais, com cabeça grande e corpo pequeno e arredondado. Todos têm a mesma altura e as mesmas proporções e aparecem de corpo inteiro, de frente, sorrindo. Varie tom de pele, cabelo e gênero. Cada um precisa ser reconhecido só pela silhueta. Nesta ordem, da esquerda para a direita e de cima para baixo:

1. Fazendeiro: chapéu de palha, macacão, feixe de trigo no braço
2. Vaqueira: chapéu de vaqueiro, lenço no pescoço, berrante na mão
3. Entregador: boné, mochila enorme, pilha alta de caixas nos braços
4. Atendente: viseira, avental verde-azulado, bandeja com hambúrguer
5. Cozinheira: chapéu de cozinheiro, dólmã creme, espátula
6. Gerente: colete, gravata torta, prancheta
```

## Prompt 7: eventos

```
Crie uma folha de ícones 3 x 3, seguindo as regras de folha e o mesmo estilo da mascote. Nesta ordem, da esquerda para a direita e de cima para baixo:

1. Sol forte sobre terra rachada (seca)
2. Ônibus escolar laranja com crianças acenando (excursão)
3. Vaca resfriada com cachecol e termômetro, fofa, não sofrendo
4. Crítico gastronômico: rosto com bigode enorme e monóculo
5. Barraquinha de comida rival, roxa, com uma bandeirinha
6. Varal de bandeirinhas coloridas de festa
7. Planta pequena coberta de gelo, com floco de neve (geada)
8. Jornal dobrado, com riscos no lugar do texto
9. Saco de dinheiro de pano com uma moeda do jogo (empréstimo)
```

## Prompt 8: texturas (3 pedidos separados)

```
Crie uma textura quadrada que se repete sem emendas em todas as direções, vista totalmente de frente, com iluminação uniforme, sem sombras, objetos ou perspectiva. Estilo de brinquedo, poucos detalhes, cores chapadas. Tema: listras verticais largas de toldo, verde-azulado #1F8A84 e creme #FFF6E5, com largura igual.
```

```
Crie outra textura quadrada que se repete sem emendas, com as mesmas regras da anterior. Tema: piso de lanchonete em xadrez de quadrados grandes, creme #FFF6E5 e laranja bem claro, com cantos levemente arredondados.
```

```
Crie outra textura quadrada que se repete sem emendas, com as mesmas regras da anterior. Tema: tábuas largas horizontais de madeira clara, com poucos veios desenhados de forma simples.
```

## Prompt 9: emblema do restaurante

```
Crie o emblema do restaurante, para a placa da fachada: o rosto da mascote, com o chapéu de cozinheiro, dentro de um círculo verde-azulado #1F8A84 com borda creme. Embaixo, uma faixa laranja vazia, sem nada escrito. Simples e forte, para ser visto de longe. Imagem quadrada, fundo totalmente liso magenta #FF00FF.
```

O nome entra depois pelo próprio jogo, porque ainda é provisório (documento 06) e haverá versão em inglês.

## Prompt 10: ícone do jogo

```
Crie o ícone do jogo, quadrado, 1024 x 1024. A mascote aparece bem de perto, do peito para cima, abraçando um hambúrguer gigante, maior que a cabeça dela, com os olhos arregalados e a boca aberta de empolgação. O hambúrguer tem só pão e carne.

Fundo liso verde-azulado, com um brilho laranja suave atrás dela. Aqui NÃO use fundo magenta. A mascote ocupa quase toda a imagem, mas nada importante fica nos cantos. Muito contraste: precisa chamar atenção mesmo do tamanho de um selo. Sem texto.

Gere 3 versões com expressões e ângulos diferentes.
```

## Prompt 11: capas (3 pedidos separados)

O Roblox exige que as capas mostrem o jogo como ele é. Por isso, peça estas só depois que o mapa tiver a arte final (Etapa 5) e **anexe capturas de tela do jogo**. Se a imagem prometer mais do que existe, use capturas bonitas no lugar.

```
Crie uma capa horizontal 16:9, 1920 x 1080, sem texto e sem fundo magenta. Use as capturas de tela anexadas como referência do cenário: não invente lugares ou objetos que não aparecem nelas.

Cena: 4 amigos, bonecos de brinquedo no estilo dos personagens das profissões, correndo da fazenda para a hamburgueria com pilhas altas e tortas de caixas, rindo. Uma vaca corre junto. Luz de fim de tarde. Não coloque nada importante na parte de baixo da imagem, porque o site cobre essa área.
```

```
Crie outra capa 16:9, 1920 x 1080, com as mesmas regras da anterior.

Cena: balcão da hamburgueria visto por trás dos atendentes. Uma fila enorme de clientes divertidos sai pela porta: estudante, vovó, operário, turista, atleta e crítico de bigode. Alguns estão impacientes. Os 4 amigos se desdobram, com hambúrgueres saindo depressa da cozinha. Caos engraçado, sem fogo nem perigo.
```

```
Crie outra capa 16:9, 1920 x 1080, com as mesmas regras da anterior.

Cena dividida ao meio por uma diagonal. À esquerda, uma barraquinha simples com um cliente e um amigo tranquilo. À direita, o mesmo lugar transformado em um grande restaurante lotado, com os 4 amigos correndo. O contraste entre calma e loucura precisa ser entendido em um segundo.
```

---

## Se a imagem vier errada

| Problema | Cole isto |
|---|---|
| Apareceu texto | `Refaça igual, sem nenhuma letra ou número.` |
| Fundo com degradê ou sombra | `Refaça igual, com o fundo 100% liso na cor #FF00FF, sem sombra.` |
| Ícones encostados ou cortados | `Refaça igual, com os desenhos 20% menores e mais espaço entre eles.` |
| Muito realista ou detalhado | `Refaça mais simples, como brinquedo de vinil, com formas lisas e menos detalhes.` |
| Mudou o estilo | `Use exatamente o estilo, o contorno e as cores da imagem da mascote.` |
| Faltou ou trocou um ícone | `Refaça a folha. São exatamente 9 desenhos, nesta ordem:` e repita a lista |

## Antes de cadastrar

- Olhe cada imagem com calma: mãos estranhas, letras escondidas, algo parecido com marca conhecida.
- Confira se a IA usada permite uso comercial das imagens no seu plano.
- Toda imagem passa pela moderação do Roblox e pode levar um tempo para aparecer.
