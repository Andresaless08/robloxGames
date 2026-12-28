# 08. Mapa novo (planta)

> Aprovado pelo dono em 12/12/2026. Substitui a seção "Mapa da partida" do documento 03.
> **Fase 1 construída** (blocos) e a parte jogável da **fase 3** (grupos sentando e comendo), pedida pelo dono antes da fase 2. Testadas no Studio solo. Faltam as fases 2, 4 e 5 e a arte do salão.

## Ideia

Três lugares com cara própria: a **fazenda** a céu aberto ao norte, o **restaurante** (cozinha, balcão e salão) no meio, e a **estrada até o frigorífico** ao sul e a leste. A comida anda sempre de cima para baixo, até o cliente.

```
                        NORTE: FAZENDA (a céu aberto)
  +------------------------------------------------------------------+
  |   TRIGO 1-5            moinho                MILHO 1-5           |
  |                                                                  |
  |   silo                                 cocho    PASTOS 1-5       |
  |                    caminho de terra             celeiro          |
  |                                        curral e rampa            |
  +------------- cerca com porteira ---------------|----------------+
  |            +------- RESTAURANTE ----------+    | estrada        |
  |   quintal  | COZINHA  forno chapa montagem| <- doca da carne    |
  |            |---------- balcão ------------|    |                |
  |            | SALÃO    fila e mesas        |    v                |
  |            +---------- entrada -----------+   FRIGORÍFICO       |
  |                 calçada e mesas de fora                          |
  +============================ RUA ================================+
```

## Restaurante

- **Cozinha:** piso xadrez, azulejo, forno ao fundo com chaminé, chapa, bancada de montagem, prateleira de pães, câmara fria para as caixas de carne e passa-pratos.
- **Estoque à vista:** os pães na prateleira e as caixas na câmara fria são o estoque de verdade.
- **Chapa:** frita e solta fumaça quando a cozinha está montando. Um cozinheiro (boneco) trabalha nela.
- **Salão:** fila da porta até o balcão, 6 mesas dentro e 3 na calçada.
- **Telhado:** some no aparelho de quem está lá dentro, para a câmera não atrapalhar. De fora, o prédio aparece inteiro.
- Portas com pelo menos 8 studs, para 4 jogadores não se trombarem.

## Cliente que come

Cada pedido é de um grupo (um boneco por sanduíche). Só um vai ao balcão; os amigos sentam e esperam. Ele leva a bandeja até a mesa, todos comem por cerca de 6 s e vão embora. Sem lugar, o grupo espera junto na fila e leva para viagem. São 4 lugares por mesa; grupo grande usa duas.

Quem come sentado deixa gorjeta, e a mesa usada fica suja até alguém limpar (decidido pelo dono em 12/12/2026). Mesas extras são compradas na loja.

Limite de 12 grupos na fila e no máximo 30 bonecos no restaurante, pelo desempenho no celular.

## Fazenda

Cerca e porteira separam do restaurante. Caminhos de terra, moinho, silo e celeiro. O cocho vai para junto dos pastos e o forno sai dela, para a cozinha.

## Caminhão e frigorífico

1. O jogador leva a vaca pronta ao **curral de embarque**; ela sobe a rampa e fica visível na carroceria.
2. O caminhão sai com 3 vacas, ou alguns segundos depois da primeira.
3. Vai pela estrada até o **frigorífico** e entra pelo portão. Nada de abate à vista.
4. Volta como **caminhão frigorífico** branco, com as caixas, até a doca atrás da cozinha.
5. O jogador leva as caixas para a câmara fria.

Com o caminhão fora, a vaca espera no curral e embarca quando ele voltar.

**Feito em 13/12/2026**, um pouco diferente: a vaca vai sozinha ao curral quando clicada, o caminhão de gado entra num frigorífico maior (oco, com dois portões) e o caminhão branco encosta ao lado da cozinha e espera levarem as caixas.

**Atenção à economia:** a viagem hoje dura 5 s (`Config.Producao.viagemCaminhao`). Com o percurso à vista deve ficar em torno de 12 s. Rodar o simulador antes e atualizar o documento 01.

## Distâncias

Cada carregamento deve levar de 5 a 8 s, como diz o documento 03 (80 a 120 studs). Conferir andando na planta de blocos, antes da arte.

**Medido na fase 1** (caminho a pé, 16 studs por segundo):

| Trajeto | Tempo |
|---|---|
| Trigo (lotes 1, 3 e 5) até o forno | 5,9 s, 6,1 s e 7,5 s |
| Milho até o cocho | cerca de 3 s |
| Pasto (lotes 1 e 5) até o curral | 1,9 s e 3,8 s |
| Doca da carne até a montagem | 2,0 s |
| Forno até a montagem | 1,1 s |

Só o trigo ficou na faixa de 5 a 8 s. Decidir com o dono, depois que ele andar pela planta, se os outros trajetos precisam ficar mais longos.

## Ordem de construção

Cada fase termina com o dono olhando e aprovando.

| Fase | Entrega |
|---|---|
| 1 | Planta nova em blocos: lugares, caminhos e distâncias, com o jogo funcionando nela |
| 2 | Restaurante: cozinha e balcão com paredes, telhado que some e estoque à vista |
| 3 | Salão: mesas, clientes sentando e comendo |
| 4 | Caminhão, curral, estrada e frigorífico |
| 5 | Acabamento da fazenda e luzes da noite no mapa novo |

**Como fazer:** o mapa nasce de `ferramentas/montar-mapa.luau`, que será reescrito. `Canteiros`, `Pasto` e `Cocho` acompanham as peças do mapa; `Postes` tem posições fixas e precisa ser refeito.
