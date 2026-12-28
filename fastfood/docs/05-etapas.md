# 05. Etapas

Cada etapa termina com um **critério de pronto**. Só avance quando ele for cumprido. **[Você]** marca o que só o dono do projeto pode fazer; o restante é do Claude.

| Etapa | Entrega | Tamanho |
|---|---|---|
| 0 | Ferramentas ligadas | Pequena |
| 1 | Partida solo completa com blocos simples | Grande |
| 2 | Lobby, equipes e até 4 jogadores | Grande |
| 3 | Dados salvos, profissões, melhorias | Média |
| 4 | Funcionários, eventos, marketing | Média |
| 5 | Arte, interface, som, tutorial | Grande |
| 6 | Testes e lançamento | Média |
| 7 | Atualizações | Contínua |

---

## Etapa 0: preparação

- [x] **[Você]** No Studio, abrir **Assistant → … → Manage MCP Servers** e ligar **Enable Studio as MCP server**.
- [x] Registrar o conector no Claude Code (feito em 12/12/2026, com o nome `Roblox_Studio`). Configuração oficial para Windows:
  ```json
  {"mcpServers": {"Roblox_Studio": {"command": "cmd.exe", "args": ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]}}}
  ```
- [x] **[Você]** Reiniciar a sessão do Claude Code, com o `game.rbxl` aberto no Studio.
- [x] Confirmar a conexão: listar os Studios abertos e ler a árvore do jogo.
- [x] Criar as pastas `Compartilhado`, `Servidor` e `Cliente` no Studio e `src/` no computador.
- [x] **[Você]** Ligar o Script Sync: botão direito em `ReplicatedStorage` e em `ServerScriptService` → **Script Sync → Sync with Directory…** → escolher `src/`.
- [x] Iniciar o controle de versões (`git init`), ignorando `*.lock`, para poder desfazer mudanças.

**Pronto quando:** um script criado em `src/` aparece no Studio e imprime uma mensagem no teste. ✅ Cumprido em 12/12/2026.

## Etapa 1: protótipo solo

Tudo com blocos coloridos e etiquetas de texto. **Sem arte, sem lobby.**

- [x] `Config` e `Formulas`, com os números do documento 01, conferidos contra o simulador.
- [x] Mapa de blocos com o trajeto circular e as tags do documento 04.
- [x] Relógio do dia: manhã, aberto, fechamento.
- [x] Carregar itens (5 por viagem), com a pilha visível.
- [x] Trigo → forno → pão.
- [x] Milho → cocho → gado → caminhão → carne.
- [x] Cozinha automática.
- [x] Clientes: fila, pedido, paciência, pagamento, ir embora bravo.
- [x] Loja da manhã: terrenos e bezerros, com previsão de 2 dias.
- [x] Caixa grátis do solo.
- [x] Contas, fama, empréstimo, derrota e tela de fim.
- [x] Relatório do dia com o motivo das perdas.
- [x] Comandos de teste (pular dia, dar dinheiro). Tecla **T** no teste do Studio.
- [ ] **[Você]** Testar com 3 pessoas e anotar, de cada partida: dia da derrota, motivo, onde travaram e se pediram para jogar de novo.
- [ ] Ajustar o jogo conforme o que o teste mostrar.

**Como fazer o teste:** abrir o `game.rbxl` no Studio, apertar **Play (F5)** e entregar o computador à pessoa. Não explicar nada: o objetivo é ver se ela entende sozinha.

**Pronto quando:**
- 3 pessoas que nunca viram o jogo entendem a cadeia em até 2 dias de jogo.
- Elas sobrevivem, em média, de 4 a 8 dias.
- Pelo menos 2 pedem para jogar de novo **sem ninguém sugerir**. Se não pedirem, ajuste aqui, porque arte e lobby não salvam uma rotina chata.

## Etapa 2: cooperativo e lobby

> Iniciada em 12/12/2026 com o teste de 3 pessoas da Etapa 1 **ainda pendente** (decisão do dono do projeto). O equilíbrio para 2 a 4 jogadores fica para depois desse teste.

- [x] **[Você]** Publicar a experiência como **privada** (o teleporte só funciona publicado). Publicada em 12/12/2026. Para amigos testarem: **File → Invite early testers** (até 10 amigos de idade parecida; pede verificação de idade).
- [x] Ajuste por tamanho de equipe e entrada gradual.
- [x] Testar a partida com 4 jogadores simulados no Studio.
- [x] Lobby de blocos com as 6 caminhonetes. *(13/12/2026: trocado pelo lobby de fazenda, com classes, cozinha de treino e limite de 20 s no caminhão)*
- [x] Equipes: entrar, sair, líder, aberta ou só amigos, contagem.
- [ ] Teleporte para servidor reservado e volta ao lobby, com tratamento de falha. *(escrito; só dá para testar publicado)*
- [ ] Confirmar o teleporte para o mesmo place, ou mudar para dois places.
- [ ] Reconexão enquanto algum colega estiver jogando (sem prazo). *(escrito; recados testados no Studio; o teleporte só dá para testar publicado)*
- [x] "Jogar de novo com a equipe".
- [x] Saída no meio da partida reduz a dificuldade na manhã seguinte.

**Para testar o lobby no Studio:** apertar Play (`Config.Teste.IniciarComoPartida = false`), subir na caçamba e apertar **Começar**: o mesmo servidor vira a partida. Para vários jogadores, usar **Test → Start Server and Clients**.

**Pronto quando:** 4 pessoas em aparelhos diferentes formam equipe, jogam até perder, voltam juntas ao lobby e jogam outra vez, sem erro no console.

## Etapa 3: progressão

- [ ] **[Você]** Em Game Settings → Security, ligar **Enable Studio Access to API Services**.
- [ ] Perfil salvo com ProfileStore.
- [ ] Fichas, XP e marcos, gravados a cada dia.
- [x] Classes no lobby. *(13/12/2026: 8, uma por função, substituem as profissões planejadas; testado no Studio solo. No mesmo dia o dono pediu que sejam compradas com Fichas: no Studio, testado solo; falta publicar)*
- [ ] Continuar depois de perder, com Robux, e produtos de Robux criados. *(13/12/2026: continuar testado no Studio solo pelo comando de teste; produtos de Robux criados; falta testar a compra)*
- [ ] Oficina com as 4 melhorias. *(13/12/2026: força para carregar e velocidade prontas, a pedido do dono, com perfil salvo por `DataStoreService` direto; falta testar salvando de verdade)*
- [ ] Recordes e mural de ranking. *(13/12/2026: feito a pedido do dono: recorde em cima da cabeça, quadros de dias e Fichas e pódio; testado no lobby do Studio com dados de mentira; falta testar salvando de verdade)*
- [ ] Proteção contra jogador parado.

**Pronto quando:** sair e entrar de novo mantém tudo, e um perfil completo rende no máximo 4 dias a mais que um novo, com o mesmo jogador.

## Etapa 4: profundidade

- [x] Funcionários por diária. *(13/12/2026: feitos 8, a pedido do dono; testado no Studio solo; falta ajustar o preço das diárias com partidas reais)*
- [ ] Jornal da manhã e 4 eventos: seca, excursão, vaca resfriada, crítico.
- [ ] Marketing: panfletos e promoção.
- [ ] 3 cartas de dilema com votação.
- [ ] Restaurante cresce nos dias 5, 10 e 15.
- [ ] Novo ajuste de números com partidas reais.

**Pronto quando:** duas partidas seguidas parecem diferentes, e contratar é uma dúvida de verdade, não uma resposta automática.

## Etapa 5: visual

- [ ] Resolver as dúvidas visuais do documento 06.
- [ ] **Uma área modelo primeiro** (a cozinha) no estilo final. Só depois de aprovada, fazer o resto.
- [ ] Mapa da partida e lobby definitivos. *(13/12/2026: lobby de fazenda feito; aguarda a opinião do dono)*
- [ ] Interface completa, testada em celular.
- [ ] Personagens, gado, plantas e animações.
- [ ] Sons e música.
- [ ] Efeitos de "juice".
- [ ] Tutorial.
- [ ] Textos em português e inglês.
- [ ] Desempenho: 30 quadros por segundo num celular simples.

**Pronto quando:** uma captura de tela qualquer da partida serviria como capa do jogo.

## Etapa 6: lançamento

- [ ] **[Você]** Cumprir os requisitos para liberar a todas as idades (o público é 10+). Conferido em 12/12/2026: conta verificada por idade, verificação em 2 etapas, e **Roblox Plus/Premium por 2 meses seguidos ou taxa única de 1.000 Robux** (devolvida sob condições). Sem isso o jogo só sai para 16+. Conferir de novo antes, em "Create and publish games and places" na documentação.
- [ ] **[Você]** Responder ao questionário de classificação de conteúdo na Creator Dashboard.
- [ ] **[Você]** Escolher o nome final e conferir se não há jogo conhecido com ele.
- [x] Ícone (12/12/2026).
- [ ] 3 capas. *(capa 1 provisória no ar desde 12/12/2026; refazer com o visual final antes de abrir ao público)*
- [ ] Medir: entrou na primeira partida, completou o dia 3, jogou a segunda partida, voltou no dia seguinte.
- [ ] Teste fechado com 15 a 20 pessoas durante uma semana.
- [ ] Corrigir tudo o que trava ou apaga progresso.
- [ ] **[Você]** Deixar o jogo público.

**Pronto quando:** uma semana de teste fechado sem perda de dados e com mais da metade dos novos jogadores completando o dia 3.

## Etapa 7: atualizações

Ordem sugerida, uma a cada 2 ou 3 semanas:
1. Profissões Vaqueiro, Cozinheiro e Gerente.
2. Missões diárias.
3. Cardápio novo: queijo (vaca leiteira), alface e batata frita.
4. Loja de visuais.
5. Segundo mapa: praia, com peixe no lugar do gado.
6. Temporadas e eventos de datas festivas.

## Se o tempo apertar

Versão mínima que ainda vale lançar: Etapas 1 e 2 completas, Fichas com as 4 melhorias, só a profissão Fazendeiro, 2 eventos e o visual da área de jogo. Marketing, dilemas, ranking e outras profissões podem esperar.
