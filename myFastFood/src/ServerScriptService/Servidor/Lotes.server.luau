-- Quem é dono de cada lote, o dinheiro, o inventário, o que cada um leva na mão, os pedidos de
-- construção e de trabalho, e o relógio dos salões e das cozinhas.
-- O aparelho só pede: aqui se confere dono, lugar, limite e preço. Nada se vende: o que sai volta ao inventário.
-- Ainda não salva: a planta some quando o jogador sai (etapa 3 de docs/01).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))
local Cozinha = require(script.Parent:WaitForChild("Cozinha"))
local Figurantes = require(script.Parent:WaitForChild("Figurantes"))
local Obra = require(script.Parent:WaitForChild("Obra"))
local Salao = require(script.Parent:WaitForChild("Salao"))

-- Versão de teste: todos começam com 5000. Vira false na etapa 3 (docs/03), junto com o salvamento:
-- fora do Studio passa a valer o número do simulador.
local TESTE = true
local DINHEIRO = if TESTE or RunService:IsStudio() then 5000 else Numeros.dinheiroInicial

local remotos = Instance.new("Folder")
remotos.Name = "Remotos"
local Pedir = Instance.new("RemoteFunction")
Pedir.Name = "Pedir"
Pedir.Parent = remotos
local Estado = Instance.new("RemoteEvent")
Estado.Name = "Estado"
Estado.Parent = remotos

-- Conta a todos os aparelhos o que mudou em cada lote, em pacotes numerados. Quem entra depois pede
-- o retrato de agora. No aparelho, quem recebe é Cliente/Canal.
local function novoCanal(nome: string)
	local remoto = Instance.new("RemoteEvent")
	remoto.Name = nome
	remoto.Parent = remotos
	local canal = {}
	local agora, pacote, numeroDoPacote = {}, {}, 0
	for lote = 1, Mapa.LOTES do
		agora[lote] = {}
	end
	function canal.por(lote: number, chave: string, valor: any)
		agora[lote][chave] = valor
		table.insert(pacote, { lote, chave, valor or false })
	end
	function canal.aviso(lote: number, chave: string, valor: any) -- só passa, não fica no retrato
		table.insert(pacote, { lote, chave, valor })
	end
	function canal.limpar(lote: number)
		for chave in table.clone(agora[lote]) do
			canal.por(lote, chave, nil)
		end
	end
	function canal.enviar()
		if #pacote > 0 then
			numeroDoPacote += 1
			remoto:FireAllClients(numeroDoPacote, pacote)
			pacote = {}
		end
	end
	function canal.retrato()
		canal.enviar()
		local lista = {}
		for lote, doLote in agora do
			for chave, valor in doLote do
				table.insert(lista, { lote, chave, valor })
			end
		end
		return numeroDoPacote, lista
	end
	return canal
end
local canais = { Gente = novoCanal("Gente"), Cozinha = novoCanal("Cozinha") }
remotos.Parent = ReplicatedStorage

type Ficha = {
	lote: number?,
	planta: any,
	obra: any,
	salao: any,
	cozinha: any,
	mao: Tarefas.Mao, -- um tipo de item por vez
	ocupado: boolean?, -- no meio de uma tarefa demorada
	ultima: number, -- quando fez a última tarefa
	dinheiro: number,
	ganho: number, -- tudo o que já ganhou
	xpFama: number, -- junta para a fama subir (etapa 3)
	fama: number,
	estoque: { [string]: number },
	comprados: { [string]: number },
	presos: { string },
	pedidos: number,
	janela: number,
	acabando: boolean?,
}
local fichas: { [Player]: Ficha } = {}
local donos: { [number]: Player } = {}

------------------------------------------------------------------ salão e cozinha

-- O que o dono precisa resolver para funcionar: código do texto (e o objeto que falta), ou false.
local PRECISA = { "mill", "dough", "oven", "rack", "pen", "grinder", "fridge", "fryer" }
local function dica(f: Ficha): any
	if not f.salao then
		return false
	end
	local codigo = f.salao:dica()
	if codigo then
		return { codigo }
	end
	for _, id in PRECISA do
		if Planta.contar(f.planta, id) == 0 then
			return { "kitchen.missing", id }
		end
	end
	return false
end

local function abrir(jogador: Player, f: Ficha, numero: number)
	local agora = workspace:GetServerTimeNow()
	f.salao = Salao.novo(f.planta, f.presos, f.fama, agora, {
		sorteio = math.random,
		boneco = Figurantes.sortear,
		emitir = function(uid, cena)
			canais.Gente.por(numero, uid, cena)
		end,
		pagar = function(valor, x, z, xp)
			f.dinheiro += valor
			f.ganho += valor
			f.xpFama += xp
			canais.Gente.aviso(numero, "$", { valor, x, z })
			Estado:FireClient(jogador, { dinheiro = f.dinheiro })
		end,
		lanches = function()
			return f.cozinha.e.k.lanches
		end,
		pegar = function(n)
			return f.cozinha:pegarLanches(n)
		end,
		devolver = function(n)
			f.cozinha:devolverLanches(n)
		end,
	})
	f.cozinha = Cozinha.nova(f.planta, f.salao.preso, f.salao.balcoes, agora, {
		emitir = function(chave, valor)
			canais.Cozinha.por(numero, chave, valor)
		end,
		dinheiro = function()
			return f.dinheiro
		end,
	})
end

Figurantes.iniciar()

------------------------------------------------------------------

local function avisar(jogador: Player)
	local f = fichas[jogador]
	if f then
		Estado:FireClient(jogador, {
			lote = f.lote,
			planta = f.planta,
			dinheiro = f.dinheiro,
			fama = f.fama,
			estoque = f.estoque,
			comprados = f.comprados,
			presos = f.presos,
			dica = dica(f),
		})
	end
end

-- telhado e caminhos são refeitos uma vez só quando chegam vários pedidos seguidos
local function acabar(jogador: Player)
	local f = fichas[jogador]
	if f.acabando then
		return
	end
	f.acabando = true
	task.delay(0.15, function()
		f.acabando = nil
		if fichas[jogador] == f and f.lote then
			f.obra:acabamento(f.planta)
			f.presos = Planta.semCaminho(f.planta)
			local agora = workspace:GetServerTimeNow()
			f.salao:mudou(f.presos, agora)
			f.cozinha:medir(f.planta, f.salao.preso, f.salao.balcoes, agora)
			avisar(jogador)
		end
	end)
end

------------------------------------------------------------------ pegar e devolver o lote

local mapa = workspace:WaitForChild("Map")
local placas: { [number]: Model } = {} -- a placa FREE LOT de cada lote

local function nomeDoLote(numero: number, jogador: Player?)
	for _, d in mapa["Lot" .. numero]:GetDescendants() do
		if d:IsA("TextLabel") and d.Name == "lot.number" then
			d:SetAttribute("name", if jogador then jogador.DisplayName else nil)
			d:SetAttribute("Texto", if jogador then "lot.owner" else "lot.number")
		end
	end
end

local function pegar(jogador: Player, numero: number)
	local f = fichas[jogador]
	if not f or f.lote or donos[numero] then
		return
	end
	donos[numero], f.lote = jogador, numero
	placas[numero].Parent = nil
	nomeDoLote(numero, jogador)
	f.planta = Planta.inicial()
	f.obra = Obra.nova(numero)
	f.obra:tudo(f.planta)
	f.presos = Planta.semCaminho(f.planta)
	abrir(jogador, f, numero)
	avisar(jogador)
end

for numero = 1, Mapa.LOTES do
	local placa = mapa:WaitForChild("Lot" .. numero):WaitForChild("FreeSign")
	placas[numero] = placa
	placa:FindFirstChildWhichIsA("ProximityPrompt", true).Triggered:Connect(function(jogador)
		pegar(jogador, numero)
	end)
end

local function entrou(jogador: Player)
	if fichas[jogador] then
		return
	end
	fichas[jogador] = {
		dinheiro = DINHEIRO,
		ganho = 0,
		xpFama = 0,
		fama = Numeros.famaInicial,
		estoque = {},
		comprados = {},
		presos = {},
		mao = { n = 0 },
		ultima = 0,
		pedidos = 0,
		janela = 0,
	}
	avisar(jogador)
end
Players.PlayerAdded:Connect(entrou)
for _, jogador in Players:GetPlayers() do
	entrou(jogador)
end

Players.PlayerRemoving:Connect(function(jogador)
	local f = fichas[jogador]
	fichas[jogador] = nil
	if f and f.lote then
		f.salao:limpar()
		canais.Cozinha.limpar(f.lote)
		f.obra:limpar()
		donos[f.lote] = nil
		nomeDoLote(f.lote, nil)
		placas[f.lote].Parent = mapa["Lot" .. f.lote]
	end
end)

------------------------------------------------------------------ pedidos do dono

local function guardar(f: Ficha, id: string)
	f.estoque[id] = (f.estoque[id] or 0) + 1
end

-- Usa o do inventário; se não tem, compra. Devolve o código do texto quando não dá.
local function gastar(f: Ficha, id: string): (string?, { [string]: any }?)
	if (f.estoque[id] or 0) > 0 then
		f.estoque[id] -= 1
		return nil
	end
	local limite = Catalogo.limite(id, f.fama)
	if limite and Planta.contar(f.planta, id) >= limite then
		return "build.limit"
	end
	local preco = Catalogo.preco(id, f.comprados[id] or 0)
	if f.dinheiro < preco then
		return "build.no_money", { n = preco }
	end
	f.dinheiro -= preco
	f.comprados[id] = (f.comprados[id] or 0) + 1
	return nil
end

local ACOES: { [string]: (Ficha, any, any, any, any) -> (string?, { [string]: any }?) } = {}

function ACOES.parede(f, chave, id)
	local problema = Planta.problemaParede(f.planta, chave, id)
	if problema then
		return problema
	end
	local falta, valores = gastar(f, id)
	if falta then
		return falta, valores
	end
	if f.planta.paredes[chave] then
		guardar(f, f.planta.paredes[chave])
	end
	f.planta.paredes[chave] = id
	f.obra:parede(chave, id)
	return nil
end

function ACOES.piso(f, chave, id)
	local problema = Planta.problemaPiso(f.planta, chave, id)
	if problema then
		return problema
	end
	local falta, valores = gastar(f, id)
	if falta then
		return falta, valores
	end
	if f.planta.pisos[chave] then
		guardar(f, f.planta.pisos[chave])
	end
	f.planta.pisos[chave] = id
	f.obra:piso(chave, id)
	return nil
end

local function montar(id: any, x: any, z: any, giro: any): Planta.Objeto?
	if not (Planta.numeroBom(x) and Planta.numeroBom(z) and Planta.numeroBom(giro)) then
		return nil
	end
	local a, b, c = Planta.encaixar(x, z, giro)
	return { id = id, x = a, z = b, giro = c }
end

function ACOES.objeto(f, id, x, z, giro)
	local o = montar(id, x, z, giro)
	local problema = if o then Planta.problemaObjeto(f.planta, o) else "build.bad_place"
	if problema or not o then
		return problema
	end
	local falta, valores = gastar(f, id)
	if falta then
		return falta, valores
	end
	f.obra:objeto(Planta.por(f.planta, id, o.x, o.z, o.giro), o)
	return nil
end

function ACOES.mover(f, uid, x, z, giro)
	local antes = type(uid) == "string" and f.planta.objetos[uid]
	if not antes then
		return "build.bad_place"
	end
	local o = montar(antes.id, x, z, giro)
	local problema = if o then Planta.problemaObjeto(f.planta, o, uid) else "build.bad_place"
	if problema or not o then
		return problema
	end
	f.planta.objetos[uid] = o
	f.obra:objeto(uid, o)
	return nil
end

function ACOES.tirar(f, tipo, chave)
	local lista = if tipo == "parede" then f.planta.paredes elseif tipo == "piso" then f.planta.pisos elseif tipo == "objeto" then f.planta.objetos else nil
	local antes = lista and type(chave) == "string" and lista[chave]
	if not lista or not antes then
		return "build.bad_place"
	end
	guardar(f, if tipo == "objeto" then antes.id else antes)
	lista[chave] = nil
	f.obra:apagar(tipo, chave)
	return nil
end

------------------------------------------------------------------ trabalhar: colher, assar, servir...

local LONGE = Tarefas.ALCANCE + 4 -- um pouco mais que no aparelho, por causa do atraso da internet
local ENTRE = 0.2 -- segundos entre uma tarefa e outra

local function mostrarMao(jogador: Player, mao: Tarefas.Mao)
	jogador:SetAttribute("Item", mao.item or "")
	jogador:SetAttribute("Quantidade", mao.n)
end

local function lugar(jogador: Player, f: Ficha): Vector3?
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	return raiz and Mapa.noLote(f.lote :: number, (raiz :: BasePart).Position) or nil
end

-- O gesto: quem desenha é o aparelho de cada um (Cliente/Gestos).
local function gesto(jogador: Player, nome: string, item: string?, alvo: Vector3, segundos: number)
	local boneco = jogador.Character
	if boneco then
		boneco:SetAttribute("Gesto", nome)
		boneco:SetAttribute("GestoItem", item or "")
		boneco:SetAttribute("GestoAlvo", alvo)
		boneco:SetAttribute("GestoSegundos", segundos)
		boneco:SetAttribute("GestoVez", (boneco:GetAttribute("GestoVez") or 0) + 1) -- por último: é o que o aparelho espera
	end
end

-- `uid` é o objeto da planta, ou "dock". Se demora, a resposta só volta no fim.
local function usar(jogador: Player, f: Ficha, uid: any): (boolean, string?, { [string]: any }?)
	if f.ocupado or not f.lote or type(uid) ~= "string" or os.clock() - f.ultima < ENTRE then
		return false
	end
	local cabe = Numeros.jogCarregaInicial
	local function qual(): (string?, Vector3?, Vector3?)
		local o = f.planta.objetos[uid]
		local onde = lugar(jogador, f)
		if not onde or not (o or uid == "dock") then
			return nil
		end
		local x1, x2, z1, z2 = Tarefas.DOCA.x, Tarefas.DOCA.x, Tarefas.DOCA.z, Tarefas.DOCA.z
		if o then
			x1, x2, z1, z2 = Planta.areaObjeto(o)
		end
		local perto = Vector3.new(math.clamp(onde.X, x1, x2), onde.Y, math.clamp(onde.Z, z1, z2))
		if (perto - onde).Magnitude > LONGE then
			return nil
		end
		return Tarefas.qual(f.cozinha.e, if o then o.id else "dock", uid, f.mao, cabe), onde, perto
	end
	local tarefa, onde, perto = qual()
	if not tarefa or not onde or not perto then
		return false
	end
	local dados = Tarefas.LISTA[tarefa]
	gesto(jogador, dados.gesto, f.mao.item, Mapa.lote(f.lote) * perto, dados.segundos or 0.6)
	if dados.segundos then
		f.ocupado = true
		task.wait(dados.segundos)
		f.ocupado = nil
		if fichas[jogador] ~= f then
			return false
		end
		-- saiu do lugar, ou alguém fez antes: não vale
		local outra, agora = qual()
		if outra ~= tarefa or (agora :: Vector3 - onde).Magnitude > 3 then
			return false, "job.moved"
		end
	end
	f.ultima = os.clock()
	local agora = workspace:GetServerTimeNow()
	local problema, valores = f.cozinha:fazer(tarefa, uid, f.mao, cabe, agora, {
		gastar = function(valor)
			if f.dinheiro < valor then
				return false
			end
			f.dinheiro -= valor
			Estado:FireClient(jogador, { dinheiro = f.dinheiro })
			return true
		end,
		servir = function(mesa, n)
			return f.salao:servir(mesa, n, agora)
		end,
		limpar = function(mesa)
			f.salao:limparMesa(mesa)
		end,
	})
	mostrarMao(jogador, f.mao)
	return problema == nil, problema, valores
end

------------------------------------------------------------------ a porta de entrada dos pedidos

-- Resposta: true, ou false com o código do texto e os valores dele.
Pedir.OnServerInvoke = function(jogador: Player, acao: any, a: any, b: any, c: any, d: any)
	local f = fichas[jogador]
	if not f then
		return false, "build.bad_place"
	end
	-- no máximo 60 pedidos por segundo
	local agora = os.clock()
	if agora - f.janela > 1 then
		f.janela, f.pedidos = agora, 0
	end
	f.pedidos += 1
	if f.pedidos > 60 then
		return false, "build.bad_place"
	end
	if acao == "retrato" then
		local canal = type(a) == "string" and canais[a]
		if canal then
			return canal.retrato()
		end
		return false
	end
	if acao == "usar" then
		return usar(jogador, f, a)
	end
	if acao == "largar" then
		f.mao = { n = 0 }
		mostrarMao(jogador, f.mao)
		return true
	end
	if acao == "estado" then
		avisar(jogador)
		return true
	end
	if acao == "camera" then
		-- construindo, a parede entre a câmera e o jogador fica transparente em vez de empurrar a câmera
		jogador.DevCameraOcclusionMode = if a == true then Enum.DevCameraOcclusionMode.Invisicam else Enum.DevCameraOcclusionMode.Zoom
		return true
	end
	local faz = type(acao) == "string" and ACOES[acao]
	if not f.lote or not faz then
		return false, "build.bad_place"
	end
	local problema, valores = faz(f, a, b, c, d)
	if problema then
		return false, problema, valores
	end
	avisar(jogador)
	acabar(jogador)
	return true
end

------------------------------------------------------------------ o relógio

while true do
	task.wait(0.1)
	local agora = workspace:GetServerTimeNow()
	for _, f in fichas do
		if f.salao then
			-- um erro em um restaurante não para os outros
			local ok, erro = pcall(function()
				f.cozinha:passo(agora)
				f.salao:passo(agora)
				f.cozinha:verMesas(f.salao:mesasAgora())
				f.cozinha:enviar()
			end)
			if not ok then
				warn("Lote " .. tostring(f.lote) .. ": " .. tostring(erro))
			end
		end
	end
	canais.Gente.enviar()
	canais.Cozinha.enviar()
end
