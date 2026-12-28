# Vila Feliz — estado do projeto (fonte da verdade do orquestrador)

> O orquestrador lê este arquivo no começo de cada trabalho e o atualiza no fim de cada ciclo.
> Plano completo de jogo (regras, números, mapa): Doc "Vila Feliz - plano de jogo no Roblox" (https://claude.ai/artifact/TLDq8CFVVEF34Nb6P4UaMU). Memória e lições: pasta de memória do projeto (MEMORY.md).
> Última atualização: 2026-12-23 (v99 PUBLICADA).

## 1. O jogo em uma frase

Simulador de vida no Roblox para crianças: o jogador pega um lote, constrói a casa, trabalha, ganha moedas, compra móveis e comida e cuida de filhos que crescem em 4 fases (bebê, criança, adolescente, adulto). Servidores de 8 jogadores, cada um com seu terreno. Estilo visual pastel estilizado.

Ciclo: trabalhar → ganhar moedas → comprar comida e móveis → melhorar a casa → cuidar da família → subir de nível da família.

## 2. Padrão de qualidade (o que "pronto" quer dizer)

Pronto = uma criança de 8 a 12 anos, sem ajuda, num celular, entende o que fazer em 30 segundos, consegue fazer, e se diverte sem travar nem ver erro. Checklist por entrega:
- Celular primeiro: toda ação tem botão na tela; alvos de toque ≥ 44 pt; nada cortado nem atrás do botão de pular.
- Texto curto, português simples, ícone grande; nada de códigos de erro. Todo erro diz o que fazer.
- Toda ação dá resposta (visual, e som quando existir). Compras e coisas que apagam têm confirmação.
- Sem punição dura nem cena triste (fome só reduz ganhos). Nunca deixar o jogador sem saída (sem moedas, sem lote, sem porta).
- Seguro para crianças: texto digitado pelo jogador passa por TextService; nada de conteúdo adulto.
- Meta clara o tempo todo (missão do dia / próxima meta visível).
- Sem lag em celular: poucos efeitos, poucas partes novas por quadro.
- Testado de verdade (ver `.claude/guias/testar.md`), não só lido.

## 3. Decisões já tomadas (não reabrir sem motivo forte)

- Pegar lote não custa moedas. Ao pegar o lote, escolhe qual das 3 casas salvas carregar ("Qual casa?") ou começa vazio.
- Jogador novo começa com 1.500 moedas (+500 do tutorial). Era 100.000 de teste; o usuário escolheu 1.500 em 2026-12-24.
- Construção e telhado só funcionam dentro do lote do próprio jogador (servidor e cliente). Peça não pode ser colocada em cima de outra (mesmo tipo e lugar).
- Celular: tocar na tela só mira; o botão "Construir" (direita, perto do pulo) coloca a peça. Computador: clicar no lote constrói; o botão usa a última mira parada.
- Parede de madeira com 0,5 stud de espessura; coluna de madeira para arrematar quina; telhado exige parede fechada em volta.
- Abrir "Meus móveis" desliga o modo construir (e vice-versa): o menu novo aparece no lugar do outro.
- Em tela curta, o cartão "MINHA FAMÍLIA" fica recolhido e tocar nele abre o menu Família completo.
- Filhos: só bebê menino e bebê menina são modelos gerados. Criança/adolescente/adulto: ideias suspensas até o usuário decidir como crescem. O filho adulto mantém a roupa escolhida (não é a aparência do jogador).
- Físico (corpo): comer engorda devagar, academia emagrece; só um detalhe visual, nada exagerado, sem penalizar tipo de corpo. Feito na v88 (`Economia.Fisico`).
- Mapa v2 aprovado e construído em parte (ver seção 5). Estilo pastel; texturas geradas por IA foram rejeitadas.
- Barcos parados + capitão em cada cais (10 moedas, teletransporta com tela escura).
- Pessoa não deve ser surpreendida: nada de publicar sem aviso (seção 7).
- Comida (usuário, 2026-12-21): sem estoque nem compra de comida; paga ao comer na geladeira/fogão.
- Filhos maiores (USUÁRIO, 2026-12-21, substitui o boneco liso com cabelo de peças): criança/adolescente/adulto têm visual do Roblox (HumanoidDescription), pequenos (0,7 / 0,85 / 1,0). Padrão = mini versão do visual atual do dono (decisão do orquestrador). O dono troca no guarda-roupa ("Vestir filho"): "Igual à minha roupa de agora" ou visuais salvos dele no Roblox (AvatarEditorService, com permissão). Cabelos de peças ficam só como reserva se a descrição não carregar.
- Colo (usuário, 2026-12-21): pegar bebê/criança no colo sem limite de tempo, andar segurando, botão "Soltar"; solto, volta a andar sozinho. Sair do lote = filho desce e fica em casa.
- Botão Comida da barra: removido (usuário, 2026-12-21: "não faz sentido").
- Nome dos filhos (orquestrador, 2026-12-21): escolhido de uma lista fixa (ou "Sortear"), sem texto digitado, por segurança infantil.
- Modo construção (USUÁRIO, 2026-12-22, por imagem de referência): tela própria, vidro escuro com brilho azul. Vale no lugar das regras antigas de abas "Construir | Móveis | Arrumar", fantasma verde e barra de construir.
  - Sem "Altura" (o telhado precisa de parede de 13): no lugar fica "Material/Estilo". Sem "+" nas moedas (até existir compra de moedas). Sem "Paisagismo" (não há itens ainda).
  - Pintar pelo balde custa 5 por peça da casa e 20 por móvel, sem janela de confirmação: o preço aparece e dá para desfazer.
  - Desfazer devolve o valor cheio (e tira o XP ganho); Apagar continua devolvendo metade. Até 40 passos, só na sessão.
  - Móvel escolhido no catálogo é comprado e colocado num clique; se já tem um igual guardado, usa o guardado. Acabou o guardado, solta (nunca vira compra sozinho).
- Loja e Família (USUÁRIO, 2026-12-22: "pode levar esse visual para a Loja e a Família"): telas cheias no mesmo vidro escuro; saíram do Menu Principal (as abas de lá só abrem as telas novas). Decisões do orquestrador: Mamadeira e Comida mostram o preço no botão e não pedem mais confirmação; Loja continua pedindo; botão "Colocar na casa"; adotar é uma tela só (bebês em 3D + nome).
- Colo andando (USUÁRIO, 2026-12-22): com filho no colo os braços seguram o tempo todo e a criança só anda (velocidade 7, normal 16). O botão Colo da Família traz o filho de qualquer lugar do lote.
- HUD (USUÁRIO, 2026-12-22): não existe barra embaixo nem Inventário (os móveis guardados já são o inventário). Construir e Trabalhos ficam à direita, embaixo do minimapa. Família só pela coluna da esquerda. Embaixo aparece só o que for preciso no momento (ex.: Soltar).
- Bebê nunca fica fora do lote (USUÁRIO, 2026-12-22): com filho no colo, paredes invisíveis seguram a criança na borda e avisam "Solte ... antes de sair". Teleporte devolve o filho para dentro do lote.
- Sem mira no modo construção (USUÁRIO, 2026-12-22): a sombra azul da peça já mostra o lugar.
- Editar imagem pronta (orquestrador, 2026-12-22): o geradorImagem também pode usar `.claude/ferramentas/editar_imagem.py` (Cloudflare FLUX.2 klein 9b ou dev), só para mudar partes de uma imagem já aprovada. Ícones novos continuam no FLUX.1 schnell. Ícone do jogo: usuário escolheu a opção 4 (`arte/perfil/perfil_4.png`), com pai à esquerda e mãe à direita.
- Trabalhos (USUÁRIO, 2026-12-22): só pizzaria, restaurante, policial, bombeiro e pescador; hamburgueria fora (não existe o prédio). Até 2 por estabelecimento, pega o trabalho lá dentro, ganha por prato. Os antigos "Rápido" e "No ritmo" saíram (cópia em `ServerStorage.Backups.Trabalhos_antigos_2026_12_22`). Plano em PLANO-TRABALHOS.md.
- Compras com Robux (USUÁRIO, 2026-12-23): carro com moedas para todos, carro de Robux mais rápido; moedas em dobro (2x); Festa na Vila e Quarto de Castelo fora por enquanto; o resto do plano aprovado.
- Pegar lote (USUÁRIO, 2026-12-23): todo mundo que estiver em cima do lote vai para a calçada, para ninguém ficar preso na casa. Vale também quando uma casa é trocada.
- 100.000 moedas do jogador novo (USUÁRIO, 2026-12-23): é temporário, só para teste. Ele tira antes de abrir ao público (`MOEDAS_NOVO` em `Persistencia`). Não mexer sem ele pedir; preços e economia devem ser pensados sem esse valor.
- Imagens por IA: só o agente **geradorImagem** gera (pedido do usuário em 2026-12-20), sempre com `.claude/ferramentas/gerar_imagem.py` (Cloudflare FLUX.1 schnell, estilo fixo, fundo recortado, PNG 512). Registro em `arte/registro.jsonl`, ids em `arte/ids.json`, ligados em `Tema.imagens`. Mudar estilo ou modelo só por decisão registrada aqui.

## 4. Estado: o que já funciona (testado no Studio)

- Construção: parede, porta, janela, piso, coluna; 3 níveis (Madeira, Tijolo, Moderno); telhado Simples e Telha; lajes automáticas; fantasma verde/vermelho; botão Construir; trava de lote e de sobreposição.
- Economia: moedas, XP/nível da família, loja de móveis (75 modelos: 25 tipos em 3 linhas, 18 cores, 7 categorias, ofertas do dia), metas, recompensa diária.
- Casas: 3 casas salvas por jogador, moradores (convite/permissão), escolha de casa ao pegar o lote.
- Filhos (lógica): adoção, 4 fases, 5 barras de status, painel no menu Família.
- Status do jogador (fome, sono, banheiro, higiene, diversão), frutas que dão comida, dia e noite, postes e luzes à noite.
- Interface v3 (Tema + Tema.Hud): coluna da esquerda sem cartões, minimapa com botões em volta, mapa grande, barra de 6 botões, menu principal, painéis.
- Mapa v2: terreno, ruas, 20 lotes, 19 prédios, postes, píer, ilha, barcos, árvores.

## 5. O que falta (backlog priorizado)

### PLANO ATUAL (aprovado pelo usuário em 2026-12-22: "pode seguir até o item 4"; vale mais que as ondas abaixo)

**Etapa 1 — conferir o que já existe (FEITA na v84)**
- [x] Garçom, policial, bombeiro e pescador do começo ao fim com os botões novos (não jogados desde a v72).
- [x] Filhos maiores: cama, chuveiro/banheira, geladeira/fogão, vaso, escola, sair de casa.
- [x] Bebê no trocador e na banheira com a pessoa colocando; dois bebês querendo o mesmo móvel.
- [x] Código conferido: quase nada sobrando (remote `LojaResultado` e `Tema.vazio`). Cópias `Backups.*_antes_*` ficaram: apagar foi bloqueado, só com o usuário.

**Etapa 2 — casa e família mais gostosas**
- [x] Móveis novos: tapetes, quadros, plantas, estante, cômoda, espelho, caixa de brinquedos (3 linhas, duas cores).
- [x] Brinquedos de verdade para o bebê (a diversão dele sobe no brinquedo).
- [x] Roupa de bebê com estampa (bolinhas, listras, bichinhos). Atenção: sem SurfaceAppearance (ver v83).

**Etapa 3 — motivo para voltar todo dia**
- [x] Missão do dia e prêmios variados.
- [x] Lote cresce com o nível da família (60 -> 72 -> 84 -> 100). DEPENDE do mapa maior: deixar espaço em volta dos lotes na etapa 4.
- [x] Música de fundo leve (só acervo licenciado; ligar/desligar em Configurações).

**Etapa 4 — cidade maior e mais viva (mudança de mapa AUTORIZADA pelo usuário em 2026-12-22)**
- Pedido dele: mapa maior; restaurante e lojas maiores, porque estão pequenos e apertados; rua "um pouquinho mais larga pro carro fluir melhor, pouca coisa".
- [x] Antes de mexer: medir ruas, prédios e lotes, fazer cópia do mapa inteiro em `ServerStorage.Backups` e um desenho do antes e depois para ele ver.
- [x] Rua só um pouco mais larga (15 a 25%), calçadas junto; conferir viatura, caminhão e rotas dos NPCs.
- [x] Prédios com interior maior (corredor livre de pelo menos 6 studs, porta larga, câmera sem bater no teto).
- [x] Conferir tudo que usa posição fixa: minimapa e mapa grande (imagem), rotas dos trabalhos, quadro, placas, píer, barco, nascimento, árvores, postes, lotes salvos.
- [x] Parquinho, academia e pet shop com bichinhos de estimação (v88, ordem pedida pelo usuário).
- [ ] Prédios que faltam: quadra, pousada.
- [ ] Desempenho: medir em Play antes e depois (ver memória desempenho-cidade).

**Etapa 5 — mais para a frente:** escadas e segundo andar; visitar casas, concurso, eventos; compras com Robux por último, plano em [PLANO-COMPRAS-ROBUX.md](PLANO-COMPRAS-ROBUX.md): etapa 1 (salvamento seguro) feita na v89; nada à venda. Bicicleta, moto e carro com moedas feitos na v91; falta o Carro Turbo (Robux).

**Só o usuário testa:** toque no celular; salvar e voltar no jogo publicado; jogar com um amigo de verdade.

---
Ondas antigas (histórico; muita coisa já foi feita):

Ordem = o que mais pesa para o jogo ser jogável e gostoso para criança. O orquestrador reordena se achar melhor e registra o motivo na seção 8.

### Onda 0 — capricho do mapa (pedido do usuário em 2026-12-20, roda junto com as outras)
Lista completa em [MAPA-MELHORIAS.md](MAPA-MELHORIAS.md). Padaria nova + kit `ServerStorage.MoveisCidade` (em andamento), depois um prédio por vez: Café, Sorveteria, Mercadinho, Correios (bicicleta), Cinema, Biblioteca... Todo assento novo precisa de Seat "Lugar".

### Onda 1 — fundação jogável (fazer primeiro)
1. ~~Primeiros minutos~~ feito em 2026-12-19 (falta o teste no celular).
2. **Celular de verdade:** conferir toque no celular real (botão Construir, menus, X, cartão da família). O Studio não simula toque confiável; pedir ao usuário um teste curto quando houver novidade de toque.
3. **Salvamento:** só funciona no jogo publicado (DataStore). Há um problema aberto: em Studio o carregamento ficava "nil" (`Persistencia.estado`). Precisa ser verificado no jogo publicado (peça ao usuário um teste guiado) e corrigido se falhar.
4. ~~**Comida e fome (etapa 4)**~~ — DECISÃO DO USUÁRIO (2026-12-21): não existe estoque de comida; come direto na geladeira/fogão/fruta e paga na hora. Feito em 2026-12-21: animação de comer com sanduíche/tigela/maçã na mão (`Economia.Comendo`). A animação gerada tem 15 s; toca-se só o trecho 2,75–6,2 s.
5. ~~Vender, guardar, mover, girar e pintar móveis~~ feito em 2026-12-19 (falta testar a permissão com 2 jogadores). Necessário para a permissão "construir, vender e apagar" dos moradores.

### Onda 2 — filhos vivos (etapa 5) — o coração emocional
**2026-12-21 (v43, salvo, não publicado):** bebês engatinhando no lote FEITO. Script `ServerScriptService.Economia.BebesNoLote`; bebês em `workspace.Bebes.<Terreno>` (escala 0,45, ~1,9 de altura), andam com MoveTo/Pathfinding a 3,5, animação gerada rbxassetid://137002383302203, colisão com jogadores desligada (grupos Bebes/Jogadores). Menina = BebeMenina3 (cinza era só demora de textura no Studio); sexo = (id+UserId)%2, não salvo; etiqueta "Bebê N" (não há nome salvo). Orquestrador conferiu com fotos de lado e de frente. **v44:** escolha Menino/Menina ao adotar (diálogo no MenuPrincipal, campo `sexo` salvo no filho, validado no servidor; filhos antigos preenchidos pela regra antiga e salvos; card mostra "Bebê · Menina"). Conferido pelo orquestrador (diálogo e "Agora não"). A conferir: bebê de teste com todas as barras em 0 ("com fome") — ver se é dado de teste ou bug. Falta: nome do filho, sentado/dormindo/colo/mamadeira, destino pelos móveis, porta interna bloqueia passagem entre cômodos, teste com 2 jogadores e no publicado.
6. Bebê menino e menina aparecendo na casa, em tamanho de bebê, com animações simples (sentado, dormindo, engatinhando, no colo, mamadeira). As animações geradas antes não ficaram boas; preferir animações prontas do Roblox/Creator Store e poses simples. Bug: bebê menina fica com cabeça/peito/quadril cinza no Play do Studio (causa não confirmada; testar no jogo publicado).
7. Filhos andando pela casa (a cada 10–20 s escolhem um móvel; status guiam o destino; bebê fica no berço/engatinha; não saem do lote).
8. Sono, banheiro, higiene, diversão ligados aos móveis; escola; filho adulto sai de casa (etapas 5–7 do plano).
9. Decidir (orquestrador decide com base na qualidade) como criança/adolescente/adulto aparecem sem gerar avatares novos.

### Onda 3 — casa bonita e mundo vivo
10. **Catálogo de móveis (pedido do usuário em 2026-12-19, subiu de prioridade: é o pacote logo depois dos "primeiros minutos").** 3 linhas que combinam entre si (Fofa, Moderna, Madeira), cor principal e secundária escolhidas pela criança. Modelos em `ReplicatedStorage.ModelosMoveis`, nome `tipo_linha`.
    - Situação: lotes 1 e 2, loja e código feitos e testados no computador (ver seção 8). Lote 3 não começou.
    - Lote 1: geladeira, fogão, pia de cozinha, mesa de cozinha, cadeira, sofá de 1, 2 e 3 lugares, mesa de centro, rack de TV, TV, cama de solteiro e de casal.
    - Lote 2: vaso, chuveiro, banheira, pia de banheiro, guarda-roupa, berço, trocador de bebê, piniquinho, luz de teto, abajur, luminária de chão, luz de parede.
    - Lote 3 (sugestões do orquestrador): criado-mudo, cômoda, penteadeira, escrivaninha, estante, armário de cozinha, micro-ondas, cadeirão, caixa de brinquedos, tapetes, espelho, quadros, plantas, cortina, cesto de roupa, lixeira.
    - Código: loja por categoria com prévia e escolha de cor; colocar, mover, girar e vender; salvar as cores; móveis antigos dos saves viram modelos novos; luzes acendem.
11. Qualidade da construção: grade do telhado (4) x grade da parede (2) desalinhadas; detector de porta interna para laje; altura da parede (13 studs, decidir); cores e materiais.
12. Mapa: prédios faltantes (Utilidades, Livraria, Trabalhos, Pousada, comércio de bairro, Celeiro, Pomar, Parquinho, Quadra, pet shop, parque), faixas de pedestre, cercas, flores, semáforos. Trocar placas de rascunho pelos prédios.
13. Trabalhos: quadro de trabalhos, trabalho manual e rápido, estágio, trabalho do filho adulto, outros trabalhos.
14. Metas, missão do dia e recompensas mais variadas; som e música ambiente leves.

### Onda 4 — social e longo prazo
15. Visitas, morar junto testado com 2 jogadores, expansão do lote por nível (60 → 72 → 84 → 100), físico/academia, personalidade dos filhos, escadas e andares, eventos sazonais, concurso de casas.
16. Monetização (só no fim, com segurança de criança e PolicyService; nada de aleatório pago sem probabilidades).

## 6. Problemas conhecidos

- Studio: depois de várias sessões o viewport do Play fica 1×1 e o mouse automático para de funcionar. Solução que funcionou: reiniciar o Studio (as edições não salvas sobreviveram, mas salve antes). Em 2026-12-19 a janela ficou congelada numa imagem antiga e minimizar/restaurar não resolveu. Encolher a janela do Studio com MoveWindow também causou o 1×1 (2026-12-20): não fazer. Com 1×1 os botões "E" também não disparam, mas testes de servidor e salvamento funcionam. Não use o Device Simulator para testar toque (desenha errado e pode travar o Studio).
- **Mundo todo branco (2026-12-19, causa não confirmada):** apareceu uma vez no meio de um Play, com a interface normal. Continuou com Bloom e SunRays desligados, em outro ponto do mapa e em Plays novos desde a abertura, e o modo de edição parou de capturar imagem. Nenhum valor inválido em 14 mil objetos, memória e placa de vídeo normais. Parece trava do desenho do Studio; confirmar no jogo publicado.
- Bebê menina com partes cinza no Play do Studio (ver onda 2).
- (Explicado em 2026-12-19) `Persistencia.estado` nil no Studio era engano do teste: `require` dentro do `execute_luau` cria uma cópia separada do módulo. O salvamento lê e grava no Studio. Desde então o Studio usa um banco separado (`VilaFeliz_Teste_v1`).
- (Resolvido em 2026-12-19) Casa não guardada nas casas 1 a 3 se perdia ao voltar ao jogo.
- BillboardGui criado pelo cliente para a seta do tutorial não apareceu nas capturas do Play; a seta passou a ser desenhada na tela.
- Scripts "em rascunho" (Ver → Rascunhos → Confirmar): sempre conferir antes de publicar; avisar o usuário só se houver pendência.
- Pendências antigas (2026-12-18): efeito quando status chega a zero (indeciso), salvar status do jogador, faixa vermelha de corrida, atualizar o Doc do plano.

## 7. Regras de trabalho com o usuário

- O usuário fala em português do Brasil, simples, por voz (ignorar ruído). Responder curto e simples.
- Ele não quer aprovar cada pedaço: o orquestrador decide e registra. O usuário avalia o resultado no fim de cada entrega.
- NUNCA dizer "pronto" sem teste real. O usuário já ficou muito frustrado com isso. Diga o que NÃO foi testado.
- Salvar o lugar na nuvem (`save_place`) é permitido a cada marco concluído e testado. **Publicar** (Alt+P) só ao fim de uma entrega, com UMA pergunta ao usuário ("Publicar esta entrega para você testar?"). Se o usuário escrever na conversa uma regra nova ("pode publicar sempre"), siga e atualize esta seção.
- Não enviar dados pessoais do usuário a serviços externos. Prompts de geração ficam genéricos.
- Parar só os programas que o próprio agente iniciou (ex.: o Play).
- Pergunta ao usuário, quando precisar: em um parágrafo próprio no fim da mensagem, dizendo a ação e o alvo, sem links.

## 8. Registro de entregas e decisões do orquestrador

- 2026-12-19 — Pacote "primeiros minutos" pronto no Studio e salvo na nuvem, publicado em 2026-12-20: tutorial de 5 passos com seta e prêmio de 500 moedas, "Ir para casa", câmera vira para o lote, "Meus móveis" encolhe ao escolher, a última casa volta sozinha, "Qual casa?" com confirmação. Testado com mouse real no computador em 1411x644 (tutorial completo, pular, sair e voltar). Sem teste: toque no celular, telas pequenas no jogo, 2 jogadores, falha real de carregamento.
- 2026-12-19 — 39 modelos de móveis (lote 1) em `ReplicatedStorage.ModelosMoveis`, vistos por foto no editor.
- 2026-12-19 — Pacote "catálogo de móveis" (lotes 1 e 2, 75 modelos), salvo na nuvem (v21), publicado em 2026-12-20. Passou com mouse real: comprar com cor, colocar por clique e botão, mover, girar, pintar, guardar, vender, TV em cima do rack, recusa de sobreposição. Sair e voltar: 14 de 14 móveis iguais em lugar e cor.
  - Depois de reiniciar o Studio, passou: usar geladeira, fogão, pias, banheira, cama, sofá e vaso (barrinhas sobem; vaso com um botão só), luz de teto, luz de parede na parede, luzes sozinhas à noite, prévia da loja, 45 nomes antigos convertidos sem perda, 250 móveis num lote (3.011 partes, 16,7 ms por quadro no PC, igual ao lote vazio; o PC trava em 60 quadros, então não prova o celular), tutorial completo com os modelos novos (prêmio certo).
  - Corrigido: "Lote escolhido! Toque em Construir" aparecia junto com "Sua casa voltou!".
  - Aberto: no fim do tutorial o mundo ficou todo branco (só a interface aparecia). Ver seção 6.
  - Sem teste: celular e telas pequenas, 2 jogadores, save antigo real do jogo publicado.
  - 2026-12-20: publicado com Alt+P (aviso do Studio conferido). Esperando o teste do usuário: cenário branco, casa antiga, comprar e colocar sofá no celular. No Studio a imagem voltou ao normal no modo de edição.

- 2026-12-20 — Conserto pedido pelo usuário depois do teste ("texto sob a tela", "não consigo deletar paredes", "em cima da porta falta parede"). Salvo na nuvem, NÃO publicado.
  - Porta: peça agora tem 13 de altura (porta de 9 + parede em cima); casas salvas com a porta antiga viram a nova ao carregar. A porta nunca abria: agora abre sozinha perto de alguém (`PortasCliente`, só no cliente; no servidor segue fechada por causa da laje e do telhado).
  - Apagar: botão "Apagar" (tecla X) na barra de construir, peça fica vermelha; remote `ConstruirApagar`, `Construir.apagar`. Vale para parede, porta, janela, coluna, piso e quadrado de telhado. Devolve metade das moedas. Móvel pendurado volta ao inventário; móveis descem se o chão some (`Moveis.assentar`). Só dono e morador com permissão completa.
  - Textos: em tela baixa, avisos caíam sobre a barra de construir. Agora: avisos em cima, dica no título da barra, barra de 6 botões e cartões da esquerda somem enquanto constrói no celular.
  - Testado em jogo por pedidos ao servidor: apagar 13 peças, telhado 9 -> 8, luz volta ao inventário, sofá desce, recusas, atravessar a porta, casa antiga convertida. Console limpo.
  - 2026-12-20, depois de reiniciar o Studio: passou com mouse e teclado reais no computador: Apagar em parede (clique e botão vermelho) e em telhado, clique no vazio não apaga, construir por clique, recusa "Já tem uma peça aqui", porta gira e o boneco entra, casa volta ao pegar o lote. Console limpo.
  - Causa provável do "texto na tela": cada peça colocada empilhava até 3 avisos no meio da tela, tapando a casa. Agora o resultado aparece no título da barra; só erro vira aviso, em cima, sem repetir (no máximo 2 juntos).
  - Achado no desenho de celular (moldura 812x375 e 360x640 dentro do Play): em pé, o botão Construir ficava escondido atrás da barra; deitado, caía em cima de "Ir para casa". Corrigidos. O modo apagar tem botão próprio com lixeira.
  - Sem teste: toque em celular de verdade, 2 jogadores, casa antiga real do jogo publicado. Deitado, durante o tutorial, um aviso de erro cobre o cartão do tutorial por 2,5 s.

- 2026-12-20 — Usuário: "parece que o teto da casa fica no chão". Era o chão automático (`Casa.atualizarLaje`), de concreto claro e parando antes da parede.
  - Agora: madeira clara, vai até o meio da parede, peças grandes (1 em vez de 232 na casa dele) e um piso no vão não segura mais o quarto fechado. A mensagem aparece só quando o quarto fecha.
  - Conferido por conta (36x36 studs, sem sobra; com piso comprado desconta certo) e depois em jogo (ver a linha seguinte).

- 2026-12-20 — Decisão do usuário: NÃO quer piso automático bonito (já existe o piso para construir). O chão automático é só concreto cru, feio de propósito (substitui a madeira clara da linha acima).
  - Parede, janela e porta: mesma espessura (0,5) e mesmo acabamento, que passa 0,1 do topo e da base. O jogo centra a peça pela caixa total: tudo no gerador precisa ser igual dos dois lados (a maçaneta de um lado só deslocava a porta 0,1).
  - Porta: folha fina (0,2) com cor própria (verde-água, azul, grafite), dois painéis, maçaneta dos dois lados; abre para longe da pessoa pela quina (`PortasCliente` gira "Folha" e tudo que começa com "Porta").
  - Testado em jogo com a casa do usuário (54 peças, 2 móveis): concreto até a parede, quina sem mistura, porta abre para longe da pessoa, o boneco entra e sai pelo teclado, porta fecha. Os três níveis vistos no editor. Console limpo. Salvo na nuvem (v24 e seguinte), NÃO publicado.
  - A placa do lote some quando o lote tem dono (aparecia atravessando o chão da casa).
  - O Studio reiniciou sozinho no meio do trabalho e perdeu o que não estava salvo; o código foi refeito a partir do registro da conversa. Salvar na nuvem antes de testes longos.
  - Sem teste: celular de verdade, 2 jogadores, telhado com as peças novas.

- 2026-12-20 — Usuário: grama em cima dos lotes atravessa o piso. Causa: voxels de material Grass (com Decoration ligada) embaixo de 18 dos 20 lotes. Trocados por Ground no lote + 2 studs (574 -> 0 blocos; a forma do chão não mudou).
  - Visto na tela: lotes sem grama.
  - 7 árvores tinham o tronco dentro de lotes (6, 7, 8, 12, 13, 14, 18). Com o sim do usuário, foram para o lugar livre mais próximo (10 a 37 studs), com a copa fora dos lotes. Troncos em lote: 0 de 58. Um ipê ao lado do lote 5 também andou 4 studs (a copa passava por cima). Visto por foto.

- 2026-12-20 — Pedido do usuário: a barra de construir (e a de telhado) fica NO LUGAR da barra de 6 botões, em qualquer tela; "Sair" traz os 6 de volta (`BotoesToque`, variável `esconder`). Exceção: passos "cama" e "geladeira" do tutorial, em que a seta aponta para Móveis. Testado com mouse real (Construir, Telhado, Sair). Tirado o aviso verde do telhado, que repetia o título.

- 2026-12-20 — Porta (pedido do usuário): textura de madeira pintada com tabuinhas nos painéis; a folha é sólida fechada e aberta (só não colide nos 0,35 s em que gira) e o marco também. Testado andando contra a porta aberta: o boneco para encostado. Tudo salvo na nuvem, NÃO publicado.

- 2026-12-20 — Lotes sem o campo verde (pedido do usuário). Salvo na nuvem (v29), NÃO publicado.
  - O `TerrenoN` ficou invisível e desceu para o nível do chão (topo em y = 0). Casas salvas: a altura das peças é recalculada pelo lote (a altura guardada não é usada).
  - `Placa` agora é uma placa em pé ("LOTE LIVRE, Nº N, Toque aqui para morar!"), 28,5 studs do centro, do lado da rua; some quando o lote tem dono. O lote só é escolhido clicando na placa (ou E, ou o botão do celular).
  - Grade no chão (`GradeLote`, só no cliente) ao construir, fazer telhado ou colocar móvel. Botão Construir só aparece dentro do lote permitido (atributo `PodeConstruir`, folga de 2 studs); o modo desliga sozinho a 12 studs fora. Módulo do cliente: `ReplicatedStorage.LoteAqui`.
  - Amigo com permissão (Configurações > Moradores > Convidar): antes a ferramenta de construir só aceitava o dono e o telhado recusava o amigo. Corrigido: `Terrenos.doJogador` usa o lote do amigo quando a pessoa está nele; atributo `LoteAmigo`.
  - Testado: clique na placa, clique na grama não pega, casa do usuário (54 peças, base em 0,00), grade, sair do lote. Amigo só simulado (regra do servidor e tela), NÃO com 2 pessoas. Sem teste: celular, passo do tutorial "Entre no seu lote!".

- 2026-12-20 — Placas da cidade refeitas (o usuário reclamou forte da qualidade: texto esmagado e minúsculo). Salvo na nuvem, NÃO publicado.
  - Causa: SurfaceGui com tamanho fixo esticado na peça. Fábrica nova em `ServerStorage.FabricaPlacas` (só editor): moldura, painel em relevo, símbolo redondo, texto proporcional. `F.ajustar` baixa os pixels por stud porque o texto do Roblox para em 100 px.
  - Refeitas: 20 fachadas, 11 lousas, 3 cartazes do cinema, balcões, bilheteria, píer, cais, avenida, estacionamento, portas do hotel. As 8 plaquinhas em branco da loja de móveis ganharam nome, e os pedestais, móveis de verdade.
  - Ícones são emojis: o desenho pode mudar um pouco de um aparelho para outro.
  - REGRA: antes de entregar qualquer coisa visual, fotografar de perto e de frente. Placa lisa com texto no meio não passa.

- 2026-12-20 — HUD v3 + minimapa, pelo desenho que o usuário mandou. Salvo na nuvem (v32), NÃO publicado.
  - Esquerda sem cartões: véu escuro, dia/hora, moedas, nível, 5 medidores coloridos em linha, família; setinha recolhe. Direita: minimapa redondo com Configurações, Loja, Ir para casa e Chamar veículo encostados na curva (`Hud.direita`, `contornarMapa` em `BotoesToque`). "Empregos" saiu (já existe Trabalhos embaixo). No celular os botões viram ícones e o veículo ("Em breve") some.
  - Minimapa e mapa grande em `StarterPlayerScripts.MapaCliente` (toque no minimapa ou tecla V). Imagem atual rbxassetid://133161467773935 (gerar de novo com `.claude/ferramentas/minimapa.lua`): a cidade de verdade vista de cima por raios (1280 studs, centro X 0, Z -100, 1024 px). SE O MAPA MUDAR, GERAR A IMAGEM DE NOVO e atualizar a lista `LUGARES`.
  - Tudo que é ícone passa por `Tema.icone`. Para trocar o desenho por imagem, basta preencher `Tema.imagens[nome] = "rbxassetid://..."`.
  - Envio de imagem ao Roblox funciona no Studio com `AssetService:CreatePlatformContentAsync` (EditableImage).
  - "Qual casa?": ícones nos botões e altura conforme a lista. Tutorial no celular em pé fica abaixo da coluna.
  - Testado com mouse real no computador: lote pela placa, casa (54 peças), Loja, Trabalhos, Configurações, Ir para casa, recolher, família, Construir, mapa grande, arrastar o mapa. Celular só por moldura (812x375 e 360x640). Sem teste: toque real, 2 jogadores (ponto amarelo dos amigos).
  - Pedido do usuário (mesmo dia, v33): "Ir para casa" só aparece com casa (lote próprio ou de quem convidou) e os outros botões sobem; minimapa girando com a câmera foi testado e o usuário NÃO gostou: o mapa fica parado com o norte para cima (decisão dele, não reabrir); N menor; tirado o "+" das moedas até existir compra de moedas. "Chamar veículo" saiu (pedido do usuário: não existe ainda; volta quando existir).
  - Pedido do usuário (foto de referência): Configurações, Loja e Ir para casa viraram botões redondos só com ícone, grudados na borda esquerda do minimapa (`contornarMapa`). `MapaGui` desceu para a ordem 5 (botões por cima do mapa).
  - Nascer: o ponto fixo com a estrela preta saiu; 8 pontos invisíveis em volta do chafariz (`workspace.Nascimento`, raio 22 e 30, só em lugar livre), o Roblox sorteia um. Testado no Play: sem lote some, com lote volta;
  - FALTA: ícones por IA (Cloudflare Workers AI, FLUX.1 schnell). A chave está guardada fora do projeto, em ~/.vilafeliz/cloudflare_token (nunca copiar para o projeto nem para o jogo). Account ID guardado em ~/.vilafeliz/cloudflare_account (acesso ao modelo conferido).

Decisões do pacote de móveis:
- Compra pelo menu de qualquer lugar; a trava de distância vale só para empregos.
- Pintar custa 20 moedas; vender devolve metade; mover, girar e guardar são de graça.
- Depois de colocar, o painel fica pequeno para a criança ver a casa.
- O vaso tem só "Usar", que também senta (dois botões se tapavam).
- Luz de teto pode ser colocada antes de existir telhado (fica a 12 studs).

Decisões do pacote "primeiros minutos":
- Tutorial de 5 passos: lote, cama, construir uma peça, geladeira, comer. Dá para pular.
- Cama e geladeira do tutorial são presente, porque o estoque do dia é sorteado e podia não ter cama.
- Botão "Me leve até lá" dá o lote livre mais perto e leva a criança (da praça não se vê nenhum lote).
- Comprar na loja não tira mais o item das outras crianças.
- Se os dados não carregarem, a criança joga uma sessão provisória com moedas, sem gravar por cima do save.

- 2026-12-21 — v45 salva (não publicada): animação de comer (geladeira, fogão, fruta) testada com E real e fotos; pintar a porta (aba Arrumar, 20 moedas, salva com a casa) testado com mouse real e recarga; bebê com barras 0 = tempo de teste (não é bug); objetos de mão em `ServerStorage.ObjetosMao`; z-fighting: 650 faces afastadas 0,04 em workspace.Mapa (224 pares visíveis -> 0), SEM foto ainda. Ícones telhas/janela: cota grátis da Cloudflare acabou, refazer amanhã.
- 2026-12-21 — v46 salva (não publicada): bebê vivo. Nome da lista (20 por sexo + Sortear, `ReplicatedStorage.NomesFilhos`), bebê escolhe sozinho dormir no berço/brincar sentado/engatinhar, Colo (no braço do jogador ~20 s), Mamadeira com objeto na mão, Cochilar no berço (ou chão + dica), Banheiro no piniquinho/trocador, bebê atravessa portas do próprio lote (grupo Portas + PathfindingModifier). Orquestrador conferiu Colo com clique real e foto. Achados: bebê não tem ação que suba Higiene (barra fica em 0) — corrigir; botão "Comida" da barra está "Em breve" mas a comida já existe (geladeira) — resolver; cabeça do bebê no colo encosta no rosto. Lição: user_mouse_input usa coordenadas SEM a barra de cima (y da captura − 58).
- 2026-12-21 — v47 salva (não publicada): filhos maiores aparecem no lote (boneco R15, cabelo de peças `ServerStorage.CabelosFilhos`, cores de `Paletas`, aparência salva em `visual`, módulo `Economia.AparenciaFilhos`), dormem na cama, sentam no sofá, banho; escola com o filho sentado numa carteira da Escola; adulto "Pode ir" anda até a rua, acena e some; Banho do bebê; Banho/Dormir/Brincar dos maiores; botão Comida da barra com "Ir até a geladeira"/"Comprar geladeira". Testado só por números no servidor (a janela 3D do Studio congelou): FALTAM fotos e cliques reais de tudo isso — fazer depois de reiniciar o Studio.
- 2026-12-21 — Studio reiniciado pelo orquestrador (pedido do usuário). Conferido pelo orquestrador com cliques reais e fotos: criança aparece no lote (Mel, escala 0,7), botão Comida abre o cartão e "Comprar geladeira" abre a Loja na Cozinha, Banho da criança (higiene 0 -> 99), Escola (cartão "Na escola, faltam 2 min" e foto da Mel sentada numa carteira da Escola), "Pode ir" com confirmação: o adulto anda até a beira do lote e some em ~10 s, vaga livre. Achados: cabelo parece boina (artista-3d refazendo); cartão da Família corta a 2ª linha de botões e o rosto do cartão é de bebê em todas as fases; cartão Comida alto demais com espaço vazio (artista-2d). Sem foto: criança na cama/sofá e passando porta (a casa salva no banco de teste está vazia).
- 2026-12-21 — v49 salva (NÃO publicada): cabelos refeitos (cobrem a cabeça; Topete ainda alto/duro — refazer), cartão do filho em 2 colunas com todos os botões visíveis (1411x644, 812x375, 360x640 simulados), rosto por fase e sexo, cartão Comida sem vazio. Orquestrador conferiu o cartão do bebê no Play. Pendentes: Topete, ícones telhas/janela (cota da Cloudflare), celular real, 2 jogadores, publicado.
- 2026-12-22 — v53 salva (NÃO publicada): **modo construção refeito** pela imagem do usuário. Scripts novos: `ObraHud` (tela), `Tema.Obra` (desenho), `ObraEstado` (ponte), `PecasObra` (lista e preços das peças), `RealceObra` (contorno), `Construcao.Historico` (desfazer/refazer), pasta `ReplicatedStorage.PecasPrevia`; `FerramentaConstruir` e `PainelMoveis` reescritos. Remotes novos: ObraHistorico, ConstruirPintar, MoveisComprarColocar. Atributos: ModoObra, ObraAltura, PodeDesfazer, PodeRefazer. Peças ganharam cor (CorId, salva como `cor`) e pisos Cerâmica, Carpete, Pedra e Grama. Ícones brancos: `arte/obra/desenhar_icones.py` (vetor, sem IA).
  - Testado com mouse e teclado reais (1411x644): arrastar 8 paredes, casa fechada com piso, 4 janelas, porta e telhado; pintar; comprar, mover, pintar móvel; apagar telha; desfazer/refazer com as moedas conferidas; sem moedas; longe de casa; sair do lote; tutorial 1 a 5; sair e voltar com 38 peças e cores iguais. Console sem erros.
  - Celular só por moldura (812x375 e 360x640). Sem teste: toque real, 2 jogadores (amigo com permissão), publicado, desfazer de guardar/vender/girar móvel por clique, painel de pintar em celular na tela nova.
  - Teclas: B construir, T telhado, M móveis, U arrumar (era N, que também abria Moradores), P pintar, X apagar, R girar, Z desfazer, Y refazer, 1 a 9 cartões.
  - O teste de jogador novo gravou por cima da casa do banco de TESTE do Studio (o banco de verdade não foi tocado).
- 2026-12-21 — PUBLICADO (v49) com o sim do usuário; aviso "Vila Feliz foi publicado no Roblox" conferido na tela. Esperando o teste do usuário no celular. Lição: após reiniciar o Studio, o aviso "Arquivo de recuperação automática" bloqueia o Alt+P (clicar Ignorar quando a versão da nuvem for mais nova).
- 2026-12-21 — v50 salva (NÃO publicada): botão Comida removido (barra: Construir 1, Inventário 2, Trabalhos 3, Família 4); colo de verdade (prompt "Pegar no colo" no bebê/criança, sem limite, botão "Soltar <Nome>" e E, desce ao sair do lote); criança/adolescente/adulto com visual do Roblox (mini versão do visual do dono); guarda-roupa "Vestir filho" com "Igual à minha roupa de agora" e "Ver minhas roupas do Roblox" (pede permissão). Orquestrador conferiu com tecla/clique real e fotos: barra, pegar bebê com E, andar 32 studs com ela no colo, Soltar por clique (andou 23 studs sozinha depois), criança com visual Roblox, criança no colo, tela do guarda-roupa, "Igual à minha roupa de agora" ("Mel está com a roupa nova!"). Sem teste: janela de permissão do Roblox e lista de visuais salvos (não aparece no Studio), celular, 2 jogadores. Lição: Play com viewport 1x1 -> clicar nas abas "Servidor" e depois "Cliente" (mouse do Windows) destrava.

(O orquestrador acrescenta aqui, de cima para baixo, uma linha por ciclo: data — o que foi feito — como foi testado — o que ficou pendente.)

- 2026-12-19 — v17 publicada: botão Construir, trava de lote, anti-empilhar, X dos painéis, cartão da família no celular. Testado no computador com mouse real; toque no celular sem teste.

### 2026-12-20 — Interiores da vila refeitos (v34 a v40)
- Padaria, Mercadinho, Cinema, Biblioteca, Café, Sorveteria, Correios, Papelaria, Restaurante, Clube, Banco, Prefeitura, Escola (2 salas do térreo), Loja de Surf, Hotel (saguão), VilaPizza (salão) e 3 quiosques: cada um com `InteriorNovo` e cópia do antigo em `ServerStorage.Backups.<Predio>_antes_2026_12_20`.
- Kits: `ServerStorage.MoveisCidade` (com Seat) e `ServerStorage.LuminariasCidade`.
- Usuário autorizou apagar móveis velhos e pôr os novos. Método: artista monta rascunho fora do mapa e lista o que sai; orquestrador confere a contagem, faz backup, troca e testa sentar no Play.
- 50 Seats estavam com CanTouch=false (ninguém sentava): corrigidos. Regra: Seat sempre CanTouch=true.
- Detalhes e pendências em MAPA-MELHORIAS.md.

## LISTA DAS 22H (pedidos do usuário em 2026-12-20, testando no celular a versão publicada) — FAZER PRIMEIRO
Fotos do usuário em `arte/feedback/2026-12-20_*.jpg`. Ordem de prioridade:

**STATUS 2026-12-21 (v42 salva na nuvem, NÃO publicada):** itens 1 a 12 feitos e conferidos pelo orquestrador com Play e fotos (cadeira do Café/Pizza, banco da praça com 2 bonecos, coreto, porta do Terreno17, quina do Café, píer, painel Pintar com troca de cor e Cancelar, 3 abas Construir/Móveis/Arrumar, Guardar e Vender da cama: +200 moedas). Decisões: porta só o dono abre; bancos com 2 Seats refeitos pelo orquestrador (eixo da tábua); z-fighting corrigido no Mapa inteiro sem backup (usuário autorizou), +0,04 na peça de menor face, 4 passadas, sobraram 16 pares; botão Móveis saiu da barra (5 botões), teclas M=Móveis, N=Arrumar; Construir aparece fora do lote para quem tem lote. Falta: celular real, 2 jogadores reais, pintar porta (CorFolha não ligado), ~44 Seats sem encosto (cinema) sem foto, 16 pares de z-fighting, ícone de telha bonito (geradorImagem), ícone "loja" com cadeado em outros lugares.

1. **Sentar está bugado em todo o mapa.** No celular o boneco senta torto, meio fora do assento, de lado ou flutuando (Pizzaria e Café nas fotos). Causa provável: o Seat "Lugar" foi posto no centro do Corpo/modelo e não no centro do assento estofado; altura e frente erradas em alguns. Fazer: para cada Seat do mapa, alinhar ao centro do assento real (peça Assento/Estofado), topo do Seat = topo do estofado, LookVector = frente (oposto ao encosto). Conferir com **foto do boneco sentado** (Play, câmera de lado e de frente), não só com "SeatPart ~= nil". Começar pelo kit `ServerStorage.MoveisCidade.CadeiraCafe`, cadeiras da VilaPizza, Café e banco da praça.
2. **Banco da praça não cabe dois jogadores.** Fotos: o boneco senta na ponta do banco, com as pernas fora. Fazer: todo banco longo (praça e calçadas) com 2 Seats lado a lado, centrados em cada metade do assento, virados para fora do encosto. Testar com 2 bonecos (Play com 2 jogadores no Studio) sentados juntos.
3. **Mesa desproporcional.** No Café (foto) a mesa ficou pequena e baixa perto das cadeiras, e o tampo parece solto. Fazer: mesa do kit (`MesaCafeRedonda`, `MesaCafe2Lugares`) e mesas da Pizzaria na escala certa: tampo na altura do peito do boneco sentado (~3,5 a 4 studs do chão), maior que o espaço entre as cadeiras, e cadeiras a ~0,5 stud da borda. Trocar em todos os prédios que usam essas mesas.
4. **Luminárias quase encostando na mesa.** Os Pendentes (kit `ServerStorage.LuminariasCidade.Pendente`) ficaram baixos demais (foto do Café e da Pizzaria). Fazer: subir todos os pendentes do mapa para a cúpula ficar a pelo menos 8,5 studs do chão (ou 2 studs abaixo do teto, o que for mais alto), encurtando o fio; corrigir o kit também.

Como entregar: corrigir o kit primeiro, depois aplicar no mapa (código que percorre todos os `InteriorNovo` + bancos da praça). Testar com fotos do boneco sentado de lado e de frente em: Padaria, Café, Pizzaria, Clube, banco da praça (2 bonecos). save_place a cada etapa. Publicar só com o "sim" do usuário.
5. **Quinas piscando (z-fighting) em vários prédios.** Foto `arte/feedback/2026-12-20_quina_piscando.jpg` (Café, quina da parede de madeira com a parede branca): duas faces no mesmo plano, a tela alterna entre uma e outra. Fazer: script que percorre `workspace.Mapa` e acha pares de peças com faces coplanares que se sobrepõem (mesma normal, distância < 0,01 stud, áreas que se cruzam); na peça de acabamento/externa, afastar a face 0,02 a 0,05 stud (aumentar o tamanho nesse eixo ou deslocar), sem mudar o desenho. Relatar quantos pares foram corrigidos por prédio e fotografar de perto 3 quinas antes/depois (Café incluído). Cuidado: não mexer em lotes, ruas e terrenos de casa.
6. **"Arrumar a casa" e colocar móveis devem ficar dentro do menu Construir.** Foto `arte/feedback/2026-12-20_menu_moveis.jpg`: hoje existe o botão "Móveis" na barra de baixo com o painel "Meus móveis" ("Ir para a loja" e "Arrumar a casa"). Fazer (codificador + artista-2d): o painel do botão **Construir** ganha abas no topo: **Construir** (paredes, pisos, como hoje), **Móveis** (meus móveis guardados, para colocar; vazio mostra "Ir para a loja") e **Arrumar** (modo mover, girar, pintar, guardar e vender, que hoje é "Arrumar a casa"). Tirar o botão "Móveis" da barra de baixo; a barra fica Construir, Inventário, Comida, Trabalhos, Família. Construir só aparece para quem tem lote (como hoje); sem lote, quem tentar vê "Escolha um lote primeiro". Não mudar regras de compra/venda/permissão. Testar com cliques reais: abrir Construir → cada aba → colocar 1 móvel → arrumar (mover/girar) → fechar; e na tela de celular 812×375.
7. **Painel "Pintar o móvel" ruim no celular.** Foto `arte/feedback/2026-12-20_pintar_movel.jpg`: as cores ficam embaixo numa área pequena com barra de rolagem; o painel fica por cima do "Meus móveis" (que aparece transparente atrás) e da barra de missão. Fazer (artista-2d): no celular deitado, layout **lado a lado**: prévia do móvel à esquerda, grade de cores à direita (todas as cores visíveis sem rolar, bolinhas de ≥44 px), seletor "Cor principal / Cor secundária" como 2 abas no topo da grade, botões "Pintar (20 moedas)" e "Cancelar" embaixo, largura toda. Ao abrir o Pintar, esconder o painel de trás (não empilhar). Sem rolagem. Testar em 812×375 e 1411×644 com clique real: escolher cor principal, trocar para secundária, escolher, Pintar, conferir a cor no móvel e o desconto de 20 moedas.
8. **Mensagens de erro do telhado parecem que o jogo quebrou.** Foto `arte/feedback/2026-12-20_telhado_erro.jpg`: dois cartões grandes com X vermelho no meio da tela ("Não deu para fazer o telhado: área vazia" e "...precisa de paredes em volta"), empilhados e tapando a casa. Fazer (artista-2d + codificador):
   - Trocar por **uma dica amigável só**, pequena, perto da barra do telhado (não no meio da tela), com ícone de lâmpada/casinha e cor suave (sem X vermelho), some sozinha em ~3 s; nunca empilhar (uma nova substitui a anterior; não repetir a mesma).
   - Texto que diz o que fazer, não o erro: "Arraste por cima de uma casa com paredes em volta 🏠" / "Feche as paredes da casa antes do telhado".
   - Melhor ainda: **prevenir**: enquanto arrasta, a área do telhado fica verde quando dá certo e laranja quando falta parede, com a dica embaixo; e destacar as paredes que faltam se der.
   - Aplicar o mesmo estilo a todos os avisos de erro do modo construção (padrão no `Tema`: aviso "dica" vs aviso "erro grave").
   - Testar com clique real: arrastar telhado no vazio, arrastar sobre casa aberta, arrastar sobre casa fechada (deve dar certo), no celular 812×375.
9. **Janelas da construção.** Foto `arte/feedback/2026-12-20_janelas.jpg`: a janela começa quase no chão e é baixa, com moldura grossa dos lados. Fazer (artista-3d na peça + codificador se a peça for gerada por código):
   - Peitoril mais alto (vidro começando a ~3 studs do chão, altura de mesa) e janela mais alta (topo ~1 stud abaixo do topo da parede).
   - Vidro na **largura total** do pedaço de parede (sem moldura lateral grossa).
   - **Janelas lado a lado viram uma "super janela"**: quando há janela no vizinho da mesma linha, esconder as molduras de encontro, para o vidro ficar contínuo (fazer no código de colocação: ao pôr/apagar, atualizar as molduras dos vizinhos).
   - Vale para todas as cores e estilos de janela; não mudar preço nem regras.
   - Visto também na foto (corrigir junto): no modo construção aparece "Toque no seu lote e aperte Construir" e o botão verde "Construir" ao lado, confuso para quem já está construindo; e o ícone do botão "Janela" é um tijolo vermelho (parece parede). Revisar o texto da dica por etapa e trocar o ícone da Janela por uma janela (pedir ao geradorImagem se não houver desenho).
   - Testar: pôr 1 janela, pôr 3 janelas seguidas (vidro contínuo), apagar a do meio (molduras voltam), fotografar de frente e de perto.
10. **Portas: cores estranhas e abrir/fechar.** Foto `arte/feedback/2026-12-20_portas.jpg`: as portas da construção saem azul-marinho, azul e verde-água com material de vidro/gelo, parecendo erro.
   - Visual (artista-3d): porta de madeira (Material Wood) com almofadas, maçaneta dourada e batente; cor padrão madeira clara. O jogador **pode** trocar a cor pelo "Pintar" (aba Arrumar), na paleta pastel e nos tons de madeira; nada de material vidro na folha da porta (vidro só em visor pequeno, se tiver).
   - Abrir/fechar (codificador): ProximityPrompt "Abrir"/"Fechar" na tecla **E** (no celular aparece o botão de tocar), distância ~6 studs. **Só o dono do lote** vê o prompt e consegue abrir/fechar; para os outros a porta fica fechada e sólida. Validar no servidor (não confiar no cliente). A porta gira 90° na dobradiça com tween curto (~0,3 s) e fica sem colisão aberta. Estado aberta/fechada não precisa salvar (começa fechada).
   - Decisão pendente para o usuário mais tarde: se familiares/amigos com permissão de morador (LoteAmigo) também podem abrir. Por enquanto: só o dono, como ele pediu.
   - Testar: dono abre e fecha com E (Play), segundo jogador (Play com 2 no Studio) não vê o prompt e não atravessa; foto da porta nova de frente e de perto.
11. **Coreto da praça baixo demais (bate a cabeça).** Foto `arte/feedback/2026-12-20_coreto_baixo.jpg`: o teto do coreto fica na altura da cabeça do boneco. Fazer (artista-3d): aumentar a altura das colunas para o teto ficar a ≥ 10 studs do piso do coreto (subir teto, cúpula e enfeites juntos, sem mudar a posição nem o diâmetro, para não mexer no desenho da praça). Aproveitar para trocar as bolinhas soltas penduradas (bolas brancas/coloridas flutuando na borda) por lanterninhas presas por fio curto. Conferir também outras coberturas do mapa com o mesmo problema (quiosques, toldos, pergolados, marquises): nenhum teto andável abaixo de 9 studs. Foto do boneco dentro, de lado.
12. **Grade não bate com as peças + fantasma verde quase invisível.** Foto `arte/feedback/2026-12-20_grid_fantasma.jpg`: as paredes não ficam em cima das linhas brancas da grade do lote (ficam deslocadas/no meio das casas), e o fantasma verde de "onde vai colocar" está muito transparente e parece uma faixa solta no ar.
   - Grade (codificador): a grade desenhada e o encaixe (snap) da construção têm que usar **a mesma origem e o mesmo passo**: paredes sempre em cima de uma linha da grade (de cruzamento a cruzamento), pisos sempre preenchendo exatamente um quadrado. Conferir a origem (canto do lote vs centro), o tamanho da célula e a espessura da parede (centro da parede na linha). Corrigir a grade OU o snap, o que for a fonte certa, e reposicionar as construções que já existem (salvas) se ficarem desalinhadas — sem perder nada do jogador; testar com a casa do Terreno17 (54 peças) e voltar com "ultima".
   - Fantasma (artista-2d/codificador): bem mais visível: transparência ~0,35 (não 0,8), cor verde viva quando pode e vermelha quando não pode, contorno (SelectionBox/Highlight) e preso ao chão na célula da grade, nunca flutuando.
   - Testar com clique real (ver .claude/guias/testar.md sobre a mira do fantasma): pôr parede em 3 lugares e piso em 2, foto de cima mostrando tudo em cima das linhas; foto do fantasma visível no celular 812×375.

- 2026-12-22 — PUBLICADO (v53, junto com v50 a v52) com o sim do usuário; aviso "Vila Feliz foi publicado no Roblox" conferido na tela. Criação em equipe está desligada no Studio. Esperando o teste do usuário no celular (tocar no chão, Construir). O tutorial foi testado nos passos 1 a 4; o lanche do passo 5 e o prêmio ainda não.

- 2026-12-22 — v54 salva (NÃO publicada): Loja e Família em tela cheia de vidro (`LojaCliente`, `FamiliaCliente`, `Tema.Telas`, `ReplicatedStorage.VitrineFilhos`, folha de ícones `icones_menus.png`); `LojaMoveis` apagado, `MenuPrincipal` e `MoveisUI` enxugados; janela de confirmação no mesmo estilo (vale para o jogo todo).
  - Conserto: levar o mouse até "Colocar" arrastava o móvel para fora do lote (era a falha solta do pacote anterior). `PainelMoveis` guarda o último lugar bom e procura lugar livre ao abrir.
  - Colo: animação só de tronco e braços (`rbxassetid://79895061916422`, cópia em `ServerStorage.Animacoes`), feita da antiga tirando as pernas.
  - Testado com mouse e teclado reais (1411x644): comprar (-48), colocar pela Loja, sem moedas, sem lote, mamadeira (-2), cochilar, prêmio do dia (+20), adotar com nome, colo de longe, andar, soltar, comer com bebê no colo, sair do lote; tutorial inteiro até o prêmio (+500). Celular só por moldura (deitado e em pé). Filhos maiores vistos com dados de mentira.
  - NÃO testado: toque real, 2 jogadores, publicado, "Pode ir", escola/estágio pela tela nova, controle de videogame.
  - Falta no estilo novo: Moradores, Casas, Configurações, guarda-roupa, HUD.

- 2026-12-22 — v55 salva (NÃO publicada): barra de baixo e Inventário removidos; `BotoesToque` com Construir e Trabalhos embaixo do minimapa (`Hud.direita().botao`); `MenuPrincipal` apagado; Trabalhos em tela de vidro (`TrabalhosCliente`) com "Ir até lá" (`ToqueAcao "ir_quadro"`); cerca do colo em `ColoCliente`; mira tirada do `ObraHud`; Soltar no centro, embaixo; seta do tutorial aponta para a linha da Família.
  - Testado com mouse e teclado: os 4 lados do lote seguram (parou a 0,5 da borda), soltar na beirada (bebê 3,7 para dentro), teleporte com bebê, trabalho rápido até o pagamento (+50 e meta +200), tutorial de jogador novo nos passos 1 e 2 e a seta final. Celular: Trabalhos por moldura; o HUD no celular só por conta, não visto.
  - Achado: o quadro de trabalhos da cidade é só uma placa de tijolo lisa, sem desenho nem texto. Precisa de arte.

- 2026-12-22 — v56 salva (NÃO publicada): minimapa, botões em volta e Construir/Trabalhos subiram para a altura da barra do Roblox (pedido do usuário). `Hud.direita().y` usa `GuiService.TopbarInset`: se o canto não estiver livre, volta para baixo. Lista de jogadores do Roblox desligada (abria em cima do mapa). Cliques testados no Studio; celular não visto.

- 2026-12-22 — PUBLICADO (v56, junto com v54 e v55) com o sim do usuário; aviso "Vila Feliz foi publicado no Roblox" conferido na tela. Esperando o teste no celular: minimapa e botões à direita, colo na borda do lote, comprar e "Colocar na casa".

- 2026-12-22 — Ícone do jogo trocado pelo usuário e já no ar (conferido no Roblox; cópia em `arte/perfil/icone_oficial.png`). Nada mudou no jogo depois da v56 publicada. A consulta pública do jogo responde sem nome: pode estar privado (não confirmado).

- 2026-12-22 — v57 salva (NÃO publicada, NÃO vista): quadro de trabalhos novo em `workspace.Cidade.QuadroVisual` (letreiro, telhado, mural com Rápido e No ritmo, lampiões, vasos, piso). O bloco `QuadroTrabalhos` antigo ficou invisível, só com o botão E. Montado sem foto: a visão do Studio travou (viewport 1x1) e minimizar/reabrir não resolveu. Conferido por conta: textos cabem, dá para andar até o mural, sem erros. FALTA: reiniciar o Studio, fotografar de frente, lado, trás e de noite, testar o E (não abriu com a visão travada) e só então publicar.

- 2026-12-22 — v58 salva (NÃO publicada): quadro de trabalhos visto e corrigido (letreiro na frente do telhado, dos dois lados; coração atrás; tachinhas nos cantos). O botão E tinha parado (o mural tapava a linha de visão): `RequiresLineOfSight=false`. Trabalho no ritmo: antes o E reabria a tela Trabalhos por cima do minijogo; agora os prompts somem durante o turno, visual de vidro e frases mais claras.
  - Testado no jogo: "Ir até lá", E, trabalho no ritmo até pagar (+84 e meta +200), sem erros; quadro visto de frente, lado, trás e de noite. Não testado: celular e 2 jogadores.
  - Achado: o monitor dormindo deixa a visão do Studio 1x1. Acordar a tela resolve; reiniciar o Studio não resolve.

- 2026-12-22 — Trabalhos novos em [PLANO-TRABALHOS.md](PLANO-TRABALHOS.md) (pedido do usuário; hamburgueria cortada por ele). Pacote 1 em andamento: pizzaria e restaurante. Terrenos da delegacia e do quartel ainda sem o sim dele.

- 2026-12-22 — v59 salva (NÃO publicada): garçom na pizzaria e no restaurante. `TrabalhosLista` (trabalho novo entra ali), `Economia.ServidorGarcom`, `GarcomCliente`, tela `TrabalhosCliente` por cartões, `ServerStorage.PessoasCidade` (8 clientes, 2 cozinheiros, roupas oficiais do Roblox) e `PratosTrabalho` (6 pratos). 15 por prato, +5 se servir em 25 s; 5 pratos = 1 turno (meta e 2 XP); parado 2 min sai sozinho.
  - Lições: botão E só aparece com o alvo na tela; em salão pequeno a câmera se espreme e o botão some. Solução: `arrumarSalao` (prédio não empurra a câmera, o que tapa fica transparente, cadeiras não prendem). `DevCameraOcclusionMode` não pode ser mudado por script. Com vários botões de E perto só aparece um: ligar só os que servem.
  - Paredes de 6 prédios tinham `CanQuery` desligado (câmera atravessava): religado nas peças grandes.
  - Testado: teclado e robô de teste, 10 e 11 pratos em 75 s, prato errado não tira moeda, sair com prato na mão, sair por ficar parado, telas em formato de celular. NÃO testado: 2 jogadores, toque real, publicado, faixa "trabalhando" em tela de celular.
  - Próximo: pescador; depois carro + policial; depois bombeiro (delegacia e quartel usam terrenos vazios: pedir o sim do usuário).

- 2026-12-22 — PUBLICADO (v59, com v57 e v58) com o sim do usuário; aviso conferido na tela. O usuário também autorizou usar os dois terrenos vazios perto da praça para a delegacia (X -227..-172, Z -137..-85) e o quartel dos bombeiros (X -227..-172, Z 15..67). Seguindo com o pescador.

- 2026-12-22 — v60 PUBLICADA: pescador no píer. `Economia.Turno` (regras comuns de todo trabalho novo), `Economia.Pesca` (álbum, salvo no campo `peixes`), `ServidorPesca`, `PescaCliente`, `Tema.FaixaTrabalho` (faixa comum), `PeixesLista` e `PeixesTrabalho` (8 modelos), `workspace.Cidade.BarracaPesca`.
  - Valores: sardinha 8, palhaço 12, baiacu 15, estrela 18, atum 22, polvo 30, dourado 80, bota 2; +10 na primeira vez de cada.
  - Garçom: pegar e entregar agora é um botão grande na tela (`GarcomAcao`), sem ProximityPrompt, que sumia com o cliente atrás da câmera. Parede colada na câmera também some.
  - Testado: pesca 110 s (20 pescados, 322 moedas), puxar cedo, andar com a linha, sair, álbum volta depois de reentrar; garçom por robô 9 e 12 pratos em 70 s sem nenhuma falha, mais clique e E de verdade. NÃO testado: 2 jogadores, toque real, publicado, botões da pesca em tela de celular.
  - Quadro da cidade ainda mostra só pizzaria e restaurante: refazer com os 5 quando policial e bombeiro ficarem prontos.
  - Próximo: carro + delegacia + policial.
- 2026-12-22 — v61 PUBLICADA: policial. `Predios.Delegacia` (cela, mural, 2 vagas), `Economia.Carros` (carro de trabalho, serve para o caminhão), `Economia.MalhaRuas` (pontos das ruas, serve para os fogos), `ServidorPolicia`, `CarroCliente`, `PoliciaCliente`, pontos vermelhos no minimapa.
  - Valores: 40 por bandido, 2 bandidos por policial, voltam em 5 s, nascem a 130-300 studs, cela 18 s. Carro 58 studs/s, não capota, para na beira do mar.
  - Tela Trabalhos: 4 cartões em 2x2. Seta da borda fica acima da faixa quando se está trabalhando (`Tema.Tutorial`).
  - Testado (cliques e teclas reais): ir, pegar com E, entrar, dirigir, prender de carro e a pé, chamar viatura, descer, sair dirigindo, beira do mar, noite, cela; robô 120 s: 11 bandidos, 440 moedas, sem travar, sem erros. NÃO testado: 2 jogadores, toque real, publicado, seta em tela de celular.
  - Próximo: quartel + caminhão + bombeiro; depois quadro da cidade com os 5.
- 2026-12-22 — v62 (publicada junto com a v63): bombeiro. `Predios.Quartel` (garagem, torre com sino, dálmata), `VeiculosTrabalho.Caminhao`, `ServerStorage.FogosTrabalho` (lixeira, caixas, arbusto, churrasqueira, barraquinha), `Economia.LugaresFogo` (61 calçadas livres), `ServidorBombeiro`, `BombeiroCliente`, `Carros.chamar`, pontos laranja no minimapa. Quadro da cidade com os 5 cartazes.
  - Valores: 40 por fogo, 2 fogos por bombeiro, 2,6 s de água, alcance 48, volta em 4 s, a 120-300 studs. Dois caminhões no mesmo fogo: os dois ganham (se cada um ajudou 20%).
  - Dentro do caminhão, E joga água (segurar); descer é pelo botão ou pelo pulo.
  - Testado: caminho completo com cliques, água pelo botão e pelo E, descer, chamar de longe, sair dirigindo, noite, beira do mar, botões em escala de celular; robô 120 s: 9 fogos, 360 moedas, sem travar; policial conferido de novo. NÃO testado: 2 jogadores, toque real, publicado.
  - Os 5 trabalhos pedidos estão prontos. Próximo: visual novo em Moradores, Casas, Configurações e guarda-roupa.
- 2026-12-22 — v63 PUBLICADA (com o sim do usuário; aviso conferido na tela): minimapa e mapa grande com desenho novo da cidade, etiquetas "Polícia", "Bombeiros" e "Trabalhos" (era "Empregos"). Telhado da delegacia azul e do quartel vermelho. Consertado: guias da calçada da Loja de Móveis que atravessavam a rua. Esperando o teste do usuário no celular: dirigir e segurar "Jogar água".
- 2026-12-22 — v64 (publicada junto com a v65): Configurações em tela cheia de vidro (`ConfigCliente`: Casas, Moradores, Jogo) e "Qual casa?" (`EscolhaCasa`) no mesmo estilo. Antes a engrenagem abria só "Minhas casas". Painéis antigos em `ServerStorage.Backups.Paineis_antigos_v63`.
  - Miniatura 3D de cada casa guardada (`Tema.Casinha`; dados de `Persistencia.desenhoDe`; móveis só aparecem se não tem telhado).
  - Opções salvas: `Economia.Opcoes` (campo `opcoes`, atributos `Op_leve` e `Op_nomes`, remote `OpcaoMudar`). "Ficou preso?" = `ToqueAcao "praca"`. O jogo não tem som nenhum: sem controle de volume.
  - Convite de amigo abre a tela sozinho, menos em outra tela cheia, trabalhando ou dirigindo (aí é só um aviso).
  - Testado: cliques reais em guardar, usar, trocar parte, chaves, praça, Sair, H e N; opções e casa voltaram ao reentrar; PC e tamanho de celular deitado e em pé. Lista de pessoas e convite só com dados de mentira. NÃO testado: 2 jogadores (convidar, aceitar, tirar), toque real, publicado.
  - Falta no estilo novo: guarda-roupa.
- 2026-12-22 — v65 PUBLICADA (com a v64): conserto do colo (achado pelo usuário no jogo publicado). Soltar e pedir para pegar durante a descida (0,5 s) deixava a marca `coloPedido` presa: "já está no seu colo" para sempre. Agora `noColo(info)` em `BebesNoLote` olha a atividade e o pedido de verdade, sem marca guardada; pedido feito na descida espera e roda depois.
  - Testado com 2 bebês: soltar e pegar na hora, trocar de bebê, soltar enquanto sobe, 6 trocas rápidas, botão Colo da Família, tecla E, clique em Soltar, morrer com o bebê no colo.
- 2026-12-22 — v66 PUBLICADA: primeiros sons do jogo. `ReplicatedStorage.Sons` (lista e como tocar, API nova de áudio) e `SonsCliente` (quando tocar; só escuta atributos e pastas).
  - Tem: clique, moeda, compra, nível, prêmio, construir, apagar, móvel, porta, comer, risada de bebê, motor, sirene de brinquedo (5 s sim, 5 s não), água, fogo, vapor, prender bandido, prato, pesca, passarinhos de dia, grilos de noite, mar na praia, fonte da praça. Chave "Sons" em Configurações > Jogo (`Op_sons`, salva).
  - Origem: só Pro Sound Effects (acervo licenciado) e sons do próprio Roblox. Ninguém ouviu ainda: volumes calculados por medida, o usuário precisa dizer o que incomoda.
  - Testado: cada som confirmado tocando na hora certa, volume medido no ouvido do jogador, chave liga e desliga. Prato do garçom e apito do policial não foram repetidos com som. NÃO testado: ouvir de verdade, celular, 2 jogadores, publicado.
  - Não tem música de fundo (perguntar se quer). Próximo: guarda-roupa no estilo novo.
- 2026-12-22 — v67 PUBLICADA: guarda-roupa em tela cheia de vidro com provador 3D (`VestirCliente`): pessoas à esquerda, boneco no meio, roupas à direita, botão "Vestir". Agora veste também o próprio jogador (id 0 em `ServidorRoupas`), porque quem só tinha bebê caía num beco sem saída. Botão do móvel: "Trocar de roupa".
  - A roupa do jogador vale até sair do jogo (volta se ele morrer); não troca trabalhando nem com bebê no colo; o tamanho do corpo não muda. A do filho continua salva.
  - Testado com cliques reais: abrir pelo móvel com E, provar, vestir você, vestir filho criança (fase de teste, já retirada do código), bebê avisa, morrer e voltar, visual que não existe, longe do móvel, PC e celular deitado e em pé. NÃO testado: permissão do Roblox com a conta do usuário e a lista real de visuais dele, toque real, 2 jogadores, publicado.
  - No banco de TESTE do Studio o filho 2 (Theo) ficou como criança; não afeta o jogo publicado.
  - Com isso todas as telas do menu estão no estilo novo.
- 2026-12-22 — v68 PUBLICADA: primeiros minutos refeitos. Passos: lote, casa, bebê, colo, berço (`Economia.Tutorial`, `TutorialCliente`). Do zero ao fim em 44 s só com cliques de robô.
  - Casas prontas de presente para quem não tem casa (`Construcao.CasasProntas`: Casa Fofa, Casa do Mar, Cabana; ids "pronta1..3" em `CasasAcao "escolher"`), na tela "Qual casa?". Quem já tem casa não ganha.
  - Uma ordem por vez: a missão do alto só aparece depois das dicas; a etiqueta da seta não cobre mais o cartão. O jogo começa às 8h (`Tempo`, base 140), não mais no escuro.
  - PEDIDO DO USUÁRIO: dentro de casa o telhado some só para quem está dentro (`CasaDeBoneca`). Colocando móveis, somem também as paredes do lado da câmera; a mira atravessa.
  - Consertado: missão "Construir o primeiro quarto" não contava quarto com piso (usa agora `Lajes:GetAttribute("Dentro")`). Atenção: "Lajes" é o CHÃO de cimento, não o teto.
  - Testado: casa pronta nos dois sentidos de lote, lote vazio, casa sem piso, pedir outra casa pronta (recusa), reentrar. NÃO testado: toque real, criança de verdade, 2 jogadores, publicado.
  - Teste de jogador novo (`ServerStorage` atributo `TesteJogadorNovo`) GRAVA por cima do save de teste ao sair.
  - Veículos melhores (pedido do usuário): Cloudflare não tem modelo 3D no catálogo pesquisado. O Roblox tem (`GenerationService:GenerateModelAsync`, schema "Car5" = corpo + 4 rodas, ~30 s, no Edit). Viatura e caminhão cartoon gerados como prova; fotos em `arte/veiculos/`. Esperando o sim do usuário para trocar. O resultado não tem MeshId: precisa ser enviado como asset para durar.
- 2026-12-22 — v69 PUBLICADA: viatura e caminhão novos, em cartoon, gerados pelo Roblox (`GenerationService`, schema Car5). Chassi, banco, sirene, água e regras são os mesmos; os carros antigos estão em `Backups.Veiculos_de_pecas_v68`. Fotos em `arte/veiculos/`.
  - Como trocar um carro: gerar; `CreateEditableMeshAsync` e `CreateEditableImageAsync` de cada peça; `CreateAssetAsync` (Mesh e Image) de cada uma; `CreateMeshPartAsync` com o id. Enviar o Model inteiro NÃO funciona: chega sem malha.
  - Testado: entrar, dirigir com W e D, rodas, luzes, prender, descer, jogar água, apagar, noite, motorista todo dentro. NÃO testado: toque real, 2 jogadores, publicado, robô longo com os carros novos.
  - Avisos "No asset content representation" no console: pinturas recém-enviadas, a imagem aparece certa. Conferir se somem.
  - Achado antigo, não mexido: a textura 81504106 (chapéu do cozinheiro da pizzaria, de um cliente e do pescador) não existe mais no Roblox.
- **v70 (PUBLICADA): barco e móveis novos em cartoon.**
  - Móveis: 60 trocados em `ReplicatedStorage.ModelosMoveis` (20 tipos x fofa/moderna/madeira), gerados em partes com GenerationService. Mesmo contrato (Corpo, `Cor`, `Tom`, Attachments); "Batente" = colisão invisível. Continuam de peças: banheira, chuveiro, piniquinho, luz_teto, luz_parede. Antigos em `ServerStorage.Backups.Moveis_de_pecas_v69`.
  - Barco: `Mapa.Barco` e `Mapa.BarcoIlha` agora têm a peça "Casco" (malha 134040097025617, pintura 96895725607957). O jogador chega no cais, não no convés. `BarcoCliente` balança os barcos. Antigos em `Backups.Barcos_de_pecas_v69`.
  - Defeitos antigos achados e corrigidos: casa pronta saía com geladeira, fogão, pia e guarda-roupa virados para a parede (`CasasProntas`; `consertar` vira também as casas já salvas); o telhado voltava quando a criança sentava (`CasaDeBoneca`, `pecaAte` atravessa os móveis).
  - Testado no Play: viagem de ida e volta, Casa Fofa e Cabana, casa salva voltando, sentar no sofá e na cadeira, cama, lanche, guarda-roupa, luminária, vaso, catálogo, colocar berço, rack e vaso, TV em cima do rack, pintar, bebê no berço. NÃO testado: toque real, 2 jogadores, publicado, Casa do Mar, e cada um dos 60 móveis um por um (só por foto).
- **v71 (PUBLICADA): os 15 móveis que faltavam (banheira, chuveiro, piniquinho, luz de teto, luz de parede x 3 estilos).** Agora todos os 75 são novos.
  - Chuveiro: vidros são peças próprias em 3 lados (frente aberta). Lâmpada = peça "Lampada" com `LuzPeca`; os abajures e luminárias da v70 tinham perdido o `LuzPeca` (corrigido).
  - Defeitos antigos corrigidos: luz de parede nunca podia ser colocada (o cliente não enxerga `Generator`; agora `Construir` e `Persistencia` gravam o atributo `Gerador` e `ColocacaoMoveis` lê); luz de teto caía no quintal (`PainelMoveis`: a mira para no telhado e só aceita debaixo de telha).
  - `BebesNoLote`: alturas do piniquinho e do banho ajustadas.
  - Testado no Play: comprar e colocar chuveiro, banheira, piniquinho, luz de teto e de parede; acender a de teto; jogador no chuveiro; bebê no piniquinho e na banheira; casa voltando salva. Só o estilo fofo (e a luz de teto moderna) foi usado; os outros só por foto. NÃO testado: toque real, 2 jogadores, publicado.
  - Peso da cena na praça: ~670 mil triângulos, 60 fps no PC. A casa pesa 14 mil; o peso está em Arvores (146 mil), Praca (128 mil) e Postes (93 mil). Aliviar antes de refazer prédios (celular fraco).
- **v72 (PUBLICADA): cidade mais leve, mesmo visual.**
  - Medida no Play (SceneAnalysisService, triângulos da cena com sombras): praça ~1,5 mi para ~0,54 mi; perto das casas ~1,17 para ~0,55 mi; rua sul ~1,0 para ~0,59 mi; orla ~1,0 para ~0,40 mi. As medidas de "antes" foram com a câmera parada e as de "depois" em movimento: valem como ordem de grandeza.
  - Postes (61), árvores de `Mapa.Arvores` (58), praça e enfeites redondos dos prédios viraram malhas com cor nos vértices (`EditableMesh`). Quem colide ficou como peça invisível. Pizzaria e Restaurante NÃO foram fundidos: a câmera do garçom esconde peça por peça.
  - Sombras desligadas em ~3.750 peças (miúdas, ruas, debaixo de telhado): atributo `SombraTirada` marca quais.
  - Novo `StarterPlayerScripts.LongeSome`: pessoas da cidade a mais de 165 studs da câmera não são desenhadas (cada capitão do barco tem 49 mil triângulos).
  - `LuzesNoite`: luz que chega ao aparelho depois de anoitecer agora já entra acesa.
  - Antigos em `ServerStorage.Backups.Cidade_de_pecas_v71`.
  - Testado: colisão na fonte, coreto, praça e banco; comer maçã; 61 postes acesos à noite; capitão some e volta; fotos da praça, ruas, píer e interior de 3 lojas. NÃO testado: celular real, trabalhos (garçom, policial, bombeiro, pescador) depois da mudança, sentar nos bancos, 2 jogadores, publicado.
  - Próximo peso: terreno (130 a 280 mil triângulos).
- **v73 (PUBLICADA): portas e janelas encaixam no buraco da parede (pedido do usuário).**
  - Aba Paredes: parede inteira, "Lugar da porta" e "Lugar da janela" (madeira, tijolo, lisa). Abas Portas e Janelas (agora também no celular): 3 portas (madeira 15, vidro 25, fofa 30) e 3 janelas (vidro 10, quadradinhos 15, com cortina 25), com cor.
  - Como funciona: `GeradorPorta` e `GeradorJanela` têm o atributo `Modelo` (0 = só o buraco, 1 a 3). Sem o atributo = 1 (casa de antes). No save é o campo `mod`; a cor é `corFolha`. Item de tipo "encaixe" em `PecasObra`; servidor em `Construir` (`encaixar`, `trocarModelo`); mira em `FerramentaConstruir` (`buracoNoRaio`).
  - Trocar devolve metade da antiga. Apagar apontando para a porta ou janela tira só ela; apontando para a parede, tira tudo.
  - Casas prontas: Fofa usa modelo 3, Mar usa 2, Cabana usa 1. Peças do jogo de antes em `ServerStorage.Backups.Construcao_v72`.
  - Testado: colocar buracos, encaixar porta e janela, trocar, cor, desfazer, refazer, apagar só a porta, apagar a parede com janela, pintar cortina, atravessar o buraco, abrir porta fofa, salvar e voltar, casa antiga (sem `mod`), tela imitando celular em pé e deitado. NÃO testado: toque real, 2 jogadores, bebê passando pelas portas novas, publicado.
- **v74 (PUBLICADA): ajustes pedidos pelo usuário na construção.**
  - `GradeLote`: linhas quase transparentes (0,92) e borda azul suave e mais fina (0,78). O usuário achou o brilho muito forte: a grade é só uma referência.
  - `FerramentaConstruir`: ao apagar ou pintar, a marca envolve só a porta ou só a janela (`encaixado`), e a frase diz "só a porta", "só a janela" ou "a parede toda".
  - Testado com mouse no Play: marca na porta, no vidro e na parede; apagar só a porta e só a janela; grade de dia e de noite. NÃO testado: toque real, marca nas portas de vidro e fofa e nas janelas com quadradinhos e cortina, publicado.
- **v75 (PUBLICADA): cercas (pedido do usuário: madeira, ferro e luxo, com cores).**
  - Aba nova "Cercas" (também no celular, ícone próprio): cerca de madeira 5, ferro 15, luxo 40; portão de cada uma 15, 30, 80 (o portão foi ideia minha, para o quintal fechado ter saída).
  - `ServerStorage.Construcao.GeradorCerca`: `Nivel` = Madeira, Ferro, Luxo ou PortaoMadeira, PortaoFerro, PortaoLuxo. Portão usa "Folha" + peças "Porta..." e abre pela PortasCliente. Caixa invisível segura; 4 de altura.
  - Tipo "cerca" em `PecasObra`, `Construir`, `FerramentaConstruir`, `ObraHud`, `Casinha`, `Persistencia`. `Casa.atualizarLaje` ignora cerca (quintal fechado não vira quarto). Cerca e parede não ocupam o mesmo lugar.
  - Backup em `ServerStorage.Backups.Construcao_v74`.
  - Testado: arrastar para fazer várias, portão com E, passar, cerca segurando, cor ao comprar, pintar depois, apagar, desfazer, salvar e voltar, tela imitando celular deitado. NÃO testado: toque real, celular em pé, bebê com cerca e portão, 2 jogadores, publicado.
  - Depois de publicar: portão de ferro testado (coloca, abre com E, dá para passar, volta ao entrar de novo).
- **v76 (PUBLICADA):** ao voltar ao jogo, a primeira peça colocada (até cerca) dizia "quarto fechado! Agora faça o telhado". Corrigido em `Construir` (olha também `Lajes.Dentro`). A frase continua aparecendo quando o quarto fecha de verdade.
- **v77 (PUBLICADA): pedidos do usuário testando no celular (2026-12-22).**
  - Píer e Cais: `Portico` (postes altos, placa presa entre eles); placa do Barco da Ilha 180x36, só a 45 studs. Antigas em `Backups.PlacasPier_v76`.
  - Colo: caixa do Roblox saiu; botão único Pegar/Soltar (`ColoCliente`, `BotaoSoltar`) à direita, embaixo de Trabalhos. `ColoSoltar(id)` pega, `ColoSoltar()` solta. No modo construção só aparece Soltar.
  - Pintar um lado da parede: `CorId` = frente (+Z local), `CorIdB` = trás (nil = igual, 0 = natural); `DoisLados`, `PintadaB`, `CorB` no gerador; salvo em `corB`. 5 moedas por lado. Peças das casas prontas nascem viradas 180°.
  - Avanço automático no celular: parede vai para o lado (nunca para baixo na tela), Girar faz a quina; piso vai em fileira, volta na parede e nunca atravessa (`avancarPiso`). Para testar no Studio: atributo `TesteCelular` no workspace (ver v78).
  - Só horizontal: `StarterGui.ScreenOrientation = LandscapeSensor` (telas em pé não precisam mais ser testadas no celular).
  - Cadeira e sofá: sem botão, senta encostando (`SentarCliente` + `Moveis.sentar`, remote `SentarMovel`). Cama: subiu, deita e dorme, sono enche em 6 s (`StatusJogador`, remote `DormirCama`); andar ou pular acorda.
  - Telhado não volta mais no meio do pulo (`CasaDeBoneca`). Missão do topo sem "Missão:" e com letra que encolhe. Nome do lugar desvia do botão da casa.
  - Backups: `Backups.Colo_v75`, `Backups.Construcao_v75`.
  - Testado no Studio: tudo acima com teclado/mouse, sair e voltar com parede de duas cores, apagar e desfazer. NÃO testado: toque real, giro do celular, sofá e cama de casal, 2 jogadores, publicado.
- **v78 (PUBLICADA): tutorial simples (usuário: "muita informação na tela pelo celular, confuso demais").**
  - Enquanto o tutorial não acaba, o HUD some (`Tema.primeirosPassos()`): só uma frase em cima e UM botão grande embaixo (`Tema.Tutorial.cartao`). O HUD volta depois da festinha do prêmio.
  - 5 toques: Quero minha casa! → escolher a casa (sem "Lote vazio" na 1ª vez) → Quero um bebê! → Menino/Menina (bebês 3D; nome sorteado) → Pegar no colo (o bebê vem) → Colocar o berço (`ServidorTutorial.bercoAgora` põe sozinho e leva a criança até ele).
  - Celular: a coluna da esquerda começa recolhida (só relógio e moedas). Avisos soltos não aparecem no tutorial.
  - Para imitar o celular no Studio: `workspace:SetAttribute("TesteCelular", true)` no Edit antes do Play (tamanho e toque iguais à foto do usuário; só vale no Studio). Apagar depois.
  - Backup: `Backups.Tutorial_v77`. Testado com cliques nessa tela imitada: tutorial inteiro 3 vezes, Pular, jogador que já joga, construir. NÃO testado: celular real, casa sem piso ou cheia no passo do berço, quem parou no passo "casa" com lote vazio.
- **v79 (PUBLICADA): cuidar do bebê pelo lugar, sono e choro (pedido do usuário).**
  - `CuidarCliente`: um botão à direita, embaixo de Pegar/Soltar (tecla Q). Berço = Dormir, piniquinho = Pinico (bebê), vaso = Banheiro (maiores), trocador = Trocar, banheira = Banho, geladeira/fogão = Mamar. Vai o filho com a barra mais baixa (ou o do colo); filho por perto com algo abaixo de 30 passa na frente.
  - `Hud.botaoFilho` = botão com a carinha (usado também por `ColoCliente`).
  - Humor do boneco (atributo `Humor` posto por `BebesNoLote`, desenhado por `BebesCliente`): "dormindo" (FaceControls fecha os olhos, z z z) e "chorando" (deitado, esperneia, lágrimas, som `choro1/2`).
  - Chora com qualquer status em 5% ou menos (`CHORA`), até cuidar ou pegar no colo. Balão mostra o que falta (abaixo de 30).
  - Sem berço livre o bebê não dorme (`Filhos.aoDormir`). Um bebê por berço. Sozinho só vai com sono < 15 (`SONO_SOZINHO`, era 40).
  - (Corrigido na v80: o usuário quer bebê SÓ no piniquinho; vaso é dos maiores. Piniquinho voltou.) Ação nova "trocar" (fralda). Maiores também usam o vaso.
  - Teste no Studio: `jogador:SetAttribute("TesteStatus", "fome=4")` no servidor. Backup: `Backups.Bebes_v78`.
  - Testado: dormir pelo botão, choro (rosto, som medido), mamar, vaso, trocador, sem berço, sono 4 sem berço. NÃO testado: 2 ou mais bebês juntos, piniquinho antigo dentro de casa, criança/adolescente no vaso, toque real.
- **v80/v81 (PUBLICADAS): pinico, quinas, cercas, menu Móveis, pintura por parte, moradores.**
  - Bebê só usa o piniquinho. Casas prontas novas vêm com vaso e piniquinho.
  - Quinas: `Casa.atualizarQuinas` (chamar ao pôr, apagar e montar) liga `QuinaEsq/Dir` nas paredes (crescem 0,24 e fecham o canto) e `PosteEsq/Dir`, `RecuoEsq/Dir` nas cercas (coluna só em quina, T, ponta solta e portão; na parede, para na face). Toda parede agora tem 0,5 (as das casas prontas tinham 1).
  - Dois menus em `ObraHud` (`ambiente`): Construir (casa) e Móveis (Ofertas, tipos, Guardados, Mover, Pintar). Loja separada removida (`LojaCliente` em `Backups.Menus_v79`); compra só ao colocar; ofertas do dia = desconto. O "+" das moedas abre Trabalhos.
  - Pintar móvel: toca na parte (principal ou detalhe), com prévia da cor antes de pagar. Corrigido: móvel de casa pronta (sem `CorS`) era recusado.
  - Moradores (`Terrenos.doAmigo`): abrem portas, pegam no colo e cuidam dos filhos do amigo (`FilhosAcao(id, acao, donoId)`); quem cuida paga; não veem o balão nem as barras.
  - Teste com 2 jogadores AUTOMÁTICO: `StudioTestService:ExecuteMultiplayerTestAsync(2, args)` pelo execute_luau (Edit), com Script + LocalScript temporários e `EndTest(texto)`. Usado nesta versão.
  - Backups: `Construcao_v79`, `Menus_v79`, `Moradores_v79`.
  - NÃO testado: toque real, quina com janela ou porta colada no canto, móvel de parede antigo em casa pronta, criança maior com morador.
- **v82 (PUBLICADA): botão de ação único, bebê no colo, Lotes, Família, navio de graça e faixa de abertura.**
  - `AcaoCliente` + `Hud.botaoAcao`: todo ProximityPrompt vira botão bonito (celular: à esquerda do pulo; computador: embaixo no meio). Um toque basta, a barrinha enche sozinha. Luz tem botão redondo próprio (tecla L). Não aparece através de parede. Ação nova = uma linha em `TIPOS`.
  - Colo: agacha, pega do chão e levanta; soltar é o contrário; boneco preso por 0,9 s (atributo `Abaixando`; animação `ServerStorage.Animacoes.Abaixar`, 81947842169816, tocada em `ColoCliente`). Balanço parado também em `ColoCliente`: some no instante em que anda.
  - Embaixo do minimapa: Construir, Móveis, Trabalhos, Família (saiu da coluna). Sem casa: Lotes (`ToqueAcao "ver_lote"`: vai a um lote livre; de novo, ao próximo).
  - Barras dos filhos não caem sem lote (`Filhos.tick(..., parado)`). Navio de graça.
  - Faixa de abertura: imagem desenhada por `arte/imagens/desenhar_faixa.py` (id 119899472742558), texto normal, animada em `Hud.abertura`. O gerador por IA estava sem cota no dia.
  - Backups: `Acoes_v81`. NÃO testado: toque real, prompts dos trabalhos com o botão novo, colo com 2 jogadores depois da mudança, criança maior no colo.
- **v83 (PUBLICADA): bebês montáveis, colocar no móvel, cadeirinha, frente da casa, botões em volta do mapa.**
  - Bebê montável: `ReplicatedStorage.VisualBebe` (módulo + pastas `Cabelos` e `Laco`). `{pele 1-4, olhos 1-5, roupa 1-10, cabelo, corCabelo 1-7}`, salvo em `f.bebe`, sorteado ao adotar. 4 cabelos de menino, 5 de menina, mais uma camada rente ("natural") sempre por baixo. Corpo único `ModelosFilhos.BebeBase` (os antigos foram para `Backups.Bebes_v82`). Tela: Família > Mudar o visual (abas Roupa, Cabelo, Olhos, Pele, Sortear; remote `BebeVisual`).
  - Regra técnica: SEM SurfaceAppearance no bebê (depende de "TexturePack" que falha: era o bebê cinza). Corpo = cor lisa; cabeça = `TextureID` com íris transparente (mostra a Color); mãos = cópias `MaoPele` (o Roblox pinta o braço inteiro de uma cor). `AutomaticScalingEnabled=false`, senão cabelo e mãos encolhem duas vezes.
  - Cuidados do bebê SÓ no móvel certo (`Filhos.aoCuidar` em `BebesNoLote`): berço, cadeirinha, piniquinho, trocador, banheira. Quem pede tem de estar a até 7 studs. O bebê vai na hora para os braços e a pessoa se inclina e coloca (`porNoMovel`, atributo `Colocando`/`Tirando`, animação `Animacoes.Colocar` 97208192791891). Do colo vai direto para o móvel (`ativ.passar`).
  - Berço: depois de dormir fica sentado lá (`info.noMovel`) até alguém pegar ou mandar outra coisa; chora lá se precisar.
  - Móvel novo `cadeirao_fofa/_moderna/_madeira` (120 moedas, Attachment `Refeicao1`); casas prontas já vêm com ela.
  - Falta o móvel: não faz nem cobra; aviso curto (`Tema.dicaRapida`) perto do filho com barra < 30. Atributo `MoveisFaltam` no jogador.
  - Família: sem casa esconde barras, coração e ações; cuidados saíram da tela; cartão "Falta um(a)..." do móvel que falta para a barra mais baixa, toque abre Móveis na categoria.
  - Frente da casa: `Persistencia` guarda sempre com a rua em -Z (`meiaVolta`, `ruaAtras`, marca `frente`); casa antiga usa o lado das portas de fora.
  - Colisão: bloco `Batente` (atributo `V83`) em berço, cadeira, sofá, cama, vaso, luminária, banheira e pinico. Escalar desligado dentro dos lotes. Sentar de novo logo após levantar (não precisa mais se afastar).
  - Em volta do minimapa: Configurações, Família, Trabalhos, Casa (só ícones). Embaixo: Construir e Móveis, ou Lotes. Faixa verde do começo removida: o botão Lotes brilha com um balãozinho (`EscolherLote`).
  - Testado: cliques reais no tamanho do celular do usuário, jogador novo do começo ao fim, 2 jogadores automático (cadeirinha, pinico, avisos, colo), lotes opostos. NÃO testado: toque real, trocador e banheira com a pessoa colocando, dois bebês disputando móvel, casa de verdade do usuário (publicada) virando de frente, filhos maiores com os botões novos (cama, chuveiro, geladeira), os quatro trabalhos desde a v72.
- **v84 (PUBLICADA): etapas 1, 2 e 3 do plano (menos o lote que cresce, que vai junto com o mapa maior).**
  - Etapa 1: teste automático com 4 jogadores ao mesmo tempo (`ExecuteMultiplayerTestAsync(4, ...)`): policial, bombeiro, restaurante e família. Tudo passou. Pizzaria, pesca e viatura (teclas) também jogados no tamanho do celular. Consertos: cartões de Trabalhos cabem na tela; câmera começa dentro do prédio; textura de chapéu inexistente removida.
  - Móveis novos (24): estante, cômoda, espelho, planta, quadro, caixa de brinquedos, cavalinho e tapete, nas 3 linhas. Casas prontas ganham caixa de brinquedos e tapete.
  - Brinquedos: ação "brincar" do bebê no cavalinho (balança; só as peças `Forma` mexem, o `Corpo` fica parado por causa do salvamento) ou na caixa. Diversão vai a 100.
  - Estampas do bebê (`VisualBebe.ESTAMPAS`): lisa, bolinhas, listras (TextureID transparente em cada parte), coração e estrela (aplique em relevo, pasta `Apliques`; como textura o Roblox repetia o desenho na perna).
  - `Metas`: 3 missões por dia (iguais para todos no dia), baú de 250 ao fazer as 3, prêmio do dia cresce em 7 dias e não zera se faltar. Eventos por `Metas.evento(j, tipo)`. O HUD mostra a missão do dia depois do primeiro emprego.
  - Música (`MusicaCliente`): 2 faixas da APM (acervo licenciado), baixinhas, com silêncio entre elas; chave em Configurações > Jogo (`Op_musica`).
  - NÃO testado: toque real, música ouvida de verdade (só medida), missões virando de um dia para o outro, móveis novos com 2 jogadores.
- **v85 (publicada junto com a v87): mapa 25% maior.**
  - Cidade inteira x1,25 em X e Z a partir de (0,0), altura igual (`workspace.Mapa` atributos `Escala` e `EscalaTerreno`). Avenida 24 -> 30, ruas 18 -> 22,5. Mesas com cadeiras, árvores, postes, nascimentos e pessoas só mudaram de lugar, não esticaram. Volta atrás: versão 85 do histórico do Roblox (é a v84 do jogo).
  - Terreno reamostrado com `ReadVoxelChannels`/`WriteVoxelChannels` (materiais e água separados), escrito 640 studs acima, conferido e descido. Lição: limpar a cópia só depois de comparar; o desfazer do Studio salvou uma cópia falha.
  - Lição: a pizzaria saiu 39 studs do lugar sem motivo achado; conferir prédio por prédio contra `Backups.Cidade_de_pecas_v71` x 1,25.
  - Pontos fixos dos scripts x 1,25: garçom, pesca, polícia, bombeiro, barco, `MalhaRuas`, `LugaresFogo`, `TrabalhosLista`, `MapaCliente` (a imagem é a mesma, agora 1600 studs, centro Z -125), som do mar.
  - Lote cresce (`Terrenos.crescer`): 60, 68 (nível 2), 76 (nível 4), 84 (nível 7), igual para os 4 lados; volta a 60 quando fica livre. Há 84 livres em volta de cada lote.
  - Testado: 4 jogadores automáticos (4 trabalhos, casa, píer, ilha), lote crescendo com casa salva e recarregada, viatura com teclas. NÃO testado: toque real, casa publicada do usuário no mapa novo, interiores de todos os prédios um a um, imagem do minimapa com os quadrados dos lotes (ficaram aproximados).
- **v86 (publicada junto com a v87): cabelos dos bebês refeitos (fotos do usuário: careca atrás, alto em cima).**
  - Base sob medida em `VisualBebe.Cabelos`: malha feita por raios saindo do centro da cabeça (centro 0, 0.15, 0.1), com linha do cabelo por ângulo (testa, contorno da orelha, nuca). `natural` (lisa, também é o cabelo novo "Curtinho" de menino), `base_cachinhos` e `base_fofo` (atributo `Base` no cabelo). Vai sempre por baixo do cabelo escolhido.
  - Os 9 cabelos foram abaixados e apertados (topo de 1,62-1,80 para 1,47-1,60). Pintura do rosto: tiradas as manchas de cabelo pintado na nuca, lados e testa (4 tons, `ROSTO`).
  - Testado: fotos dos 10 cabelos de frente, lado e costas; no jogo, menino e menina no colo e engatinhando, escolha do tutorial. NÃO testado: toque real, cada cabelo dormindo no berço.
  - Cópia do anterior: `Backups.VisualBebe_v85`.
- **v87 (PUBLICADA): 10 cabelos de bebê esculpidos de novo (artista-3d, Opus, esforço extra, a pedido do usuário).**
  - Cada cabelo é uma peça só: touca sob medida (encosta na orelha, cobre atrás e nuca) + mechas. 2,5 a 6 mil triângulos, topo até 1,48. Sem peças de base separadas. Laços menores; `V.aplicar` lê `Laco`, `Laco2`, `LacoEscala`. Ids iguais; nomes mostrados: Fofinho, Compridinho.
  - Pintura do rosto (`ROSTO`) limpa: sem manchas na orelha, nuca, testa e queixo.
  - Deitado: animação nova `Animacoes.DormirBebe` (108819577312683), queixo para a frente, e `ALT_DEITADO` 1,57. Antes a cabeça afundava no colchão e parecia careca. Vale para berço, trocador e choro no chão. Os filhos maiores seguem com a antiga.
  - Testado: 10 cabelos de frente, lado e costas; no jogo, menino e menina engatinhando, colo, berço, choro no chão, tela Família > Cabelo. NÃO testado: toque real, trocador com a pose nova, desempenho com muitos bebês juntos.
  - Cópias: `Backups.VisualBebe_v86` e `_v85`.
- **v88 (PUBLICADA em 2026-12-23): parquinho, academia e pet shop.**
  - Lugares em `Mapa.Predios`: `Parquinho` (-78, 144), `Academia` (-173, -59), `PetShop` (60, 144). Moldes 3D em `ServerStorage.ParqueAcademiaPet`. Mato e chão trocados por calçada embaixo; ipê rosa ao lado da academia andou 8 studs.
  - Parquinho: tag `BrinquedoParque` + atributo `Brinquedo`. `ParqueCliente` mexe os brinquedos em cada aparelho (balanço, gangorra, gira-gira, molas), faz descer o escorregador (caminho `RAMPA`, no tamanho 1; `Escala` no modelo) e quicar no pula-pula. `ServidorParque` soma 4 de diversão por segundo (atributo `Brincando`).
  - Academia: tag `PostoTreino` + atributo `Treino` (correr, pedalar, peso). `ServidorAcademia`: 10 s, andar ou pular sai sem prêmio; +12 diversão, -6 higiene, -3 fome, corpo -4. Animações 111063500762508 (pedalar) e 119131202215355 (peso). A barra segue as mãos no cliente (`Barra.Com` = UserId).
  - Físico: `Economia.Fisico`, campo salvo `corpo` (0 a 100, começa 50): comer +1,2; treinar -4. Largura de 0,93 a 1,16.
  - Pets: `PetsLista` (tipos, cores, nomes fixos, preços 250 a 400, máximo 4), `Economia.Pets` (campo salvo `pets`), `ServidorPets`, `PetCliente` (desenha e anda atrás do dono; some no trabalho, no carro e na obra), `PetGui` (Pet Shop e botão Bichinhos na Família). Adotar só no Pet Shop; carinho = toque no bichinho.
  - Missões novas: treinar 1 vez, brincar em 3 brinquedos. Mapa: 3 nomes novos e imagem 138176930284244 (a antiga com as 3 áreas novas por cima: as árvores fundidas saem brancas no `minimapa.lua`).
  - Balão (BillboardGui) com AlwaysOnTop dentro do PlayerGui não apareceu nas fotos: pôr dentro do mundo, sem AlwaysOnTop.
  - Testado: todos os brinquedos menos sentar na areia, 3 aparelhos, sair pulando, aparelho ocupado, adotar com clique, carinho com clique, guardar/passear, salvar e carregar o bichinho, 4 jogadores automáticos se vendo. NÃO testado: toque real, tela de pets em pé, corpo mudando depois de muitas refeições, missões novas sorteadas, FPS no celular.
- **v89 (PUBLICADA em 2026-12-23): salvamento seguro (etapa 1 das compras).**
  - `Economia.Salvamento` refeito: `UpdateAsync` com trava por visita. Só um servidor grava por vez; quem perdeu a trava não grava e a criança recebe "Sua casa está guardada! Entre de novo para continuar." Salvamento automático de 5 para 2 min.
  - `Economia.Compras` e `ServidorCompras` novos: recibo no mesmo save que o prêmio. `PRODUTOS` vazio, nada à venda.
  - Avisos na tela (`BarraXP`): "Abrindo sua casa..." enquanto espera; "Não dá para guardar agora..." quando os dados não carregaram (antes a criança brincava sem saber que nada era salvo). Dados que abrem com erro no meio não são mais gravados por cima.
  - Testado com banco de mentira na memória: troca de servidor, servidor que caiu, trava vencida, seis gravações juntas, recibo repetido 4 vezes, banco fora do ar, resposta perdida, banco parado, sair no meio da compra. Testado no salvamento normal do Studio: sair e voltar com casa, bichinho, moedas e opção; 4 jogadores duas vezes. NÃO testado: recibo real do Roblox, dois servidores de verdade, jogo publicado.
  - Ao publicar: reiniciar os servidores antigos (a v88 grava sem trava).
  - Visto e não mexido: às vezes a câmera nasce atrás de um poste na praça.
  - Cópia: `Backups.Salvamento_v88`.
- **v90 (PUBLICADA em 2026-12-23): salvar logo (ideia do usuário).**
  - Além do automático de 2 min, salva ao terminar qualquer trabalho e ao fechar Construir ou Móveis, com "Tudo salvo!" na tela. No máximo uma gravação a cada 12 s: abrir e fechar sem parar deixa só uma na espera.
  - `ServidorPersistencia.salvarLogo`; trabalho pelo atributo `Trabalho` (vale para os 5); obra pelo remote `ObraFechou`. Quem constrói na casa do amigo salva também o dono.
  - Testado com botões de verdade: parede nova e Sair, 4 aberturas seguidas (2 gravações), pesca e garçom. NÃO testado: amigo construindo na casa de outro, policial e bombeiro (mesmo caminho da pesca).
  - Cópia: `Backups.SalvarLogo_v89`. Lição: aviso de expulsão do Play fica aberto no Studio e trava o Alt+P; fechar antes de publicar.
- **v91 (PUBLICADA com a v92 em 2026-12-23): veículos da família (bicicleta, motinha e carro) com carona.**
  - Botão do carrinho em volta do mapa (tecla 5) abre a garagem `VeiculoGui`: comprar com moedas (400, 1.500, 3.500), 6 cores (trocar de cor é grátis), chamar, guardar, "Carona: sim/não". Lista e preços em `ReplicatedStorage.VeiculosLista`; modelos em `ModelosVeiculos` (3D gerado pelo Roblox, sem textura, cor por peça no atributo `Cor`).
  - Regras em `Economia.ServidorVeiculos` e `Veiculos` (campo salvo `veiculos`). O carro no mundo usa o mesmo `Carros` e `CarroCliente` da viatura, com o atributo `Pessoal`. Aparece num lugar livre perto da criança, de preferência na rua, nunca no lote dos outros; a câmera vira até ele.
  - Carona: 1 na moto, 3 no carro, bancos `Carona1..3`, botão "Pegar carona" só para os outros, só com o carro parado. Mãos no guidão por IKControl criado no servidor. Buzina (C) e sininho. Velocidade: 32, 44 e 50 (a pé é 16; a viatura é 58).
  - Regras mantidas: com bebê no colo não entra (bebê não sai do lote); trabalhando não chama; o veículo some ao virar policial ou bombeiro.
  - Testado: compra com cliques, dirigir os três, 4 no carro e 2 na moto, 24 testes com 3 jogadores automáticos, sair e voltar, tela de celular deitada e em pé, viatura. NÃO testado: toque real, subir com o carro andando (o jogo deve recusar), muitos carros juntos, caminhão de bombeiro, som ouvido por gente.
  - Cópia: `Backups.Veiculos_v90`. Lições: esquema do gerador 3D aceita até 8 partes; modelo recém-criado chega vazio no RemoteEvent (mandar a posição); teclas F e G já são da Família.
- **v92 (PUBLICADA em 2026-12-23): lote esvaziado, morros tirados da rua e chegada na praça.**
  - `Construcao.EsvaziarLote`: quando o lote ganha dono e antes de montar qualquer casa, todos em cima dele vão para a calçada da frente (na ilha, a areia), um ao lado do outro, com a câmera virada para o lote. Acorda quem dorme, levanta quem está sentado; veículo da família volta para a garagem, o de trabalho vai para a rua. Depois de montada, tira quem ficou dentro de parede (`presos`).
  - "Ir para casa" usa a calçada se a casa ocupar o canto da frente. Lote vazio: a criança volta para dentro para construir. Tutorial: vê a casa aparecer da calçada e 1,2 s depois entra no lote (o "Pegar no colo" só funciona dentro).
  - Achado e consertado: 3 morros de grama flutuando em cima de esquinas (sobra do mapa maior; carro não passava), em (-606, 295), (606, 297) e (-595, -272). Cópia em `Backups.Morros_v91`.
  - Achado e consertado: 4 dos 8 pontos de chegada estavam em cima da base dos postes da praça (o poste tapava a criança). Cópia em `Backups.Nascimento_v91`.
  - Minimapa conferido (USUÁRIO perguntou): refeito na v85 para 1600 studs; contornos reais de ruas, prédios e lotes batem com a imagem. Só os 3 morros foram apagados do desenho: imagem 131620039333566.
  - Testado: 4 jogadores em cima do lote (um no carro) em lote de rua, de calçada longe e da ilha; troca de casa com gente dormindo, sentada e em pé; tutorial do começo ao berço com cliques; lote vazio. NÃO testado: viatura ou caminhão parado no lote na hora de pegar, toque real.
  - Cópia: `Backups.Lotes_v91`.
- **v93 (PUBLICADA em 2026-12-23): cidade bonita, porta que segura o bebê, modo trabalho limpo e HUD novo.**
  - [x] Objetos do mapa: 38 modelos 3D novos em `ServerStorage.KitCidade` (árvores, ipês, coqueiros, bananeiras, flores, canteiros, vasos, mesas, cadeiras, guarda-sol, banco, lixeira; ids em `KitCidadeIds`). Trocados: todas as árvores, praça, 14 prédios, mesas da pizzaria (toalha assentada), varanda do restaurante, guarda-sóis e coqueiros dos quiosques, coqueiros do hotel, bancos e lixeiras. Loja de Móveis mostra agora os móveis que a criança compra de verdade; saíram duas árvores que furavam a parede dela.
  - [x] Detector de coisas flutuando em todos os prédios: corrigidos quadros, cartaz e puxadores soltos; os poucos que restam são enfeites de placa e de telhado.
  - [x] Porta fechada segura o bebê; filho maior abre e ela fecha sozinha; ninguém é prensado (`BebesNoLote`, `ServidorPortas`).
  - [x] Durante o trabalho somem Casa, Construir, Móveis, Trabalhos, Loja e Veículos (ficam Configurações e Família); o servidor recusa também (`ServidorToque`, tabela SO_LIVRE).
  - [x] Dinheiro e hora à esquerda do minimapa, menores. Missão vira ícone, arrasta e a posição fica salva (`Economia.Opcoes`: missaoIcone, missaoX, missaoY). Coluna da esquerda mostra os filhos com 5 barrinhas e pode ser recolhida.
  - Decisões: missão "primeiro emprego" completa na primeira entrega (antes só depois de 5); balão do cliente tem limite de tamanho perto da câmera; contagem das frutas com a cor da fruta.
  - Desempenho: `LongeSome` agora esconde miudezas longe (etiqueta "Miudeza", atributo `SomeEm`); sombra só no que é grande. Praça: 538 mil triângulos (antes das árvores novas era 670 mil), 60 fps no PC.
  - Testado em Play: garçom com as mesas novas (pegar, entregar, +15 e +200 da missão), sentar em 4 bancos e 9 cadeiras, comer maçã, coco e banana, carro batendo na árvore, porta com bebê e filho maior, pesca com botões sumidos, HUD no PC e em celular deitado, console sem erros. NÃO testado: toque real, FPS num celular fraco, 2 pessoas, policial e bombeiro com os botões sumidos (mesmo caminho da pesca).
  - Cópias: `Backups.Hud_v92` e `Backups.Cenario_v92`.
- **v94 (PUBLICADA em 2026-12-23): dirigir ficou gostoso; bicicleta, motinha e rodas refeitas.**
  - Pedido do USUÁRIO: caminhão não virava de modo realista, arrancar mais devagar, curva seguir o pneu, volante girar a roda aos poucos, e o para-lama da bicicleta estava grudado no pneu.
  - `CarroCliente` reescrito: quem faz a curva é a roda da frente e as de trás seguem (antes o carro girava no próprio meio); volante com mola; motor ganha força aos poucos; curva fechada tira velocidade; carroceria balança para fora, nariz baixa ao frear; moto e bicicleta deitam para dentro; amortecedor no meio-fio; luz de freio; vista abre um pouco correndo. Encostado na parede não dá mais giro brusco.
  - Jeito de cada veículo em atributos do modelo: Arranque, Freio, Solta, Embalo, Volta, Volante, Ader, CurvaFreia, Re, Balanco, Arfa, Inclina. Carro: 0 a 50 em 5 s (antes 1,7 s). Caminhão: máxima de 52 para 46, curva de 15 a 19 studs de raio.
  - Modelos novos (malhas feitas por código, ids nos MeshPart): rodas com aro, garfo e para-lamas da bicicleta soltos do pneu (na traseira o para-lama fazia parte da roda e girava junto), pedal que gira com o pé em cima (IKControl), frente da motinha cortada do corpo para virar com a roda, volante do carro inteiro (faltava um pedaço) girando com as mãos.
  - Achado e consertado: lombada de grama no asfalto em (312, 378). Conferi as ruas todas: era a única.
  - Testado com teclas de verdade e medida quadro a quadro: carro, caminhão (saindo do quartel), viatura, moto e bicicleta; batida em árvore e parede; ré; 2 jogadores automáticos (o outro vê roda, volante, luz de freio e pedal; carona não treme); garagem. NÃO testado: toque real no celular, vários carros juntos, corrida longa com caminhão até apagar o fogo, som ouvido por gente.
  - Cópia: `Backups.Veiculos_v93`.
- **v95 (PUBLICADA em 2026-12-23): o jogo carrega mais rápido no celular; chave da Música no lugar.**
  - USUÁRIO mandou fotos do celular: árvores cinza, carro e bicicleta sem roda por um tempo; e a chave da Música solta por cima de "Sons".
  - Causa: os 2 capitães do barco tinham 45 imagens (104 milhões de pontos, até 2048x2048), 90% de tudo que o celular baixava; árvores com a pintura em imagem separada; rodas só eram pedidas ao aparecer.
  - Feito: capitães com 1 imagem pequena por peça (256, rosto 512), sem SurfaceAppearance; árvores e frutas do `KitCidade` com a cor dentro da malha (sem imagem, nunca cinza); `CarregarAntes` (LocalScript) busca os veículos logo ao entrar. Mapa: de 115 para 2,2 milhões de pontos de imagem, de 56 para 16 imagens.
  - Configurações > Jogo: Sons, Música, Jogo mais leve, Nomes, Ficou preso?, todas pela lista `CHAVES` (chave nova já entra no lugar). Frases curtas que cabem. Garagem: "Carro" no botão estreito (campo `curto` em `VeiculosLista`).
  - Consertado também: tronco do ipê amarelo tinha a parte de cima amarela.
  - Testado: telas em tamanho de celular, música para e volta de verdade, 27 peças dos veículos prontas em 9 s, comer as 3 frutas, capitão com nome e botão, console limpo. NÃO testado: tempo de carregar num celular de verdade (no Studio as peças já estão guardadas).
  - Cópia: `Backups.Leve_v94`.
- **v96 (PUBLICADA em 2026-12-23): bebê na altura certa, berço sem sono, botão do filho mais perto.**
  - Pedidos do USUÁRIO: bebê sentado afundava no berço e no piso; poder pôr no berço mesmo sem sono (fica lá; com 10% de sono a menos deita, cochila e senta de novo); no brinquedo só dava para pôr o que mais precisava, ele quer o mais perto, sem ficar trocando de filho.
  - Altura: medida na malha do `BebeBase` (o ajuste antigo era do modelo de antes da v83). `ALT_SENTADO` 0,93 -> 1,38; engatinhando +0,17; colchão dos 3 berços 0,2 mais alto (`Deitar1`); cadeirinha, piniquinho, cavalinho e banheira acertados um a um (atributo `BebeSobe` na banheira moderna).
  - Berço: `Filhos.SONO_BERCO = 90`. Acima disso o botão é "Berço" e ele fica sentado; até 90, "Dormir". Sentado lá, `Filhos.cochilarSozinho` cochila uns 20 s ao chegar em 90 e senta. A missão de dormir só conta quando dorme.
  - Botões Pegar e de cuidar: módulo `ReplicatedStorage.FilhoPerto` (regra única): fica com o mesmo filho até ele passar de 11 studs, some 0,45 s e vem o outro; antes disso só troca se a própria criança andar até outro. Sem ninguém a 9 studs, vale o que mais precisa. Atributo `NoMovel` no boneco: móvel ocupado não aparece para os outros, a não ser que estejam pedindo (abaixo de 30).
  - Decisão: berço, cavalinho e caixa de brinquedos aparecem para o bebê perto mesmo sem precisar. O crescimento pelo cochilo agora vem a cada 10% de sono (antes o botão aparecia com 5%).
  - Testado: botões com clique, colo para o berço, sentar, cochilar e sentar, troca de botão com 2 bebês em 6 situações, choro, engatinhar, mamadeira, vitrine dos 5 móveis nos 3 estilos, amigo morador (2 jogadores automáticos). NÃO testado: toque real, 3 ou 4 bebês juntos, filho maior.
  - Cópia: `Backups.Berco_v95`. Lição: a tela do Studio às vezes para de desenhar (foto falha); minimizar e maximizar a janela resolve.
- **v97 (PUBLICADA em 2026-12-23): tudo sólido na cidade, portas automáticas, fruta sem relógio, câmera parada no telhado, "salvo" discreto.**
  - **Colisão:** só 2.279 das 9.361 peças do mapa seguravam o jogador. 1.158 peças comuns e 76 baixinhas viraram sólidas (atributo `Bate97`, para desfazer) e `Mapa.Batentes97` guarda os blocos invisíveis (mesas redondas, colunas, vasos, coqueiros, guarda-sóis, capitães). Continuam atravessáveis de propósito: flores, folhas, livros e cadeiras (encostar senta).
  - **Portas automáticas** (`PortasCidade`, etiqueta `PortaCidade`, atributos PortaDe, Meio, Desliza): banco, papelaria, cinema, biblioteca, hotel (e 6 quartos), restaurante, sorveteria, café, pizzaria, escola (entrada, torre e 2 salas). Correm para o lado a 9 studs; abrem também para os clientes. A folha nunca tem colisão.
  - Defeitos antigos corrigidos: Clube sem chão (cadeiras flutuando na grama), Escola com parede de tijolo tapando a entrada, coco com manchas verdes e azuis.
  - Escalar desligado em todo lugar (`SentarCliente`).
  - **Frutas:** sem contagem; cada uma enche 5% (era 30%) e engorda menos (`Fisico` 0,2).
  - **Casa:** telha sólida; buraco de janela sem vidro tem bloqueio invisível (`VaoFechado`).
  - **Telhado no celular:** a câmera fica parada, de cima, com a casa enquadrada; "Girar" vira a vista 90 graus; a conta é na altura do telhado (prévia embaixo do dedo); segundo dedo não atrapalha.
  - **"salvo"** (`Tema.salvo`): rodinha girando e palavra pequena embaixo das moedas, 2 s, no lugar do cartão verde.
  - Testado: caminho do início até 319 assentos e botões; andando de verdade em 17 entradas e contra vidro, balcão, mastro, coqueiro e caixote; 37 tipos de assento; 8 janelas da casa dos dois lados; cair no telhado; arrastar telhado e girar a vista com mouse; comer coco (60 para 65); clientes da pizzaria sentando. Console limpo. NÃO testado: toque real, policial/bombeiro/pescador depois da colisão, 2 pessoas.
  - **Conferência a pedido do usuário ("Todos os ajustes no mapa foram feito?", 2026-12-23), já dentro da v97:** empurrei um corpo contra cada peça visível do mapa. Achei e corrigi: 72 postes (rua e praça) só tinham a base sólida; cerquinhas da Escola, Restaurante e Pizzaria, corrimãos do Hotel e da Loja de Surf, postes finos de toldo, fila dos Correios e microfone deixavam passar; as 3 cadeiras de espera da Delegacia não tinham lugar de sentar (ganharam, e subiram 0,6). Na Escola, as salas ficaram fechadas por dentro depois da colisão: vaso da sala A foi para o canto, armários mais finos, carteiras 0,3 para o lado, mesa da professora da sala B 1,2 para o lado; um disco solto na malha `Enfeites` foi apagado (malha antiga no atributo `MalhaAntes97b`).
  - Testado andando: poste, cercas, fila, toldo, salas A e B até o fundo e sentando; policial (bandidos andam 60 s sem travar, viatura sai, +40), caminhão sai do quartel, pesca começa. Apagar o fogo não foi repetido.
  - **Falta no mapa:** quadra; pousada; elevador do Hotel é só enfeite (3º andar e piscina do terraço, 4 espreguiçadeiras, sem acesso); 2º andar da Escola com carteiras antigas; Loja de Surf meio vazia.
  - Cópias: `Backups.Salvo_v96`.
- **v99 (PUBLICADA em 2026-12-23): beiral que mesclava e botão "Gerar automático".**
  - USUÁRIO (foto do celular): "Tem um beral q está alinhado so telhado, ai fica mesclando com a textura." O triângulo dos degraus de dentro da Casinha ficava no mesmo plano das telhas. Agora ele é fino, 0,05 mais baixo e tem ripa por cima. Medido com raios: de até 753 pontos misturados por casa para 0 em 48 combinações (6 formatos, todos os modelos).
  - USUÁRIO: "Onde está cobrir casa, poe gerar automaticamente ou algo assim, pq a pessoa perfe o telhado q ela fez". Botão virou "Gerar automático"; com telhado já feito ele fica cinza, pergunta "O telhado que você fez vai mudar!" (Deixar o meu / Gerar) e depois lembra "Não gostou? Aperte Desfazer". Desfazer devolve o telhado e as moedas.
  - Da mesma foto: o nome do lugar embaixo do minimapa ("Minha casa") ficava atrás do botão do carrinho; agora encolhe para caber. "Construir" ganhou folga dos lados.
  - Testado com cliques na tela de celular simulada: arrastar um pedaço, Deixar o meu (nada muda), Gerar, Desfazer (21 quadrados e 92.127 moedas voltaram), telhado parcial voltando do salvamento. NÃO testado: toque real. Cópia: `Backups.Telhado_v98`.
- **v98 (PUBLICADA em 2026-12-23): telhado com caída, modelos, altura e cores.** Aprovado pelo USUÁRIO ("quero opcao de modelos e altura do telhado e acor do telhado e beral. Faz isso aprovado").
  - Tela Telhado: Modelo (Clássico, Casinha, Moderno, Reto, Castelo), Altura (Baixo, Médio, Alto), Telha (telha, barro, madeira), Cor, Beiral e Virar (Casinha e Moderno). Tudo muda na hora e é de graça; paga-se só o quadrado (15 cada; antes 10 ou 20).
  - Botão grande "Cobrir a casa" (com o preço total) ou arrastar por cima. O jogo acha sozinho o que está cercado por paredes (`TelhadoRegras.cercado/faltam`): casa quadrada, L, T ou U, sem precisar de parede no meio. Arrastando, o telhado aparece em azul do jeito que vai ficar.
  - A câmera fica parada, de quina e de cima, no celular e no computador; Girar vira a vista. Apagar tira o telhado inteiro (metade de volta). Pintar também pinta telhado (telhas) e beiral, de graça.
  - Código: `ReplicatedStorage.TelhadoForma` (desenho; cópia em `arte/obra/telhado_forma.luau`), `Casa.agendarForma/criarQuadrados/tirarTelhado/voltarTelhado`, `Construcao.Telhado` (pedir, mudar), remote `TelhadoJeito`. Os quadrados pagos continuam em `Telhado_Telha` (invisíveis); o que se vê é a pasta `TelhadoForma`. O jeito da casa é o atributo `Jeito` ("casinha|2|telha|5|1|0") e é salvo no primeiro quadrado (`telhas[1].j`).
  - Casa antiga volta com o Clássico (telha ou madeira como era). Casas prontas: Fofa = Casinha rosa, do Mar = Moderno azul-marinho, Cabana = Casinha alta de madeira.
  - Consertado junto: o telhado das casas prontas sobrava para um lado só (as paredes iam para a grade e as telhas não).
  - Testado com cliques: 5 modelos, altura, cores, beiral, virar, girar, cobrir, arrastar, apagar, desfazer e refazer (moedas batem), pintar o telhado, casa em U feita pelos pedidos de verdade, guardar e usar casa, entrar (o telhado some) e pisar em cima; 3 jogadores automáticos (visitante recusado, pedidos inválidos, 50 trocas seguidas). Console limpo. NÃO testado: toque real no celular, casa já publicada do usuário, morador com permissão completa mexendo no telhado.
  - Fotos: `arte/obra/telhado-modelos.jpg`, `telhado-tela-celular.jpg`. Cópia: `Backups.Telhado_v97`.
- 2026-12-24 — Vídeo de capa (31,7 s, 1920×1080, 30 fps, MP4, 43 MB) em `arte/video/vila-feliz-capa-31s.mp4`, montado por `arte/video/edita.py`. Ordem: bebês chorando, bombeiro, policial, garçom, pescador, correria e colo, reforma da casa, família com a faixa "Vila Feliz". Tudo gravado de dentro do jogo pelo `CaptureService` (o monitor estava desligado). Sons do próprio jogo e músicas instrumentais do acervo licenciado do Roblox (Cartoon Chase, Yvo Abadi, 1839336610; Happy Forever Ukulele, Patrick Fradji Maarek, 1839580471). Sem narração nem texto de propaganda. Ainda não enviado ao Creator Hub.
- 2026-12-24 — v100: `MOEDAS_NOVO` = 1.500 (pedido do usuário). Testado como jogador novo (`TesteJogadorNovo`): entrou com 1.500. Salvo na nuvem (versão 105 do lugar). PUBLICADA em 2026-12-24 (site do Roblox mostra atualização às 12:20 UTC). Miniaturas e ícone feitos com quadros reais do jogo em `arte/capa/` (ainda não enviados). Descrição do jogo está vazia no site.
