-- Porta, luz, visor, apito e pães do forno. Só visual e som: quem decide o que assa é a Cozinha.
-- Sem a arte no mapa, sobra só o apito.
-- Melhorias da Loja (nível 2 e 3) acrescentam peças extras: bandejas e chaminé mais larga no 2;
-- moldura de latão, painel com luzes e anel dourado no 3. Plaquinha "NÍVEL n" em cima.
-- Quem chama sem o nível (a cozinha de treino do lobby) fica no nível 1.

local TweenService = game:GetService("TweenService")

local Pecas = require(script.Parent.Pecas)
local Sons = require(script.Parent.Sons)

local Forno = {}

Forno.ESPIADA = 0.7 -- segundos de porta aberta ao pôr trigo ou tirar pão

local ABERTA = math.rad(-95) -- a porta cai para a frente
local LUZ = Color3.fromRGB(255, 55, 40)
local VIDRO_ACESO = Color3.fromRGB(255, 85, 65)
local APITO = "rbxasset://sounds/electronicpingshort.wav" -- já vem com o Roblox
local INOX, INOX_ESCURO = Color3.fromRGB(198, 204, 210), Color3.fromRGB(128, 134, 142)
local LATAO = Color3.fromRGB(201, 162, 90)
local PRETO = Color3.fromRGB(48, 44, 42)
local CREME = Color3.fromRGB(255, 246, 229)
local AMBAR = Color3.fromRGB(255, 170, 60)
local VERDE = Color3.fromRGB(90, 255, 140)
local METAL = Enum.Material.Metal

local porta: Model?
local angulo: NumberValue
local brilho: BasePart?
local lampada: BasePart? -- luzinha do painel
local vidro: BasePart?
local vidroCor: Color3
local vidroTransparencia: number
local visor: TextLabel?
local apito: Sound
local chama: Sound?
local paes: { BasePart } = {}
local portaAberta = false
local acesa: boolean? = nil
local espiarAte = 0
local visualAtual: Model? = nil -- o modelo do forno desta partida
local extras: Folder? = nil -- peças extras do nível atual
local nivelMontado: number? = nil

local function mover(alvo: number)
	TweenService:Create(angulo, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Value = alvo }):Play()
end

local function acender(ligar: boolean)
	if ligar == acesa then
		return
	end
	acesa = ligar
	if lampada then
		lampada.Color = if ligar then LUZ else Color3.fromRGB(80, 40, 36)
		lampada.Material = if ligar then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	if brilho then
		brilho.Color = LUZ
		brilho.Transparency = if ligar then 0.15 else 1
		local luz = brilho:FindFirstChildOfClass("PointLight")
		if luz then
			luz.Color = LUZ
			luz.Brightness = 1.2
			luz.Range = 11
			luz.Enabled = ligar
		end
	end
	if vidro then
		vidro.Color = if ligar then VIDRO_ACESO else vidroCor
		vidro.Transparency = if ligar then 0.45 else vidroTransparencia
	end
end

-- números no visor do painel
local function criarVisor(peca: BasePart): TextLabel
	local tela = Instance.new("SurfaceGui")
	tela.Face = Enum.NormalId.Front
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 100
	tela.LightInfluence = 0

	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.Code
	texto.TextScaled = true
	texto.TextColor3 = Color3.fromRGB(90, 255, 140)
	texto.Text = "--:--"
	texto.Parent = tela

	tela.Parent = peca
	return texto
end

-- Peças extras por nível, em volta do modelo (a frente é -Z do modelo, como a boca do forno).
-- Feitas de novo sempre que o nível muda; no nível 1 não sobra nada.
local function montarExtras(visual: Model, nivel: number)
	if extras then
		extras:Destroy()
		extras = nil
	end
	nivelMontado = nivel
	if nivel <= 1 then
		return
	end

	local pasta = Instance.new("Folder")
	pasta.Name = "ExtrasForno"
	pasta.Parent = visual
	extras = pasta
	local base = visual:GetPivot()
	local function p(tamanho: Vector3, posicao: CFrame, cor: Color3, material: Enum.Material?): Part
		return Pecas.bloco(pasta, tamanho, base * posicao, cor, material)
	end

	if nivel >= 2 then
		-- bandejas empilhadas no alto, à esquerda, com quatro pés
		p(Vector3.new(3.2, 0.12, 2.6), CFrame.new(-2.2, 4.06, -0.2), INOX, METAL)
		for _, x in { -3.6, -0.8 } do
			for _, z in { -1.4, 1.0 } do
				p(Vector3.new(0.14, 0.18, 0.14), CFrame.new(x, 4.21, z), INOX_ESCURO, METAL)
			end
		end
		p(Vector3.new(3.2, 0.12, 2.6), CFrame.new(-2.2, 4.36, -0.2), INOX, METAL)

		-- chaminé mais larga: uma luva por fora e um anel no alto
		Pecas.empe(pasta, 1.6, 1.0, base * CFrame.new(2.8, 4.5, 1.4), INOX, METAL)
		Pecas.empe(pasta, 1.9, 0.14, base * CFrame.new(2.8, 5.07, 1.4), INOX, METAL)

		-- filete de latão na borda de cima da frente
		p(Vector3.new(9.0, 0.14, 0.14), CFrame.new(0, 3.94, -3.06), LATAO, METAL)
	end

	if nivel >= 3 then
		-- moldura dourada em volta da porta
		p(Vector3.new(7.6, 0.12, 0.12), CFrame.new(0, 2.44, -3.3), LATAO, METAL)
		for _, x in { -3.72, 3.72 } do
			p(Vector3.new(0.12, 4.04, 0.12), CFrame.new(x, 0.42, -3.3), LATAO, METAL)
		end

		-- painel com luzes: uma âmbar e uma verde, logo abaixo do filete
		p(Vector3.new(2.6, 0.12, 0.08), CFrame.new(-2.0, 3.72, -3.04), AMBAR, Enum.Material.Neon)
		p(Vector3.new(2.6, 0.12, 0.08), CFrame.new(1.8, 3.72, -3.04), VERDE, Enum.Material.Neon)

		-- anel dourado por cima da luva
		Pecas.empe(pasta, 1.95, 0.12, base * CFrame.new(2.8, 5.2, 1.4), LATAO, METAL)
	end

	-- plaquinha pequena, em pé em cima, à esquerda
	local placa = p(Vector3.new(2.8, 0.9, 0.14), CFrame.new(-1.6, 4.45, -2.6), PRETO)
	Pecas.escrever(placa, Enum.NormalId.Front, "NÍVEL " .. nivel, if nivel >= 3 then LATAO else CREME)
end

function Forno.preparar(estacao: BasePart)
	-- no Studio o lobby prepara um forno e depois a partida prepara outro
	portaAberta, acesa, porta, brilho, lampada, vidro, visor = false, nil, nil, nil, nil, nil, nil
	extras, nivelMontado, visualAtual = nil, nil, nil
	apito = Instance.new("Sound")
	apito.Name = "Apito"
	apito.SoundId = APITO
	apito.Volume = 0.8
	apito.RollOffMinDistance = 25
	apito.RollOffMaxDistance = 120
	apito.Parent = estacao
	chama = Sons.criar(estacao, "forno")

	local visual = estacao.Parent and estacao.Parent:FindFirstChild("FornoVisual")
	if not visual then
		return
	end
	visualAtual = visual :: Model
	brilho = visual:FindFirstChild("Brilho") :: BasePart?
	lampada = visual:FindFirstChild("Lampada") :: BasePart?

	local painel = visual:FindFirstChild("Visor") :: BasePart?
	if painel then
		visor = criarVisor(painel)
		local antigos = visual:FindFirstChild("Numeros") :: BasePart?
		if antigos then
			antigos.Transparency = 1
		end
	end

	table.clear(paes)
	local dentro = visual:FindFirstChild("PaesDentro")
	if dentro then
		for _, parte in dentro:GetDescendants() do
			if parte:IsA("BasePart") and parte.Name ~= "Caixa" then
				table.insert(paes, parte)
			end
		end
	end

	porta = visual:FindFirstChild("Porta") :: Model?
	if porta then
		local modelo = porta
		local fechada = modelo:GetPivot()
		angulo = Instance.new("NumberValue")
		angulo.Changed:Connect(function(valor)
			modelo:PivotTo(fechada * CFrame.Angles(valor, 0, 0))
		end)
		vidro = modelo:FindFirstChild("Vidro") :: BasePart?
		if vidro then
			vidroCor = vidro.Color
			vidroTransparencia = vidro.Transparency
		end
	end
	acender(false) -- o forno começa apagado
end

-- Abre a porta por um instante.
function Forno.espiar()
	espiarAte = os.clock() + Forno.ESPIADA
end

-- O pão ficou pronto.
function Forno.apitar()
	apito:Play()
end

-- `situacao` é "parado", "assando" ou "pronto". `nivel` é o do forno (1 se não vier).
function Forno.mostrar(situacao: string, segundos: number, temPao: boolean, nivel: number?)
	local n = nivel or 1
	if visualAtual and n ~= nivelMontado then
		montarExtras(visualAtual, n)
	end

	local espiando = os.clock() < espiarAte
	local abrir = situacao == "pronto" or espiando
	if porta and abrir ~= portaAberta then
		portaAberta = abrir
		mover(if abrir then ABERTA else 0)
	end
	acender(situacao == "assando" and not espiando)
	Sons.ligar(chama, situacao == "assando")

	if visor then
		if situacao == "assando" then
			visor.Text = string.format("0:%02d", segundos)
			visor.TextColor3 = LUZ
		else
			visor.Text = if situacao == "pronto" then "PRONTO" else "--:--"
			visor.TextColor3 = Color3.fromRGB(90, 255, 140)
		end
	end

	for _, parte in paes do
		parte.Transparency = if temPao then 0 else 1
	end
end

return Forno
