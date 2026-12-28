-- A fritadeira: gabinete de inox, dois cestos que descem no óleo, coifa e bandeja das
-- carnes fritas. Só visual e som: quem decide o que frita é a Cozinha.

local TweenService = game:GetService("TweenService")

local Modelos = require(script.Parent.Modelos)
local Pecas = require(script.Parent.Pecas)
local Sons = require(script.Parent.Sons)

local Fritadeira = {}

local peca, deitado, empe, escrever = Pecas.bloco, Pecas.deitado, Pecas.empe, Pecas.escrever
local rgb, v3 = Color3.fromRGB, Vector3.new

local INOX = rgb(198, 204, 210)
local INOX_ESCURO = rgb(128, 134, 142)
local ESCURO = rgb(48, 44, 42)
local OLEO = rgb(214, 156, 42)
local CRUA = rgb(188, 80, 82)
local FRITA = rgb(104, 58, 34)
local METAL = Enum.Material.Metal
local APITO = "rbxasset://sounds/electronicpingshort.wav"

local POR_CESTO = 4
local NA_BANDEJA = 12
local DENTRO_DO_OLEO = 0.6 -- quanto o cesto desce ao fritar

local pasta: Folder
local base: CFrame -- no chão, -Z é o fundo e +Z a frente
local cestos: { { modelo: Model, cima: CFrame, carnes: { Model | BasePart } } } = {}
local bandeja: { Model | BasePart } = {}
local lugaresDaBandeja: { CFrame } = {}
local descida: NumberValue
local bolhas: { ParticleEmitter } = {}
local visor: TextLabel
local apito: Sound
local chiado: Sound?
local abaixados = false

local function hamburguer(cf: CFrame, frita: boolean): Model | BasePart
	local carne = Modelos.criar("Carne", 1.05)
	if not carne then
		return empe(pasta, 0.95, 0.2, cf, if frita then FRITA else CRUA)
	end
	if frita then
		for _, parte in carne:GetDescendants() do
			if parte:IsA("BasePart") then
				parte.Color = parte.Color:Lerp(FRITA, 0.75)
			end
		end
	end
	carne:PivotTo(cf)
	return carne
end

-- Deixa na lista exatamente `quantas` carnes.
local function acertar(lista: { any }, quantas: number, criar: (number) -> any)
	while #lista > quantas do
		(table.remove(lista) :: any):Destroy()
	end
	while #lista < quantas do
		table.insert(lista, criar(#lista + 1))
	end
end

local function criarCesto(x: number)
	local modelo = Instance.new("Model")
	modelo.Name = "Cesto"
	local cima = base * CFrame.new(x, 4.65, -0.35)

	-- fundo e quatro lados em grade
	local fundo = peca(modelo, v3(2.1, 0.08, 2.3), cima * CFrame.new(0, -0.4, 0), INOX_ESCURO, METAL)
	fundo.Transparency = 0.35
	for _, lado in { -1, 1 } do
		for _, altura in { -0.15, 0.3 } do
			peca(modelo, v3(0.08, 0.08, 2.3), cima * CFrame.new(lado * 1.02, altura, 0), INOX, METAL)
			peca(modelo, v3(2.1, 0.08, 0.08), cima * CFrame.new(0, altura, lado * 1.12), INOX, METAL)
		end
		for _, z in { -1.12, -0.37, 0.37, 1.12 } do
			peca(modelo, v3(0.07, 0.75, 0.07), cima * CFrame.new(lado * 1.02, -0.05, z), INOX, METAL)
		end
	end
	-- cabo para a frente
	peca(modelo, v3(0.14, 0.14, 1.4), cima * CFrame.new(0, 0.34, 1.75), INOX, METAL)
	peca(modelo, v3(0.34, 0.34, 0.9), cima * CFrame.new(0, 0.34, 2.6), ESCURO)

	-- guarda o ponto de referência no lugar, para mover o cesto inteiro
	modelo.WorldPivot = cima
	modelo.Parent = pasta
	table.insert(cestos, { modelo = modelo, cima = cima, carnes = {} })
end

local function moverCestos(t: number)
	for _, cesto in cestos do
		cesto.modelo:PivotTo(cesto.cima * CFrame.new(0, -DENTRO_DO_OLEO * t, 0))
		for _, carne in cesto.carnes do
			local relativa = carne:GetAttribute("Relativa") :: CFrame?
			if relativa then
				carne:PivotTo(cesto.modelo:GetPivot() * relativa)
			end
		end
	end
end

function Fritadeira.preparar(estacao: BasePart, visual: Instance)
	estacao.Transparency = 1
	for _, filho in estacao:GetChildren() do
		if filho:IsA("SurfaceGui") then
			filho:Destroy() -- o nome que aparece no bloco antes de o jogo começar
		end
	end
	pasta = Instance.new("Folder")
	pasta.Name = "Fritadeira"
	pasta.Parent = visual
	base = estacao.CFrame * CFrame.new(0, -estacao.Size.Y / 2, 0)
	table.clear(cestos)
	table.clear(bandeja)
	table.clear(lugaresDaBandeja)
	table.clear(bolhas)
	abaixados = false

	-- gabinete com portinhas e pés
	peca(pasta, v3(8.8, 3, 3.6), base * CFrame.new(0, 1.9, 0), INOX, METAL)
	peca(pasta, v3(8.6, 0.4, 3.3), base * CFrame.new(0, 0.2, -0.05), ESCURO)
	for _, x in { -3, -0.4 } do
		peca(pasta, v3(2.45, 2.1, 0.08), base * CFrame.new(x, 1.5, 1.83), INOX_ESCURO, METAL)
		peca(pasta, v3(1.4, 0.14, 0.18), base * CFrame.new(x, 2.3, 1.92), INOX, METAL)
	end
	peca(pasta, v3(9, 0.2, 3.9), base * CFrame.new(0, 3.5, 0.05), INOX_ESCURO, METAL)

	-- painel: botões e visor com a contagem
	peca(pasta, v3(8.8, 0.62, 0.12), base * CFrame.new(0, 3.05, 1.84), ESCURO)
	for _, x in { -3.6, -2.8, -0.6, 0.2 } do
		deitado(pasta, 0.34, 0.2, base * CFrame.new(x, 3.05, 1.98) * CFrame.Angles(0, math.rad(90), 0), INOX, METAL)
	end
	local tela = peca(pasta, v3(1.9, 0.5, 0.1), base * CFrame.new(2.9, 3.05, 1.92), rgb(20, 24, 22))
	visor = escrever(tela, Enum.NormalId.Back, "--:--", rgb(90, 255, 140))
	visor.Font = Enum.Font.Code

	-- duas cubas de óleo
	for _, x in { -2.9, -0.45 } do
		peca(pasta, v3(2.35, 0.3, 2.7), base * CFrame.new(x, 3.72, -0.35), INOX, METAL)
		local oleo = peca(pasta, v3(2.15, 0.06, 2.5), base * CFrame.new(x, 3.86, -0.35), OLEO)
		oleo.Reflectance = 0.15
		local vapor = Instance.new("ParticleEmitter")
		vapor.Texture = "rbxasset://textures/particles/smoke_main.dds"
		vapor.Color = ColorSequence.new(rgb(255, 244, 214))
		vapor.Size = NumberSequence.new(0.25, 0.9)
		vapor.Transparency = NumberSequence.new(0.65, 1)
		vapor.Lifetime = NumberRange.new(0.5, 1.1)
		vapor.Speed = NumberRange.new(0.8, 1.8)
		vapor.Rate = 18
		vapor.Enabled = false
		vapor.Parent = oleo
		table.insert(bolhas, vapor)
		criarCesto(x)
	end

	-- bandeja de escorrer, à direita
	peca(pasta, v3(2.9, 0.16, 2.9), base * CFrame.new(2.7, 3.68, -0.25), INOX, METAL)
	for _, lado in { -1, 1 } do
		peca(pasta, v3(0.12, 0.34, 2.9), base * CFrame.new(2.7 + lado * 1.45, 3.82, -0.25), INOX_ESCURO, METAL)
		peca(pasta, v3(2.9, 0.34, 0.12), base * CFrame.new(2.7, 3.82, -0.25 + lado * 1.45), INOX_ESCURO, METAL)
	end
	for i = 0, NA_BANDEJA - 1 do
		local x = 2.05 + (i % 2) * 1.3
		local z = -0.95 + ((i // 2) % 2) * 1.3
		lugaresDaBandeja[i + 1] = base * CFrame.new(x, 3.88 + (i // 4) * 0.19, z) * CFrame.Angles(0, i * 0.7, 0)
	end

	-- coifa com chaminé
	peca(pasta, v3(9.4, 0.5, 4), base * CFrame.new(0, 7.2, 0), INOX, METAL)
	peca(pasta, v3(7.8, 0.9, 3.1), base * CFrame.new(0, 7.9, -0.35), INOX, METAL)
	peca(pasta, v3(2.2, 4.4, 1.6), base * CFrame.new(0, 10.5, -1.1), INOX_ESCURO, METAL)
	local lampada = peca(pasta, v3(6, 0.1, 0.4), base * CFrame.new(0, 6.92, 0.8), rgb(255, 232, 190), Enum.Material.Neon)
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 224, 180)
	luz.Range = 9
	luz.Brightness = 0.7
	luz.Parent = lampada
	for _, x in { -4.4, 4.4 } do
		empe(pasta, 0.22, 3.4, base * CFrame.new(x, 5.3, -1.75), INOX_ESCURO, METAL)
	end

	apito = Instance.new("Sound")
	apito.Name = "Apito"
	apito.SoundId = APITO
	apito.PlaybackSpeed = 1.25
	apito.Volume = 0.8
	apito.RollOffMinDistance = 25
	apito.RollOffMaxDistance = 120
	apito.Parent = estacao
	chiado = Sons.criar(estacao, "fritadeira")

	descida = Instance.new("NumberValue")
	descida.Changed:Connect(moverCestos)
end

function Fritadeira.apitar()
	apito:Play()
end

-- `crua` = esperando ou fritando; `frita` = na bandeja.
function Fritadeira.mostrar(fritando: boolean, segundos: number, crua: number | { number }, frita: number)
	Sons.ligar(chiado, fritando)
	if fritando ~= abaixados then
		abaixados = fritando
		TweenService:Create(descida, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Value = if fritando then 1 else 0 }):Play()
		for _, vapor in bolhas do
			vapor.Enabled = fritando
		end
	end

	local nosCestos = if type(crua) == "number" then math.min(crua, POR_CESTO * #cestos) else 0
	for n, cesto in cestos do
		-- metade em cada cesto (ou o que cada cesto tem, quando a conta vem separada)
		local aqui = if type(crua) == "table"
			then math.min(POR_CESTO, crua[n] or 0)
			else math.min(POR_CESTO, math.ceil((nosCestos - (n - 1)) / #cestos))
		acertar(cesto.carnes, math.max(0, aqui), function(i)
			local relativa = CFrame.new(((i - 1) % 2 - 0.5) * 0.95, -0.22, (((i - 1) // 2) - 0.5) * 1.05)
			local carne = hamburguer(cesto.modelo:GetPivot() * relativa, false)
			carne:SetAttribute("Relativa", relativa)
			carne.Parent = pasta
			return carne
		end)
	end

	acertar(bandeja, math.min(frita, NA_BANDEJA), function(i)
		local carne = hamburguer(lugaresDaBandeja[i], true)
		carne.Parent = pasta
		return carne
	end)

	if fritando then
		visor.Text = string.format("0:%02d", segundos)
		visor.TextColor3 = rgb(255, 90, 60)
	else
		visor.Text = if frita > 0 then "PRONTO" else "--:--"
		visor.TextColor3 = rgb(90, 255, 140)
	end
end

return Fritadeira
