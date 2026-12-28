-- Quadro de pedidos: lousa de lanchonete com pés, moldura de madeira, telhadinho e luminária.
-- Só visual. Quem decide os pedidos é a Partida; aqui só escrevemos os números que chegarem.
-- `preparar` monta a arte em cima do bloco invisível com a etiqueta `Quadro`.
-- `mostrar` escreve na lousa (dos dois lados) e só mexe quando o texto muda.

local CollectionService = game:GetService("CollectionService")

local Pecas = require(script.Parent.Pecas)

local Quadro = {}

local MADEIRA = Color3.fromRGB(176, 126, 78)
local MADEIRA_ESCURA = Color3.fromRGB(104, 70, 46)
local FERRO = Color3.fromRGB(48, 44, 42)
local INOX_ESCURO = Color3.fromRGB(128, 134, 142)
local LOUSA = Color3.fromRGB(22, 64, 60)
local CREME = Color3.fromRGB(255, 246, 229)
local LARANJA = Color3.fromRGB(244, 166, 58)
local TELHA = Color3.fromRGB(186, 74, 60)
local LAMPADA = Color3.fromRGB(255, 196, 120)
local TEXTO_FRACO = Color3.fromRGB(190, 214, 206)

local TITULOS = { "HOJE", "AMANHÃ", "DEPOIS" }

-- rotulosLinhas[i] = os rótulos da linha i (um por lado da lousa)
local rotulosLinhas: { { TextLabel } } = { {}, {}, {} }
local ultimo: string? = nil

-- escrita da lousa num lado (Front ou Back) do bloco
local function lado(parte: BasePart, face: Enum.NormalId)
	local tela = Instance.new("SurfaceGui")
	tela.Name = if face == Enum.NormalId.Front then "LousaFrente" else "LousaVerso"
	tela.Face = face
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 80
	tela.Parent = parte

	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.Position = UDim2.fromScale(0.05, 0.03)
	titulo.Size = UDim2.fromScale(0.9, 0.19)
	titulo.BackgroundTransparency = 1
	titulo.Font = Enum.Font.FredokaOne
	titulo.TextColor3 = CREME
	titulo.TextScaled = true
	titulo.Text = "PEDIDOS"
	titulo.Parent = tela

	for i = 1, 3 do
		local linha = Instance.new("TextLabel")
		linha.Name = "Linha" .. i
		linha.Position = UDim2.fromScale(0.05, 0.27 + (i - 1) * 0.18)
		linha.Size = UDim2.fromScale(0.9, 0.15)
		linha.Font = Enum.Font.FredokaOne
		linha.TextScaled = true
		linha.Text = ""
		if i == 1 then
			-- o dia de hoje em destaque
			linha.BackgroundColor3 = LARANJA
			linha.BackgroundTransparency = 0
			linha.TextColor3 = LOUSA
			local canto = Instance.new("UICorner")
			canto.CornerRadius = UDim.new(0.25, 0)
			canto.Parent = linha
		else
			linha.BackgroundTransparency = 1
			linha.TextColor3 = CREME
		end
		linha.Parent = tela
		table.insert(rotulosLinhas[i], linha)
	end

	local rodape = Instance.new("TextLabel")
	rodape.Name = "Rodape"
	rodape.Position = UDim2.fromScale(0.05, 0.84)
	rodape.Size = UDim2.fromScale(0.9, 0.1)
	rodape.BackgroundTransparency = 1
	rodape.Font = Enum.Font.Gotham
	rodape.TextColor3 = TEXTO_FRACO
	rodape.TextScaled = true
	rodape.Text = "sanduíches pedidos"
	rodape.Parent = tela
end

-- uma peça do quadro, com a posição `cf` contada a partir da base (frente = -Z)
local function pc(pai: Instance, base: CFrame, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?): Part
	local p = Pecas.bloco(pai, tamanho, base * cf, cor, material)
	p.Name = nome
	return p
end

function Quadro.preparar(parte: BasePart, visual: Instance)
	-- o bloco continua lá (etiqueta e lugar), mas invisível e sem colisão
	parte.Transparency = 1
	parte.CanCollide = false
	parte.CanQuery = false
	parte.CanTouch = false
	for i = 1, 3 do
		table.clear(rotulosLinhas[i])
	end
	ultimo = nil

	local pasta = Instance.new("Folder")
	pasta.Name = "QuadroDePedidos"

	-- o pé do quadro fica no chão embaixo do bloco; a frente segue o giro do bloco
	local chao = parte.Position.Y - parte.Size.Y / 2
	local base = CFrame.new(parte.Position.X, chao, parte.Position.Z) * parte.CFrame.Rotation
	local v3 = Vector3.new
	local cf = CFrame.new

	-- pés: duas pernas de madeira com sapata de ferro e travessa
	for _, x in { -1.4, 1.4 } do
		pc(pasta, base, "Perna", v3(0.4, 3.0, 0.4), cf(x, 1.5, 0), MADEIRA_ESCURA, Enum.Material.Wood)
		pc(pasta, base, "Sapata", v3(1.1, 0.2, 0.9), cf(x, 0.1, 0), FERRO, Enum.Material.Metal)
	end
	pc(pasta, base, "Travessa", v3(2.8, 0.25, 0.25), cf(0, 1.0, 0), MADEIRA_ESCURA, Enum.Material.Wood)

	-- moldura de madeira (3,6 x 3,6) com o lado de dentro de 3 x 3
	pc(pasta, base, "MolduraCima", v3(3.6, 0.3, 0.35), cf(0, 6.25, 0), MADEIRA, Enum.Material.Wood)
	pc(pasta, base, "MolduraBaixo", v3(3.6, 0.3, 0.35), cf(0, 2.95, 0), MADEIRA, Enum.Material.Wood)
	for _, x in { -1.65, 1.65 } do
		pc(pasta, base, "MolduraLado", v3(0.3, 3.0, 0.35), cf(x, 4.6, 0), MADEIRA, Enum.Material.Wood)
	end

	-- bandeja de giz com um pedaço de giz
	pc(pasta, base, "Bandeja", v3(3.2, 0.28, 0.55), cf(0, 2.82, -0.36), MADEIRA, Enum.Material.Wood)
	pc(pasta, base, "Giz", v3(0.4, 0.12, 0.12), cf(0.6, 2.98, -0.36), CREME)

	-- a lousa: placa escura com o texto escrito nos dois lados
	local lousa = pc(pasta, base, "Lousa", v3(3.0, 3.0, 0.12), cf(0, 4.6, 0), LOUSA)
	lado(lousa, Enum.NormalId.Front)
	lado(lousa, Enum.NormalId.Back)

	-- telhadinho de duas águas, com cumeeira
	local H, h = 0.95, 0.9 -- meia profundidade do telhado e altura da água
	local alfa = math.atan2(H, h)
	local comprimento = math.sqrt(H * H + h * h)
	local beiral = 6.4
	pc(pasta, base, "TelhadoFrente", v3(4.2, comprimento, 0.08), cf(0, beiral + h / 2, H / 2) * CFrame.Angles(-alfa, 0, 0), TELHA)
	pc(pasta, base, "TelhadoFundo", v3(4.2, comprimento, 0.08), cf(0, beiral + h / 2, -H / 2) * CFrame.Angles(alfa, 0, 0), TELHA)
	pc(pasta, base, "Cumeeira", v3(4.3, 0.14, 0.14), cf(0, beiral + h, 0), INOX_ESCURO, Enum.Material.Metal)

	-- luminária presa na moldura por um braço, com a lâmpada de luz quente
	pc(pasta, base, "Braco", v3(0.12, 0.12, 1.375), cf(0, 6.2, -0.8625), FERRO, Enum.Material.Metal)
	pc(pasta, base, "Luminaria", v3(2.4, 0.3, 0.7), cf(0, 6.0, -1.9), INOX_ESCURO, Enum.Material.Metal)
	local lampada = pc(pasta, base, "Lampada", v3(2.2, 0.1, 0.5), cf(0, 5.8, -1.9), LAMPADA)
	local luz = Instance.new("PointLight")
	luz.Color = LAMPADA
	luz.Range = 8
	luz.Brightness = 0.6
	luz.Shadows = false
	luz.Enabled = false
	luz.Parent = lampada
	CollectionService:AddTag(lampada, "LuzDaNoite")

	pasta.Parent = visual
end

-- dias = { hoje, amanhã, depois }, cada um com `pedidos`
function Quadro.mostrar(dias: { { pedidos: number } })
	local textos: { string } = {}
	local chave = ""
	for i = 1, 3 do
		local d = dias[i]
		local texto = if d then `{TITULOS[i]} {d.pedidos}` else TITULOS[i]
		textos[i] = texto
		chave ..= texto .. "|"
	end
	if chave == ultimo then
		return
	end
	ultimo = chave
	for i = 1, 3 do
		for _, rotulo in rotulosLinhas[i] do
			rotulo.Text = textos[i]
		end
	end
end

return Quadro
