-- Vovô: o antigo dono da hamburgueria, o senhor da cena de abertura (boneco R15, só visual).
-- `Vovo.criar()` devolve um boneco novo, sem nome na tela, com só a raiz ancorada (as juntas
-- ficam soltas para a animação) e os pés no chão quando se faz `modelo:PivotTo(CFrame no chão)`.
-- Roupa e acessórios são peças soldadas (Weld), sem massa e sem colisão. A frente é a LookVector (-Z).
-- A mão direita segura um prato com um hambúrguer; a esquerda fica livre: é ela que acena.
-- O hambúrguer vem de partida/Modelos.luau; sem ele, usa um bloco de reserva.

local Players = game:GetService("Players")

local Modelos = require(script.Parent.Modelos)

local Vovo = {}

local ANIM_ANDAR = "rbxassetid://507777826"
local ANIM_PARADO = "rbxassetid://507766388"

local BRANCO = Color3.fromRGB(255, 255, 255)
local BRANCO_SUJO = Color3.fromRGB(240, 238, 232)
local CREME = Color3.fromRGB(255, 246, 229)
local PLACKET = Color3.fromRGB(236, 228, 212)
local PELE = Color3.fromRGB(234, 184, 146)
local PELE_ESCURA = Color3.fromRGB(210, 156, 122)
local BOCHECHA = Color3.fromRGB(240, 150, 140)
local NARIZ = Color3.fromRGB(226, 160, 128)
local VERDE_AZUL = Color3.fromRGB(31, 138, 132)
local VERDE_ESCURO = Color3.fromRGB(22, 98, 94)
local VINHO = Color3.fromRGB(186, 74, 60)
local CINZA_ESCURO = Color3.fromRGB(70, 70, 78)
local QUASE_PRETO = Color3.fromRGB(48, 44, 42)
local MARROM_ESCURO = Color3.fromRGB(104, 70, 46)
local SAPATO = Color3.fromRGB(120, 76, 44)
local VIDRO = Color3.fromRGB(210, 230, 238)
local PAO = Color3.fromRGB(222, 170, 100)
local LATAO = Color3.fromRGB(201, 162, 90)

local RAD90 = math.rad(90)
local v3 = Vector3.new
local cf = CFrame.new
local angulo = CFrame.Angles

-- uma peça do boneco: onde é presa (nome da parte do corpo), forma, tamanho, posição (na parte), cor
-- forma: "bloco", "bola", "disco" (cilindro deitado: tamanho = espessura, diâmetro, diâmetro)
-- ou "cilindro_z" (cilindro de frente, como uma lente: tamanho = espessura, diâmetro, diâmetro)
local function peca(onde: string, forma: string, tamanho: Vector3, posicao: CFrame, cor: Color3, material: Enum.Material?)
	return { onde = onde, forma = forma, tamanho = tamanho, cf = posicao, cor = cor, material = material }
end

local function bloco(onde: string, tamanho: Vector3, posicao: CFrame, cor: Color3, material: Enum.Material?)
	return peca(onde, "bloco", tamanho, posicao, cor, material)
end

local function bola(onde: string, diametro: number, posicao: CFrame, cor: Color3, material: Enum.Material?)
	return peca(onde, "bola", v3(diametro, diametro, diametro), posicao, cor, material)
end

local function disco(onde: string, espessura: number, diametro: number, posicao: CFrame, cor: Color3, material: Enum.Material?)
	return peca(onde, "disco", v3(espessura, diametro, diametro), posicao, cor, material)
end

local function frente(onde: string, espessura: number, diametro: number, posicao: CFrame, cor: Color3, material: Enum.Material?)
	return peca(onde, "cilindro_z", v3(espessura, diametro, diametro), posicao, cor, material)
end

local PECAS: { any } = {
	-- cabelo branco e volumoso: laterais, têmporas, nuca e um pouco por baixo do chapéu
	bola("Head", 0.5, cf(-0.5, -0.05, 0.1), BRANCO_SUJO),
	bola("Head", 0.5, cf(0.5, -0.05, 0.1), BRANCO_SUJO),
	bola("Head", 0.42, cf(-0.45, -0.32, 0.25), BRANCO_SUJO),
	bola("Head", 0.42, cf(0.45, -0.32, 0.25), BRANCO_SUJO),
	bola("Head", 0.55, cf(0, -0.2, 0.5), BRANCO_SUJO),
	bola("Head", 0.4, cf(-0.6, 0.1, -0.15), BRANCO_SUJO),
	bola("Head", 0.4, cf(0.6, 0.1, -0.15), BRANCO_SUJO),
	bola("Head", 0.36, cf(-0.4, 0.38, 0.1), BRANCO_SUJO),
	bola("Head", 0.36, cf(0.4, 0.38, 0.1), BRANCO_SUJO),
	bola("Head", 0.5, cf(0, 0.1, 0.45), BRANCO_SUJO),

	-- sobrancelhas grossas: a principal e um tufo que sobe para fora
	bloco("Head", v3(0.3, 0.08, 0.08), cf(-0.22, 0.25, -0.6) * angulo(0, 0, math.rad(-12)), BRANCO),
	bloco("Head", v3(0.3, 0.08, 0.08), cf(0.22, 0.25, -0.6) * angulo(0, 0, math.rad(12)), BRANCO),
	bloco("Head", v3(0.14, 0.1, 0.1), cf(-0.4, 0.3, -0.6) * angulo(0, 0, math.rad(-30)), BRANCO),
	bloco("Head", v3(0.14, 0.1, 0.1), cf(0.4, 0.3, -0.6) * angulo(0, 0, math.rad(30)), BRANCO),

	-- óculos redondos: aro escuro e lente clara por cima
	frente("Head", 0.05, 0.42, cf(-0.22, 0, -0.6), QUASE_PRETO),
	frente("Head", 0.05, 0.42, cf(0.22, 0, -0.6), QUASE_PRETO),
	frente("Head", 0.03, 0.34, cf(-0.22, 0, -0.635), VIDRO, Enum.Material.Glass),
	frente("Head", 0.03, 0.34, cf(0.22, 0, -0.635), VIDRO, Enum.Material.Glass),
	bloco("Head", v3(0.14, 0.05, 0.05), cf(0, 0.03, -0.62), QUASE_PRETO),

	-- rugas: pés de galinha nos cantos dos olhos e duas linhas na testa
	bloco("Head", v3(0.14, 0.03, 0.03), cf(-0.5, 0.08, -0.56) * angulo(0, 0, math.rad(15)), PELE_ESCURA),
	bloco("Head", v3(0.14, 0.03, 0.03), cf(0.5, 0.08, -0.56) * angulo(0, 0, math.rad(-15)), PELE_ESCURA),
	bloco("Head", v3(0.14, 0.03, 0.03), cf(-0.5, -0.08, -0.56) * angulo(0, 0, math.rad(-15)), PELE_ESCURA),
	bloco("Head", v3(0.14, 0.03, 0.03), cf(0.5, -0.08, -0.56) * angulo(0, 0, math.rad(15)), PELE_ESCURA),
	bloco("Head", v3(0.46, 0.03, 0.03), cf(0, 0.44, -0.52), PELE_ESCURA),
	bloco("Head", v3(0.34, 0.03, 0.03), cf(0, 0.37, -0.52), PELE_ESCURA),

	-- bochechas rosadas e nariz entre as lentes
	bola("Head", 0.26, cf(-0.46, -0.12, -0.4), BOCHECHA),
	bola("Head", 0.26, cf(0.46, -0.12, -0.4), BOCHECHA),
	bola("Head", 0.18, cf(0, -0.04, -0.6), NARIZ),

	-- bigode branco cheio, com as pontas para cima
	bloco("Head", v3(0.6, 0.18, 0.14), cf(0, -0.2, -0.6), BRANCO),
	bloco("Head", v3(0.5, 0.1, 0.14), cf(0, -0.32, -0.6), BRANCO),
	bola("Head", 0.22, cf(-0.32, -0.22, -0.58), BRANCO),
	bola("Head", 0.22, cf(0.32, -0.22, -0.58), BRANCO),
	bloco("Head", v3(0.26, 0.08, 0.1), cf(-0.52, -0.16, -0.6) * angulo(0, 0, math.rad(-25)), BRANCO),
	bloco("Head", v3(0.26, 0.08, 0.1), cf(0.52, -0.16, -0.6) * angulo(0, 0, math.rad(25)), BRANCO),
	bola("Head", 0.14, cf(-0.64, -0.1, -0.58), BRANCO),
	bola("Head", 0.14, cf(0.64, -0.1, -0.58), BRANCO),

	-- chapéu de chapeiro (toque): faixa verde-azulada com medalha, base branca e copa de bolinhas
	disco("Head", 0.1, 0.8, cf(0, 0.6, 0), VERDE_AZUL),
	frente("Head", 0.06, 0.16, cf(0, 0.6, -0.41), LATAO, Enum.Material.Metal),
	disco("Head", 0.12, 0.78, cf(0, 0.7, 0), BRANCO_SUJO),
	bola("Head", 0.52, cf(0.2, 0.95, 0), BRANCO_SUJO),
	bola("Head", 0.52, cf(0.1, 0.95, 0.173), BRANCO_SUJO),
	bola("Head", 0.52, cf(-0.1, 0.95, 0.173), BRANCO_SUJO),
	bola("Head", 0.52, cf(-0.2, 0.95, 0), BRANCO_SUJO),
	bola("Head", 0.52, cf(-0.1, 0.95, -0.173), BRANCO_SUJO),
	bola("Head", 0.52, cf(0.1, 0.95, -0.173), BRANCO_SUJO),
	bola("Head", 0.48, cf(0, 1.02, 0), BRANCO_SUJO),

	-- avental verde-azulado com barra, bolso com aba, costuras e alças
	bloco("UpperTorso", v3(1.5, 0.9, 0.06), cf(0, -0.35, -0.53), VERDE_AZUL, Enum.Material.Fabric),
	bloco("UpperTorso", v3(1.54, 0.1, 0.08), cf(0, -0.8, -0.53), VERDE_ESCURO, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.42, 0.3, 0.05), cf(0.32, -0.45, -0.57), VERDE_ESCURO, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.46, 0.07, 0.06), cf(0.32, -0.29, -0.58), VERDE_AZUL, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.03, 0.9, 0.02), cf(-0.66, -0.35, -0.565), CREME, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.03, 0.9, 0.02), cf(0.66, -0.35, -0.565), CREME, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.14, 0.56, 0.05), cf(-0.45, 0.38, -0.52), VERDE_AZUL, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.14, 0.56, 0.05), cf(0.45, 0.38, -0.52), VERDE_AZUL, Enum.Material.Fabric),

	-- camisa creme: colarinho, pala com três botões
	bloco("UpperTorso", v3(0.3, 0.1, 0.05), cf(-0.34, 0.56, -0.5) * angulo(0, 0, math.rad(-20)), BRANCO),
	bloco("UpperTorso", v3(0.3, 0.1, 0.05), cf(0.34, 0.56, -0.5) * angulo(0, 0, math.rad(20)), BRANCO),
	bloco("UpperTorso", v3(0.12, 0.36, 0.03), cf(0, 0.28, -0.51), PLACKET, Enum.Material.Fabric),
	bola("UpperTorso", 0.08, cf(0, 0.38, -0.54), BRANCO),
	bola("UpperTorso", 0.08, cf(0, 0.26, -0.54), BRANCO),
	bola("UpperTorso", 0.08, cf(0, 0.14, -0.54), BRANCO),

	-- pano de prato no ombro direito, com listras vinho
	bloco("UpperTorso", v3(0.34, 0.76, 0.04), cf(0.58, 0.12, -0.58), BRANCO_SUJO, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.36, 0.06, 0.02), cf(0.58, 0.3, -0.61), VINHO, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.36, 0.06, 0.02), cf(0.58, -0.02, -0.61), VINHO, Enum.Material.Fabric),

	-- gravatinha borboleta vinho
	bloco("UpperTorso", v3(0.26, 0.2, 0.06), cf(-0.14, 0.6, -0.56) * angulo(0, 0, math.rad(-20)), VINHO, Enum.Material.Fabric),
	bloco("UpperTorso", v3(0.26, 0.2, 0.06), cf(0.14, 0.6, -0.56) * angulo(0, 0, math.rad(20)), VINHO, Enum.Material.Fabric),
	bola("UpperTorso", 0.12, cf(0, 0.6, -0.6), VINHO, Enum.Material.Fabric),

	-- calça escura com cinto e fivela (a cor da perna vem do BodyColors)
	bloco("LowerTorso", v3(2.02, 0.44, 1.03), cf(0, 0, 0), CINZA_ESCURO, Enum.Material.Fabric),
	bloco("LowerTorso", v3(2.06, 0.08, 1.07), cf(0, 0.18, 0), MARROM_ESCURO),
	bloco("LowerTorso", v3(0.2, 0.14, 0.04), cf(0, 0.18, -0.53), LATAO, Enum.Material.Metal),

	-- sapatos marrons com sola escura e cadarço
	bloco("LeftFoot", v3(1.04, 0.44, 1.16), cf(0, 0.07, -0.05), SAPATO),
	bloco("LeftFoot", v3(1.08, 0.12, 1.2), cf(0, -0.19, -0.05), QUASE_PRETO),
	bloco("LeftFoot", v3(0.4, 0.04, 0.05), cf(0, 0.27, -0.62), BRANCO),
	bloco("LeftFoot", v3(0.4, 0.04, 0.05), cf(0, 0.19, -0.63), BRANCO),
	bloco("RightFoot", v3(1.04, 0.44, 1.16), cf(0, 0.07, -0.05), SAPATO),
	bloco("RightFoot", v3(1.08, 0.12, 1.2), cf(0, -0.19, -0.05), QUASE_PRETO),
	bloco("RightFoot", v3(0.4, 0.04, 0.05), cf(0, 0.27, -0.62), BRANCO),
	bloco("RightFoot", v3(0.4, 0.04, 0.05), cf(0, 0.19, -0.63), BRANCO),

	-- mangas de camisa creme até o cotovelo (o resto do braço e a mão são de pele)
	bloco("LeftUpperArm", v3(1.06, 0.8, 1.06), cf(0, 0.22, 0), CREME, Enum.Material.Fabric),
	bloco("RightUpperArm", v3(1.06, 0.8, 1.06), cf(0, 0.22, 0), CREME, Enum.Material.Fabric),

	-- relógio de pulso no braço que acena: pulseira, aro de metal e mostrador
	bloco("LeftLowerArm", v3(1.02, 0.28, 1.02), cf(0, -0.3, 0), MARROM_ESCURO),
	frente("LeftLowerArm", 0.06, 0.46, cf(0, -0.3, -0.52), LATAO, Enum.Material.Metal),
	frente("LeftLowerArm", 0.05, 0.36, cf(0, -0.3, -0.56), BRANCO),
}

local base: Model? = nil
local molde: Model? = nil

-- uma peça presa a uma parte do corpo (Weld), sem massa e sem colisão
local function prender(modelo: Model, pai: BasePart, e: any)
	local deslocamento: CFrame = e.cf
	if e.forma == "disco" then
		deslocamento = e.cf * CFrame.Angles(0, 0, RAD90)
	elseif e.forma == "cilindro_z" then
		deslocamento = e.cf * CFrame.Angles(0, RAD90, 0)
	end
	local p = Instance.new("Part")
	p.Name = "Roupa"
	p.Size = e.tamanho
	if e.forma == "bola" then
		p.Shape = Enum.PartType.Ball
	elseif e.forma == "disco" or e.forma == "cilindro_z" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Color = e.cor
	p.Material = e.material or Enum.Material.SmoothPlastic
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

-- o boneco base (R15 sem roupa), feito uma vez e clonado
local function moldeBase(): Model
	if not base then
		base = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end
	return base
end

-- prato com hambúrguer, soldado à mão direita (na frente do quadril, palma para cima)
local function bandeja(modelo: Model, mao: BasePart)
	-- prato branco com aro creme
	prender(modelo, mao, { forma = "disco", tamanho = v3(0.08, 1.5, 1.5), cf = cf(0, -0.25, -0.3), cor = BRANCO })
	prender(modelo, mao, { forma = "disco", tamanho = v3(0.04, 1.14, 1.14), cf = cf(0, -0.21, -0.3), cor = CREME })

	local hamburguer = Modelos.criar("Hamburguer", 1.0)
	if hamburguer then
		hamburguer.Parent = modelo
		hamburguer:PivotTo(mao.CFrame * cf(0, 0.2, -0.3))
		-- cada pedaço do hambúrguer é soldado à mão, na posição em que está
		for _, item in hamburguer:GetDescendants() do
			if item:IsA("BasePart") then
				item.Anchored = false
				local solda = Instance.new("Weld")
				solda.Part0 = mao
				solda.Part1 = item
				solda.C0 = mao.CFrame:ToObjectSpace(item.CFrame)
				solda.C1 = CFrame.new()
				solda.Parent = item
			end
		end
	else
		-- reserva: se o molde do hambúrguer não existir, um bloco no lugar
		prender(modelo, mao, { forma = "disco", tamanho = v3(0.5, 1, 1), cf = cf(0, 0.2, -0.3), cor = PAO })
	end
end

-- como o Uniformes.limpar: só a raiz ancorada, sem scripts, sem colisão, sem nome na tela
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
			if not item:FindFirstChildOfClass("Animator") then
				Instance.new("Animator", item)
			end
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

local function montar(): Model
	local modelo = moldeBase():Clone()
	modelo.Name = "Vovo"

	-- cores do corpo: camisa creme, calça escura, braços e cabeça de pele
	local cores = modelo:FindFirstChildOfClass("BodyColors")
	if not cores then
		cores = Instance.new("BodyColors")
		cores.Parent = modelo
	end
	cores.TorsoColor3 = CREME
	cores.LeftArmColor3 = PELE
	cores.RightArmColor3 = PELE
	cores.LeftLegColor3 = CINZA_ESCURO
	cores.RightLegColor3 = CINZA_ESCURO
	cores.HeadColor3 = PELE

	for _, e in PECAS do
		local pai = modelo:FindFirstChild(e.onde)
		if pai and pai:IsA("BasePart") then
			prender(modelo, pai, e)
		end
	end

	local mao = modelo:FindFirstChild("RightHand")
	if mao and mao:IsA("BasePart") then
		bandeja(modelo, mao)
	end

	limpar(modelo)
	return modelo
end

-- Devolve um boneco novo do vovô. A primeira vez monta o molde (pode demorar).
function Vovo.criar(): Model
	local pronto = molde
	if not pronto then
		pronto = montar()
		molde = pronto
	end
	return pronto:Clone()
end

return Vovo
