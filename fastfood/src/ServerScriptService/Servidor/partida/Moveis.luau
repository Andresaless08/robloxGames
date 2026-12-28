-- Móveis da cozinha: balcão, mesa de montagem, armário de pães e câmara fria.
-- Os blocos do mapa ficam invisíveis (botão, placa e colisão); o armário e a câmara
-- mostram o estoque de verdade. Só visual.

local CollectionService = game:GetService("CollectionService")

local Config = require(game:GetService("ReplicatedStorage").Compartilhado.Config)
local Modelos = require(script.Parent.Modelos)
local Pecas = require(script.Parent.Pecas)

local Moveis = {}

local peca, deitado, empe, escrever = Pecas.bloco, Pecas.deitado, Pecas.empe, Pecas.escrever
local rgb, v3 = Color3.fromRGB, Vector3.new

local TEAL = rgb(31, 138, 132)
local TEAL_ESCURO = rgb(22, 98, 94)
local CREME = rgb(255, 246, 229)
local LARANJA = rgb(244, 166, 58)
local MADEIRA = rgb(176, 126, 78)
local MADEIRA_CLARA = rgb(202, 156, 104)
local MADEIRA_ESCURA = rgb(112, 78, 50)
local PEDRA = rgb(233, 229, 221)
local INOX = rgb(198, 204, 210)
local INOX_ESCURO = rgb(128, 134, 142)
local ESCURO = rgb(48, 44, 42)
local VINHO = rgb(186, 74, 60)

local METAL = Enum.Material.Metal
local TABUA = Enum.Material.WoodPlanks
local MADEIRA_LISA = Enum.Material.Wood

local MAXIMO_DE_PAES = 36
local MAXIMO_DE_CAIXAS = 24

local pasta: Folder
local paes: { Model | BasePart } = {}
local lugaresDosPaes: { CFrame } = {}
local caixas: { Model } = {}
local lugaresDasCaixas: { CFrame } = {}
local paesNaMesa: { Model } = {}
local carnesNaMesa: { Model } = {}
local lugaresDePaoNaMesa: { CFrame } = {}
local lugaresDeCarneNaMesa: { CFrame } = {}
local letreiroDosPaes: TextLabel
local letreiroDaCarne: TextLabel

local function base(parte: BasePart): CFrame
	return parte.CFrame * CFrame.new(0, -parte.Size.Y / 2, 0)
end

local function esconder(parte: BasePart)
	parte.Transparency = 1
	for _, filho in parte:GetChildren() do
		if filho:IsA("SurfaceGui") then
			filho:Destroy()
		end
	end
end

local function modeloEm(nome: string, largura: number, cf: CFrame): Model?
	local copia = Modelos.criar(nome, largura)
	if copia then
		copia:PivotTo(cf)
		copia.Parent = pasta
	end
	return copia
end

------------------------------------------------------------------ Balcão

local function balcao(parte: BasePart)
	esconder(parte)
	local chao = base(parte)
	local largura, altura, fundo = parte.Size.X, parte.Size.Y, parte.Size.Z
	local frente = fundo / 2 -- o salão fica para +Z
	local corpo = altura - 0.85 -- do rodapé até o tampo

	-- rodapé recuado e corpo de madeira escura
	peca(pasta, v3(largura - 0.8, 0.45, fundo - 0.8), chao * CFrame.new(0, 0.22, -0.1), ESCURO)
	peca(pasta, v3(largura, corpo, fundo - 0.3), chao * CFrame.new(0, 0.45 + corpo / 2, -0.15), MADEIRA_ESCURA, MADEIRA_LISA)

	-- almofadas emolduradas na frente
	local quantas = 7
	local passo = (largura - 0.8) / quantas
	for i = 0, quantas - 1 do
		local x = -(largura - 0.8) / 2 + passo * (i + 0.5)
		local meio = chao * CFrame.new(x, 0.45 + corpo / 2, frente - 0.26)
		peca(pasta, v3(passo - 0.45, corpo - 0.55, 0.12), meio, MADEIRA, TABUA)
		for _, lado in { -1, 1 } do
			peca(pasta, v3(passo - 0.45, 0.14, 0.2), meio * CFrame.new(0, lado * (corpo - 0.55) / 2, 0.02), MADEIRA_CLARA, MADEIRA_LISA)
			peca(pasta, v3(0.14, corpo - 0.41, 0.2), meio * CFrame.new(lado * (passo - 0.45) / 2, 0, 0.02), MADEIRA_CLARA, MADEIRA_LISA)
		end
	end

	-- pilastras das pontas
	for _, lado in { -1, 1 } do
		peca(pasta, v3(0.6, altura - 0.35, fundo - 0.05), chao * CFrame.new(lado * (largura / 2 - 0.3), (altura - 0.35) / 2, 0), TEAL)
		peca(pasta, v3(0.74, 0.3, fundo + 0.09), chao * CFrame.new(lado * (largura / 2 - 0.3), 0.15, 0), TEAL_ESCURO)
	end

	-- tampo de pedra com a borda avançada: a superfície fica na altura do bloco
	peca(pasta, v3(largura + 0.4, 0.28, fundo + 0.7), chao * CFrame.new(0, altura - 0.14, 0.2), PEDRA, Enum.Material.Marble)
	peca(pasta, v3(largura + 0.2, 0.14, fundo + 0.5), chao * CFrame.new(0, altura - 0.34, 0.15), ESCURO)

	-- fita de luz quente debaixo da borda
	local fita = peca(pasta, v3(largura - 1.4, 0.07, 0.1), chao * CFrame.new(0, altura - 0.46, frente + 0.12), rgb(255, 214, 150), Enum.Material.Neon)
	for _, x in { -0.3, 0.3 } do
		local lampada = peca(pasta, v3(0.2, 0.07, 0.1), fita.CFrame * CFrame.new(x * largura, -0.05, 0.1), rgb(255, 214, 150))
		lampada.Transparency = 1
		local luz = Instance.new("PointLight")
		luz.Color = rgb(255, 200, 130)
		luz.Range = 7
		luz.Brightness = 0.6
		luz.Parent = lampada
	end

	-- apoio de pés de latão, com os suportes
	local LATAO = rgb(201, 162, 90)
	deitado(pasta, 0.24, largura - 0.8, chao * CFrame.new(0, 0.6, frente + 0.32), LATAO, METAL)
	for x = -largura / 2 + 1.2, largura / 2 - 1, 4.2 do
		peca(pasta, v3(0.16, 0.16, 0.6), chao * CFrame.new(x, 0.6, frente + 0.02), LATAO, METAL)
	end

	-- placa com o nome da casa
	peca(pasta, v3(9.4, 1.35, 0.12), chao * CFrame.new(-4, 1.85, frente - 0.07), LATAO, METAL)
	local placa = peca(pasta, v3(9, 1.05, 0.12), chao * CFrame.new(-4, 1.85, frente - 0.02), ESCURO)
	local tela = Instance.new("SurfaceGui")
	tela.Face = Enum.NormalId.Back
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 60
	local logo = Instance.new("ImageLabel")
	logo.BackgroundTransparency = 1
	logo.Position = UDim2.fromScale(0.02, 0.04)
	logo.Size = UDim2.fromScale(0.96, 0.92)
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Image = Config.Logo.faixa
	logo.Parent = tela
	tela.Parent = placa

	local tampo = chao * CFrame.new(0, altura, 0)

	-- vitrine de pães
	local vitrine = tampo * CFrame.new(-6.4, 0, -0.1)
	peca(pasta, v3(3.8, 0.18, 2.3), vitrine * CFrame.new(0, 0.09, 0), ESCURO)
	for _, x in { -1.85, 1.85 } do
		for _, z in { -1.1, 1.1 } do
			peca(pasta, v3(0.1, 2.1, 0.1), vitrine * CFrame.new(x, 1.14, z), INOX, METAL)
		end
	end
	peca(pasta, v3(3.8, 0.12, 2.3), vitrine * CFrame.new(0, 2.24, 0), INOX, METAL)
	local vidro = peca(pasta, v3(3.7, 2, 2.2), vitrine * CFrame.new(0, 1.16, 0), rgb(200, 232, 245))
	vidro.Transparency = 0.86
	peca(pasta, v3(3.6, 0.08, 2.1), vitrine * CFrame.new(0, 1.15, 0), INOX, METAL)
	for _, andar in { 0.56, 1.57 } do
		for _, x in { -1.15, 0, 1.15 } do
			modeloEm("Pao", 0.95, vitrine * CFrame.new(x, andar, 0))
		end
	end

	-- pilha de bandejas
	for i = 0, 3 do
		peca(pasta, v3(2.1, 0.12, 1.5), tampo * CFrame.new(-3.1, 0.07 + i * 0.15, 0) * CFrame.Angles(0, math.rad(i * 3 - 4), 0), if i % 2 == 0 then VINHO else LARANJA)
	end

	-- caixa: gaveta, tela virada para o atendente e maquininha virada para o cliente
	local caixa = tampo * CFrame.new(-0.6, 0, -0.25)
	peca(pasta, v3(1.9, 0.4, 1.5), caixa * CFrame.new(0, 0.2, 0), ESCURO)
	peca(pasta, v3(0.5, 0.1, 0.08), caixa * CFrame.new(0, 0.22, 0.78), INOX, METAL)
	peca(pasta, v3(0.2, 0.55, 0.2), caixa * CFrame.new(0, 0.65, -0.1), INOX_ESCURO, METAL)
	local monitor = caixa * CFrame.new(0, 1.25, -0.1) * CFrame.Angles(math.rad(10), 0, 0)
	peca(pasta, v3(1.6, 1, 0.16), monitor, ESCURO)
	local visor = peca(pasta, v3(1.42, 0.82, 0.04), monitor * CFrame.new(0, 0, -0.09), rgb(24, 40, 40))
	escrever(visor, Enum.NormalId.Front, "PEDIDOS", rgb(120, 230, 180))
	local maquina = caixa * CFrame.new(1.45, 0.32, 0.75) * CFrame.Angles(math.rad(-25), 0, 0)
	peca(pasta, v3(0.55, 0.2, 0.85), maquina, ESCURO)
	peca(pasta, v3(0.42, 0.04, 0.32), maquina * CFrame.new(0, 0.11, -0.2), rgb(150, 220, 200))

	-- campainha
	empe(pasta, 0.7, 0.14, tampo * CFrame.new(1.7, 0.07, 0.45), ESCURO)
	local sino = peca(pasta, v3(0.55, 0.55, 0.55), tampo * CFrame.new(1.7, 0.18, 0.45), LATAO, METAL)
	sino.Shape = Enum.PartType.Ball
	empe(pasta, 0.14, 0.16, tampo * CFrame.new(1.7, 0.52, 0.45), INOX, METAL)

	-- canudos (guardanapo e molhos saíram: ficavam em cima do caixa)
	empe(pasta, 0.6, 0.9, tampo * CFrame.new(1.5, 0.45, -0.7), INOX, METAL)
	for i = 1, 5 do
		peca(pasta, v3(0.07, 0.9, 0.07), tampo * CFrame.new(1.5 + math.cos(i * 1.3) * 0.16, 1.15, -0.7 + math.sin(i * 1.3) * 0.16) * CFrame.Angles(math.sin(i) * 0.2, 0, math.cos(i) * 0.2), if i % 2 == 0 then VINHO else CREME)
	end

	-- forro onde os lanches prontos ficam
	peca(pasta, v3(5.6, 0.08, 2), tampo * CFrame.new(5.4, 0.01, 0), INOX, METAL)
end

------------------------------------------------------------------ Mesa de montagem

local function montagem(parte: BasePart)
	esconder(parte)
	local chao = base(parte)
	local largura, altura, fundo = parte.Size.X, parte.Size.Y, parte.Size.Z

	for _, x in { -largura / 2 + 0.3, 0, largura / 2 - 0.3 } do
		for _, z in { -fundo / 2 + 0.3, fundo / 2 - 0.3 } do
			peca(pasta, v3(0.28, altura - 0.25, 0.28), chao * CFrame.new(x, (altura - 0.25) / 2, z), INOX_ESCURO, METAL)
			empe(pasta, 0.45, 0.16, chao * CFrame.new(x, 0.08, z), ESCURO)
		end
	end
	peca(pasta, v3(largura + 0.2, 0.26, fundo + 0.2), chao * CFrame.new(0, altura - 0.13, 0), INOX, METAL)
	peca(pasta, v3(largura + 0.24, 0.1, fundo + 0.24), chao * CFrame.new(0, altura - 0.29, 0), INOX_ESCURO, METAL)
	peca(pasta, v3(largura - 0.4, 0.16, fundo - 0.4), chao * CFrame.new(0, 0.9, 0), INOX, METAL)

	-- embaixo: panelas e potes
	for _, x in { -4.3, -2.3 } do
		empe(pasta, 1.5, 0.8, chao * CFrame.new(x, 1.38, 0), INOX_ESCURO, METAL)
		empe(pasta, 1.62, 0.12, chao * CFrame.new(x, 1.84, 0), INOX, METAL)
		empe(pasta, 0.35, 0.2, chao * CFrame.new(x, 1.98, 0), ESCURO)
	end
	for i, cor in { TEAL, CREME, LARANJA } do
		peca(pasta, v3(1.2, 0.9, 1.6), chao * CFrame.new(0.4 + i * 1.45, 1.43, 0), cor)
		peca(pasta, v3(1.3, 0.14, 1.7), chao * CFrame.new(0.4 + i * 1.45, 1.95, 0), ESCURO)
	end

	local tampo = chao * CFrame.new(0, altura, 0)

	-- tábuas: pães de um lado, carnes do outro, o meio para montar
	for _, x in { -3.9, 0, 3.9 } do
		peca(pasta, v3(2.9, 0.18, 2.5), tampo * CFrame.new(x, 0.09, 0), if x == 0 then MADEIRA_CLARA else MADEIRA, MADEIRA_LISA)
	end
	for i = 1, 4 do
		local x = if i % 2 == 1 then -4.6 else -3.2
		local z = if i <= 2 then -0.55 else 0.6
		lugaresDePaoNaMesa[i] = tampo * CFrame.new(x, 0.55, z)
		lugaresDeCarneNaMesa[i] = tampo * CFrame.new(3.9 + (i % 2) * 0.04, 0.27 + (i - 1) * 0.19, 0) * CFrame.Angles(0, i * 0.6, 0)
	end

	-- faca, espátula e bisnagas
	peca(pasta, v3(1.1, 0.05, 0.22), tampo * CFrame.new(0.2, 0.22, -0.6), INOX, METAL)
	peca(pasta, v3(0.55, 0.14, 0.22), tampo * CFrame.new(-0.6, 0.25, -0.6), ESCURO)
	peca(pasta, v3(0.8, 0.06, 0.7), tampo * CFrame.new(0.5, 0.22, 0.55), INOX, METAL)
	peca(pasta, v3(0.9, 0.14, 0.16), tampo * CFrame.new(-0.35, 0.26, 0.55), ESCURO)
	for i, cor in { VINHO, LARANJA } do
		local x = 1.75 + (i - 1) * 0.5
		empe(pasta, 0.42, 0.9, tampo * CFrame.new(x, 0.45, -1.35), cor)
		empe(pasta, 0.16, 0.3, tampo * CFrame.new(x, 1.03, -1.35), CREME)
	end
end

------------------------------------------------------------------ Estante de pães

local function estante(parte: BasePart)
	esconder(parte)
	local chao = base(parte) -- aberta para +X, comprida em Z
	local largura, comprimento = parte.Size.X, parte.Size.Z

	peca(pasta, v3(0.2, 4.4, comprimento), chao * CFrame.new(-largura / 2 + 0.1, 2.2, 0), MADEIRA_ESCURA, TABUA)
	for _, z in { -comprimento / 2 + 0.15, comprimento / 2 - 0.15 } do
		for _, x in { -largura / 2 + 0.3, largura / 2 - 0.2 } do
			peca(pasta, v3(0.35, 4.6, 0.3), chao * CFrame.new(x, 2.3, z), MADEIRA_ESCURA, MADEIRA_LISA)
		end
	end
	for _, topo in { 0.7, 1.95, 3.2 } do
		peca(pasta, v3(largura - 0.3, 0.18, comprimento - 0.2), chao * CFrame.new(0.05, topo - 0.09, 0), MADEIRA, TABUA)
		peca(pasta, v3(0.14, 0.32, comprimento - 0.5), chao * CFrame.new(largura / 2 - 0.2, topo + 0.14, 0), MADEIRA_CLARA, MADEIRA_LISA)
		-- primeiro a fileira da frente, do meio para as pontas
		for _, x in { 0.55, -0.65 } do
			for _, z in { -0.7, 0.7, -2.1, 2.1, -3.5, 3.5 } do
				table.insert(lugaresDosPaes, chao * CFrame.new(x, topo + 0.42, z))
			end
		end
	end
	peca(pasta, v3(largura, 0.2, comprimento + 0.2), chao * CFrame.new(0, 4.5, 0), MADEIRA_ESCURA, TABUA)

	local letreiro = peca(pasta, v3(0.2, 0.95, 5), chao * CFrame.new(largura / 2 - 0.2, 5.1, 0), CREME)
	peca(pasta, v3(0.14, 1.2, 5.3), chao * CFrame.new(largura / 2 - 0.3, 5.1, 0), MADEIRA_ESCURA)
	letreiroDosPaes = escrever(letreiro, Enum.NormalId.Right, "PÃES", MADEIRA_ESCURA)
end

------------------------------------------------------------------ Câmara fria

local function camaraFria(parte: BasePart)
	esconder(parte)
	local chao = base(parte) -- aberta para -X, comprida em Z
	local largura, altura, comprimento = parte.Size.X, parte.Size.Y, parte.Size.Z
	local BRANCO = rgb(232, 240, 245)

	peca(pasta, v3(largura, 0.5, comprimento), chao * CFrame.new(0, 0.25, 0), INOX_ESCURO, METAL)
	peca(pasta, v3(0.3, altura - 0.5, comprimento), chao * CFrame.new(largura / 2 - 0.15, 0.5 + (altura - 0.5) / 2, 0), BRANCO)
	for _, z in { -comprimento / 2 + 0.15, comprimento / 2 - 0.15 } do
		peca(pasta, v3(largura, altura - 0.5, 0.3), chao * CFrame.new(0, 0.5 + (altura - 0.5) / 2, z), BRANCO)
		peca(pasta, v3(0.34, altura - 0.5, 0.45), chao * CFrame.new(-largura / 2 + 0.15, 0.5 + (altura - 0.5) / 2, z), INOX, METAL)
	end
	peca(pasta, v3(largura + 0.2, 0.7, comprimento + 0.2), chao * CFrame.new(0, altura - 0.05, 0), INOX, METAL)

	-- motor em cima
	peca(pasta, v3(3, 0.8, 3.4), chao * CFrame.new(0.8, altura + 0.7, 0), INOX_ESCURO, METAL)
	for i = -2, 2 do
		peca(pasta, v3(0.06, 0.55, 2.8), chao * CFrame.new(-0.73, altura + 0.7, 0) * CFrame.new(0, i * 0.13, 0), ESCURO)
	end

	-- prateleiras e caixas
	for andar, topo in { 0.5, 1.95, 3.4 } do
		if andar > 1 then
			peca(pasta, v3(largura - 0.8, 0.1, comprimento - 0.6), chao * CFrame.new(0.15, topo - 0.05, 0), INOX_ESCURO, METAL)
		end
		for _, x in { -1.3, 1.45 } do -- na frente primeiro
			for _, z in { -0.78, 0.78, -2.34, 2.34 } do
				table.insert(lugaresDasCaixas, chao * CFrame.new(x, topo + 0.55, z))
			end
		end
	end

	-- portas de vidro
	local meio = 0.5 + (altura - 0.9) / 2
	for _, lado in { -1, 1 } do
		local z = lado * (comprimento / 4 - 0.1)
		local vidro = peca(pasta, v3(0.12, altura - 0.9, comprimento / 2 - 0.3), chao * CFrame.new(-largura / 2 + 0.1, meio, z), rgb(190, 228, 245))
		vidro.Transparency = 0.82
		peca(pasta, v3(0.2, 0.16, comprimento / 2 - 0.3), chao * CFrame.new(-largura / 2 + 0.1, 0.58, z), INOX, METAL)
		peca(pasta, v3(0.2, 0.16, comprimento / 2 - 0.3), chao * CFrame.new(-largura / 2 + 0.1, altura - 0.48, z), INOX, METAL)
		peca(pasta, v3(0.2, altura - 0.9, 0.12), chao * CFrame.new(-largura / 2 + 0.1, meio, lado * 0.08), INOX, METAL)
		peca(pasta, v3(0.18, 1.4, 0.14), chao * CFrame.new(-largura / 2 - 0.12, meio, lado * 0.42), ESCURO)
	end

	local lampada = peca(pasta, v3(0.3, 0.12, comprimento - 1), chao * CFrame.new(-1.6, altura - 0.46, 0), rgb(210, 236, 255))
	local luz = Instance.new("PointLight")
	luz.Color = rgb(200, 232, 255)
	luz.Range = 9
	luz.Brightness = 0.7
	luz.Parent = lampada

	local letreiro = peca(pasta, v3(0.12, 0.62, 4.6), chao * CFrame.new(-largura / 2 - 0.16, altura - 0.05, 0), TEAL_ESCURO)
	letreiroDaCarne = escrever(letreiro, Enum.NormalId.Left, "❄ CARNE", CREME)
end

local function novaCaixa(cf: CFrame): Model
	local modelo = Instance.new("Model")
	modelo.Name = "CaixaDeCarne"
	peca(modelo, v3(2.3, 1.1, 1.36), cf, rgb(192, 148, 96))
	peca(modelo, v3(2.34, 0.16, 1.4), cf * CFrame.new(0, 0.5, 0), rgb(160, 118, 74))
	local rotulo = peca(modelo, v3(0.05, 0.62, 1.0), cf * CFrame.new(-1.17, -0.05, 0), CREME)
	peca(modelo, v3(0.06, 0.16, 1.0), cf * CFrame.new(-1.18, 0.16, 0), VINHO)
	escrever(rotulo, Enum.NormalId.Left, "CARNE", ESCURO)
	modelo.Parent = pasta
	return modelo
end

------------------------------------------------------------------ Estoque

-- Deixa na lista exatamente `quantos` enfeites, um em cada lugar, na ordem.
local function acertar(lista: { any }, quantos: number, lugares: { CFrame }, criar: (CFrame) -> any)
	while #lista > quantos do
		lista[#lista]:Destroy()
		table.remove(lista)
	end
	while #lista < quantos do
		local novo = criar(lugares[#lista + 1])
		if not novo then
			return
		end
		table.insert(lista, novo)
	end
end

-- A carne que vai para o pão já está frita.
local function carneFritaEm(largura: number, cf: CFrame): Model?
	local copia = modeloEm("Carne", largura, cf)
	if copia then
		for _, parte in copia:GetDescendants() do
			if parte:IsA("BasePart") then
				parte.Color = parte.Color:Lerp(rgb(104, 58, 34), 0.75)
			end
		end
	end
	return copia
end

function Moveis.mostrar(pao: number, carneFrita: number, carneNaCamara: number, chegando: number)
	acertar(paes, math.clamp(pao, 0, MAXIMO_DE_PAES), lugaresDosPaes, function(cf)
		return modeloEm("Pao", 1.2, cf) or peca(pasta, v3(1.1, 0.8, 1.1), cf, rgb(212, 150, 72))
	end)
	acertar(caixas, math.clamp(carneNaCamara, 0, MAXIMO_DE_CAIXAS), lugaresDasCaixas, novaCaixa)
	acertar(paesNaMesa, math.clamp(pao, 0, #lugaresDePaoNaMesa), lugaresDePaoNaMesa, function(cf)
		return modeloEm("Pao", 1.1, cf)
	end)
	acertar(carnesNaMesa, math.clamp(carneFrita, 0, #lugaresDeCarneNaMesa), lugaresDeCarneNaMesa, function(cf)
		return carneFritaEm(1.3, cf)
	end)
	letreiroDosPaes.Text = `PÃES: {pao}`
	letreiroDaCarne.Text = if chegando > 0
		then `❄ CARNE: {carneNaCamara} (+{chegando})`
		else `❄ CARNE: {carneNaCamara}`
end

-- Esquece o que era de um mapa anterior (no Studio o lobby e a partida usam o mesmo código).
local function comecar(visual: Instance)
	pasta = Instance.new("Folder")
	pasta.Name = "Moveis"
	pasta.Parent = visual
	for _, lista in { paes, caixas, paesNaMesa, carnesNaMesa, lugaresDosPaes, lugaresDasCaixas, lugaresDePaoNaMesa, lugaresDeCarneNaMesa } :: { { any } } do
		table.clear(lista)
	end
end

-- Só a mesa de montagem e a câmara fria, para a cozinha de treino do lobby.
function Moveis.prepararSolto(visual: Instance, mesa: BasePart, camara: BasePart)
	comecar(visual)
	montagem(mesa)
	camaraFria(camara)
end

function Moveis.mostrarSolto(paesDaMesa: number, carnes: number, caixasNaCamara: number)
	acertar(caixas, math.clamp(caixasNaCamara, 0, MAXIMO_DE_CAIXAS), lugaresDasCaixas, novaCaixa)
	acertar(paesNaMesa, math.clamp(paesDaMesa, 0, #lugaresDePaoNaMesa), lugaresDePaoNaMesa, function(cf)
		return modeloEm("Pao", 1.1, cf)
	end)
	acertar(carnesNaMesa, math.clamp(carnes, 0, #lugaresDeCarneNaMesa), lugaresDeCarneNaMesa, function(cf)
		return carneFritaEm(1.3, cf)
	end)
end

function Moveis.preparar(mapa: Instance, visual: Instance)
	comecar(visual)

	local cenario = mapa:WaitForChild("Cenario")
	balcao(CollectionService:GetTagged("Balcao")[1] :: BasePart)
	montagem(CollectionService:GetTagged("Cozinha")[1] :: BasePart)
	estante(cenario:WaitForChild("Prateleira") :: BasePart)
	camaraFria(cenario:WaitForChild("CamaraFria") :: BasePart)
end

return Moveis
