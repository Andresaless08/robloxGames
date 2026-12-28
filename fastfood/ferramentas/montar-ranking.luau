-- Monta o RANKING do lobby em ServerStorage.Mapas.MapaLobby em volta da fogueira (0, 90):
-- pódio de 3 degraus atrás dela, com o letreiro, e um mural de cada lado virado para o fogo.
-- Uso: rodar no Studio (barra de comandos ou conector), no modo de edição.
-- Apaga o Ranking anterior e monta de novo. Só mexe no Model "Ranking".
-- Interface que o código de jogo usa:
--   etiqueta "Podio": topo de cada degrau, atributo numérico "Lugar" = 1, 2, 3
--     (2º à esquerda de quem olha da praça, 1º no meio e mais alto, 3º à direita)
--   etiqueta "Mural": tela plana 13 x 15 x 0.4, atributo "Tipo" = "dias" ou "fichas"
--     (face da frente, -Z, virada para o centro; sem nada escrito nela)
-- Enfeite sem colisão; cada parte que bloqueia tem um "Colisao" invisível por cima.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local v3 = Vector3.new

local CREME = rgb(255, 246, 229)
local MADEIRA = rgb(176, 126, 78)
local MADEIRA_ESCURA = rgb(104, 70, 46)
local MADEIRA_CLARA = rgb(202, 156, 104)
local LATAO = rgb(201, 162, 90)
local VINHO = rgb(186, 74, 60)
local TEAL = rgb(31, 138, 132)
local LARANJA = rgb(244, 166, 58)

local mapas = ServerStorage:WaitForChild("Mapas")
local mapaLobby = mapas:WaitForChild("MapaLobby") :: Folder

local antigo = mapaLobby:FindFirstChild("Ranking")
if antigo then
	antigo:Destroy()
end

-- pódio atrás da fogueira; os dois murais ficam dos lados, virados para o fogo
local FOGO = v3(0, 0, 90)
local CENTRO = CFrame.lookAt(v3(0, 0, 112), v3(0, 0, 0))
local base = CENTRO
-- posição local: x = lateral (+X local = -Z do mundo), y = altura, z = profundidade (-Z local = para o centro)
local function pos(lx: number, y: number, lz: number): CFrame
	return base * CFrame.new(lx, y, lz)
end

local ranking = Instance.new("Model")
ranking.Name = "Ranking"

local function peca(nome: string, tamanho: Vector3, lx: number, y: number, lz: number, cor: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material
	p.Color = cor
	p.Size = tamanho
	p.CFrame = pos(lx, y, lz)
	p.Parent = ranking
	return p
end

-- bloco invisível que faz a colisão do enfeite
local function colisao(tamanho: Vector3, lx: number, y: number, lz: number)
	local p = Instance.new("Part")
	p.Name = "Colisao"
	p.Anchored = true
	p.Transparency = 1
	p.CanTouch = false
	p.CastShadow = false
	p.Size = tamanho
	p.CFrame = pos(lx, y, lz)
	p.Parent = ranking
end

-- texto na face da frente da peça (SurfaceGui)
local function escrever(p: Part, texto: string, pixels: number, cor: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = cor
	t.Parent = gui
end

------------------------------------------------------------------ Pódio

-- topo de cada degrau (altura da face de cima) e lado: 2º à esquerda de quem olha, 3º à direita
local TOPO = { [1] = 5.6, [2] = 4.2, [3] = 3.0 }
local LADO = { [1] = 0, [2] = 6, [3] = -6 }
local CORPO = { [1] = VINHO, [2] = TEAL, [3] = TEAL }

peca("Base", v3(19, 0.5, 6.6), 0, 0.45, 0, LATAO, Enum.Material.Metal)

for lugar = 1, 3 do
	local topo = TOPO[lugar]
	local lx = LADO[lugar]
	local corpo = peca("Degrau" .. lugar, v3(6, topo - 0.7, 6), lx, (topo - 0.3) / 2, 0, CORPO[lugar], Enum.Material.SmoothPlastic)
	escrever(corpo, tostring(lugar), 30, CREME)
	peca("Friso", v3(6.1, 0.25, 0.3), lx, topo - 0.6, -3.05, LATAO, Enum.Material.Metal)
	local t = peca("Topo", v3(6, 0.5, 6), lx, topo - 0.25, 0, MADEIRA_CLARA, Enum.Material.Wood)
	t:SetAttribute("Lugar", lugar)
	CollectionService:AddTag(t, "Podio")
	colisao(v3(6, topo, 6), lx, topo / 2, 0)
end

------------------------------------------------------------------ Murais

local function mural(cx: number, tipo: string)
	-- pedestal de madeira (pés) e a moldura em volta da tela
	peca("Pedestal", v3(14.6, 2.6, 4.0), cx, 1.5, -1.0, MADEIRA_ESCURA, Enum.Material.Wood)
	colisao(v3(14.6, 2.6, 4.0), cx, 1.5, -1.0)
	peca("Fundo", v3(14.6, 16.5, 1.6), cx, 11.05, -1.8, MADEIRA_ESCURA, Enum.Material.Wood)
	peca("Moldura", v3(14.6, 0.8, 0.6), cx, 18.9, -2.7, MADEIRA, Enum.Material.Wood)
	peca("Moldura", v3(14.6, 0.7, 0.6), cx, 3.15, -2.7, MADEIRA, Enum.Material.Wood)
	for _, lado in { -1, 1 } do
		peca("Moldura", v3(0.8, 16.5, 0.6), cx + lado * 6.9, 11.05, -2.7, MADEIRA, Enum.Material.Wood)
	end
	-- a tela: face da frente (-Z) em lz = -3.0, sem nada escrito
	local tela = peca("Mural", v3(13, 15, 0.4), cx, 11.0, -2.8, CREME, Enum.Material.SmoothPlastic)
	tela:SetAttribute("Tipo", tipo)
	CollectionService:AddTag(tela, "Mural")
end

for _, q in { { cx = 17, tipo = "fichas" }, { cx = -17, tipo = "dias" } } do
	local lado = math.sign(q.cx)
	-- o meio do mural (lx = cx, lz = -2) vai para o lugar dele, de frente para a fogueira
	base = CFrame.lookAt(v3(lado * 26, 0, 100), FOGO) * CFrame.new(-q.cx, 0, 2)
	mural(q.cx, q.tipo)
end
base = CENTRO

------------------------------------------------------------------ Letreiro

local placa = peca("Letreiro", v3(36, 2.6, 0.6), 0, 21.6, 4, MADEIRA_ESCURA, Enum.Material.Wood)
escrever(placa, "🏆 MELHORES DA CIDADE", 40, CREME)
peca("Filete", v3(36.4, 0.3, 0.8), 0, 22.95, 4, LATAO, Enum.Material.Metal)
peca("Filete", v3(36.4, 0.3, 0.8), 0, 20.25, 4, LATAO, Enum.Material.Metal)
for _, lx in { -17, 17 } do
	peca("Suporte", v3(0.9, 20.4, 0.9), lx, 10.2, 4, MADEIRA_ESCURA, Enum.Material.Wood)
	colisao(v3(0.9, 20.4, 0.9), lx, 10.2, 4)
end

-- luzinhas em cima do letreiro (neon, sem sombra)
for k = -4, 4 do
	local b = peca("Lampada", v3(0.7, 0.7, 0.7), k * 4, 23.3, 4, LARANJA, Enum.Material.Neon)
	b.Shape = Enum.PartType.Ball
end
local luz = Instance.new("PointLight")
luz.Color = LARANJA
luz.Brightness = 0.6
luz.Range = 12
luz.Shadows = false
luz.Parent = placa

ranking.Parent = mapaLobby

local pecas = 0
for _, p in ranking:GetDescendants() do
	if p:IsA("BasePart") then
		pecas += 1
	end
end
return `Ranking montado: {pecas} pecas (3 degraus e 2 murais)`
