# 03. Visual e interface

## Direção

**"Fazendinha de brinquedo no fim da tarde."** Formas simples e arredondadas, poucas texturas, cores vivas e luz quente. É um estilo que roda bem no celular, fica bonito com peças simples e não depende de modelagem realista.

- **Faça:** proporções exageradas (hambúrguer gigante no telhado, vacas redondas), cantos suaves, uma cor forte por área.
- **Evite:** texturas realistas misturadas com simples, modelos grátis de estilos diferentes lado a lado, mais de 3 cores fortes na mesma tela.

### Cores

| Uso | Cor | Código |
|---|---|---|
| Principal (marca, botões) | Verde-azulado | `#1F8A84` |
| Destaque (ação, dinheiro) | Laranja queijo | `#F4A63A` |
| Fundo de painel | Creme | `#FFF6E5` |
| Texto | Marrom-escuro | `#3A2A20` |
| Bom | Verde | `#4CAF50` |
| Perigo | Coral | `#E4573D` |
| Grama | Verde-claro | `#8CC665` |
| Trigo | Dourado | `#E8C15A` |

A marca usa verde-azulado de propósito, para ficar longe do vermelho com amarelo do McDonald's.

**Acessibilidade:** cor nunca é o único sinal. A barra de paciência também muda de rosto (feliz, sério, bravo).

### Letras
- Títulos e botões: **Fredoka One**. Textos e números: **Nunito** ou **Gotham**. Confirmar na Etapa 3 quais estão disponíveis no Studio.

### Luz
- `Lighting` com tecnologia **Future** se o celular aguentar, senão **ShadowMap**.
- `Atmosphere` leve, `Bloom` fraco, `ColorCorrection` puxando para o quente.
- O sol anda conforme a fase: planejamento à noite, amanhecer quando o restaurante abre, pôr do sol nos últimos segundos do serviço.

## Mapa da partida

> A disposição abaixo foi substituída pela planta do documento 08.

O trajeto forma um **círculo**, para ninguém precisar voltar pelo mesmo caminho. Cada viagem deve levar de 5 a 8 segundos.

```
        ┌────────────── montanhas e árvores (fundo) ──────────────┐
        │   [TRIGO 1-5]                          [MILHO 1-5]      │
        │        │                                    │           │
        │     [FORNO]        (praça central)       [COCHO]        │
        │        │          quadro de previsão        │           │
        │        └──→ [COZINHA] ←── [DOCA] ←── [PASTO 1-5]        │
        │                 │        caminhão                       │
        │             [BALCÃO]                                    │
        │             [SALÃO]                                     │
        └──────────────── rua (entrada dos clientes) ─────────────┘
```

- A área total tem cerca de **200 × 200 studs**. Se parecer vazia no teste, diminua.
- Lotes ainda não comprados aparecem com terra seca e uma placa com o preço.
- O restaurante **cresce por fora** nos dias 5, 10 e 15 (barraquinha, lanchonete, restaurante). É a recompensa mais visível da partida.
- Paredes altas (13 studs) com tijolo por fora, madeira e reboco por dentro e janelas; fachada sobre o balcão. Sem telhado: vigas com luminárias penduradas, e a parede que tapa a câmera fica transparente só para quem está olhando.

## Itens e personagens
- O que a pessoa carrega fica **empilhado nas costas ou nos braços**, bem visível. Uma pilha de 8 caixas é engraçada e mostra a melhoria para os amigos.
- **Clientes:** avatares de amigos dos jogadores (sem nome na tela, e quem está jogando não aparece). Se não der para carregar, usam as silhuetas de blocos (estudante, vovó, operário, turista, atleta, crítico de bigode). Liga e desliga em `Config.Clientes.aparenciaAmigos`.
- **Mascote original:** uma vaca de avental e chapéu de cozinheiro, que dá as dicas do tutorial. O nome está em aberto.

## Interface

A prioridade é o **celular na horizontal**: botões de no mínimo 44 px, nada atrás do joystick nem do botão de pular, e tudo com `UIScale`.

### Durante a partida

```
┌──────────────────────────────────────────────────────────────┐
│ DIA 5  ☀ 1:12         $ 214              ★ FAMA ▓▓▓▓▓▓░░ 72 │
│                                                              │
│ [Estoque]                                         [Equipe]   │
│ 🍞 12                                             Ana  🌾    │
│ 🥩  5  ← pisca se                                 Beto 🐄    │
│ 🍔  3    vai faltar                                          │
│                                                              │
│              ┌────────────────────────┐                      │
│              │ Faltam 8 carnes hoje!  │  (um aviso por vez)  │
│ (joystick)   └────────────────────────┘   [Habilidade] [Pular]│
└──────────────────────────────────────────────────────────────┘
```

Os emojis são só rascunho. No jogo, usar ícones próprios com o mesmo traço.

### Telas

| Tela | Conteúdo | Cuidado |
|---|---|---|
| **Manhã** | Previsão de hoje e de depois de amanhã, 4 abas: Terrenos, Gado, Funcionários, Marketing | Mostrar "você tem carne para X de Y pedidos" ao lado do preço |
| **Fechamento** | Vendas, contas, fama, motivos de perda, uma dica | 15 s sem cliente novo; a janela fecha no X e o jogo não para |
| **Fim de partida** | "Você sobreviveu 9 dias", recorde, Fichas, XP, destaque de cada jogador | Botões "Jogar de novo com a equipe" e "Lobby" |
| **Equipe (lobby)** | 4 vagas, profissões, aberta ou só amigos, Começar | O líder é identificado com uma coroa |
| **Profissões** | Cartas grandes, com o boneco do jogador já vestido | Bloqueadas mostram o preço e o que falta |
| **Oficina** | 4 melhorias com 3 níveis | Mostrar "antes → depois" |
| **Configurações** | Música, efeitos, qualidade gráfica, idioma | |

### Sensação ("juice")

Pequenas respostas que fazem o jogo parecer caro:
- Moedas voam do cliente até o contador de dinheiro.
- A pilha de itens balança ao correr.
- Botões encolhem ao toque e voltam com leve salto (0,15 s).
- Cliente bravo: nuvem de fumaça e a fama treme.
- Recorde batido: confete e todos os celulares da equipe vibram.
- A câmera faz uma volta curta no restaurante quando ele cresce.

## Som
- **Música:** tema calmo de manhã, mais animado com o restaurante aberto, e acelerando nos últimos 20 s.
- **Efeitos:** colher, pegar, soltar, chapa fritando, caixa registradora, mugido, sino de abertura, cliente bravo.
- Usar áudio da Creator Store com uso permitido em jogos, ou próprio.

## Ícone e capa
Decidem se alguém clica. Vale fazer 3 versões e comparar.
- **Ícone:** a vaca mascote segurando um hambúrguer gigante, olhos arregalados, fundo liso.
- **Capas:** (1) 4 amigos correndo com pilhas de caixas; (2) fila enorme e cozinha pegando fogo de mentirinha; (3) "DIA 1" contra "DIA 20".

## Desempenho
Meta: **30 quadros por segundo num celular simples**.
- `StreamingEnabled` ligado e até 12 clientes na tela.
- Peças repetidas (cerca, trigo) com a mesma malha e ancoradas.
- Plantas crescem trocando de modelo em 3 fases, sem animar cada uma.
- Animar clientes e gado no cliente; o servidor só guarda posição lógica e estado.
