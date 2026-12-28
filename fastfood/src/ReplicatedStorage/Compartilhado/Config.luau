-- Todos os números de balanceamento do jogo ficam aqui.
-- Ao mudar a economia: rode o simulador antes e atualize docs/01-design-do-jogo.md.

local Config = {}

Config.Teste = {
	-- No Studio, o Play abre direto na partida. Troque para false para testar o lobby.
	IniciarComoPartida = false,
	ComandosNoStudio = true, -- painel de testes (nunca funciona no jogo publicado)
	EscalaRapida = 5, -- quantas vezes o tempo acelera no botão de teste
}

Config.Partida = {
	maxJogadores = 4,
	duracaoManha = 40,
	duracaoPrimeiraNoite = 90, -- a primeira tem mais tempo, para fazer o guia e preparar o dia 1
	duracaoAberto = 90,
	anoitecer = 10, -- fim do dia, já escurecendo (só visual)
	duracaoFechamento = 15, -- pré-noite: não chega cliente, mas tudo continua funcionando
	duracaoDerrota = 8, -- quanto o relatório fica na tela quando a fama acaba
	esperaEquipe = 30, -- quanto a partida espera o resto da equipe chegar
	esperaJogarDeNovo = 15, -- depois do primeiro voto, recomeça mesmo sem os outros
}

Config.Lobby = {
	vagas = 4, -- por caminhonete
	contagem = 5, -- segundos depois de o líder apertar Começar
	-- Sem ninguém apertar Começar nesse tempo, todos descem (para não travar o caminhão).
	esperaComecar = 20,
	hora = 16.6, -- hora do céu no lobby (fim de tarde)
	esperaEnvio = 20, -- se o teleporte não acontecer nesse tempo, libera a caminhonete
}

Config.Teleporte = {
	tentativas = 3,
	intervalo = 2,
}

-- Quem cai pode voltar enquanto a partida estiver no ar (sem prazo).
Config.Reconexao = {
	batida = 30, -- de quanto em quanto tempo a partida avisa que está viva
	validade = 120, -- sem aviso nesse tempo, a partida é dada como encerrada
}

-- Pedidos = sanduíches, não pessoas. Todo cliente que aparece conta para a fama.
Config.Pedidos = {
	-- Dias 1 a 10: a lista (vezes o ajuste de equipe). Do 10 ao `diaTeto` sobe de forma suave
	-- até `teto` e daí em diante não cresce mais: igual para 1 a 4 jogadores (partida sem fim).
	base = { 5, 6, 8, 11, 14, 18, 20, 23, 28, 31 },
	diaTeto = 30,
	teto = 120, -- pedidos do dia no teto, vezes (famaBase + fama/100): 180 com a fama cheia
	famaBase = 0.5, -- pedidos × (famaBase + fama/100)
	metaDoRitmo = 0.7, -- nunca vêm menos que esta parte do que a equipe vendeu ontem
}

Config.Contas = {
	base = { 30, 30, 35, 40, 50, 60, 75, 90, 110, 130 },
	-- Igual aos pedidos: sobe até o `diaTeto` e para em `teto` por dia. `tarde` soma essa parte
	-- por dia entre o 8 e o 10; `curva` mais alta deixa o aumento para os últimos dias.
	teto = 1200,
	tarde = { [1] = 0.06, [2] = 0.08, [3] = 0.04, [4] = 0 },
	curva = { [1] = 1.5, [2] = 1, [3] = 1.5, [4] = 1.5 },
}

Config.Equipe = {
	[1] = { pedidos = 1.03, contas = 0.93, dinheiro = 200 },
	[2] = { pedidos = 1.42, contas = 1.2, dinheiro = 280 },
	[3] = { pedidos = 1.86, contas = 1.6, dinheiro = 360 },
	[4] = { pedidos = 1.84, contas = 2.62, dinheiro = 440 },
}

-- Quanto do ajuste de equipe vale nos dias 1 a 6 (depois vale tudo).
Config.RampaEquipe = { 0, 0, 0.2, 0.4, 0.6, 0.8 }

-- A partida só acaba quando a fama chega a zero. Ela muda na hora, por sanduíche.
Config.Fama = {
	inicial = 50,
	maxima = 100,
	porAtendido = 1,
	porPerdido = 2,
	mesaLimpa = 1, -- um grupo que senta numa mesa limpa
	-- Caixa negativo no fim do dia: -1 de fama a cada `dividaPasso` devidos, até `dividaTeto`.
	-- No dia em que o banco oferece o empréstimo ainda não há castigo.
	dividaPasso = 10,
	dividaTeto = 20,
}

Config.Preco = {
	sanduiche = 12,
}

-- Cada terreno é comprado uma vez e já vem completo (não há ampliação). `rendePorNivel` é o que
-- o campo dá por colheita, ou quantas vacas cabem no pasto; `nivelInicial` é quantos terrenos
-- a partida já começa tendo. Cada pasto tem o seu cocho.
Config.Terrenos = {
	-- o que foi colhido (ou o campo recém-comprado) volta a ficar pronto depois deste tempo
	trigo = { custo = 100, rendePorNivel = 20, niveisPorLote = 1, nivelInicial = 1, segundosParaCrescer = 120 },
	milho = { custo = 100, rendePorNivel = 12, niveisPorLote = 1, nivelInicial = 1, segundosParaCrescer = 120 },
	pasto = { custo = 100, rendePorNivel = 12, niveisPorLote = 1, nivelInicial = 1 },
}

Config.Gado = {
	custoBezerro = 20,
	-- O bezerro cresce pelo tempo, de noite e de dia. Para isso precisa comer: 1 milho vale
	-- `segundosParaCrescer / refeicoes` segundos de crescimento, em bocados (1 porção cada).
	segundosParaCrescer = 180,
	refeicoes = 2,
	segundosPorBocado = 3, -- de quanto em quanto tempo cada vaca tira 1 porção do cocho
	-- Segurando o botão do cocho sai 1 milho a cada tanto. Com pouco milho, come primeiro a
	-- vaca mais crescida. O agricultor contratado só alimenta as vacas que vão fazer falta
	-- para o que resta de hoje e mais estes dias.
	segundosPorMilhoDespejado = 0.4,
	diasDoAgricultor = 2,
	carnePorVaca = 5,
	-- Vacas do começo da partida: quantas refeições cada uma já comeu (2 = pronta).
	iniciais = { 2, 2, 1, 1 },
}

Config.Carregar = {
	capacidade = 5, -- por viagem, sem melhoria nenhuma
	velocidade = 16, -- de quem anda, sem melhoria nenhuma
}

-- Melhorias permanentes: valem para sempre, compradas com Fichas (ganhas jogando) ou Robux.
-- Um dia 10 rende cerca de 105 Fichas: cada nível pede várias partidas.
Config.Melhorias = {
	ordem = { "carne", "pao", "trigo", "milho", "velocidade", "marketing", "preco" },
	custos = { 120, 300, 700 }, -- Fichas do nível 1, 2 e 3 (carregar e velocidade)
	custosDoNegocio = { 250, 600, 1400 }, -- marketing e preço: valem para a equipe toda
	marketing = { 0.1, 0.2, 0.3 }, -- clientes a mais; se forem embora, não tiram fama
	preco = { 1, 2, 3 }, -- $ a mais por sanduíche
	carga = { 1, 2, 3 }, -- itens a mais por viagem em cada nível
	velocidade = { 0.04, 0.08, 0.12 }, -- parte a mais de velocidade em cada nível
	-- Ao completar o dia d, cada jogador que trabalhou ganha base + d Fichas.
	fichasBase = 5,
	-- Pacotes vendidos por Robux. `id` é o do produto criado no site; com 0 o botão não aparece.
	-- O preço se muda no site; ao lado, o sugerido.
	pacotes = {
		{ id = 3745290883, fichas = 200 }, -- 49 Robux
		{ id = 3745290889, fichas = 600 }, -- 119 Robux
		{ id = 3745290894, fichas = 1800 }, -- 299 Robux
	},
}

-- Quando a fama acaba, alguém da equipe pode pagar e a partida continua no dia seguinte,
-- com `fama` e `dinheiro` a mais para todos. Paga-se só com Robux (pedido do dono).
Config.Reviver = {
	fama = 30,
	dinheiro = 1000,
	id = 3745290811, -- produto do Roblox (49 Robux); com 0 não há como continuar
	contaNoRanking = false, -- quem continua não sobe mais no ranking de dias
	esperaCompra = 60, -- segundos que o "jogar de novo" espera a compra terminar
}

-- Cozinha de brincar do lobby: as máquinas do jogo, sem passo a passo e sem valer nada.
-- Tempos em segundos (cada jogador tem a sua bancada).
Config.Treino = {
	moerCarne = 3, -- moedor
	fritar = 4, -- fritadeira
	moer = 3, -- moinho de trigo
	assar = 4, -- forno
	colher = 1.5, -- trigo
	chao = { 14, 80, -80, -4 }, -- x mín., x máx., z mín., z máx.: onde o piso da cozinha substitui a grama
}

-- Guia rápido do começo: aparece no dia 1 de toda partida, até a pessoa terminar ou pular
-- (cada um pula só o seu). Cada passo passa quando ela pega o item (`pega`), larga (`larga`) ou
-- manda uma vaca para o caminhão (`vaca`), sova a massa (`sova`) ou tira o pão do forno (`tira`: ele vai sozinho para o armário). `alvo` diz para onde a setinha aponta.
-- `semColheita`: quantos passos pular se a equipe já colheu tudo.
Config.Guia = {
	passos = {
		{ alvo = "milho", pega = "milho", semColheita = 2, texto = "Colha o milho" },
		{ alvo = "cocho", larga = "milho", texto = "Segure o botão e despeje o milho no cocho" },
		{ alvo = "vaca", vaca = true, texto = "Mande a vaca pronta pro caminhão" },
		{ alvo = "trigo", pega = "trigo", semColheita = 6, texto = "Colha o trigo" },
		{ alvo = "moinho", larga = "trigo", texto = "Leve o trigo ao moinho" },
		{ alvo = "moinho", pega = "farinha", texto = "Espere moer e pegue a farinha" },
		{ alvo = "massa", larga = "farinha", texto = "Deixe a farinha na mesa de massa" },
		{ alvo = "massa", sova = true, texto = "Aperte de novo para sovar a massa" },
		{ alvo = "forno", tira = true, texto = "Espere assar e tire o pão do forno" },
	},
	fim = "Agora a carne: moedor, fritadeira e montagem. O restaurante abre quando o relógio zerar.",
	segundosDoFim = 8,
	-- o relógio da primeira noite para aqui enquanto alguém ainda está no guia (tempo para a
	-- carne voltar e montar), por no máximo `esperaMaxima` segundos
	seguraEm = 45,
	esperaMaxima = 150,
}

-- Classes: compra-se com Fichas no lobby, uma vez, e depois se troca à vontade. O bônus vale só
-- para o que ele mesmo faz. `tempo` multiplica a duração (0.7 = 30% mais rápido), `carga` é a
-- mais por viagem, `dobro` é quantos sanduíches saem por clique e `velocidade` é a parte a mais
-- ao andar. Nenhum bônus dá dinheiro: no simulador +$1 por sanduíche desequilibrava o jogo.
Config.Classes = {
	custo = 150, -- Fichas por classe
	ordem = { "trigo", "milho", "vaqueiro", "chapeiro", "padeiro", "montador", "atendente", "limpeza" },
	papeis = {
		trigo = { nome = "Agricultor de trigo", bonus = "Colhe trigo 30% mais rápido e leva +2", tempo = { colher_trigo = 0.7 }, carga = { trigo = 2 } },
		milho = { nome = "Agricultor de milho", bonus = "Colhe milho 30% mais rápido e leva +2", tempo = { colher_milho = 0.7 }, carga = { milho = 2 } },
		vaqueiro = { nome = "Vaqueiro", bonus = "Leva +3 carnes por viagem", carga = { carne = 3 } },
		chapeiro = { nome = "Chapeiro", bonus = "A fritura que você liga é 30% mais rápida", tempo = { fritar = 0.7 } },
		padeiro = { nome = "Padeiro", bonus = "Forno 30% mais rápido e +2 pães e farinha", tempo = { forno = 0.7 }, carga = { pao = 2, farinha = 2 } },
		montador = { nome = "Montador", bonus = "Cada clique monta 2 sanduíches", dobro = 2 },
		atendente = { nome = "Atendente", bonus = "Anda 8% mais rápido", velocidade = 0.08 },
		limpeza = { nome = "Limpeza", bonus = "Limpa mesas 2 vezes mais rápido", tempo = { mesa = 0.5 } },
	},
}

-- Dinheiro da partida vendido por Robux, para quem ficou sem. Com id = 0 o botão não aparece.
Config.Dinheiro = {
	pacotes = {
		{ id = 0, valor = 200 },
		{ id = 0, valor = 600 },
	},
}

-- Presente da Dona Mimosa, na praça do lobby: quem pega uma vez passa a começar a partida com
-- mais `dinheiro` no caixa quando for quem criou a equipe (não soma entre os jogadores).
-- Não se exige curtida nem favorito: o jogo não vê curtidas, e prêmio por elas é arriscado.
Config.Presente = { dinheiro = 100 }

-- Ajudantes contratados dentro da partida. A diária é paga ao contratar e de novo a cada
-- manhã, mesmo sem dinheiro (o caixa fica negativo). Não há demissão: quem entra fica até o fim.
Config.Funcionarios = {
	liberaNoDia = 1, -- dá para contratar desde o primeiro dia
	velocidade = 10, -- studs por segundo, no nível 1
	pausa = 1.2, -- segundos para pegar ou deixar alguma coisa
	montaACada = 2.5, -- segundos por sanduíche
	serveACada = 3, -- segundos entre um cliente e outro
	-- Cada funcionário é melhorado sozinho dentro da partida: `custo` é pago uma vez, `leva` é
	-- quanto se carrega por viagem, `rapidez` vale para andar e trabalhar, `diaria` multiplica a diária.
	niveis = {
		{ leva = 2, rapidez = 1, diaria = 0.8, custo = 0 },
		{ leva = 3, rapidez = 1.1, diaria = 1, custo = 60 },
		{ leva = 4, rapidez = 1.2, diaria = 1.2, custo = 100 },
		{ leva = 5, rapidez = 1.3, diaria = 1.4, custo = 150 },
		{ leva = 7, rapidez = 1.5, diaria = 1.6, custo = 300 },
	},
	-- Quanto da diária se paga em cada dia: começa pela metade, porque no começo se vende
	-- pouco, e vale inteira a partir do dia 8. O primeiro número é o dia 1.
	parteDaDiaria = { 0.5, 0.5, 0.5, 0.6, 0.7, 0.8, 0.9 },
	-- Quanto cada contratado a mais na mesma área encarece a diária (1º, 2º, 3º...).
	vezes = { 1, 1.25, 1.5, 1.75, 2 },
	-- Os funcionários são de uma área e escolhem sozinhos o que fazer dentro dela: cada um tem uma
	-- tarefa preferida (a que tiver menos gente) e, sem trabalho nela, ajuda nas outras da área.
	ordem = { "campo", "gado", "cozinha", "salao" },
	areas = {
		campo = { nome = "Campo", faz = "Colhe trigo e milho", diaria = 35, max = 5, tarefas = { "trigo", "milho" } },
		gado = { nome = "Gado", faz = "Manda a vaca e leva a carne", diaria = 35, max = 3, tarefas = { "vaqueiro" } },
		cozinha = { nome = "Cozinha", faz = "Pão, fritura e montagem", diaria = 40, max = 5, tarefas = { "padeiro", "chapeiro", "montador" } },
		salao = { nome = "Salão", faz = "Atende e limpa as mesas", diaria = 40, max = 4, tarefas = { "atendente", "limpeza" } },
	},
}

-- Colher demora: o trigo ou o milho só chega no fim. O boneco fica preso (Config.Parado).
Config.Colheita = {
	segundos = 2,
	folga = 4, -- studs que dá para se mexer sem cancelar (vale também para limpar mesa)
}

-- Quanto dura o gesto de cada ação (segundos). É só visual: o trabalho vale na hora.
Config.Gestos = {
	moinho = 1.5,
	forno = 1, -- tirar o pão: ele vai direto para o armário
	armario = 1,
	fritadeira = 4, -- fica fritando o tempo todo (o mesmo de Config.Producao.segundosPorFritura)
	montar = 1, -- aqui o sanduíche só fica pronto no fim (partida/Servico)
	massa = 1, -- sovar: a massa vai para o forno
	moedor = 2,
	refri = 1,
	doca = 1.1,
	caminhao = 1.2,
	balcao = 1,
	vaca = 1.5, -- mandar a vaca para o caminhão
}

-- Quantos lugares cada aparelho tem: enquanto estão todos ocupados (por jogadores ou
-- funcionários), ninguém mais usa. Aparelho que não está aqui não tem limite.
-- O campo (colher) vale por campo, a vaca por vaca e a mesa por mesa.
Config.Vagas = {
	massa = 1, forno = 1, moedor = 1, moinho = 1, fritadeira = 2, montar = 2,
	caminhao = 1, doca = 1, colher = 2, vaca = 1, mesa = 1, refri = 1,
}

-- Ações que seguram o jogador parado até a animação acabar (não dá para andar nem pular).
Config.Parado = {
	colher = true, moinho = true, forno = true, armario = true, fritadeira = true, montar = true,
	massa = true, moedor = true, refri = true, vaca = true,
	balcao = true, doca = true, caminhao = true,
}

-- Comprar no próprio lugar (campo, pasto, bezerro, mesa): segurar o botão evita clique sem querer.
Config.Compras = {
	segurar = 1.5,
}

-- Engrenagem (som, qualidade, idioma): fica guardada no perfil de cada jogador.
Config.Ajustes = {
	niveisDeSom = 10, -- o volume dos sons vai de 0 a 10
	qualidades = { "baixa", "media", "alta" },
	esperaParaSalvar = 2, -- segundos sem mexer até gravar na nuvem
}

Config.Producao = {
	segundosPorMoagem = 4, -- o depósito de trigo mói junto tudo o que receber
	segundosPorFornada = 5, -- o forno assa junto tudo o que estiver dentro
	pausaForno = 1.5, -- porta aberta antes de começar a fornada que está na fila
	segundosPorFritura = 4, -- a fritadeira frita junto tudo o que estiver dentro
	segundosPorSanduiche = 0.4, -- intervalo entre um clique e outro na mesa de montagem
	capacidadeForno = { 4, 8, 12 }, -- pães por fornada, em cada nível do forno
	segundosPorCarneMoida = { 3, 2, 1, 0.7 }, -- o moedor, em cada nível
	cestos = 2, -- a fritadeira tem duas vagas, uma para cada funcionário
	carnesPorCesto = 4, -- um clique tira até isto da geladeira
}

-- Aparelhos comprados no próprio lugar (botão de segurar). O refrigerante e o autoatendimento
-- custam metade para quem joga sozinho.
Config.Aparelhos = {
	forno = { custos = { 80, 160 } },
	moedor = { custos = { 80, 160, 320 } },
	refrigerante = { equipe = 100, solo = 50, copo = 5, quemQuer = 0.5, porClique = 4, maximo = 12 },
	autoatendimento = { equipe = 300, solo = 150 },
}

-- O caminhão de gado busca as vacas escolhidas; o do frigorífico volta com a carne.
Config.Caminhoes = {
	vagasDeGado = 3, -- vacas por viagem
	velocidade = 30, -- studs por segundo, de frente
	velocidadeRe = 16,
	esperaPorVaca = 2, -- depois da última subir, quanto o caminhão ainda espera
	preparo = 8, -- segundos dentro do frigorífico até a carne ficar pronta
	esperaVazio = 1.5, -- o frigorífico vai embora esse tempo depois de esvaziado
	portas = 0.9, -- segundos para abrir ou fechar portas e rampa
	andarDaVaca = 14, -- studs por segundo indo sozinha até o caminhão
}

Config.Estoque = {
	paoQueSobra = 20,
}

-- Mesas: quem come sentado deixa gorjeta; a mesa usada fica suja até alguém limpar.
Config.Salao = {
	mesasIniciais = 4, -- o salão tem lugar para 16: o jogador escolhe qual comprar
	custoMesa = 40, -- a primeira mesa nova; cada uma depois custa `custoPasso` a mais
	custoPasso = 10,
	gorjetaPorPessoa = 2,
	segundosParaLimpar = 1.2, -- limpando: a mesa só fica livre no fim
}

Config.Clientes = {
	paciencia = 30,
	bonusPacienciaSolo = 1.25,
	maxVisiveis = 5, -- pedidos na fila; com a fila cheia, os próximos esperam para entrar
	velocidade = 10, -- studs por segundo andando até a fila e indo embora
	-- Clientes com cara de amigos dos jogadores (sem nome). Desligue para voltar às silhuetas.
	aparenciaAmigos = true,
	amigosMaximo = 20, -- quantos avatares de amigos preparar por partida
	tempoComendo = 14, -- segundos para comer o primeiro sanduíche da pessoa
	comerExtra = 12, -- e para cada sanduíche a mais que ela pediu
	-- Sanduíches que cada pessoa pede, a partir de cada dia: um pedido de N sanduíches vira
	-- N dividido por isto de pessoas (arredondado), cada uma comendo o seu.
	pedidoPorPessoa = {
		{ dia = 1, valor = 1 },
		{ dia = 8, valor = 1.5 },
		{ dia = 14, valor = 2 },
		{ dia = 22, valor = 2.5 },
	},
	tempoRecebendo = 1, -- no balcão, pegando a bandeja; a próxima entrega espera acabar
	pessoasMaximo = 30, -- bonecos no restaurante ao mesmo tempo (desempenho no celular)
	primeiraChegada = 2, -- segundos depois de abrir
	folgaFinal = 4, -- o último chega (paciência + folga) antes de fechar
	-- Maior pedido de um cliente, a partir de cada dia.
	pedidoMaximo = {
		{ dia = 1, maximo = 3 },
		{ dia = 5, maximo = 4 },
		{ dia = 10, maximo = 5 },
		{ dia = 15, maximo = 6 },
	},
}

Config.CaixaGratis = {
	jogadores = 0, -- equipes até este tamanho ganham o caixa (0 = ninguém: o cliente espera ser servido)
	intervalo = 3, -- segundos entre uma entrega e outra
}

Config.Emprestimo = {
	valor = 150,
	devolve = 180,
	prazo = 3,
}

-- Placas do cenário: só aparecem perto (studs, a partir da beirada do objeto).
Config.Placas = {
	distancia = 10, -- estações e campos
	vaca = 18, -- a porcentagem de quem está crescendo se vê de fora do pasto
	cliente = 30, -- balão com o pedido e a paciência
	forno = 30, -- enquanto assa ou quando fica pronto
	caminhonete = 20, -- no lobby
}

-- Logo do jogo (feito por ferramentas/montar-logo.py): `alto` para telas, `faixa` para placas.
Config.Logo = {
	alto = "rbxassetid://125417416943713", -- 1024×588
	faixa = "rbxassetid://109317060705815", -- 1024×132
}

-- Abertura da partida: a equipe na porta, com o vovô passando o restaurante. `solo` é o
-- texto de quem joga sozinho.
Config.Abertura = {
	ligada = true,
	antes = 2.6, -- segundos mostrando a fachada e o logo antes da primeira fala
	depois = 0.8,
	falas = {
		{ segundos = 5, texto = "Este foi o último hambúrguer que eu fiz aqui." },
		{ segundos = 4, texto = "Agora o restaurante é de vocês.", solo = "Agora o restaurante é seu." },
		{
			segundos = 7,
			texto = "Façam um bom trabalho e não deixem a fama chegar a zero.",
			solo = "Faça um bom trabalho e não deixe a fama chegar a zero.",
		},
		{ segundos = 2.5, texto = "Boa sorte!" },
	},
}

-- Dia e noite (só visual): {parte da fase já passada, hora do céu}.
Config.Ceu = {
	-- O planejamento é à noite; o dia nasce quando o restaurante abre.
	espera = 22,
	fim = 23,
	Abertura = { { 0, 16.4 }, { 1, 17 } }, -- fim de tarde na porta
	Manha = { { 0, 22 }, { 1, 22 } },
	Aberto = { { 0, 6.6 }, { 0.05, 8 }, { 0.5, 13 }, { 1, 17.3 } }, -- até começar a anoitecer
	Anoitecer = { { 0, 17.3 }, { 1, 20 } },
	Fechamento = { { 0, 20 }, { 1, 22 } },
	-- como fica a luz com a noite fechada
	noite = {
		brilho = 2.4,
		ambiente = Color3.fromRGB(125, 128, 165),
		fora = Color3.fromRGB(145, 155, 200),
		exposicao = 0.25,
	},
}

-- Recorde em cima da cabeça, quadros e pódio do lobby.
Config.Ranking = {
	linhas = 10, -- nomes em cada quadro
	atualizar = 90, -- segundos entre uma busca e outra pelos outros servidores
	alturaDaEtiqueta = 2.3, -- studs acima da cabeça
	distanciaDaEtiqueta = 60,
}

Config.Seguranca = {
	pedidosPorSegundo = 10,
	folgaDistancia = 6,
}

-- O servidor confere se o boneco andou mais do que consegue (teletransporte, velocidade).
Config.Vigia = {
	ligado = true,
	margem = 1.4, -- quanto além da própria velocidade ainda é aceito
	folga = 3, -- segundos de caminhada que podem chegar de uma vez (internet travando)
	bloqueio = 3, -- segundos sem os botões depois de um movimento impossível
	avisos = 3, -- tantos flagras dentro da janela e a partida sai do ranking
	janela = 60, -- segundos
	carencia = 2, -- sem julgar depois de o servidor mudar o boneco de lugar
}

-- Sons do jogo, todos do catálogo gratuito do Roblox. `id = 0` deixa mudo.
-- `perto`/`longe`: até onde se ouve cheio e de onde some (studs).
-- `trecho`: de que segundo a que segundo do áudio se usa; `repete`: parte que fica voltando.
Config.Sons = {
	caminhao = { id = 9125350177, volume = 3, perto = 16, longe = 140, trecho = { 0.4, 24 }, repete = { 6, 13 } },
	fritadeira = { id = 9114542867, volume = 0.9, perto = 8, longe = 60, trecho = { 1.5, 30 }, repete = { 1.5, 30 } },
	forno = { id = 87293491211854, volume = 2, perto = 8, longe = 60, trecho = { 6, 40 }, repete = { 6, 40 } },
	moinho = { id = 9112778678, volume = 0.7, perto = 10, longe = 70, trecho = { 0, 30 }, repete = { 0, 30 } },
	trigo = { id = 9114518070, volume = 1, perto = 10, longe = 60 },
	milho = { id = 9114576499, volume = 2.5, perto = 10, longe = 60 },
	vaca = { id = 138223429, volume = 0.4, perto = 12, longe = 90, trecho = { 0.9, 2.9 } },
	buzina = { id = 9120303340, volume = 1.5, perto = 30, longe = 260 }, -- caminhão chegou
	-- sem distância: a equipe toda ouve igual, esteja onde estiver
	comprarPasto = { id = 9114757271, volume = 1, trecho = { 0.8, 2.9 } }, -- martelo na cerca
	comprarVaca = { id = 9125934750, volume = 2, trecho = { 0.4, 2.6 } }, -- sino de vaca
	comprarCampo = { id = 9114092562, volume = 1, trecho = { 0.5, 2.2 } }, -- pá na terra
	contratar = { id = 9117264345, volume = 0.7 }, -- apito
	comprarMesa = { id = 9120891869, volume = 1, trecho = { 0.7, 1.7 } }, -- madeira no chão
}
Config.Muu = { minimo = 8, maximo = 20 } -- segundos entre um mugido e outro no pasto

-- Quem usa os comandos de dono no chat, além do dono do jogo (números de usuário).
Config.Moderacao = {
	donos = {} :: { number },
}

return Config
