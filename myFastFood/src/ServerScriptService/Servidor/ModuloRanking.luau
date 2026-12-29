-- Ranking geral e da semana, na praça. Quem chama cada função é Lotes.server ("novidades").
-- Grava junto com o salvamento, no máximo uma vez por minuto por jogador, e lê a nuvem a cada minuto e meio.
-- Sem nuvem (Studio, ou fora do ar), mostra quem está no servidor. O que vai para os quadros fica em atributos de
-- Remotos.Ranking: "vida" e "semana0" a "semana4", em JSON { linhas = { { id, nome, valor } }, voce = { [id] = { lugar, valor } } }.
local Compartilhado = game:GetService("ReplicatedStorage"):WaitForChild("Compartilhado")
local Regras = require(Compartilhado:WaitForChild("RegrasRanking"))

local ModuloRanking = { nome = "ranking" }

local GRAVAR = 55 -- segundos entre duas gravações do mesmo jogador
local LER, MOSTRAR = 90, 10
local NOME = "Player"

local api: any
local quadro: Folder
local depositos: { [string]: any } = {}
local lidos: { [string]: { any } } = {} -- [nome do depósito] = a última lista que veio
local nomes: { [number]: string } = {}
local avisou = false

-- no Studio fica à parte, como o salvamento
local function deposito(nome: string): any
	if not depositos[nome] then
		local sufixo = if game:GetService("RunService"):IsStudio() then "_Studio" else ""
		depositos[nome] = game:GetService("DataStoreService"):GetOrderedDataStore(nome .. sufixo)
	end
	return depositos[nome]
end
local function daVida(): string
	return "Ranking_Vida_v1"
end
local function daSemana(semana: number, faixa: number): string
	return `Ranking_Semana_v1_{semana}_{faixa}`
end
local function nuvem(faz: () -> ()): boolean
	local ok, erro = pcall(faz)
	if not ok and not avisou then
		avisou = true
		warn("Ranking sem nuvem, só com quem está no servidor: " .. tostring(erro))
	end
	return ok
end

------------------------------------------------------------------ gravar

function ModuloRanking.guardar(f: any)
	local agora = workspace:GetServerTimeNow()
	local r, ganho = f.d.extra.ranking, math.floor(f.d.ganho)
	Regras.virar(r, ganho, agora)
	if ganho <= 0 or agora - (f.x.gravouRanking or 0) < GRAVAR or ganho == f.x.ganhoNoRanking then
		return
	end
	f.x.gravouRanking, f.x.ganhoNoRanking = agora, ganho
	local chave = tostring(f.jogador.UserId)
	local semana, valor, antes, faixa = r.semana, Regras.daSemana(r, ganho), r.faixa, Regras.faixa(api.fama(f))
	r.faixa = faixa
	task.spawn(function()
		local ok = nuvem(function()
			deposito(daVida()):SetAsync(chave, ganho)
			if valor > 0 then
				deposito(daSemana(semana, faixa)):SetAsync(chave, valor)
				if antes ~= faixa then -- subiu de faixa: sai do quadro anterior
					deposito(daSemana(semana, antes)):RemoveAsync(chave)
				end
			end
		end)
		if not ok then
			f.x.ganhoNoRanking = nil -- na próxima, tenta de novo
			r.faixa = antes
		end
	end)
end

function ModuloRanking.entrou(f: any)
	Regras.virar(f.d.extra.ranking, f.d.ganho, workspace:GetServerTimeNow())
end
function ModuloRanking.passo(f: any, agora: number)
	Regras.virar(f.d.extra.ranking, f.d.ganho, agora)
end

------------------------------------------------------------------ ler e mostrar

local function faixasDaqui(): { [number]: boolean }
	local faixas = {}
	for _, f in api.fichas do
		if f.pronto then
			faixas[Regras.faixa(api.fama(f))] = true
		end
	end
	return faixas
end

function ModuloRanking.ler(agora: number)
	local pedir = { daVida() }
	for faixa in faixasDaqui() do
		table.insert(pedir, daSemana(Regras.semana(agora), faixa))
	end
	for _, nome in pedir do
		nuvem(function()
			local lista = {}
			for _, q in deposito(nome):GetSortedAsync(false, 100):GetCurrentPage() do
				table.insert(lista, { id = tonumber(q.key), valor = q.value })
			end
			lidos[nome] = lista
		end)
	end
end

-- Nome de quem está nos quadros e não está no servidor: um pedido só, e só dos que ainda não sabemos.
local function buscarNomes(lista: { any })
	local faltam = {}
	for i = 1, math.min(Regras.LINHAS, #lista) do
		if not nomes[lista[i].id] and lista[i].id > 0 then
			table.insert(faltam, lista[i].id)
		end
	end
	if #faltam > 0 then
		pcall(function()
			for _, info in game:GetService("UserService"):GetUserInfosByUserIdsAsync(faltam) do
				nomes[info.Id] = info.DisplayName
			end
		end)
	end
end

local function publicar(chave: string, lista: { any })
	buscarNomes(lista)
	local linhas, voce = {}, {}
	for i, q in lista do
		if i <= Regras.LINHAS then
			table.insert(linhas, { id = q.id, nome = nomes[q.id] or NOME, valor = q.valor })
		end
		for _, f in api.fichas do
			if f.jogador.UserId == q.id then
				voce[tostring(q.id)] = { lugar = i, valor = q.valor }
			end
		end
	end
	quadro:SetAttribute(chave, game:GetService("HttpService"):JSONEncode({ linhas = linhas, voce = voce }))
end

-- Refaz os quadros: o que veio da nuvem com o que cada um daqui tem agora. Devolve a lista geral.
function ModuloRanking.mostrar(agora: number): { any }
	local vida, porFaixa, daqui = {}, {}, {}
	for _, f in api.fichas do
		if f.pronto then
			local id, faixa = f.jogador.UserId, Regras.faixa(api.fama(f))
			nomes[id] = f.jogador.DisplayName
			daqui[id] = true
			table.insert(vida, { id = id, valor = math.floor(f.d.ganho) })
			porFaixa[faixa] = porFaixa[faixa] or {}
			table.insert(porFaixa[faixa], { id = id, valor = Regras.daSemana(f.d.extra.ranking, f.d.ganho) })
		end
	end
	local geral = Regras.juntar(lidos[daVida()] or {}, vida)
	publicar("vida", geral)
	for faixa, aqui in porFaixa do
		publicar("semana" .. faixa, Regras.juntar(lidos[daSemana(Regras.semana(agora), faixa)] or {}, aqui, daqui))
	end
	return geral
end

------------------------------------------------------------------ pódio: o avatar dos três primeiros do geral

local estatuas: { [number]: { id: number, modelo: Model } } = {}
local falhas: { [number]: { id: number, quando: number } } = {} -- não deu para montar: tenta de novo em 5 minutos

local function criarEstatua(id: number): Model?
	local ok, modelo = pcall(function()
		if id > 0 then
			return game:GetService("Players"):CreateHumanoidModelFromUserIdAsync(id)
		end
		-- jogador de teste do Studio não tem avatar
		return game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok or not modelo then
		return nil
	end
	for _, d in modelo:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, true
		elseif d:IsA("Humanoid") then
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			d.EvaluateStateMachine = false
		end
	end
	return modelo
end

-- Cada avatar tem uma altura: encosta os pés no degrau.
local function assentar(modelo: Model, chao: number)
	local pes = math.huge
	for _, nome in { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" } do
		local pe = modelo:FindFirstChild(nome)
		if pe then
			pes = math.min(pes, pe.Position.Y - pe.Size.Y / 2)
		end
	end
	if pes < math.huge then
		modelo:PivotTo(modelo:GetPivot() + Vector3.new(0, chao - pes, 0))
	end
end

local function placa(modelo: Model, texto: string)
	local cabeca = modelo:FindFirstChild("Head")
	if not cabeca then
		return
	end
	local t = cabeca:FindFirstChild("Winner", true) :: TextLabel?
	if not t then
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.StudsOffsetWorldSpace, gui.MaxDistance, gui.LightInfluence = UDim2.fromScale(5.6, 1.7), Vector3.new(0, 1.9, 0), 110, 0
		local novo = Instance.new("TextLabel")
		novo.Name, novo.Size, novo.BackgroundTransparency = "Winner", UDim2.fromScale(1, 1), 1
		novo.Font, novo.TextScaled, novo.TextColor3, novo.TextStrokeTransparency = Enum.Font.FredokaOne, true, Color3.fromRGB(255, 246, 229), 0.2
		novo.Parent = gui
		gui.Parent = cabeca
		t = novo
	end
	(t :: TextLabel).Text = texto
end

local function podio(geral: { any })
	local hall = api.mapa.Plaza.Ranking
	for _, topo in hall:GetChildren() do
		local lugar = topo:GetAttribute("Lugar") -- posto por ferramentas/mapa/novo/ranking
		if not lugar then
			continue
		end
		local q, atual = geral[lugar], estatuas[lugar]
		if atual and (not q or atual.id ~= q.id) then
			atual.modelo:Destroy()
			estatuas[lugar] = nil
		end
		local errou = falhas[lugar]
		if q and not estatuas[lugar] and not (errou and errou.id == q.id and os.clock() - errou.quando < 300) then
			local modelo = criarEstatua(q.id)
			if modelo then
				modelo.Name = "Winner" .. lugar
				modelo:PivotTo(topo.CFrame * CFrame.new(0, 3, 0))
				modelo.Parent = hall
				estatuas[lugar] = { id = q.id, modelo = modelo }
				task.wait(0.3) -- as juntas ainda estão pondo o corpo no lugar
				assentar(modelo, topo.Position.Y + topo.Size.Y / 2)
			else
				falhas[lugar] = { id = q.id, quando = os.clock() }
			end
		end
		if q and estatuas[lugar] then
			placa(estatuas[lugar].modelo, `{nomes[q.id] or NOME}\n{Regras.dinheiro(q.valor)}`)
		end
	end
end

------------------------------------------------------------------

function ModuloRanking.iniciar(novo: any)
	api = novo
	quadro = Instance.new("Folder")
	quadro.Name = "Ranking"
	quadro.Parent = api.remotos
	task.spawn(function()
		local leu = -math.huge
		while true do
			local agora = workspace:GetServerTimeNow()
			if agora - leu >= LER then
				leu = agora
				ModuloRanking.ler(agora)
			end
			local ok, erro = pcall(function()
				podio(ModuloRanking.mostrar(agora))
			end)
			if not ok then
				warn("Ranking: " .. tostring(erro))
			end
			task.wait(MOSTRAR)
		end
	end)
end

return ModuloRanking
