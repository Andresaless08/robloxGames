-- Quem é dono de cada lote, o dinheiro, o inventário e os pedidos de construção.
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
local Obra = require(script.Parent:WaitForChild("Obra"))

-- Versão de teste: ainda não há como ganhar dinheiro, então todos começam com 5000.
-- Quando houver clientes, ponha false: fora do Studio passa a valer o número do simulador.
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
remotos.Parent = ReplicatedStorage

type Ficha = {
	lote: number?,
	planta: any,
	obra: any,
	dinheiro: number,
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
		fama = Numeros.famaInicial,
		estoque = {},
		comprados = {},
		presos = {},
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

-- Resposta: true, ou false com o código do texto e os valores dele.
Pedir.OnServerInvoke = function(jogador: Player, acao: any, a: any, b: any, c: any, d: any)
	local f = fichas[jogador]
	if not f then
		return false, "build.bad_place"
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
	-- no máximo 60 pedidos por segundo
	local agora = os.clock()
	if agora - f.janela > 1 then
		f.janela, f.pedidos = agora, 0
	end
	f.pedidos += 1
	local faz = type(acao) == "string" and ACOES[acao]
	if not f.lote or not faz or f.pedidos > 60 then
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
