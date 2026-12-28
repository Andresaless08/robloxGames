-- O lugar dos animais. À venda é só o terreno; comprado ganha grama, cerca com porteira,
-- bebedouro, feno e um celeiro atrás. Só visual.

local Cerca = require(script.Parent.Cerca)

local Pasto = {}

local ICONES = "rbxassetid://103583027082096" -- a folha colorida do Cliente/Ui

local BALDIO = Color3.fromRGB(140, 122, 86)
local GRAMA = Color3.fromRGB(104, 152, 74)
local TERRA = Color3.fromRGB(132, 100, 68)
local MADEIRA = Color3.fromRGB(122, 86, 56)
local PALHA = Color3.fromRGB(216, 180, 90)
local CORREIA = Color3.fromRGB(140, 100, 52)
local PEDRA = Color3.fromRGB(146, 142, 134)
local AGUA = Color3.fromRGB(92, 164, 204)
local VERMELHO = Color3.fromRGB(168, 66, 52)
local BRANCO = Color3.fromRGB(235, 228, 212)
local TELHADO = Color3.fromRGB(96, 66, 58)

local ESTILO = { tabua = Color3.fromRGB(150, 118, 84), poste = Color3.fromRGB(122, 94, 66), material = Enum.Material.Wood }

local function peca(pasta: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, classe: string?): BasePart
	local parte = Instance.new(classe or "Part") :: BasePart
	parte.Anchored = true
	parte.CanCollide = false
	parte.CanTouch = false
	parte.CanQuery = false
	parte.Size = tamanho
	parte.CFrame = cf
	parte.Color = cor
	parte.Material = material
	parte.TopSurface = Enum.SurfaceType.Smooth
	parte.BottomSurface = Enum.SurfaceType.Smooth
	parte.Parent = pasta
	return parte
end

local function cercar(pasta: Instance, topo: CFrame, x: number, z: number, estilo)
	local porteira = 2.8 -- meia abertura, no lado que dá para a fazenda (-X)
	Cerca.trecho(pasta, topo, Vector3.new(-x, 0, -z), Vector3.new(x, 0, -z))
	Cerca.trecho(pasta, topo, Vector3.new(x, 0, -z), Vector3.new(x, 0, z))
	Cerca.trecho(pasta, topo, Vector3.new(x, 0, z), Vector3.new(-x, 0, z))
	Cerca.trecho(pasta, topo, Vector3.new(-x, 0, -z), Vector3.new(-x, 0, -porteira))
	Cerca.trecho(pasta, topo, Vector3.new(-x, 0, porteira), Vector3.new(-x, 0, z))

	-- folha da porteira, aberta para fora
	local folha = topo * CFrame.new(-x, 0, porteira) * CFrame.Angles(0, math.rad(-65), 0)
	local largura = porteira * 2 - 0.5
	for _, altura in { 0.65, 1.55 } do
		peca(pasta, Vector3.new(0.16, 0.28, largura), folha * CFrame.new(0, altura, -largura / 2), estilo.tabua, estilo.material)
	end
	local inclinacao = math.atan2(0.9, largura)
	peca(
		pasta,
		Vector3.new(0.12, 0.2, math.sqrt(largura ^ 2 + 0.81)),
		folha * CFrame.new(0, 1.1, -largura / 2) * CFrame.Angles(inclinacao, 0, 0),
		estilo.tabua,
		estilo.material
	)
	peca(pasta, Vector3.new(0.3, 1.5, 0.3), folha * CFrame.new(0, 1.1, -largura), estilo.poste, Enum.Material.Wood)
end

local function fardo(pasta: Instance, cf: CFrame)
	peca(pasta, Vector3.new(1.5, 1.2, 2.1), cf * CFrame.new(0, 0.6, 0), PALHA, Enum.Material.Grass)
	for _, z in { -0.55, 0.55 } do
		peca(pasta, Vector3.new(1.56, 1.26, 0.14), cf * CFrame.new(0, 0.6, z), CORREIA, Enum.Material.Fabric)
	end
end

local function bebedouro(pasta: Instance, cf: CFrame)
	peca(pasta, Vector3.new(1.3, 0.25, 4), cf * CFrame.new(0, 0.125, 0), PEDRA, Enum.Material.Slate)
	for _, lado in { -1, 1 } do
		peca(pasta, Vector3.new(0.22, 0.8, 4), cf * CFrame.new(lado * 0.64, 0.4, 0), PEDRA, Enum.Material.Slate)
		peca(pasta, Vector3.new(1.06, 0.8, 0.22), cf * CFrame.new(0, 0.4, lado * 1.89), PEDRA, Enum.Material.Slate)
	end
	local agua = peca(pasta, Vector3.new(1.06, 0.1, 3.56), cf * CFrame.new(0, 0.62, 0), AGUA, Enum.Material.Glass)
	agua.Transparency = 0.25
end

-- telhado de duas águas com a cumeeira no eixo X
local function telhado(pasta: Instance, cf: CFrame, fundo: number, largura: number, altura: number)
	local angulo = math.rad(30)
	local aba = largura / 2 + 0.6
	for _, lado in { -1, 1 } do
		peca(
			pasta,
			Vector3.new(fundo + 0.8, 0.28, aba / math.cos(angulo)),
			cf * CFrame.new(0, altura + (largura / 2 - aba / 2) * math.tan(angulo) + 0.14, lado * aba / 2) * CFrame.Angles(lado * angulo, 0, 0),
			TELHADO,
			Enum.Material.WoodPlanks
		)
	end
end

local function celeiro(pasta: Instance, cf: CFrame)
	local fundo, largura, altura = 6, 11, 5.4
	local frente = -fundo / 2
	peca(pasta, Vector3.new(0.4, altura, largura), cf * CFrame.new(fundo / 2, altura / 2, 0), VERMELHO, Enum.Material.WoodPlanks)
	for _, lado in { -1, 1 } do
		peca(pasta, Vector3.new(fundo, altura, 0.4), cf * CFrame.new(0, altura / 2, lado * largura / 2), VERMELHO, Enum.Material.WoodPlanks)
		-- frente com o portão no meio
		peca(pasta, Vector3.new(0.4, altura, 3), cf * CFrame.new(frente, altura / 2, lado * 4), VERMELHO, Enum.Material.WoodPlanks)
		for _, z in { 2.45, largura / 2 } do
			peca(pasta, Vector3.new(0.5, altura, 0.3), cf * CFrame.new(frente, altura / 2, lado * z), BRANCO, Enum.Material.Wood)
		end
		-- triângulo embaixo do telhado
		for _, x in { frente, fundo / 2 } do
			local giro = if lado == 1 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
			local rise = largura / 2 * math.tan(math.rad(30))
			peca(
				pasta,
				Vector3.new(0.4, rise, largura / 2),
				cf * CFrame.new(x, altura + rise / 2, lado * largura / 4) * giro,
				VERMELHO,
				Enum.Material.WoodPlanks,
				"WedgePart"
			)
		end
	end
	-- vão do portão escuro e viga em cima
	peca(pasta, Vector3.new(0.2, altura - 1, 5), cf * CFrame.new(frente + 0.5, (altura - 1) / 2, 0), Color3.fromRGB(46, 30, 26), Enum.Material.Wood)
	peca(pasta, Vector3.new(0.5, 0.35, largura), cf * CFrame.new(frente, altura - 0.9, 0), BRANCO, Enum.Material.Wood)
	telhado(pasta, cf, fundo, largura, altura)
	fardo(pasta, cf * CFrame.new(frente - 0.9, 0, 4.2))
	fardo(pasta, cf * CFrame.new(frente - 0.9, 0, -4.2))
end

local function construir(pasta: Instance, topo: CFrame, tamanho: Vector3)
	local x, z = tamanho.X / 2 - 0.2, tamanho.Z / 2 - 0.2

	-- caminho de terra que entra pela porteira
	peca(pasta, Vector3.new(6, 0.06, 5.2), topo * CFrame.new(-x + 3, 0.03, 0), TERRA, Enum.Material.Ground)

	cercar(pasta, topo, x, z, ESTILO)
	-- junto às bordas, para não ficar no lugar das vacas (o cocho fica no lado norte)
	bebedouro(pasta, topo * CFrame.new(-x + 1, 0, -4))
	fardo(pasta, topo * CFrame.new(x - 1, 0, -7.8))
	fardo(pasta, topo * CFrame.new(x - 1, 0, 7.8))
	fardo(pasta, topo * CFrame.new(x - 1, 1.2, -7.8))
	celeiro(pasta, topo * CFrame.new(x + 4.4, 0, 0))
end

-- Placa ao lado da porteira, na frente do bebedouro: é nela que se compram os bezerros.
-- Devolve a tábua (que recebe o botão) e o texto das vagas.
function Pasto.placaDeVacas(parte: BasePart, pasta: Instance, custo: number): (BasePart, TextLabel)
	local grupo = Instance.new("Folder")
	grupo.Name = "PlacaDeVacas"
	local base = parte.CFrame * CFrame.new(-parte.Size.X / 2 - 0.7, parte.Size.Y / 2, -5.2) * CFrame.Angles(0, math.rad(90), 0)
	for _, x in { -1.75, 1.75 } do
		peca(grupo, Vector3.new(0.3, 4.4, 0.3), base * CFrame.new(x, 2.2, 0), ESTILO.poste, Enum.Material.Wood)
	end
	peca(grupo, Vector3.new(4.3, 0.25, 0.7), base * CFrame.new(0, 4.5, 0), TELHADO, Enum.Material.Wood)
	peca(grupo, Vector3.new(3.8, 2.3, 0.16), base * CFrame.new(0, 3.1, 0), ESTILO.tabua, Enum.Material.Wood)
	local tabua = peca(grupo, Vector3.new(3.5, 2, 0.16), base * CFrame.new(0, 3.1, -0.08), Color3.fromRGB(48, 44, 42), Enum.Material.Wood)
	tabua.Name = "Tabua"

	local tela = Instance.new("SurfaceGui")
	tela.Face = Enum.NormalId.Front
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 60
	tela.LightInfluence = 0.35
	local vaca = Instance.new("ImageLabel")
	vaca.BackgroundTransparency = 1
	vaca.Image = ICONES
	vaca.ImageRectSize = Vector2.new(128, 128)
	vaca.ImageRectOffset = Vector2.new(384, 128)
	vaca.Position = UDim2.fromScale(0.03, 0.12)
	vaca.Size = UDim2.fromScale(0.42, 0.76)
	vaca.ScaleType = Enum.ScaleType.Fit
	vaca.Parent = tela
	local function linha(texto: string, y: number, altura: number, cor: Color3): TextLabel
		local rotulo = Instance.new("TextLabel")
		rotulo.BackgroundTransparency = 1
		rotulo.Position = UDim2.fromScale(0.47, y)
		rotulo.Size = UDim2.fromScale(0.5, altura)
		rotulo.Font = Enum.Font.FredokaOne
		rotulo.TextScaled = true
		rotulo.TextColor3 = cor
		rotulo.Text = texto
		rotulo.Parent = tela
		return rotulo
	end
	linha("+ VACA", 0.07, 0.28, Color3.fromRGB(255, 244, 220))
	linha(`${custo}`, 0.34, 0.36, Color3.fromRGB(255, 200, 87))
	local vagas = linha("", 0.71, 0.22, Color3.fromRGB(190, 200, 208))
	tela.Parent = tabua
	grupo.Parent = pasta
	return tabua, vagas
end

-- Só refaz quando o pasto muda de "à venda" para comprado (ou volta).
function Pasto.montar(parte: BasePart, comprado: boolean, pasta: Instance)
	parte.Material = if comprado then Enum.Material.Grass else Enum.Material.Ground
	parte.Color = if comprado then GRAMA else BALDIO

	local atual = pasta:FindFirstChild("Cercado")
	if atual and atual:GetAttribute("Comprado") == comprado then
		return
	end
	if atual then
		atual:Destroy()
	end

	local cercado = Instance.new("Folder")
	cercado.Name = "Cercado"
	cercado:SetAttribute("Comprado", comprado)
	if comprado then
		construir(cercado, parte.CFrame * CFrame.new(0, parte.Size.Y / 2, 0), parte.Size)
	end
	cercado.Parent = pasta
end

return Pasto
