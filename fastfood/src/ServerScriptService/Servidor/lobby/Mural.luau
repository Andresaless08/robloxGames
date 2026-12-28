-- Área de ranking do lobby: os dois quadros (dias e Fichas) e as estátuas do pódio.
-- As peças vêm do mapa (ferramentas/montar-ranking.luau): etiqueta "Mural" com o
-- atributo Tipo, e "Podio" com o atributo Lugar (topo de cada degrau).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Ranking = require(script.Parent.Parent.Ranking)

local Mural = {}

local CREME = Color3.fromRGB(255, 246, 229)
local FUNDO = Color3.fromRGB(22, 98, 94)
local MEDALHAS = { Color3.fromRGB(255, 214, 92), Color3.fromRGB(214, 220, 228), Color3.fromRGB(230, 160, 104) }

local TITULOS = { dias = "📅 MAIS DIAS", fichas = "🎟 FICHAS GANHAS" }

local ativo = false
local telas: { [string]: { gui: SurfaceGui, linhas: { TextLabel } } } = {}
local estatuas: { [number]: { id: number, modelo: Model } } = {}
local nomes: { [number]: string } = {}

local function marcadas(etiqueta: string): { BasePart }
	local lista = {}
	for _, parte in CollectionService:GetTagged(etiqueta) do
		if parte:IsDescendantOf(workspace) then
			table.insert(lista, parte)
		end
	end
	return lista
end

local function rotulo(pai: Instance, y: number, altura: number, cor: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.9, altura)
	t.Position = UDim2.fromScale(0.05, y)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = cor
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = ""
	t.Parent = pai
	return t
end

local function criarTela(parte: BasePart, tipo: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Ranking"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0

	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = FUNDO
	fundo.BorderSizePixel = 0
	fundo.Parent = gui

	local titulo = rotulo(fundo, 0.02, 0.11, MEDALHAS[1])
	titulo.TextXAlignment = Enum.TextXAlignment.Center
	titulo.Text = TITULOS[tipo]

	local linhas = {}
	for i = 1, Config.Ranking.linhas do
		local altura = 0.83 / Config.Ranking.linhas
		linhas[i] = rotulo(fundo, 0.15 + (i - 1) * altura, altura * 0.8, MEDALHAS[i] or CREME)
	end

	gui.Parent = parte
	telas[tipo] = { gui = gui, linhas = linhas }
end

-- Nome de quem está no ranking, mesmo que não esteja neste servidor. Espera a nuvem.
local function buscarNomes(lista: { Ranking.Posicao })
	local faltam = {}
	for _, posicao in lista do
		local jogador = Players:GetPlayerByUserId(posicao.id)
		if jogador then
			nomes[posicao.id] = jogador.DisplayName
		elseif not nomes[posicao.id] and posicao.id > 0 then
			table.insert(faltam, posicao.id)
		end
	end
	if #faltam == 0 then
		return
	end
	pcall(function()
		for _, info in UserService:GetUserInfosByUserIdsAsync(faltam) do
			nomes[info.Id] = info.DisplayName
		end
	end)
end

local function valorEscrito(tipo: string, valor: number): string
	return if tipo == "dias" then Formulas.emDias(valor) else `{valor} 🎟`
end

local function escrever(tipo: string, lista: { Ranking.Posicao })
	local tela = telas[tipo]
	if not tela then
		return
	end
	for i, linha in tela.linhas do
		local posicao = lista[i]
		if posicao then
			linha.Text = `{i}º  {nomes[posicao.id] or "Jogador"} — {valorEscrito(tipo, posicao.valor)}`
		else
			linha.Text = if i == 1 then "Ninguém ainda. Seja o primeiro!" else ""
		end
	end
end

local function criarEstatua(userId: number): Model?
	local ok, modelo = pcall(function()
		if userId > 0 then
			return Players:CreateHumanoidModelFromUserIdAsync(userId)
		end
		-- jogadores de teste do Studio não têm avatar
		return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok or not modelo then
		return nil
	end
	for _, item in modelo:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = item.Name == "HumanoidRootPart"
			item.Massless = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.EvaluateStateMachine = false
			item.RequiresNeck = false
		end
	end
	return modelo
end

-- Cada avatar tem uma altura: mede os pés e encosta no degrau.
local function assentar(modelo: Model, chao: number)
	local pes = math.huge
	for _, nome in { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" } do
		local parte = modelo:FindFirstChild(nome) :: BasePart?
		if parte then
			pes = math.min(pes, parte.Position.Y - parte.Size.Y / 2)
		end
	end
	if pes < math.huge then
		modelo:PivotTo(modelo:GetPivot() + Vector3.new(0, chao - pes, 0))
	end
end

local function legenda(modelo: Model, texto: string, cor: Color3, subir: number)
	local cabeca = modelo:FindFirstChild("Head") :: BasePart?
	if not cabeca then
		return
	end
	local placa = cabeca:FindFirstChild("Legenda") :: BillboardGui?
	if not placa then
		local nova = Instance.new("BillboardGui")
		nova.Name = "Legenda"
		nova.Size = UDim2.fromScale(5.6, 2)
		nova.MaxDistance = 90
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextStrokeTransparency = 0.2
		t.Parent = nova
		nova.Parent = cabeca
		placa = nova
	end
	(placa :: BillboardGui).StudsOffsetWorldSpace = Vector3.new(0, subir, 0)
	local t = (placa :: BillboardGui):FindFirstChildOfClass("TextLabel") :: TextLabel
	t.Text = texto
	t.TextColor3 = cor
end

local function tirarEstatua(lugar: number)
	local estatua = estatuas[lugar]
	if estatua then
		estatua.modelo:Destroy()
		estatuas[lugar] = nil
	end
end

local function montarPodio(lista: { Ranking.Posicao })
	for _, topo in marcadas("Podio") do
		local lugar = topo:GetAttribute("Lugar") :: number
		local posicao = lista[lugar]
		if not posicao then
			tirarEstatua(lugar)
			continue
		end
		local atual = estatuas[lugar]
		if not atual or atual.id ~= posicao.id then
			local modelo = criarEstatua(posicao.id)
			if not ativo then
				return
			end
			tirarEstatua(lugar)
			if not modelo then
				continue
			end
			modelo.Name = "Estatua" .. lugar
			modelo:PivotTo(topo.CFrame * CFrame.new(0, topo.Size.Y / 2 + 3, 0))
			modelo.Parent = workspace
			task.wait(0.2) -- as juntas ainda estão posicionando o corpo
			if not ativo then
				modelo:Destroy()
				return
			end
			assentar(modelo, topo.Position.Y + topo.Size.Y / 2)
			atual = { id = posicao.id, modelo = modelo }
			estatuas[lugar] = atual
		end
		local texto = `{lugar}º {nomes[posicao.id] or "Jogador"}\n{Formulas.emDias(posicao.valor)}`
		-- o nome do 1º vai mais alto para não embolar com os vizinhos
		legenda((atual :: any).modelo, texto, MEDALHAS[lugar] or CREME, if lugar == 1 then 3.8 else 2.2)
	end
end

local function atualizar()
	for tipo in TITULOS do
		local lista = Ranking.topo(tipo, Config.Ranking.linhas)
		buscarNomes(lista)
		if not ativo then
			return
		end
		escrever(tipo, lista)
		if tipo == "dias" then
			montarPodio(lista)
		end
	end
end

function Mural.iniciar()
	ativo = true
	for _, parte in marcadas("Mural") do
		local tipo = parte:GetAttribute("Tipo")
		if TITULOS[tipo] then
			criarTela(parte, tipo)
		end
	end
	task.spawn(function()
		local versao, passou = -1, 0
		while ativo do
			-- na hora quando alguém daqui muda; de tempos em tempos para os outros servidores
			if Ranking.versao ~= versao or passou >= Config.Ranking.atualizar then
				versao, passou = Ranking.versao, 0
				atualizar()
			end
			passou += task.wait(3)
		end
	end)
end

function Mural.parar()
	ativo = false
	for _, tela in telas do
		tela.gui:Destroy()
	end
	table.clear(telas)
	for lugar in estatuas do
		tirarEstatua(lugar)
	end
end

return Mural
