# 06. Dúvidas, peças e futuro

## Decisões em aberto

Cada uma tem uma **escolha provisória**, para o trabalho não parar. Vale até alguém decidir diferente.

| # | Dúvida | Escolha provisória | Decidir até |
|---|---|---|---|
| 1 | **Nome do jogo.** Ideias: *Último Hambúrguer*, *Do Pasto ao Pão*, *Burger Survival*, *Vaca & Cia* | *Último Hambúrguer* (nome de trabalho) | Etapa 6 |
| 2 | **Partida longa.** 15 dias × 3 min = 45 min, muito para celular | Manter 3 min e medir. Se as pessoas saírem antes do dia 8, baixar para 2 min | Etapa 2 |
| 3 | **Nome da vaca mascote** | *Dona Mimosa* | Etapa 5 |
| 4 | **Modo sem fim ou com final?** | Sem fim, só recorde | Etapa 4 |
| 5 | **Quem gasta o dinheiro da equipe?** Um amigo pode gastar tudo | Todos compram, e o nome de quem comprou aparece. Se der briga, criar a opção "só o líder" | Etapa 2 |
| 6 | **Entrar em partida em andamento** | Não, só reconexão de quem já estava | Etapa 2 |
| 7 | **Idioma principal** | Português e inglês juntos desde o lançamento | Etapa 5 |
| 8 | **Jogar com desconhecidos** | Sim, pela caminhonete "Aberta" | Etapa 2 |
| 9 | **Cidade do lobby aproveitar o mapa de Juatuba?** | Decidir depois de olhar o arquivo | Etapa 5 |

## O que não está bom o suficiente ainda

Pontos em que o projeto atual é só um primeiro passo, com o caminho para melhorar:

1. **Arte do mapa.** O esboço define a disposição, não a beleza. *Caminho:* juntar 5 a 10 imagens de referência de que o dono goste, fazer só a cozinha no estilo final e aprovar antes do resto.
2. **Interface.** Há esboço e cores, mas não o desenho final. *Caminho:* montar no Studio a tela da partida e a da manhã, capturar em tamanho de celular e revisar.
3. **Animações.** Colher, carregar a pilha e conduzir a vaca fazem muita diferença. *Caminho:* testar a geração de animação do Studio e, se ficar dura, buscar na Creator Store.
4. **Equilíbrio.** Os números vieram de uma simulação que joga melhor que uma pessoa. *Caminho:* gravar dia da derrota, motivo e dinheiro de cada partida de teste e recalibrar.
5. **Função de cada um em quarteto.** Com 4 pessoas, pode faltar tarefa nos dias 1 a 3. *Caminho:* observar no teste. Se alguém ficar parado, criar tarefas extras, como limpar mesas para ganhar gorjeta.
6. **Comunicação com desconhecidos.** Nem todo mundo usa o chat. *Caminho:* botões rápidos: "Falta pão", "Falta carne", "Eu cuido do gado".

## Peças para buscar ou criar

| Peça | Primeira opção | Se não ficar boa |
|---|---|---|
| Vaca (3 tamanhos) | Creator Store, estilo simples | Gerar malha no Studio, ou encomendar |
| Trigo e milho em 3 fases | Criar com peças simples | Creator Store |
| Restaurante em 3 tamanhos | Criar por partes no Studio | Encomendar: é a peça mais vista do jogo |
| Caminhonete e caminhão | Creator Store | Criar simples |
| Hambúrguer, pão, carne, caixas | Criar, são formas fáceis | Creator Store |
| Clientes (6 tipos) | Bonecos padrão do Roblox com roupas variadas | Modelos próprios |
| Ícones da interface | Conjunto único com o mesmo traço | Encomendar |
| Música e efeitos | Creator Store | Encomendar |
| Vaca mascote | Vaca comum com avental e chapéu | Encomendar para o ícone do jogo |

**Cuidado com modelos grátis:** alguns trazem scripts escondidos que estragam o jogo ou dão controle a estranhos. Inserir num arquivo separado, apagar **todos** os scripts, conferir o visual e só então trazer.

### Projetos que você já tem

Estes arquivos estão na pasta vizinha. **Ainda não foram abertos**, então o conteúdo é suposição pelo nome.

| Arquivo | Pode servir para |
|---|---|
| `juatuba/Juatuba.rbxl` (831 KB, o maior) | Ruas, casas e árvores para o lobby |
| `brookhaven free/Place1.rbxl` (576 KB) | Prédios e móveis. **Conferir a origem:** se for cópia de Brookhaven, não usar |
| `obby1000/Place1.rbxl` (122 KB, mexido em 08/12/2026) | Possíveis sistemas de dados salvos, loja ou ranking |

Há também uma pasta `sobrevivencia`, sem arquivo de jogo encontrado nela.

## Riscos

| Risco | Sinal | Resposta |
|---|---|---|
| Rotina repetitiva | Testadores param antes do dia 5 | Mais eventos cedo, dias mais curtos |
| Difícil de entender | Perdem no dia 3 sem saber por quê | Melhorar o relatório e as dicas antes de mudar números |
| Espiral da morte | Um dia ruim sempre acaba com a partida | Subir o empréstimo ou reduzir a perda de fama |
| Projeto grande demais | Etapa 1 se arrastando | Usar a versão mínima do documento 05 |
| Parecer cópia do McDonald's | Alguém comenta a semelhança | Manter marca, cores e mascote próprios |
| Trapaça no ranking | Recordes impossíveis | Tudo no servidor, e limite de plausibilidade no ranking |
| Perda de progresso | Relato de Fichas sumidas | ProfileStore, gravação por dia, versão do perfil |

## Ideias para o futuro

Guardadas aqui para não atrapalhar agora:

- **Grupo do Roblox (Party API, `Player.PartyId`):** quem entra em grupo poderia ir junto para a mesma caminhonete.
- **Voltar também no solo:** salvar o dia e o estado da partida (depende dos dados salvos da Etapa 3).

- **Cardápio:** queijo, alface, batata, refrigerante e combos, com clientes exigentes.
- **Outros animais:** galinha (ovo e frango), vaca leiteira, e uma opção vegetariana com soja.
- **Caminhos de vitória:** "barato e arriscado" ou "premium e sustentável", com clientes e contas diferentes.
- **Competição:** duas equipes na mesma rua disputando os mesmos clientes.
- **Mapas:** praia, neve (plantio difícil) e cidade grande (tudo mais caro).
- **Desafio da semana:** mesma sequência de eventos para todos, com ranking próprio.
- **Decoração do restaurante** que aparece para os amigos.
- **Prestígio:** depois de liberar tudo, recomeçar em troca de um visual exclusivo.
