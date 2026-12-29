# 02. Visual e arte

Regra do dono (28/12/2026): **layout bonito desde o começo, usando a arte que já temos.** Nada de fase em blocos cinza. A `maquete.rbxlx` serve só para as medidas.

## Estilo

O visual **atual** do Last Burguer, que o dono aprovou aos poucos (registro em `fastfood/CLAUDE.md`), e não o plano antigo de "fazendinha de brinquedo".

| O dono aprovou ou pediu | O dono rejeitou |
|---|---|
| Prédios de tijolo com janelas acesas | Cidade cartoon ("muito feia") |
| Fazenda com capim que balança e caminhos de terra | Canteiros simples ("amadores") |
| Carvalhos e pinheiros realistas | Texturas geradas por IA (no Vila Feliz) |
| Madeira, vigas e luz quente | Mistura de estilos lado a lado |
| Telas de vidro escuro com ícones coloridos | |

Cores de marca: verde-azulado `#1F8A84`, laranja queijo `#F4A63A`, creme `#FFF6E5`, marrom-escuro `#3A2A20`.

## Cada lugar do mapa

| Lugar | Como deve ficar | De onde vem |
|---|---|---|
| **Praça** | Piso de pedra em círculos, canteiros de flores, bancos, lampiões; ranking no centro, com pódio | `montar-vila`, `montar-ranking`, `montar-moldes` |
| **Loja de veículos** | Galpão de tijolo com vitrine, uma bicicleta e um carro à mostra | Estilo de `montar-cidade`; veículos do Vila Feliz |
| **Central de Entregas** | Prédio de tijolo com docas e placa acesa | Estilo de `montar-cidade` |
| **Estradas** | Asfalto com guia, calçada, lampiões e árvores nas margens | `montar-cidade`, `montar-moldes` |
| **Lote vazio** | Gramado limpo, cerca baixa e placa "FREE LOT" | `partida/Cerca`; placa do Vila Feliz |
| **Lote inicial** | Lanchonete pequena de tijolo e madeira, com luz quente | Feito aqui: `ferramentas/mapa/moldes.luau` |
| **Campos** | Terra lavrada com moldura de madeira e plantas de verdade | `partida/Canteiros`, `partida/Plantas` |
| **Currais** | Cerca com porteira, bebedouro, feno e cocho | `partida/Pasto`, `partida/Cocho` |
| **Moinho** | Torre de pedra com pás girando | `montar-mapa`, `montar-moldes` |
| **Cozinha, mesas e cadeiras** | Iguais às do Último Hambúrguer [Dono] | Refeitas com as mesmas medidas em `ferramentas/mapa/aparelhos.luau` |
| **Frigorífico** | Prédio com portões, atrás do lote | `partida/Frigorifico` |
| **Estacionamento** | Asfalto com vagas pintadas, faixa de pedestre, postes na entrada e placa; caminhão branco na vaga do delivery | Feito aqui; `montar-caminhoes` |
| **Cercas altas** | Mesma madeira da cerca do lote, com uns 7 studs | `partida/Cerca` |
| **Fundo** | Morros de terreno com pinheiros e pedras | `montar-lobby`, `montar-cidade` |
| **Itens na mão** (trigo, farinha, milho, carne, hambúrguer) e boi | 3D, empilhados nas costas de quem carrega | Último Hambúrguer; copiados por `ferramentas/mapa/itens.luau` |
| **Ícones, gestos e sons** | Os mesmos que o dono já aprovou no Último Hambúrguer | `Cliente/Ui`, `Gestos`, `Ferramentas` e `Sons`; só o gesto de sovar é novo |
| **Tela de jogar** | Placas, estoque e menu do Último Hambúrguer [Dono] | `Cliente/Hud` |
| **Tela de construir** | Vidro azul com brilho do Vila Feliz [Dono] | `Cliente/TelaObra`, `Cliente/Vidro` |

## Proporções da casa [Dono, 28/12/2026]
O dono mandou fotos do Brookhaven como referência de tamanho e aprovou o resultado. Só as proporções vieram de lá, nada do visual.

| Peça | Medida, em studs |
|---|---|
| Parede | 14 de altura |
| Porta | 9, com vidro em cima |
| Janela | Do 2 ao 11,4 |
| Forro | Claro, por dentro |

## O que ainda não existe e precisa ser feito
- Logo do My Fast Food.

## Cuidados
- **Os dois jogos originais só são lidos e copiados.** Nunca salvar nem publicar por cima deles.
- Os carvalhos e o capim ainda não foram testados em celular de verdade, só no simulador do Studio. Aqui são 6 lotes: usar menos árvores e carregar só o que está perto.
- **Nenhuma árvore na área de construir, nem a ponta da copa** [Dono]. O montador confere e para com erro se alguma invadir.
- Cada parte pronta é vista em imagem antes de ser dada como feita, de longe e na altura do jogador.

## Ordem

| Parte | Pronto quando | Situação em 28/12/2026 |
|---|---|---|
| A | Praça, uma estrada e o Lote 1 bonitos, e o dono aprova a imagem | Montada, **falta a opinião do dono** |
| B | Os outros 5 lotes, estradas e montanhas, repetindo o que foi aprovado | Montada, falta a opinião do dono |
| C | Restaurante, cozinha, fazenda e currais | Pronto: aparecem no lote que o jogador pega, e plantas, gado e máquinas mudam conforme o trabalho |
| D | Construção funcionando nos lotes girados | Pronta (regras em `docs/01`, seção Construção) |

As partes B e C foram adiantadas porque o mapa é gerado: uma mudança de gosto vale para os 6 lotes de uma vez.

## Como o mapa é montado
O mapa inteiro sai de `ferramentas/montar-mapa.luau`, sem abrir o Studio. Ele usa o **lune** 0.11.2 (programa gratuito, `github.com/lune-org/lune`, baixar em "Releases"). Dentro de `myFastFood`:

`lune run ferramentas/montar-mapa.luau`

- Grava `MyFastFood.rbxlx` por cima, em uns 3 segundos. **O que foi mudado à mão no Studio se perde**; mude no código.
- Para testar uma câmera sem mexer no arquivo do jogo: `lune run ferramentas/montar-mapa.luau teste.rbxlx loja`. Câmeras: praca, cima, loja, rua, lote, frente, fazenda, vagas, cerca, vazio, noite.
- Lê `vilaFeliz/Vila Feliz.rbxl` para copiar peças e nunca grava lá.
- Lâmpada que só acende à noite: `P.noturna(peca)`. A luz da noite fica em `Cliente/Ceu.luau` (cores do Último Hambúrguer); a do dia é a do montador.
- Placa nova: ponha o código do texto no atributo `Texto`. O jogo traduz sozinho.

As árvores são os mesmos modelos gratuitos usados no Último Hambúrguer: carvalhos (98950444096614) e pinheiro (115795547297569), guardados sem scripts em `arte/arvores.rbxm`. Outro pinheiro (96840747743272) ficou de fora: a textura dele é particular e aparecia cinza.

**Itens de construir:** o desenho fica em `ferramentas/mapa/aparelhos.luau` (móveis e máquinas) ou `moldes.luau` (paredes, campos, moinho), o preço e o tamanho em `Catalogo.luau`, o nome em `Textos.luau` (`item.<id>`). Os três usam o mesmo `id`.

**Cores dos móveis:** a tabela `PINTA`, em `aparelhos.luau`, diz quais peças mudam de cor. As 18 cores ficam em `Compartilhado/Cores.luau`; o número de cada uma vai para o salvamento, então cor nova entra só no fim da lista. Não mudam de cor: mesa de montagem, campos, moinho e curral.
