# 02. Lobby e progressão permanente

O que acontece **entre** as partidas e faz a pessoa voltar.

## Fluxo

```
Entra no jogo → Lobby → escolhe profissão e melhorias → pisa na plataforma de equipe
     ↑                                                             ↓
Recebe Fichas e XP ← tela de resultado ← partida ← líder aperta "Começar"
```

## Lobby

Um sítio de cidade do interior, para até 60 jogadores (refeito em 13/12/2026, a pedido do dono). Cada área tem uma função:

| Área | Função |
|---|---|
| **6 caminhões** (pátio a leste) | Subir na caçamba entra na equipe, até 4 pessoas |
| **Escola de classes** | Um boneco por classe; compra-se com Fichas (também pelo botão **Classe**) |
| **Oficina de Melhorias** (celeiro) | Comprar melhorias permanentes (também pelo botão **Melhorias**) |
| **Cozinha de treino** | Brincadeira de fazer um hambúrguer em 11 passos, com seta mostrando onde ir. Não dá nem gasta nada |
| **Convivência** | Fogueira com bancos, lago com ponte, mirante e cachoeira |
| **Fazenda** | Trigo, milho, pasto, galinheiro, moinho, silo e trator (enfeite) |
| **Mural de recordes** | Pódio com os 3 que mais dias sobreviveram e dois quadros: mais dias e mais Fichas ganhas jogando (o total na vida, não o saldo) (lista geral; separar por tamanho de equipe fica para depois) |
| **Loja de roupas** | Ainda não feita. Visuais, sem vantagem no jogo |

### Regras da equipe
- O primeiro a subir é o **líder**. Se ele sair, passa para o próximo.
- O líder escolhe "Aberta" ou "Só amigos".
- A placa mostra os nomes e o tempo que falta.
- A equipe tem **20 s** para apertar "Começar"; senão todos são tirados do caminhão (dono, 13/12/2026, para ninguém travar o lobby).
- "Começar" inicia uma contagem de 5 s, que qualquer saída cancela.
- Se o teleporte falhar, todos voltam para a caminhonete com um aviso.

## Moedas e nível

| Recurso | Para quê | Como ganhar |
|---|---|---|
| **$ (dinheiro)** | Compras da partida. **Some no fim dela** | Vendendo |
| **Fichas** | Melhorias e classes | Dias sobrevividos, ou Robux |
| **XP de Chef** | Nível do jogador, libera visuais e títulos | Dias sobrevividos |
| **XP de profissão** | Nível daquela profissão | Jogando com ela |

**Fichas:** ao completar o dia `d`, ganha `5 + d`. Quem chega ao dia 10 recebe 105, e ao dia 15, 195. Os dias mais distantes valem mais, então insistir compensa.

**Bônus**
- Primeira partida do dia: +30 Fichas.
- Primeira vez nos dias 5, 10, 15 e 20: +50, +100, +200 e +300.
- Jogar com um amigo: +10%.

**XP de Chef:** `10 × d` por dia completado. O nível `n` exige `200 × n` de XP.

**Contra abuso:** só conta o dia completado com o jogador presente e ativo. Quem fica parado mais de um dia inteiro não recebe daquele dia em diante.

## Classes

Feitas em 13/12/2026 (pedido do dono). Cada jogador usa **uma** por vez. Desde 13/12/2026 (pedido do dono) cada classe é **comprada com Fichas** (`Config.Classes.custo`, 150) uma vez só, no lobby, e depois se troca à vontade entre as compradas; na janela a compra pede um segundo toque. Quem já tinha uma escolhida ficou com ela. O bônus vale só para o que a própria pessoa faz na partida. Duas iguais na equipe são permitidas. Números em `Config.Classes`.

| Classe | Bônus |
|---|---|
| **Agricultor de trigo** | Colhe trigo 30% mais rápido e leva +2 |
| **Agricultor de milho** | Colhe milho 30% mais rápido e leva +2 |
| **Vaqueiro** | Leva +3 carnes por viagem |
| **Chapeiro** | A fritura que liga é 30% mais rápida |
| **Padeiro** | Forno 30% mais rápido e leva +2 pães e farinha |
| **Montador** | Cada clique monta 2 sanduíches |
| **Atendente** | Anda 8% mais rápido |
| **Limpeza** | Limpa mesas 2 vezes mais rápido |

Nenhuma classe dá dinheiro: no simulador, gorjeta maior para o atendente deixava contratar todos cedo durar 16 dias em vez de 10 (3 jogadores), o que quebra a regra do dono.

Ficou para depois a ideia antiga de habilidades (1 uso por dia) e níveis de 1 a 5.

## Continuar depois de perder

Pedido do dono em 13/12/2026. Na tela de fim de partida, qualquer pessoa da equipe pode pagar para a partida seguir no dia seguinte, com **+30 de fama e $1000** para todos (`Config.Reviver`). Paga-se **só com Robux** (49; decisão do dono em 13/12/2026, que tirou a opção de pagar com Fichas). Não há limite de vezes. A partida que continua **sai do ranking** de dias e de Fichas ganhas (as Fichas do dia continuam sendo dadas), porque é uma vantagem comprada.

## Presente da Mimosa

Pedido do dono em 13/12/2026. No meio da praça do lobby há uma pessoa fantasiada de Dona Mimosa. Quem fala com ela pega o presente uma única vez e, **quando for quem criou a equipe**, a partida começa com **+$100** (`Config.Presente`). Não soma entre os jogadores e vale em toda partida nova. A janela diz só "Na sua sala, sua equipe começa com +$100 moedas" (texto curto, pedido do dono); depois de pego, aparecem os botões **Avaliar o jogo** (abre a janela de avaliação do próprio Roblox, só no jogo publicado; não é garantido que conte como o 👍 público) e **Favoritar**, mais o aviso de que o 👍 fica na página do jogo. **Nada é exigido:** o jogo não consegue ver curtidas, e prêmio em troca delas pode ferir as regras do Roblox (decisão do dono). No simulador os $100 rendem no máximo 1 dia a mais.

**Botão Avaliar (13/12/2026, pedido do dono):** no lobby há também um botão fixo 👍 **Avaliar o jogo**, em cima do de Melhorias, que abre a mesma janela de avaliação do Roblox sem precisar falar com a Mimosa. Não dá prêmio.

## Melhorias permanentes (Oficina)

Feitas em 13/12/2026 (pedido do dono), com o botão **Melhorias**, só no lobby (dono, 13/12/2026: na partida não se compra). Números em `Config.Melhorias`.

| Melhoria | Nível 1 | Nível 2 | Nível 3 | Custo em Fichas |
|---|---|---|---|---|
| **Força para carne, pão, trigo e milho** (uma para cada; itens por viagem; trigo vale para farinha) | 6 | 7 | 8 | 120 / 300 / 700 |
| **Velocidade** | +4% | +8% | +12% | 120 / 300 / 700 |
| **Marketing** (mais clientes; os extras que forem embora não tiram fama) | +10% | +20% | +30% | 250 / 600 / 1.400 |
| **Preço do sanduíche** | $13 | $14 | $15 | 250 / 600 / 1.400 |

Marketing e preço valem o **maior nível entre quem está na partida**. Uma partida até o dia 10 rende cerca de 105 Fichas: o primeiro nível pede 1 ou 2 partidas, e liberar tudo custa **10.100 Fichas**, cerca de 70 partidas, ou compra por Robux. *Mãos ágeis* e *Poupança* ficam para depois.

## Limite de poder

Os bônus ajudam, mas quem é novo precisa poder jogar junto e o ranking precisa ter sentido.

- O total deve render **2 a 4 dias a mais**, não 10. No simulador, passar de 55% para 85% de aproveitamento vale de 2 a 4 dias.
- A velocidade total nunca passa de +20% (classe Atendente 8% + melhoria 12%).
- Se os testes mostrarem mais que isso, corte a **Mochila** primeiro, porque carregar é a tarefa que mais consome tempo.

## Motivos para voltar

- **Agora:** profissões, melhorias, recordes, títulos ("Rei do Pasto", "Sobrevivente 20").
- **Depois:** missões diárias ("venda 100 sanduíches"), álbum de conquistas, temporadas com visual de festa junina, Halloween e Natal.

## Dinheiro real (só depois do lançamento)

- **Pode:** roupas, pinturas de caminhonete, placas e decorações do restaurante, servidor privado.
- **Fichas por Robux** (decisão do dono em 13/12/2026, no lugar da regra anterior): pacotes de Fichas (sugeridos: 200 por 49 Robux, 600 por 119 Robux, 1800 por 299 Robux), que adiantam o que também se ganha jogando: melhorias e classes. Aparecem na janela de Melhorias e na de Classes. Produtos criados em 13/12/2026, ids em `Config.Melhorias.pacotes` e `Config.Reviver`.
- **Dinheiro da partida por Robux** (decisão do dono em 13/12/2026), para contratar ou comprar quando o caixa acabou. Produtos não criados (`Config.Dinheiro.pacotes` com `id = 0`). Atenção: isso permite comprar mais dias; o mural de recordes deve separar ou marcar partidas em que se usou.
- **Não pode:** comprar dias direto.
- **Evitar caixas-surpresa pagas:** o público tem 10 anos, e o Roblox tem regras próprias para item aleatório pago.
