-- Monta a carne, o pão, o forno, a vaca, o trigo e o milho em ServerStorage.Modelos.
-- Uso: rodar no Studio (barra de comandos ou conector), no modo de edição, depois de montar-mapa.
-- Também troca o forno do mapa da partida. Vaca, trigo e milho usam malhas já enviadas ao Roblox (feitas por IA).

local GeometryService = game:GetService("GeometryService")
local ServerStorage = game:GetService("ServerStorage")

local Modelos = ServerStorage:FindFirstChild("Modelos")
if not Modelos then
	Modelos = Instance.new("Folder")
	Modelos.Name = "Modelos"
	Modelos.Parent = ServerStorage
end

local rgb, v3 = Color3.fromRGB, Vector3.new

local function solta(p: BasePart)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
end

local function peca(pai, nome, tam, cf, cor, material, forma): Part
	local p = Instance.new("Part")
	p.Name = nome
	solta(p)
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if forma then
		p.Shape = forma
	end
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = pai
	return p
end

-- disco deitado (cilindro com o eixo para cima)
local function disco(pai, nome, diam, alt, pos, cor)
	return peca(pai, nome, v3(alt, diam, diam), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, nil, Enum.PartType.Cylinder)
end

-- Cada peça tem uma "Caixa" invisível com o tamanho total: o jogo usa para escalar e empilhar.
local function novoModelo(nome, tam): Model
	local velho = Modelos:FindFirstChild(nome)
	if velho then
		velho:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = nome
	local caixa = peca(m, "Caixa", tam, CFrame.new(), rgb(255, 255, 255))
	caixa.Transparency = 1
	m.PrimaryPart = caixa
	m.Parent = Modelos
	return m
end

---------------- CARNE: bife escuro, borda bege e um osso sextavado
local carne = novoModelo("Carne", v3(2.5, 0.4, 1.7))
local bege, vinho = rgb(196, 172, 138), rgb(122, 32, 16)
local function formaDoBife(nome, folga, alt, y, cor)
	disco(carne, nome, 1.5 + folga, alt, v3(0.4, y, 0), cor)
	disco(carne, nome, 1.0 + folga, alt, v3(-0.7, y, 0.2), cor)
	disco(carne, nome, 1.1 + folga, alt, v3(-0.15, y, 0.05), cor)
end
formaDoBife("Borda", 0.18, 0.28, 0, bege)
formaDoBife("Carne", 0, 0.34, 0.001, vinho)
for i = 0, 2 do
	peca(carne, "Osso", v3(0.46, 0.4, 0.265), CFrame.new(0.55, 0.002, -0.05) * CFrame.Angles(0, math.rad(60 * i), 0), bege)
end

---------------- PÃO: brioche liso, cúpula dourada e base
local bola = Instance.new("Part")
bola.Shape = Enum.PartType.Ball
bola.Size = v3(2, 2, 2)
bola.Anchored = true
local corte = Instance.new("Part")
corte.Size = v3(3, 2, 3)
corte.Position = v3(0, -1, 0)
corte.Anchored = true
local cupula = GeometryService:SubtractAsync(bola, { corte })[1]
cupula.Name = "Cupula"
solta(cupula)
cupula.UsePartColor = true
cupula.Color = rgb(198, 112, 36)
cupula.Material = Enum.Material.SmoothPlastic
cupula.SmoothingAngle = 60
local pao = novoModelo("Pao", v3(2, 1.4, 2))
cupula.Size = v3(2, 0.9, 2)
cupula.CFrame = CFrame.new(0, -0.2, 0) -- o centro da meia bola fica na face de baixo
cupula.Parent = pao
disco(pao, "Risco", 1.86, 0.06, v3(0, -0.22, 0), rgb(150, 84, 30))
disco(pao, "Base", 1.96, 0.34, v3(0, -0.42, 0), rgb(226, 154, 70))
disco(pao, "Fundo", 1.78, 0.14, v3(0, -0.63, 0), rgb(194, 118, 46))

---------------- HAMBÚRGUER: o mesmo brioche com a carne frita no meio (sem salada nem queijo)
local lanche = novoModelo("Hamburguer", v3(2.24, 1.8, 2.24))
disco(lanche, "Fundo", 1.78, 0.14, v3(0, -0.78, 0), rgb(194, 118, 46))
disco(lanche, "Base", 1.96, 0.34, v3(0, -0.57, 0), rgb(226, 154, 70))
-- carne frita: dois discos em degrau, para a borda parecer arredondada, com textura áspera
for _, dados in { { "Carne", 2.24, 0.3, rgb(112, 60, 32) }, { "Tostado", 2.1, 0.46, rgb(92, 48, 26) } } do
	disco(lanche, dados[1], dados[2], dados[3], v3(0, -0.18, 0), dados[4]).Material = Enum.Material.Slate
end
local tampa = cupula:Clone()
tampa.CFrame = CFrame.new(0, 0.05, 0)
tampa.Parent = lanche

---------------- FORNO a gás industrial (frente = -Z)
local forno = novoModelo("Forno", v3(9, 8, 6))
local inox, inoxEscuro, preto = rgb(196, 201, 207), rgb(122, 128, 136), rgb(45, 46, 50)
local M = Enum.Material.Metal
for _, x in { -3.9, 3.9 } do
	for _, z in { -2.4, 2.4 } do
		peca(forno, "Pe", v3(0.8, 0.7, 0.7), CFrame.new(x, -3.6, z) * CFrame.Angles(0, 0, math.rad(90)), preto, M, Enum.PartType.Cylinder)
	end
end
peca(forno, "Base", v3(9, 1.6, 6), CFrame.new(0, -2.4, 0), inox, M)
peca(forno, "Friso", v3(7.6, 0.08, 0.05), CFrame.new(0, -1.95, -3.02), inoxEscuro, M)
peca(forno, "PuxadorGaveta", v3(3, 0.22, 0.25), CFrame.new(0, -2.35, -3.1), preto, M)
for _, x in { -4.05, 4.05 } do
	peca(forno, "Lateral", v3(0.9, 4, 6), CFrame.new(x, 0.4, 0), inox, M)
	for i = -1, 1 do
		peca(forno, "Ventilacao", v3(0.05, 0.14, 2.6), CFrame.new(x + math.sign(x) * 0.46, 0.4 + i * 0.45, 0.4), preto)
	end
end
peca(forno, "Fundo", v3(7.2, 4, 0.5), CFrame.new(0, 0.4, 2.75), inox, M)
peca(forno, "Interior", v3(7.2, 4, 0.1), CFrame.new(0, 0.4, 2.45), rgb(70, 48, 40))
peca(forno, "Piso", v3(7.2, 0.08, 5.6), CFrame.new(0, -1.56, -0.1), preto, M)
for _, y in { -0.75, 0.7 } do
	for _, z in { -2.2, -1.2, -0.2, 0.8, 1.8 } do
		peca(forno, "Grade", v3(7.1, 0.09, 0.09), CFrame.new(0, y, z), inoxEscuro, M)
	end
end
local brilho = peca(forno, "Brilho", v3(6.6, 0.14, 0.5), CFrame.new(0, -1.42, 1.9), rgb(255, 120, 30), Enum.Material.Neon)
local luz = Instance.new("PointLight")
luz.Color = rgb(255, 140, 50)
luz.Range = 9
luz.Brightness = 1.4
luz.Parent = brilho
-- painel de cima
peca(forno, "Painel", v3(9, 1.6, 6), CFrame.new(0, 3.2, 0), inox, M)
for _, x in { -3.3, -2.1, -0.9 } do
	peca(forno, "Botao", v3(0.35, 0.75, 0.75), CFrame.new(x, 3.2, -3.15) * CFrame.Angles(0, math.rad(90), 0), preto, nil, Enum.PartType.Cylinder)
	peca(forno, "Marca", v3(0.09, 0.3, 0.05), CFrame.new(x, 3.38, -3.34), rgb(255, 255, 255))
end
peca(forno, "Visor", v3(2, 0.7, 0.1), CFrame.new(1.4, 3.2, -3.03), preto)
peca(forno, "Numeros", v3(1.2, 0.22, 0.05), CFrame.new(1.4, 3.2, -3.09), rgb(90, 255, 140), Enum.Material.Neon)
peca(forno, "Lampada", v3(0.15, 0.45, 0.45), CFrame.new(3.3, 3.2, -3.06) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 60, 40), Enum.Material.Neon, Enum.PartType.Cylinder)
disco(forno, "Chamine", 1.2, 1.4, v3(2.8, 4.7, 1.4), inoxEscuro)
disco(forno, "Tampa", 1.7, 0.25, v3(2.8, 5.5, 1.4), preto)
-- pães lá dentro (aparecem pelo vidro)
local dentro = Instance.new("Folder")
dentro.Name = "PaesDentro"
dentro.Parent = forno
for _, y in { -0.75, 0.7 } do
	for _, x in { -2.2, 0, 2.2 } do
		local p = pao:Clone()
		p:ScaleTo(0.75)
		p:PivotTo(CFrame.new(x, y + 0.57, 0))
		p.Parent = dentro
	end
end
-- porta com dobradiça embaixo
local porta = Instance.new("Model")
porta.Name = "Porta"
local dobradica = peca(porta, "Dobradica", v3(7.2, 0.1, 0.1), CFrame.new(0, -1.6, -3.05), preto)
dobradica.Transparency = 1
porta.PrimaryPart = dobradica
peca(porta, "Aro", v3(7.2, 0.5, 0.25), CFrame.new(0, 2.13, -3.13), inox, M)
peca(porta, "Aro", v3(7.2, 0.5, 0.25), CFrame.new(0, -1.33, -3.13), inox, M)
for _, x in { -3.35, 3.35 } do
	peca(porta, "Aro", v3(0.5, 2.96, 0.25), CFrame.new(x, 0.4, -3.13), inox, M)
end
local vidro = peca(porta, "Vidro", v3(6.2, 2.96, 0.1), CFrame.new(0, 0.4, -3.13), rgb(90, 140, 160), Enum.Material.Glass)
vidro.Transparency = 0.65
peca(porta, "Puxador", v3(5.6, 0.32, 0.32), CFrame.new(0, 2.1, -3.62), preto, M, Enum.PartType.Cylinder)
for _, x in { -2.5, 2.5 } do
	peca(porta, "Apoio", v3(0.25, 0.25, 0.4), CFrame.new(x, 2.1, -3.42), preto, M)
end
porta.Parent = forno

---------------- troca o forno do mapa, se o mapa já existir
local mapa = ServerStorage:FindFirstChild("Mapas") and ServerStorage.Mapas:FindFirstChild("MapaPartida")
if mapa then
	local estacoes = mapa.Estacoes
	local antigo = estacoes:FindFirstChild("FornoVisual")
	if antigo then
		antigo:Destroy()
	end
	local visual = forno:Clone()
	visual.Name = "FornoVisual"
	local bloco = estacoes.Forno
	local centro = v3(bloco.Position.X, visual.PrimaryPart.Size.Y / 2, bloco.Position.Z)
	-- a boca do forno (frente do modelo) olha para a praça
	visual:PivotTo(CFrame.lookAt(centro, v3(-8, centro.Y, -10)))
	visual.Parent = estacoes
	bloco.Transparency = 1
	estacoes.Chamine.Transparency = 1
	estacoes.Chamine.CanCollide = false
end

---------------- VACA (frente = -Z). O jogo separa as canelas ao ligar: ver partida/VacaArte.
local velha = Modelos:FindFirstChild("Vaca")
if velha then
	velha:Destroy()
end
local vaca = Instance.new("Model")
vaca.Name = "Vaca"
local malha = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromUri("rbxassetid://120358734712544"))
malha.Name = "Malha"
solta(malha)
malha.TextureID = "rbxassetid://77155392276945"
malha.Color = rgb(255, 255, 255)
malha.Size = v3(2.61, 4.549, 6)
malha.CFrame = CFrame.new(0, malha.Size.Y / 2, 0)
malha.Parent = vaca
local raiz = peca(vaca, "Raiz", v3(2.61, 0.2, 5), CFrame.new(), rgb(255, 255, 255))
raiz.Transparency = 1
vaca.PrimaryPart = raiz
vaca.Parent = Modelos

---------------- TRIGO e MILHO. O que se colhe usa a mesma malha do que está plantado.
local function malhaIA(pai, nome, malhaId, textura, tam, cf): MeshPart
	local m = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. malhaId))
	m.Name = nome
	solta(m)
	m.CastShadow = false
	if textura then
		m.TextureID = "rbxassetid://" .. textura
	end
	m.Color = rgb(255, 255, 255)
	m.Size = tam
	m.CFrame = cf
	m.Parent = pai
	return m
end
local trigoTam, peTam, espigaTam = v3(1.4, 2.206, 0.884), v3(2.6, 4.03, 2.419), v3(0.887, 1.235, 0.9)
local DEITADO = CFrame.Angles(0, 0, math.rad(-90))

local function haste(pai, cf)
	return malhaIA(pai, "Haste", "134789666093123", "138076751508639", trigoTam, cf)
end
local function espiga(pai, cf)
	local m = malhaIA(pai, "Espiga", "116279265545977", nil, espigaTam, cf)
	local pintura = Instance.new("SurfaceAppearance")
	pintura.AlphaMode = Enum.AlphaMode.Overlay
	pintura.ColorMap = "rbxassetid://72900335840057"
	pintura.RoughnessMap = "rbxassetid://113279990589514"
	pintura.MetalnessMap = "rbxassetid://99157973834857"
	pintura.Parent = m
end

haste(novoModelo("PeDeTrigo", trigoTam), CFrame.new())

local feixe = novoModelo("Trigo", v3(trigoTam.Y, 0.7, 1))
haste(feixe, DEITADO)
peca(feixe, "Corda", v3(0.16, 0.5, 0.5), CFrame.new(-0.55, 0, 0), rgb(139, 90, 43), Enum.Material.Fabric, Enum.PartType.Cylinder)

local peMilho = novoModelo("PeDeMilho", peTam)
malhaIA(peMilho, "Haste", "79280937242698", "131942910862699", peTam, CFrame.new()).CastShadow = true
espiga(peMilho, CFrame.new(0.38, -0.45, 0.15) * CFrame.Angles(0, 0, math.rad(-28)))
espiga(peMilho, CFrame.new(-0.38, 0.15, -0.15) * CFrame.Angles(0, math.rad(180), 0) * CFrame.Angles(0, 0, math.rad(-28)))

espiga(novoModelo("Milho", v3(espigaTam.Y, 0.9, 0.9)), DEITADO)

---------------- FARINHA: saco de pano amarrado com rótulo (9 peças, com a Caixa)
local farinha = novoModelo("Farinha", v3(1.4, 1.6, 1.1))
local pano, panoEscuro = rgb(226, 205, 160), rgb(206, 184, 140)
disco(farinha, "Fundo", 1.15, 0.08, v3(0, -0.76, 0), panoEscuro).Material = Enum.Material.Fabric
disco(farinha, "Corpo", 1.1, 1.0, v3(0, -0.3, 0), pano).Material = Enum.Material.Fabric
disco(farinha, "Gola", 0.5, 0.35, v3(0, 0.375, 0), pano).Material = Enum.Material.Fabric
disco(farinha, "Cordao", 0.55, 0.1, v3(0, 0.2, 0), rgb(120, 90, 50)).Material = Enum.Material.Wood
peca(farinha, "No", v3(0.34, 0.34, 0.34), CFrame.new(0, 0.62, 0), pano, Enum.Material.Fabric, Enum.PartType.Ball)
local rotulo = peca(farinha, "Rotulo", v3(0.8, 0.5, 0.05), CFrame.new(0, -0.3, -0.55), rgb(255, 250, 235))
local telaRotulo = Instance.new("SurfaceGui")
telaRotulo.Face = Enum.NormalId.Front
telaRotulo.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
telaRotulo.PixelsPerStud = 60
local textoRotulo = Instance.new("TextLabel")
textoRotulo.Size = UDim2.fromScale(1, 1)
textoRotulo.BackgroundTransparency = 1
textoRotulo.Font = Enum.Font.FredokaOne
textoRotulo.TextColor3 = rgb(186, 74, 60)
textoRotulo.TextScaled = true
textoRotulo.Text = "FARINHA"
textoRotulo.Parent = telaRotulo
telaRotulo.Parent = rotulo
for _, x in { -0.3, 0.3 } do
	peca(farinha, "Dobra", v3(0.06, 0.9, 0.08), CFrame.new(x, -0.3, -0.5), panoEscuro, Enum.Material.Fabric)
end

return "Modelos montados: Carne, Pao, Forno, Vaca, Trigo, Milho, Farinha"
