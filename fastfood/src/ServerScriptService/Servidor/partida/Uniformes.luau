-- Uniformes dos funcionários: bonecos R15 com a roupa de cada papel (limpeza, atendente, trigo...).
-- Só visual. Quem decide quem trabalha é a Partida; aqui só se monta o boneco.
-- `criar(papel)` devolve um boneco novo (clone do molde daquele papel), sem nome na tela,
-- com só a raiz ancorada (as juntas ficam soltas para a animação) e os pés no chão
-- quando se faz `modelo:PivotTo(CFrame no chão)`.
-- Roupa e acessórios são peças soldadas (Weld), sem massa e sem colisão.

local Players = game:GetService("Players")

local Uniformes = {}

local ANIM_ANDAR = "rbxassetid://507777826"
local ANIM_PARADO = "rbxassetid://507766388"

local CREME = Color3.fromRGB(255, 246, 229)
local BRANCO = Color3.fromRGB(255, 255, 255)
local BRANCO_SUJO = Color3.fromRGB(240, 238, 232)
local VERDE_AZUL = Color3.fromRGB(31, 138, 132)
local VERDE_ESCURO = Color3.fromRGB(22, 98, 94)
local VERDE = Color3.fromRGB(60, 130, 60)
local VERDE_FUNDO = Color3.fromRGB(36, 100, 44)
local VINHO = Color3.fromRGB(186, 74, 60)
local VERMELHO = Color3.fromRGB(200, 50, 45)
local MARROM = Color3.fromRGB(176, 126, 78)
local MARROM_ESCURO = Color3.fromRGB(104, 70, 46)
local QUASE_PRETO = Color3.fromRGB(48, 44, 42)
local CINZA = Color3.fromRGB(150, 150, 150)
local CINZA_ESCURO = Color3.fromRGB(70, 70, 78)
local LARANJA = Color3.fromRGB(244, 166, 58)
local AMARELO = Color3.fromRGB(244, 200, 60)
local PALHA = Color3.fromRGB(222, 186, 96)
local JEANS = Color3.fromRGB(60, 90, 130)
local CAMISA_CAMPO = Color3.fromRGB(150, 110, 70)
local CAMISA_ESCURA = Color3.fromRGB(60, 58, 66)
local PELE = Color3.fromRGB(234, 184, 146)

-- uma peça do uniforme: onde ela é presa, tamanho, posição (em relação à parte), cor e forma
-- forma: "bloco", "cilindro" (tamanho = altura, diâmetro, diâmetro; fica na horizontal),
-- "bola", "palha" (cilindro de palha) ou "bota" (bloco de couro)
local function peca(onde: string, tamanho: Vector3, cf: CFrame, cor: Color3, forma: string?)
	return { onde = onde, tamanho = tamanho, cf = cf, cor = cor, forma = forma or "bloco" }
end

local v3 = Vector3.new
local cf = CFrame.new

-- papel = { camisa, calca (cores do corpo), pecas (roupa e acessórios) }
local PAPEIS: { [string]: { camisa: Color3, calca: Color3, pecas: { any } } } = {
	limpeza = {
		camisa = CREME,
		calca = QUASE_PRETO,
		pecas = {
			peca("UpperTorso", v3(1.6, 1.3, 0.1), cf(0, -0.25, -0.56), VERDE_AZUL),
			peca("UpperTorso", v3(0.3, 0.9, 0.8), cf(0.95, 0.3, 0), BRANCO_SUJO), -- pano no ombro
			peca("Head", v3(1.3, 0.45, 1.3), cf(0, 0.65, 0), CREME), -- touca
		},
	},
	atendente = {
		camisa = CREME,
		calca = QUASE_PRETO,
		pecas = {
			peca("UpperTorso", v3(1.7, 1.1, 0.12), cf(0, 0, -0.56), VINHO), -- colete
			peca("Head", v3(1.3, 0.25, 1.3), cf(0, 0.3, 0), VINHO), -- faixa
			peca("Head", v3(1.5, 0.08, 0.7), cf(0, 0.42, -0.72), VINHO), -- viseira
		},
	},
	trigo = {
		camisa = MARROM,
		calca = MARROM,
		pecas = {
			peca("UpperTorso", v3(1.2, 0.9, 0.12), cf(0, 0.05, -0.56), MARROM_ESCURO), -- peitilho
			peca("Head", v3(0.12, 2, 2), cf(0, 0.5, 0), PALHA, "cilindro"), -- aba de palha
			peca("Head", v3(0.7, 1.1, 1.1), cf(0, 0.85, 0), PALHA, "cilindro"), -- copa de palha
			peca("Head", v3(0.14, 1.12, 1.12), cf(0, 0.6, 0), VINHO, "cilindro"), -- fita
		},
	},
	padeiro = {
		camisa = BRANCO_SUJO,
		calca = CINZA_ESCURO,
		pecas = {
			peca("UpperTorso", v3(1.6, 1.4, 0.1), cf(0, -0.3, -0.56), BRANCO), -- avental
			peca("Head", v3(0.12, 1.2, 1.2), cf(0, 0.55, 0), BRANCO, "cilindro"), -- base do toque
			peca("Head", v3(0.55, 1.1, 1.1), cf(0, 0.9, 0), BRANCO, "cilindro"), -- toque blanche
		},
	},
	milho = {
		camisa = VERDE,
		calca = VERDE,
		pecas = {
			peca("UpperTorso", v3(1.2, 0.9, 0.12), cf(0, 0.05, -0.56), VERDE_FUNDO), -- peitilho do macacão
			peca("Head", v3(1.2, 0.5, 1.2), cf(0, 0.7, 0), AMARELO), -- copa do boné
			peca("Head", v3(1.4, 0.08, 0.6), cf(0, 0.45, -0.7), AMARELO), -- aba
		},
	},
	vaqueiro = {
		camisa = CAMISA_CAMPO,
		calca = JEANS,
		pecas = {
			peca("UpperTorso", v3(0.9, 0.4, 0.3), cf(0, 0.55, -0.5), VERMELHO), -- lenço
			peca("Head", v3(0.12, 2.2, 2.2), cf(0, 0.5, 0), MARROM_ESCURO, "cilindro"), -- aba do chapéu
			peca("Head", v3(0.7, 1.1, 1.1), cf(0, 0.9, 0), MARROM_ESCURO, "cilindro"), -- copa
			peca("Head", v3(0.15, 1.12, 1.12), cf(0, 0.6, 0), QUASE_PRETO, "cilindro"), -- fita
			peca("LeftFoot", v3(1.1, 0.6, 1.2), cf(0, 0.05, -0.05), QUASE_PRETO, "bota"),
			peca("RightFoot", v3(1.1, 0.6, 1.2), cf(0, 0.05, -0.05), QUASE_PRETO, "bota"),
		},
	},
	chapeiro = {
		camisa = CAMISA_ESCURA,
		calca = QUASE_PRETO,
		pecas = {
			peca("UpperTorso", v3(1.6, 1.3, 0.1), cf(0, -0.25, -0.56), QUASE_PRETO), -- avental
			peca("Head", v3(1.25, 0.28, 1.25), cf(0, 0.3, 0), VERMELHO), -- bandana
			peca("UpperTorso", v3(0.16, 0.16, 0.16), cf(0.4, 0.3, -0.58), BRANCO, "bola"), -- botões
			peca("UpperTorso", v3(0.16, 0.16, 0.16), cf(0.4, -0.1, -0.58), BRANCO, "bola"),
		},
	},
	montador = {
		camisa = CINZA,
		calca = JEANS,
		pecas = {
			peca("UpperTorso", v3(1.6, 1.3, 0.1), cf(0, -0.25, -0.56), LARANJA), -- avental
			peca("Head", v3(1.2, 0.5, 1.2), cf(0, 0.7, 0), LARANJA), -- copa do boné
			peca("Head", v3(1.4, 0.08, 0.6), cf(0, 0.45, -0.7), LARANJA), -- aba
		},
	},
}

local base: Model? = nil
local moldes: { [string]: Model } = {}

-- uma peça presa a uma parte do corpo (Weld), sem massa e sem colisão
local function prender(modelo: Model, pai: BasePart, tamanho: Vector3, posicao: CFrame, cor: Color3, forma: string)
	local deslocamento = posicao
	if forma == "cilindro" or forma == "palha" then
		deslocamento = posicao * CFrame.Angles(0, 0, math.rad(90))
	end
	local p = Instance.new("Part")
	p.Name = "Roupa"
	p.Size = tamanho
	if forma == "bola" then
		p.Shape = Enum.PartType.Ball
	elseif forma == "cilindro" or forma == "palha" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Color = cor
	p.Material = if forma == "palha" then Enum.Material.Grass elseif forma == "bota" or forma == "cilindro" then Enum.Material.SmoothPlastic else Enum.Material.Fabric
	p.Massless = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = pai.CFrame * deslocamento
	p.Parent = modelo

	local solda = Instance.new("Weld")
	solda.Part0 = pai
	solda.Part1 = p
	solda.C0 = deslocamento
	solda.C1 = CFrame.new()
	solda.Parent = p
end

-- o boneco base (R15 sem roupa), feito uma vez e clonado para cada papel
local function moldeBase(): Model
	if not base then
		base = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end
	return base
end

-- como o Figurantes.limpar: só a raiz ancorada, sem scripts, sem colisão, sem nome na tela
local function limpar(modelo: Model)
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
	modelo:SetAttribute("AnimAndar", ANIM_ANDAR)
	modelo:SetAttribute("AnimParado", ANIM_PARADO)

	-- os pés no chão: o pivô fica na sola, e a raiz sobe a altura do quadril mais meia raiz
	local raiz = modelo:FindFirstChild("HumanoidRootPart")
	if raiz and raiz:IsA("BasePart") then
		local humanoide = modelo:FindFirstChildOfClass("Humanoid")
		local alturaRaiz = (if humanoide then humanoide.HipHeight else 2) + raiz.Size.Y / 2
		raiz.PivotOffset = CFrame.new(0, -alturaRaiz, 0)
		modelo.PrimaryPart = raiz
	end
end

local function montar(papel: string): Model
	local definicao = PAPEIS[papel]
	local modelo = moldeBase():Clone()
	modelo.Name = "Funcionario"

	-- cores do corpo: camisa e calça; a cabeça leva um tom de pele
	local cores = modelo:FindFirstChildOfClass("BodyColors")
	if not cores then
		cores = Instance.new("BodyColors")
		cores.Parent = modelo
	end
	cores.TorsoColor3 = definicao.camisa
	cores.LeftArmColor3 = definicao.camisa
	cores.RightArmColor3 = definicao.camisa
	cores.LeftLegColor3 = definicao.calca
	cores.RightLegColor3 = definicao.calca
	cores.HeadColor3 = PELE

	for _, e in definicao.pecas do
		local pai = modelo:FindFirstChild(e.onde)
		if pai and pai:IsA("BasePart") then
			prender(modelo, pai, e.tamanho, e.cf, e.cor, e.forma)
		end
	end

	limpar(modelo)
	modelo:SetAttribute("Papel", papel)
	return modelo
end

-- Devolve um boneco novo do papel pedido. A primeira vez monta o molde (pode demorar).
function Uniformes.criar(papel: string): Model
	assert(PAPEIS[papel], "papel de uniforme desconhecido: " .. tostring(papel))
	local molde = moldes[papel]
	if not molde then
		molde = montar(papel)
		moldes[papel] = molde
	end
	return molde:Clone()
end

return Uniformes
