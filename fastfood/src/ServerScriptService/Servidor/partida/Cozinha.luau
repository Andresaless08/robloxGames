-- A cozinha: depósito de trigo (trigo → farinha), forno (farinha → pão), armário de pães,
-- fritadeira (carne → carne frita) e mesa de montagem (um clique junta um pão com uma carne).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Estado = require(script.Parent.Estado)
local Carregar = require(script.Parent.Carregar)
local Rotulos = require(script.Parent.Rotulos)
local Modelos = require(script.Parent.Modelos)
local Forno = require(script.Parent.Forno)
local Fritadeira = require(script.Parent.Fritadeira)
local Deposito = require(script.Parent.Deposito)
local Aparelhos = require(script.Parent.Aparelhos)
local Refri = require(script.Parent.Refri)

local Cozinha = {}

-- O forno e a fritadeira preparam de uma vez tudo o que estiver dentro.
type Leva = {
	entrada: string, -- nome no Estado do que espera para ser preparado
	saida: string, -- nome no Estado do que já está pronto
	quantos: number, -- quantos estão sendo preparados agora (o que chega depois espera)
	tempo: number,
	descanso: number, -- quanto falta para poder começar a próxima
	-- quanto a classe de quem pôs muda o tempo (vale para a leva que começar depois)
	proximo: number,
	fator: number,
}

local deposito: BasePart
local moendo: Leva
local forno: BasePart
local armario: BasePart
local fritadeira: BasePart
local montagem: BasePart
local balcao: BasePart
local efeitos: Folder
local assando: Leva
local fritando: { Leva } = {} -- um por cesto da fritadeira
local mesaDeMassa: BasePart
local moedor: BasePart
local relogioDoMoedor = 0
local proximoClique: { [Player]: number } = {}

local function marcado(tag: string): BasePart
	local peca = CollectionService:GetTagged(tag)[1]
	assert(peca, "Falta no mapa uma peça com a tag " .. tag)
	return peca :: BasePart
end

local function contar(n: number, um: string, varios: string): string
	return if n == 1 then `1 {um}` else `{n} {varios}`
end

local function paes(n: number): string
	return contar(n, "pão", "pães")
end

local function carnes(n: number): string
	return contar(n, "carne", "carnes")
end

------------------------------------------------------------------ Levas

local function novaLeva(entrada: string, saida: string): Leva
	return { entrada = entrada, saida = saida, quantos = 0, tempo = 0, descanso = 0, proximo = 1, fator = 1 }
end

-- Devolve true no instante em que a leva fica pronta. `maximo` limita o que entra de cada vez.
local function preparar(leva: Leva, segundos: number, dt: number, maximo: number?): boolean
	if leva.quantos > 0 then
		leva.tempo += dt
		if leva.tempo >= segundos * leva.fator then
			Estado.v[leva.entrada] -= leva.quantos
			Estado.v[leva.saida] += leva.quantos
			leva.quantos = 0
			leva.descanso = Config.Producao.pausaForno
			return true
		end
	elseif Estado.v[leva.entrada] > 0 then
		leva.descanso -= dt
		if leva.descanso <= 0 then
			leva.quantos = math.min(Estado.v[leva.entrada], maximo or math.huge)
			leva.tempo = 0
			leva.fator, leva.proximo = leva.proximo, 1
		end
	end
	return false
end

local function segundosQueFaltam(leva: Leva, segundos: number): number
	return math.max(1, math.ceil(segundos * leva.fator - leva.tempo))
end

-- Assando ou pronto, o aviso é visto de mais longe.
local function avisoNaPlaca(parte: BasePart, texto: string, destaque: boolean, subir: number)
	Rotulos.placa(parte, texto, { largura = 200, subir = subir })
	local placa = parte:FindFirstChild("Placa") :: BillboardGui
	placa:SetAttribute("Distancia", if destaque then Config.Placas.forno else Config.Placas.distancia)
end

local function atualizarForno(dt: number)
	local segundos = Config.Producao.segundosPorFornada
	if preparar(assando, segundos, dt, Config.Producao.capacidadeForno[Aparelhos.nivel("forno")]) then
		Forno.apitar()
	end

	local situacao = if assando.quantos > 0 then "assando" elseif Estado.v.paoNoForno > 0 then "pronto" else "parado"
	local prontos = Estado.v.paoNoForno
	local falta = segundosQueFaltam(assando, segundos)
	Forno.mostrar(situacao, falta, prontos > 0 or Estado.v.farinhaNoForno > 0, Aparelhos.nivel("forno"))

	local texto
	if situacao == "assando" then
		local tambem = if prontos > 0 then ` • {prontos} prontos` else ""
		texto = `ASSANDO... {falta}s\n{paes(assando.quantos)}{tambem}`
	elseif situacao == "pronto" then
		texto = `PRONTO! {paes(prontos)}\ntire do forno`
	else
		texto = "FORNO\ntraga a farinha aqui"
	end
	avisoNaPlaca(forno, texto, situacao ~= "parado", 7)
end

local function atualizarDeposito(dt: number)
	preparar(moendo, Config.Producao.segundosPorMoagem, dt)
	Deposito.mostrar(Estado.v.trigoNoMoinho, Estado.v.farinha, moendo.quantos > 0)
	local texto = if moendo.quantos > 0
		then `MOENDO... {segundosQueFaltam(moendo, Config.Producao.segundosPorMoagem)}s\n{Estado.v.farinha} de farinha`
		elseif Estado.v.farinha > 0 then `DEPÓSITO DE TRIGO\n{Estado.v.farinha} de farinha`
		else "DEPÓSITO DE TRIGO\ntraga o trigo aqui"
	Rotulos.placa(deposito, texto, { largura = 220, subir = 7 })
end

local function atualizarFritadeira(dt: number)
	local segundos = Config.Producao.segundosPorFritura
	local v = Estado.v
	local apitou = false
	for _, leva in fritando do
		if preparar(leva, segundos, dt) then
			apitou = true
		end
	end
	if apitou then
		Fritadeira.apitar()
	end
	v.carne = v.carne1 + v.carne2

	local fritandoAgora = fritando[1].quantos + fritando[2].quantos
	local falta = math.huge
	for _, leva in fritando do
		if leva.quantos > 0 then
			falta = math.min(falta, segundosQueFaltam(leva, segundos))
		end
	end
	if falta == math.huge then
		falta = segundosQueFaltam(fritando[1], segundos)
	end
	Fritadeira.mostrar(fritandoAgora > 0, falta, { v.carne1, v.carne2 }, v.carneFrita)

	local texto
	if fritandoAgora > 0 then
		texto = `FRITANDO... {falta}s\n{carnes(fritandoAgora)}`
	elseif v.carneFrita > 0 then
		texto = `FRITADEIRA\n{v.carneFrita} fritas na bandeja`
	else
		texto = `FRITADEIRA\n{v.carneNaDoca} carnes na geladeira`
	end
	avisoNaPlaca(fritadeira, texto, fritandoAgora > 0, 7)
end

-- O moedor mói uma carne de cada vez e a manda para a geladeira.
local function atualizarMoedor(dt: number)
	local v = Estado.v
	local passo = Config.Producao.segundosPorCarneMoida[Aparelhos.nivel("moedor")]
	if v.carneNoMoedor > 0 then
		relogioDoMoedor += dt
		while v.carneNoMoedor > 0 and relogioDoMoedor >= passo do
			relogioDoMoedor -= passo
			v.carneNoMoedor -= 1
			v.carneNaDoca += 1
		end
	else
		relogioDoMoedor = 0
	end
	local texto = if v.carneNoMoedor > 0
		then `MOENDO... {carnes(v.carneNoMoedor)}\n{v.carneNaDoca} na geladeira`
		else `MOEDOR\n{v.carneNaDoca} carnes na geladeira`
	Rotulos.placa(moedor, texto, { largura = 200, subir = 5 })
end

------------------------------------------------------------------ Ligar

function Cozinha.preparar(visual: Instance)
	forno = marcado("Forno")
	armario = marcado("Armario")
	fritadeira = marcado("Fritadeira")
	montagem = marcado("Cozinha")
	balcao = marcado("Balcao")

	efeitos = Instance.new("Folder")
	efeitos.Name = "Efeitos"
	efeitos.Parent = visual

	mesaDeMassa = marcado("MesaDeMassa")
	moedor = marcado("Moedor")
	Rotulos.prompt(mesaDeMassa, "massa", "Usar mesa de massa", 11, 0)
	Rotulos.prompt(moedor, "moedor", "Moer carne", 10, 0)
	deposito = marcado("DepositoDeTrigo")
	Rotulos.prompt(deposito, "moinho", "Guardar trigo", 11, 0)
	Deposito.preparar(deposito, visual)
	Rotulos.prompt(forno, "forno", "Usar forno", 11, 0)
	Forno.preparar(forno)
	Rotulos.prompt(fritadeira, "fritadeira", "Fritar carne", 10, 0)
	Fritadeira.preparar(fritadeira, visual)
	Aparelhos.preparar(visual)
	Refri.preparar(visual)
	Rotulos.prompt(montagem, "montar", "Montar sanduíche", 10, 0)
end

function Cozinha.reiniciar()
	Estado.v.trigoNoMoinho = 0
	Estado.v.farinha = 0
	Estado.v.farinhaNoForno = 0
	Estado.v.paoNoForno = 0
	Estado.v.pao = 0
	Estado.v.farinhaNaMesa = 0
	Estado.v.carneNoMoedor = 0
	Estado.v.carne, Estado.v.carne1, Estado.v.carne2 = 0, 0, 0
	Estado.v.carneFrita = 0
	Estado.v.sanduiche = 0
	moendo = novaLeva("trigoNoMoinho", "farinha")
	assando = novaLeva("farinhaNoForno", "paoNoForno")
	fritando = { novaLeva("carne1", "carneFrita"), novaLeva("carne2", "carneFrita") }
	relogioDoMoedor = 0
	Aparelhos.reiniciar()
	Refri.reiniciar()
	table.clear(proximoClique)
end

------------------------------------------------------------------ Ações

-- Um botão só no depósito: quem leva trigo guarda; quem está de mãos livres pega a farinha.
function Cozinha.usarDeposito(jogador: Player)
	if Carregar.de(jogador) == "trigo" then
		local _, quantidade = Carregar.retirar(jogador)
		Estado.v.trigoNoMoinho += quantidade
		return
	end
	if Estado.v.farinha <= 0 then
		Remotos.avisar(jogador, if moendo.quantos > 0 then "A farinha está saindo..." else "Traga trigo para o depósito.")
		return
	end
	local espaco = Carregar.espaco(jogador, "farinha")
	if espaco <= 0 then
		Remotos.avisar(jogador, "Mãos cheias!")
		return
	end
	local quantidade = math.min(espaco, Estado.v.farinha)
	Estado.v.farinha -= quantidade
	Carregar.adicionar(jogador, "farinha", quantidade)
end

-- Farinha no forno. Com o forno livre, a porta abre para receber e a fornada começa quando fechar.
function Cozinha.enfornar(quantidade: number, fator: number?)
	assando.proximo = math.min(assando.proximo, fator or 1)
	if assando.quantos == 0 then
		assando.descanso = math.max(assando.descanso, Forno.ESPIADA)
		Forno.espiar()
	end
	Estado.v.farinhaNoForno += quantidade
end

-- O forno está livre para receber massa nova? Com pão dentro (assando ou pronto), só depois de tirá-lo.
function Cozinha.fornoLivre(): boolean
	return Estado.v.farinhaNoForno <= 0 and Estado.v.paoNoForno <= 0
end

-- A mesa de massa: quem leva farinha deixa; de mãos livres, sova e a massa vai para o forno.
function Cozinha.usarMesaDeMassa(jogador: Player)
	if Carregar.de(jogador) == "farinha" then
		local _, quantidade = Carregar.retirar(jogador)
		Estado.v.farinhaNaMesa += quantidade
		return
	end
	local quantidade = Estado.v.farinhaNaMesa
	if quantidade <= 0 then
		Remotos.avisar(jogador, "Traga farinha para a mesa de massa.")
		return
	end
	if not Cozinha.fornoLivre() then
		Remotos.avisar(jogador, "O forno ainda tem pão. Tire o pão antes de sovar mais.")
		return
	end
	Estado.v.farinhaNaMesa = 0
	Cozinha.enfornar(quantidade, Formulas.tempoDaClasse(jogador, "forno"))
end

-- O forno só entrega o pão; a massa chega sozinha da mesa de massa.
function Cozinha.usarForno(jogador: Player)
	if Carregar.de(jogador) == "farinha" then
		Remotos.avisar(jogador, "A farinha vai para a mesa de massa.")
		return
	end
	if Estado.v.paoNoForno <= 0 then
		local aviso = if assando.quantos > 0
			then `O pão está assando... faltam {segundosQueFaltam(assando, Config.Producao.segundosPorFornada)}s`
			elseif Estado.v.farinhaNoForno > 0 then "A massa já vai para o forno."
			else "Sove a massa na mesa de massa."
		Remotos.avisar(jogador, aviso)
		return
	end
	-- o pão sai do forno direto para o armário
	Estado.v.pao += Estado.v.paoNoForno
	Estado.v.paoNoForno = 0
	Forno.espiar()
end

function Cozinha.guardarPao(jogador: Player)
	if Carregar.de(jogador) ~= "pao" then
		Remotos.avisar(jogador, "Traga pão do forno para o armário.")
		return
	end
	local _, quantidade = Carregar.retirar(jogador)
	Estado.v.pao += quantidade
end

-- Algum cesto da fritadeira está livre?
function Cozinha.cestoLivre(): boolean
	for i, leva in fritando do
		if leva.quantos == 0 and Estado.v["carne" .. i] == 0 then
			return true
		end
	end
	return false
end

-- Carne do moedor: vai para o moedor, que a manda para a geladeira.
function Cozinha.usarMoedor(jogador: Player)
	if Carregar.de(jogador) ~= "carne" then
		Remotos.avisar(jogador, "Traga a carne do caminhão para o moedor.")
		return
	end
	local _, quantidade = Carregar.retirar(jogador)
	Estado.v.carneNoMoedor += quantidade
end

-- Um clique põe na fritadeira até quatro carnes da geladeira, no cesto que estiver livre.
-- Devolve false se não deu (quem chama sem jogador é o chapeiro).
function Cozinha.fritar(jogador: Player?): boolean
	local v = Estado.v
	local cesto
	for i, leva in fritando do
		if leva.quantos == 0 and v["carne" .. i] == 0 then
			cesto = i
			break
		end
	end
	if not cesto then
		if jogador then
			Remotos.avisar(jogador, "Os dois cestos estão cheios.")
		end
		return false
	end
	if v.carneNaDoca <= 0 then
		if jogador then
			Remotos.avisar(jogador, "Falta carne moída na geladeira.")
		end
		return false
	end
	local quantas = math.min(Config.Producao.carnesPorCesto, v.carneNaDoca)
	v.carneNaDoca -= quantas
	v["carne" .. cesto] += quantas
	v.carne = v.carne1 + v.carne2
	if jogador then
		fritando[cesto].proximo = math.min(fritando[cesto].proximo, Formulas.tempoDaClasse(jogador, "fritar"))
	end
	return true
end

-- O lanche pronto vai voando da mesa até o balcão.
local function lancarLanche()
	local lanche = Modelos.criar("Hamburguer", 1.6)
	if not lanche then
		return
	end
	local de = montagem.Position + Vector3.new(0, montagem.Size.Y / 2 + 0.7, 0)
	local ate = (balcao.CFrame * CFrame.new(5.4, balcao.Size.Y / 2 + 0.7, 0)).Position
	lanche:PivotTo(CFrame.new(de))
	lanche.Parent = efeitos

	local passo = Instance.new("NumberValue")
	passo.Changed:Connect(function(t)
		lanche:PivotTo(CFrame.new(de:Lerp(ate, t) + Vector3.new(0, math.sin(math.pi * t) * 3, 0)))
	end)
	local voo = TweenService:Create(passo, TweenInfo.new(0.45, Enum.EasingStyle.Linear), { Value = 1 })
	voo.Completed:Once(function()
		lanche:Destroy()
		passo:Destroy()
	end)
	voo:Play()
end

function Cozinha.montar(jogador: Player)
	if Estado.v.pao <= 0 then
		Remotos.avisar(jogador, "Falta pão no armário.")
		return
	end
	if Estado.v.carneFrita <= 0 then
		Remotos.avisar(jogador, "Falta carne frita.")
		return
	end
	local agora = os.clock()
	if agora < (proximoClique[jogador] or 0) then
		return
	end
	proximoClique[jogador] = agora + Config.Producao.segundosPorSanduiche
	for _ = 1, Formulas.porClique(jogador) do
		Cozinha.montarUm()
	end
end

-- Junta um pão com uma carne, se houver. Serve ao clique do jogador e ao montador.
function Cozinha.montarUm(): boolean
	if Estado.v.pao <= 0 or Estado.v.carneFrita <= 0 then
		return false
	end
	Estado.v.pao -= 1
	Estado.v.carneFrita -= 1
	Estado.v.sanduiche += 1
	lancarLanche()
	return true
end

------------------------------------------------------------------ Ciclo

function Cozinha.atualizar(dt: number)
	atualizarDeposito(dt)
	atualizarForno(dt)
	atualizarFritadeira(dt)
	atualizarMoedor(dt)
	Refri.atualizar()
	Aparelhos.publicar()

	Rotulos.placa(
		mesaDeMassa,
		if Cozinha.fornoLivre() then `MESA DE MASSA\n{Estado.v.farinhaNaMesa} de farinha`
			else `MESA DE MASSA\n{Estado.v.farinhaNaMesa} de farinha • forno ocupado`,
		{ largura = 200, subir = 5 }
	)
	Rotulos.placa(armario, `ARMÁRIO DE PÃES\n{paes(Estado.v.pao)} guardados`, { largura = 200, subir = 5 })
	Rotulos.placa(
		montagem,
		`MONTAGEM\n{paes(Estado.v.pao)} • {Estado.v.carneFrita} carnes fritas`,
		{ largura = 220, subir = 5 }
	)
end

-- Sobra da noite: o que estava no fogo fica pronto, os sanduíches voltam a ser
-- ingredientes e só parte do pão é guardada.
function Cozinha.encerrarDia()
	-- o que estava moendo vira farinha; farinha e trigo ficam guardados para amanhã
	Estado.v.farinha += Estado.v.trigoNoMoinho
	Estado.v.trigoNoMoinho = 0
	Estado.v.paoNoForno += Estado.v.farinhaNoForno
	Estado.v.farinhaNoForno = 0
	Estado.v.carneFrita += Estado.v.carne1 + Estado.v.carne2 + Estado.v.sanduiche
	Estado.v.carne, Estado.v.carne1, Estado.v.carne2 = 0, 0, 0
	Estado.v.farinha += Estado.v.farinhaNaMesa
	Estado.v.farinhaNaMesa = 0
	Estado.v.carneNaDoca += Estado.v.carneNoMoedor
	Estado.v.carneNoMoedor = 0
	Estado.v.pao += Estado.v.sanduiche
	Estado.v.sanduiche = 0
	moendo = novaLeva("trigoNoMoinho", "farinha")
	assando = novaLeva("farinhaNoForno", "paoNoForno")
	fritando = { novaLeva("carne1", "carneFrita"), novaLeva("carne2", "carneFrita") }

	local limite = Config.Estoque.paoQueSobra
	Estado.v.pao = math.min(Estado.v.pao, limite)
	Estado.v.paoNoForno = math.min(Estado.v.paoNoForno, limite - Estado.v.pao)
	Estado.v.farinha = math.min(Estado.v.farinha, limite)
end

return Cozinha
