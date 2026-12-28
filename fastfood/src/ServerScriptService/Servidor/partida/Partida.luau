-- Relógio do dia (planejamento à noite → aberto de dia → fechamento), derrota e reinício.
-- No código a fase de planejamento se chama "Manha".

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Estado = require(script.Parent.Estado)
local Carregar = require(script.Parent.Carregar)
local Economia = require(script.Parent.Economia)
local Fazenda = require(script.Parent.Fazenda)
local Cozinha = require(script.Parent.Cozinha)
local Clientes = require(script.Parent.Clientes)
local Figurantes = require(script.Parent.Figurantes)
local Rotulos = require(script.Parent.Rotulos)
local Postes = require(script.Parent.Postes)
local Cerca = require(script.Parent.Cerca)
local Moveis = require(script.Parent.Moveis)
local Bancadas = require(script.Parent.Bancadas)
local Frigorifico = require(script.Parent.Frigorifico)
local Salao = require(script.Parent.Salao)
local Aparelhos = require(script.Parent.Aparelhos)
local Quadro = require(script.Parent.Quadro)
local Funcionarios = require(script.Parent.Funcionarios)
local Vigia = require(script.Parent.Vigia)
local Abertura = require(script.Parent.Abertura)
local Sons = require(script.Parent.Sons)
local Oficina = require(script.Parent.Parent.Oficina)

local Partida = {}

local tempo = 0 -- segundos que faltam na fase
local escala = 1 -- velocidade do tempo (teste)
local prontos: { [Player]: boolean } = {}
local ativos: { [Player]: boolean } = {} -- quem fez alguma coisa hoje (só eles ganham Fichas)
local derrota: string? = nil
local famaAoAbrir = 0 -- para o relatório
local tempoPrevisao = 0
local comecou = false -- já chegou alguém e o dia 1 está valendo
local esperados = 0 -- tamanho da equipe que ainda está chegando
local votos: { [Player]: boolean } = {} -- quem quer jogar de novo
local tempoVotacao: number? = nil
local reviveu = false -- a equipe pagou para continuar
local esperaCompra = 0 -- segura o "jogar de novo" enquanto alguém está pagando
local criador: number? = nil -- UserId de quem criou a equipe (só no jogo publicado)
local presenteDado = false
local seguradoPeloGuia = 0 -- quanto a primeira noite já esperou
local guiaFeito: { [number]: boolean } = {} -- quem já terminou ou pulou o guia nesta partida

-- `saindo` é quem está indo embora e ainda aparece na lista.
local function presentes(saindo: Player?): { Player }
	local lista = Players:GetPlayers()
	local posicao = saindo and table.find(lista, saindo)
	if posicao then
		table.remove(lista, posicao)
	end
	return lista
end

local function jogadoresNaPartida(): number
	return math.clamp(#Players:GetPlayers(), 1, Config.Partida.maxJogadores)
end

-- O que a pessoa leva nas mãos vai sozinho para o destino.
local function devolverCarga(jogador: Player)
	local item, quantidade = Carregar.retirar(jogador)
	if item == "trigo" then
		Estado.v.trigoNoMoinho += quantidade
	elseif item == "milho" then
		Fazenda.porNoCocho(quantidade)
	elseif item then
		Estado.v[item] += quantidade
	end
end

local function carneDisponivel(): number
	local v = Estado.v
	return v.carne
		+ v.carneFrita
		+ v.sanduiche
		+ v.carneNaDoca
		+ v.carneNoCaminhao
		+ v.carneChegando
		+ Carregar.total("carne")
end

local function atualizarPrevisao()
	local v = Estado.v
	local dias = {}
	for k = 0, math.max(2, Config.Gado.diasDoAgricultor) do
		local pedidos = v.pedidosHoje
		if k > 0 then
			pedidos = Formulas.clientesDoDia(v.dia + k, v.jogadores, v.fama, v.ritmo, Formulas.nivelDaEquipe("marketing"))
		end
		dias[k + 1] = { pedidos = pedidos, contas = Formulas.contas(v.dia + k, v.jogadores) }
	end

	local porVaca = Config.Gado.carnePorVaca
	local faltaHoje = math.max(0, v.pedidosHoje - v.atendidosHoje - v.perdidosHoje)
	local carneHoje = carneDisponivel() + Fazenda.vacasProntasEm(0) * porVaca
	-- o que sobra para depois de amanhã, contando todo o gado que já está no pasto
	local sobraDepois = carneDisponivel() + Fazenda.vacasProntasEm(2) * porVaca - faltaHoje - dias[2].pedidos

	-- o que o agricultor precisa garantir de carne (Fazenda.milhoQueFalta)
	local precisa = faltaHoje
	for k = 1, Config.Gado.diasDoAgricultor do
		precisa += dias[k + 1].pedidos
	end
	v.carnePrecisa = math.max(0, precisa - carneDisponivel())

	v.previsao = HttpService:JSONEncode({
		dias = dias,
		carneHoje = math.min(carneHoje, faltaHoje),
		faltaHoje = faltaHoje,
		carneDepois = math.clamp(sobraDepois, 0, dias[3].pedidos),
	})

	Quadro.mostrar(dias)
end

local function duracaoDaNoite(): number
	return if Estado.v.dia == 1 then Config.Partida.duracaoPrimeiraNoite else Config.Partida.duracaoManha
end

local function novaManha()
	local v = Estado.v
	Abertura.terminar()
	v.jogadores = jogadoresNaPartida()
	v.pedidosHoje, v.extrasHoje = Formulas.clientesDoDia(v.dia, v.jogadores, v.fama, v.ritmo, Formulas.nivelDaEquipe("marketing"))
	v.fase = "Manha"
	v.prontos = 0
	table.clear(prontos)
	tempo = duracaoDaNoite()
	seguradoPeloGuia = 0
	Economia.novaManha()
	Funcionarios.novaManha()
	Clientes.zerarContagem()
	Fazenda.novaManha()
	Salao.novaManha()
	atualizarPrevisao()
end

local function irParaOInicio(jogador: Player)
	local personagem = jogador.Character
	local ponto = CollectionService:GetTagged("Nascimento")[1] :: BasePart?
	if personagem and ponto then
		Vigia.liberar(jogador)
		personagem:PivotTo(ponto.CFrame + Vector3.new(0, 5, 0))
	end
end

function Partida.reiniciar()
	local v = Estado.v
	v.dia = 1
	v.fama = Config.Fama.inicial
	v.ritmo = 0
	v.jogadores = jogadoresNaPartida()
	derrota = nil
	table.clear(ativos)
	table.clear(votos)
	tempoVotacao = nil
	v.votos = 0
	reviveu = false
	esperaCompra = 0
	presenteDado = false
	Vigia.reiniciar()

	-- o guia aparece no dia 1 de toda partida, para cada pessoa
	table.clear(guiaFeito)
	for _, jogador in Players:GetPlayers() do
		jogador:SetAttribute("FezGuia", false)
		Carregar.retirar(jogador)
		irParaOInicio(jogador)
	end
	Funcionarios.reiniciar()
	Economia.reiniciar(v.jogadores)
	Cozinha.reiniciar()
	Clientes.reiniciar()
	Salao.reiniciar()
	Fazenda.reiniciar()
	novaManha()
	-- antes do primeiro planejamento, o vovô passa o restaurante
	if comecou and Config.Abertura.ligada then
		v.fase = "Abertura"
		tempo = Abertura.duracao()
		Abertura.comecar()
	end
end

function Partida.preparar(mapa: Instance)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = workspace

	Fazenda.preparar(visual)
	Postes.criar(visual)
	Cerca.criar(visual)
	Moveis.preparar(mapa, visual)
	Bancadas.preparar(mapa, visual)
	Frigorifico.montar(mapa, visual)
	Salao.preparar(mapa, visual)
	Abertura.preparar(mapa, visual)
	Cozinha.preparar(visual)
	Clientes.preparar(mapa, visual)
	Funcionarios.preparar(visual)
	Quadro.preparar(CollectionService:GetTagged("Quadro")[1] :: BasePart, visual)

	Estado.v.atendidosHoje = 0
	Estado.v.perdidosHoje = 0
	Estado.v.escala = 1
	Estado.v.esperados = 0
	Estado.v.presentes = 0
	comecou = false
	Partida.reiniciar()
	Estado.publicar()
end

-- A equipe está chegando pelo teleporte: segura o relógio até todos entrarem.
function Partida.esperarEquipe(quantos: number)
	comecou = false
	esperados = quantos
	Estado.v.fase = "Espera"
	Estado.v.esperados = quantos
	tempo = Config.Partida.esperaEquipe
	Estado.publicar()
end

local function comecar()
	comecou = true
	Partida.reiniciar()
end

-- Terminou ou pulou: vale até o fim desta partida, mesmo que a pessoa caia e volte.
function Partida.fezGuia(jogador: Player)
	guiaFeito[jogador.UserId] = true
	jogador:SetAttribute("FezGuia", true)
end

function Partida.chegou(jogador: Player)
	local v = Estado.v
	jogador:SetAttribute("FezGuia", guiaFeito[jogador.UserId] == true)
	-- a cada chegada, refaz os clientes com os amigos de quem está na partida
	-- (em segundo plano; até ficarem prontos os clientes são de blocos)
	task.spawn(Figurantes.preparar, Players:GetPlayers())
	if not comecou then
		if v.fase ~= "Espera" or #Players:GetPlayers() >= esperados then
			comecar()
		end
		return
	end
	-- chegou atrasado, ainda na primeira manhã: a partida cresce junto
	local agora = jogadoresNaPartida()
	if v.dia == 1 and (v.fase == "Manha" or v.fase == "Abertura") and agora > v.jogadores then
		v.dinheiro += Config.Equipe[agora].dinheiro - Config.Equipe[v.jogadores].dinheiro
		v.jogadores = agora
		v.pedidosHoje, v.extrasHoje = Formulas.clientesDoDia(v.dia, agora, v.fama, v.ritmo, Formulas.nivelDaEquipe("marketing"))
		Remotos.avisar(nil, `{jogador.DisplayName} chegou.`)
	end
	irParaOInicio(jogador)
end

local function abrir()
	Estado.v.emprestimoOferta = false -- a oferta vence quando a manhã acaba
	Estado.v.fase = "Aberto"
	tempo = Config.Partida.duracaoAberto
	-- o marketing de quem acabou de entrar já vale para hoje
	local v = Estado.v
	local pedidos, extras = Formulas.clientesDoDia(v.dia, v.jogadores, v.fama, v.ritmo, Formulas.nivelDaEquipe("marketing"))
	if pedidos > v.pedidosHoje then
		v.pedidosHoje, v.extrasHoje = pedidos, extras
	end
	famaAoAbrir = v.fama
	Clientes.abrir(v.pedidosHoje, v.extrasHoje)
	Remotos.avisar(nil, "Restaurante aberto!")
end

local function criarDica(comFome: number, perdidos: { [string]: number }): string
	local v = Estado.v
	if v.fama <= 0 then
		return "A fama acabou: atenda mais gente do que deixa ir embora."
	end
	local amanha = Formulas.clientesDoDia(v.dia + 1, v.jogadores, v.fama, v.ritmo)
	local carne = carneDisponivel() + Fazenda.vacasProntasEm(0) * Config.Gado.carnePorVaca
	local niveisDeTrigo = v.nivelTrigo + v.encomendaTrigo
	local pao = v.pao + v.paoNoForno + v.farinha + v.farinhaNoForno + niveisDeTrigo * Config.Terrenos.trigo.rendePorNivel

	if carne < amanha then
		return `Amanhã vêm uns {amanha} pedidos e você só tem carne para {carne}.`
	elseif pao < amanha then
		return `Amanhã vêm uns {amanha} pedidos e seu trigo só faz {pao} pães. Compre um campo.`
	elseif v.dinheiro < 0 then
		return "Caixa negativo tira fama todo dia: gaste menos ou venda mais."
	elseif comFome > 0 then
		return `{comFome} vaca(s) pararam de crescer por falta de milho no cocho.`
	end

	-- fala do motivo que mais fez perder pedidos hoje
	local textos = {
		carne = "Faltou carne. Leve as vacas ao curral e frite a carne da câmara fria.",
		pao = "Faltou pão. Trigo no depósito, farinha no forno, pão no armário.",
		demora = "Tinha ingredientes: monte os sanduíches na mesa e entregue no balcão.",
	}
	local pior, maior = nil, 0
	for motivo, quantidade in perdidos do
		if quantidade > maior then
			pior, maior = motivo, quantidade
		end
	end
	return if pior then textos[pior] else "Bom trabalho! Compre bezerros pensando em depois de amanhã."
end

local function fechar()
	local v = Estado.v
	Clientes.encerrar()
	Funcionarios.fimDoDia()

	local contas = Formulas.contas(v.dia, v.jogadores)
	local numeros = Economia.fecharDia(contas)
	-- caixa negativo tira fama (menos no dia em que o banco oferece ajuda)
	local castigo = 0
	if not numeros.ofertaNova then
		local antes = v.fama
		v.fama = Formulas.mudarFama(antes, -Formulas.castigoDaDivida(v.dinheiro))
		castigo = antes - v.fama
	end
	v.ritmo = v.atendidosHoje

	local comFome = Fazenda.fimDoDia()
	Cozinha.encerrarDia()

	if v.fama <= 0 then
		derrota = "fama"
	end

	v.fase = "Fechamento"
	tempo = if derrota then Config.Partida.duracaoDerrota else Config.Partida.duracaoFechamento

	local relatorio = {
		dia = v.dia,
		pedidos = v.pedidosHoje,
		atendidos = v.atendidosHoje,
		vendas = numeros.vendas,
		contas = numeros.contas,
		salarios = numeros.salarios,
		banco = numeros.banco,
		lucro = numeros.vendas - numeros.contas - numeros.salarios - numeros.banco,
		dinheiro = v.dinheiro,
		famaAntes = math.round(famaAoAbrir),
		famaDepois = math.round(v.fama),
		famaGanha = math.round(Clientes.famaGanha),
		famaPerdida = math.round(Clientes.famaPerdida),
		famaDivida = math.round(castigo),
		perdidos = Clientes.perdidos,
		dica = criarDica(comFome, Clientes.perdidos),
	}
	local fichas = Config.Melhorias.fichasBase + math.min(v.dia, Config.Pedidos.diaTeto) -- para de crescer no dia 30
	local semRanking = not Vigia.valeNoRanking() or (reviveu and not Config.Reviver.contaNoRanking)
	for _, jogador in Players:GetPlayers() do
		local ganhou = if ativos[jogador] then fichas else 0
		if ganhou > 0 then
			task.spawn(Oficina.premiar, jogador, ganhou, v.dia, semRanking)
		end
		local copia = table.clone(relatorio)
		copia.fichas = ganhou
		Remotos.pegar("Relatorio"):FireClient(jogador, copia)
	end
	table.clear(ativos)
end

local function terminar()
	Estado.v.fase = "Fim"
	Estado.v.emprestimoOferta = false
	tempo = 0
	Remotos.pegar("FimDeJogo"):FireAllClients({
		dias = Estado.v.dia,
		motivo = derrota,
	})
end

local function proximaFase()
	local fase = Estado.v.fase
	if fase == "Espera" then
		comecar() -- alguém não veio: começa com quem está
	elseif fase == "Abertura" then
		Abertura.terminar()
		Estado.v.fase = "Manha"
		Estado.v.prontos = 0
		table.clear(prontos)
		tempo = duracaoDaNoite()
		for _, jogador in Players:GetPlayers() do
			irParaOInicio(jogador)
		end
	elseif fase == "Manha" then
		abrir()
	elseif fase == "Aberto" then
		fechar()
	elseif fase == "Fechamento" then
		if derrota then
			terminar()
		else
			Estado.v.dia += 1
			novaManha()
		end
	end
end

function Partida.definirCriador(userId: number)
	criador = userId
end

-- O presente da Mimosa vale para quem criou a equipe (no Studio, o primeiro jogador). Fica
-- esperando no dia 1 porque o perfil dele pode terminar de carregar depois de a partida abrir.
local function darPresente()
	local v = Estado.v
	if presenteDado or not comecou or v.dia ~= 1 then
		return
	end
	local dono = if criador then Players:GetPlayerByUserId(criador) else Players:GetPlayers()[1]
	if dono and dono:GetAttribute("Presente") then
		presenteDado = true
		v.dinheiro += Config.Presente.dinheiro
		Remotos.avisar(nil, `Presente da Mimosa de {dono.DisplayName}: +${Config.Presente.dinheiro} no caixa!`)
	end
end

-- A primeira noite espera quem ainda está no guia (cada um termina ou pula o seu).
local function esperarGuia(dt: number)
	local v = Estado.v
	local guia = Config.Guia
	if v.fase ~= "Manha" or v.dia ~= 1 or tempo >= guia.seguraEm or seguradoPeloGuia >= guia.esperaMaxima then
		return
	end
	for _, jogador in Players:GetPlayers() do
		if jogador:GetAttribute("FezGuia") == false then
			seguradoPeloGuia += dt
			tempo = guia.seguraEm
			return
		end
	end
end

function Partida.atualizar(dtReal: number)
	local dt = math.min(dtReal, 0.1) * escala
	Fazenda.atualizar(dt)
	Cozinha.atualizar(dt)
	Clientes.atualizar(dt)
	darPresente()
	-- fama zerada com o restaurante aberto: a partida acaba na hora
	if Estado.v.fase == "Aberto" and Estado.v.fama <= 0 then
		fechar()
	end
	Moveis.mostrar(Estado.v.pao, Estado.v.carneFrita, Estado.v.carneNaDoca, Estado.v.carneChegando)
	Bancadas.mostrar(Estado.v.farinhaNaMesa, Estado.v.carneNoMoedor)

	-- na abertura o tempo só anda depois que há alguém na porta
	if Estado.v.fase == "Abertura" then
		if Abertura.juntar(Players:GetPlayers()) then
			Abertura.narrar(Abertura.duracao() - tempo)
		else
			tempo = Abertura.duracao()
		end
	end
	if Estado.v.fase ~= "Fim" then
		tempo -= dt
		esperarGuia(dt)
		if tempo <= 0 then
			proximaFase()
		end
	end
	Estado.v.restante = math.max(0, math.ceil(tempo))

	esperaCompra = math.max(0, esperaCompra - dtReal)
	if tempoVotacao and esperaCompra == 0 then
		tempoVotacao -= dtReal
		if tempoVotacao <= 0 then
			Partida.reiniciar()
		end
	end

	tempoPrevisao += dtReal
	if tempoPrevisao >= 0.25 then
		tempoPrevisao = 0
		atualizarPrevisao()
	end
	Estado.publicar()
end

------------------------------------------------------------------ Pedidos dos jogadores

-- Só a cena de abertura se pula: a noite é o tempo de preparo e sempre corre inteira.
local function conferirProntos(saindo: Player?)
	if Estado.v.fase ~= "Abertura" then
		return
	end
	local total, sim = 0, 0
	for _, jogador in presentes(saindo) do
		total += 1
		if prontos[jogador] then
			sim += 1
		end
	end
	Estado.v.prontos = sim
	if total > 0 and sim == total then
		tempo = 0
	end
end

function Partida.pronto(jogador: Player)
	if Estado.v.fase == "Abertura" then
		prontos[jogador] = true
		conferirProntos()
	end
end

-- Recomeça quando todos quiserem (ou um tempo depois do primeiro voto).
local function conferirVotos(saindo: Player?)
	if Estado.v.fase ~= "Fim" then
		return
	end
	local total, sim = 0, 0
	for _, jogador in presentes(saindo) do
		total += 1
		if votos[jogador] then
			sim += 1
		end
	end
	Estado.v.votos = sim
	Estado.v.presentes = total
	if total > 0 and sim == total then
		Partida.reiniciar()
	elseif sim == 0 then
		tempoVotacao = nil
	end
end

-- O ajuste pelo tamanho da equipe só muda na manhã seguinte.
function Partida.saiu(jogador: Player)
	prontos[jogador] = nil
	votos[jogador] = nil
	ativos[jogador] = nil
	devolverCarga(jogador)
	conferirProntos(jogador)
	-- só depois de a pessoa sair da lista, para não contá-la na partida nova
	task.defer(conferirVotos, jogador)
end

local NOMES_DE_COMPRA = {
	trigo = "um campo de trigo",
	milho = "um campo de milho",
	pasto = "um pasto",
	bezerro = "um bezerro",
	mesa = "uma mesa",
	forno = "um forno maior",
	moedor = "um moedor melhor",
	refrigerante = "a máquina de refrigerante",
	autoatendimento = "o autoatendimento",
}
local SOM_DA_COMPRA: { [string]: string } = {
	trigo = "comprarCampo",
	milho = "comprarCampo",
	pasto = "comprarPasto",
	bezerro = "comprarVaca",
	mesa = "comprarMesa",
}

function Partida.trabalhou(jogador: Player)
	ativos[jogador] = true
end

-- Só contrata: não há demissão.
function Partida.funcionario(jogador: Player, papel: string)
	if not Estado.podeTrabalhar() then
		Remotos.avisar(jogador, "Espere a noite para mexer na equipe.")
		return
	end
	local ok, mensagem = Funcionarios.contratar(papel)
	if ok then
		Partida.trabalhou(jogador)
		Sons.avisar("contratar")
		Remotos.avisar(nil, mensagem)
	else
		Remotos.avisar(jogador, mensagem)
	end
end

function Partida.melhorarFuncionario(jogador: Player, papel: string)
	if not Estado.podeTrabalhar() then
		Remotos.avisar(jogador, "Espere a noite para mexer na equipe.")
		return
	end
	local ok, mensagem = Funcionarios.melhorar(papel)
	if ok then
		Partida.trabalhou(jogador)
		Sons.avisar("contratar")
		Remotos.avisar(nil, mensagem)
	else
		Remotos.avisar(jogador, mensagem)
	end
end

-- `parte` é o terreno escolhido no mapa; pela loja vem vazio.
function Partida.comprar(jogador: Player, item: string, parte: BasePart?)
	local fase = Estado.v.fase
	if not Estado.podeTrabalhar() then
		Remotos.avisar(jogador, "Espere a noite para comprar.")
		return
	end
	-- tudo chega na hora, menos o pasto comprado com o restaurante aberto
	local paraAmanha = fase == "Aberto" and item == "pasto"

	local custo, pode, motivo
	if item == "bezerro" then
		custo = Config.Gado.custoBezerro
		pode, motivo = Fazenda.podeComprarBezerro(parte)
	elseif Aparelhos.custo(item) or item == "forno" or item == "moedor" or item == "refrigerante" or item == "autoatendimento" then
		custo = Aparelhos.custo(item) or 0
		pode, motivo = Aparelhos.podeComprar(item)
	elseif item == "mesa" then
		custo = Salao.custo()
		pode, motivo = Salao.podeComprar(parte)
	elseif Config.Terrenos[item] then
		custo = Config.Terrenos[item].custo
		pode, motivo = Fazenda.podeComprarNivel(item, parte)
	else
		return
	end

	if not pode then
		Remotos.avisar(jogador, motivo)
		return
	end
	if not Economia.pagar(custo) then
		Remotos.avisar(jogador, "Dinheiro insuficiente.")
		return
	end

	if item == "bezerro" then
		Fazenda.comprarBezerro(parte)
	elseif Aparelhos.nivel(item) > 0 or item == "refrigerante" or item == "autoatendimento" then
		Aparelhos.comprar(item)
	elseif item == "mesa" then
		Salao.comprar(parte)
	else
		Fazenda.comprarNivel(item, paraAmanha, parte)
	end
	Partida.trabalhou(jogador)
	atualizarPrevisao()
	if SOM_DA_COMPRA[item] then
		Sons.avisar(SOM_DA_COMPRA[item])
	end
	local quando = if paraAmanha then " (chega amanhã)" else ""
	Remotos.avisar(nil, `{jogador.DisplayName} comprou {NOMES_DE_COMPRA[item]}{quando}.`)
end

function Partida.responderEmprestimo(aceitou: boolean)
	if Estado.v.fase == "Manha" then
		Economia.responderEmprestimo(aceitou)
	end
end

function Partida.jogarDeNovo(jogador: Player)
	if Estado.v.fase ~= "Fim" then
		return
	end
	votos[jogador] = true
	tempoVotacao = tempoVotacao or Config.Partida.esperaJogarDeNovo
	conferirVotos()
end

------------------------------------------------------------------ Continuar depois da derrota

function Partida.podeReceberReviver(): boolean
	return comecou and Estado.v.fase ~= "Espera"
end

-- Já está pago. Se a partida acabou, ela segue no dia seguinte; se já não está acabada
-- (recomeçaram, ou dois pagaram), o bônus entra na partida em andamento.
function Partida.reviver(jogador: Player)
	local v = Estado.v
	local bonus = Config.Reviver
	reviveu = true
	esperaCompra = 0
	v.fama = math.min(Config.Fama.maxima, v.fama + bonus.fama)
	v.dinheiro += bonus.dinheiro
	if derrota then
		derrota = nil
		table.clear(votos)
		tempoVotacao = nil
		v.votos = 0
		v.dia += 1
		novaManha()
	end
	Remotos.avisar(nil, `{jogador.DisplayName} salvou o restaurante! +{bonus.fama} de fama e ${bonus.dinheiro}.`)
	Estado.publicar()
end

-- Por Robux: só abre a janela do Roblox; a entrega vem pelo recibo (Oficina).
function Partida.comprarReviver(jogador: Player)
	if Estado.v.fase ~= "Fim" or Config.Reviver.id == 0 then
		return
	end
	-- quem vai pagar deixa de contar como voto para recomeçar
	votos[jogador] = nil
	conferirVotos()
	esperaCompra = Config.Reviver.esperaCompra
	MarketplaceService:PromptProductPurchase(jogador, Config.Reviver.id)
end

function Partida.desistiuDaCompra()
	esperaCompra = 0
end

------------------------------------------------------------------ Testes (só no Studio)

function Partida.teste(comando: string)
	local v = Estado.v
	if comando == "pularFase" then
		tempo = 0
	elseif comando == "pularDia" and v.fase ~= "Fim" then
		derrota = nil
		Clientes.reiniciar()
		Fazenda.passarUmDia()
		v.dia += 1
		novaManha()
	elseif comando == "dinheiro" then
		v.dinheiro += 100
	elseif comando == "famaMais" then
		v.fama = math.min(Config.Fama.maxima, v.fama + 10)
	elseif comando == "famaMenos" then
		v.fama = math.max(0, v.fama - 10)
	elseif comando == "estoque" then
		v.pao += 10
		v.carneFrita += 10
	elseif comando == "rapido" then
		escala = if escala == 1 then Config.Teste.EscalaRapida else 1
		v.escala = escala
	elseif comando == "fichas" then
		for _, jogador in Players:GetPlayers() do
			task.spawn(Oficina.premiar, jogador, 500)
		end
	elseif comando == "reiniciar" then
		Partida.reiniciar()
	elseif comando == "reviver" then -- como se alguém tivesse pago
		Partida.reviver(Players:GetPlayers()[1])
	end
end

return Partida
