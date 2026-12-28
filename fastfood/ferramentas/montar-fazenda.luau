-- A fazenda: terreno com grama que balança e caminhos pintados de terra, campos e pastos
-- maiores, moinho ao fundo, laguinho, carvalhos, flores, pedras e feno.
-- Uso: no Studio, modo de edição, DEPOIS de montar-mapa e montar-cidade. Pode rodar de novo.
-- Os carvalhos são malhas gratuitas da loja (98950444096614 e 119926744901183), já sem nada
-- além das peças, em ServerStorage.Modelos como Carvalho1..Carvalho4.
-- O terreno fica guardado em MapaPartida.Relevo; quem cola é partida/Servico.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local rgb, v3, cf = Color3.fromRGB, Vector3.new, CFrame.new
local G = Enum.Material

local mapa = ServerStorage.Mapas.MapaPartida
local cenario = mapa.Cenario
local modelos = ServerStorage.Modelos
local terreno = workspace.Terrain
local rng = Random.new(2027)

-- campos e pastos: as posições vêm do montar-mapa; aqui só o tamanho de cada tipo
for _, lote in mapa.Lotes:GetChildren() do
	local lado = if lote.Name:find("Pasto") then 22 else 16
	lote.Size = v3(lado, 0.4, lado)
end

-- os caminhos de peça e a estrada dão lugar à terra pintada no terreno
for _, filho in cenario:GetChildren() do
	if filho.Name:match("^Caminho") or filho.Name:match("^Estrada") or filho.Name == "Acostamento" or filho.Name == "CercaExtra" then
		filho:Destroy()
	end
end
for _, d in mapa.Cidade:GetChildren() do
	if d.Name == "ChaoDaMata" then
		d:Destroy()
	end
end
for _, nome in { "Arvores", "Fazenda" } do
	local velho = mapa:FindFirstChild(nome)
	if velho then
		velho:Destroy()
	end
end

-- o moinho vai para o fundo, no fim do caminho do meio
local moinho = cenario.Moinho
local delta = v3(0, 0, -118) - v3(0, 0, moinho.ColisaoMoinho.Position.Z)
for _, p in moinho:GetChildren() do
	p.Position += delta
end

local pasta = Instance.new("Folder")
pasta.Name = "Fazenda"

local function peca(nome: string, tamanho: Vector3, onde: CFrame, cor: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = nome, true, false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = material or G.SmoothPlastic
	p.Color, p.Size, p.CFrame = cor, tamanho, onde
	p.Parent = pasta
	return p
end

------------------------------------------------------------------ Terreno

-- {largura, pontos}
local TRILHAS = {
	{ 7, { { 14, 24 }, { 14, 13 }, { -2, 13 } } }, -- porta da fazenda ao moinho
	{ 9, { { -2, 13 }, { -2, 2 }, { -10, -10 }, { -10, -60 }, { -4, -90 }, { 0, -110 } } }, -- do moinho aos fundos
	{ 7, { { -92, -13 }, { -10, -13 } } }, -- em frente aos campos de trigo
	{ 7, { { 14, 18 }, { 14, -34 }, { 112, -34 } } }, -- até os campos de milho
	{ 8, { { 33, 20 }, { 40, 4 }, { 40, -6 }, { 75, -8 } } }, -- curral
	{ 8, { { 75, -34 }, { 75, 62 } } }, -- pastos
	{ 13, { { 40, 74 }, { 40, -6 } } }, -- estrada dos caminhões
	{ 6, { { -10, -96 }, { -30, -110 }, { -40, -108 } } }, -- até o lago
}
local LAGO = { x = -46, z = -124, raio = 15 }

-- sem capim: embaixo de piso, lote e construção
local LIMPO = {
	{ -70, 24, 18, 68 }, -- restaurante
	{ -74, 36, 64, 78 }, -- calçada
	{ 33, 47, -13, 1 }, -- curral
	{ -7, 3, 2, 12 }, -- moinho (casa do trigo)
	{ -6, 6, -124, -112 }, -- moinho de vento
	{ -110, -98, -40, -28 }, -- caixa d'água
}
for _, lote in mapa.Lotes:GetChildren() do
	local p, s = lote.Position, lote.Size
	table.insert(LIMPO, { p.X - s.X / 2 - 1, p.X + s.X / 2 + 1, p.Z - s.Z / 2 - 1, p.Z + s.Z / 2 + 1 })
end

local function ateTrilha(x: number, z: number): number
	local melhor = math.huge
	local ponto = Vector2.new(x, z)
	for _, t in TRILHAS do
		for i = 1, #t[2] - 1 do
			local a = Vector2.new(t[2][i][1], t[2][i][2])
			local b = Vector2.new(t[2][i + 1][1], t[2][i + 1][2])
			local k = math.clamp((ponto - a):Dot(b - a) / (b - a).Magnitude ^ 2, 0, 1)
			melhor = math.min(melhor, (ponto - a:Lerp(b, k)).Magnitude - t[1] / 2)
		end
	end
	return melhor
end

local function noLimpo(x: number, z: number, folga: number): boolean
	for _, r in LIMPO do
		if x > r[1] - folga and x < r[2] + folga and z > r[3] - folga and z < r[4] + folga then
			return true
		end
	end
	return false
end

local function noLago(x: number, z: number, folga: number): boolean
	return math.sqrt((x - LAGO.x) ^ 2 + ((z - LAGO.z) * 1.25) ^ 2) < LAGO.raio + folga
end

local function material(x: number, z: number): Enum.Material
	if noLimpo(x, z, 0) then
		return G.Ground
	end
	-- a beirada do caminho é irregular, como terra jogada
	local borda = math.noise(x / 9, z / 9) * 4
	local d = ateTrilha(x, z) + borda
	if d < 0 then
		return if math.noise(x / 13, z / 13, 3) > 0.28 then G.Mud else G.Ground
	end
	if noLago(x, z, 5) then
		return G.Sand
	end
	if z < -168 or x < -156 or x > 150 or math.noise(x / 34, z / 34, 7) > 0.34 then
		return G.LeafyGrass
	end
	return G.Grass
end

terreno:Clear()
terreno.Decoration = true
terreno.GrassLength = 0.2
workspace.GlobalWind = v3(7, 0, 3)
terreno:SetMaterialColor(G.Grass, rgb(92, 146, 60))
terreno:SetMaterialColor(G.LeafyGrass, rgb(78, 122, 52))
terreno:SetMaterialColor(G.Ground, rgb(152, 114, 76))
terreno:SetMaterialColor(G.Mud, rgb(122, 88, 60))
terreno:SetMaterialColor(G.Sand, rgb(198, 176, 128))

local X1, X2, Z1, Z2 = -240, 196, -240, 68
local nx, nz = (X2 - X1) / 4, (Z2 - Z1) / 4
local materiais, ocupacao = {}, {}
for i = 1, nx do
	materiais[i], ocupacao[i] = { {}, {}, {} }, { {}, {}, {} }
	local x = X1 + (i - 0.5) * 4
	for k = 1, nz do
		local z = Z1 + (k - 0.5) * 4
		local m = material(x, z)
		local agua = noLago(x, z, 0)
		materiais[i][1][k], ocupacao[i][1][k] = if agua then G.Sand else m, 1
		materiais[i][2][k], ocupacao[i][2][k] = if agua then G.Water else m, if agua then 1 else 0.5
		materiais[i][3][k], ocupacao[i][3][k] = G.Air, 0
	end
end
terreno:WriteVoxels(Region3.new(v3(X1, -8, Z1), v3(X2, 4, Z2)), 4, materiais, ocupacao)
task.wait(0.5)

------------------------------------------------------------------ Carvalhos

local function carvalho(x: number, z: number, escala: number?, sombra: boolean?)
	local n = rng:NextInteger(1, 4)
	local c = modelos["Carvalho" .. n]:Clone()
	local f = (escala or 1) * ({ 1, 0.6, 0.9, 0.9 })[n] * rng:NextNumber(0.85, 1.1)
	c:ScaleTo(f)
	local meio, tam = c:GetBoundingBox()
	c:PivotTo(c:GetPivot() + (v3(x, tam.Y / 2 - 0.6, z) - meio.Position))
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = sombra == true
		end
	end
	c.Parent = pasta
	if x > -140 and x < 140 and z > -160 then
		local tronco = peca("ColisaoTronco", v3(2.2, 9, 2.2), cf(x, 4.5, z), rgb(0, 0, 0))
		tronco.Transparency, tronco.CanCollide = 1, true
	end
end

-- borda do lote
for x = -126, 126, 28 do
	carvalho(x + rng:NextNumber(-5, 5), -156 + rng:NextNumber(-3, 3))
end
for z = -140, 56, 28 do
	carvalho(-134 + rng:NextNumber(-4, 4), z + rng:NextNumber(-5, 5))
	carvalho(128 + rng:NextNumber(-3, 4), z + rng:NextNumber(-5, 5), 0.85)
end
-- bosque atrás dos campos, deixando ver o moinho e o lago
for _, p in { { -118, -112 }, { -92, -134 }, { -76, -104 }, { -26, -146 }, { 26, -136 }, { 46, -104 }, { 70, -128 }, { 96, -102 }, { 116, -132 } } do
	carvalho(p[1], p[2], 1, true)
end
-- dois de sombra no quintal
carvalho(-100, -8, 0.8, true)
carvalho(-104, 22, 1, true)
carvalho(-92, 44, 0.9, true)

------------------------------------------------------------------ Flores, pedras e feno

local function livre(x: number, z: number): boolean
	return not noLimpo(x, z, 2) and ateTrilha(x, z) > 2 and not noLago(x, z, 3)
end

local CORES = { rgb(240, 236, 224), rgb(246, 196, 62), rgb(222, 92, 110), rgb(150, 116, 206) }
local moitas = 0
while moitas < 40 do
	local x, z = rng:NextNumber(-130, 130), rng:NextNumber(-150, 60)
	if livre(x, z) then
		moitas += 1
		local cor = CORES[rng:NextInteger(1, #CORES)]
		for _ = 1, 4 do
			local fx, fz = x + rng:NextNumber(-1.6, 1.6), z + rng:NextNumber(-1.6, 1.6)
			local h = rng:NextNumber(0.7, 1.2)
			peca("Haste", v3(0.1, h, 0.1), cf(fx, h / 2, fz), rgb(70, 120, 50))
			local flor = peca("Flor", v3(0.45, 0.45, 0.45), cf(fx, h, fz), cor)
			flor.Shape = Enum.PartType.Ball
		end
	end
end

local function pedra(x: number, z: number, t: number)
	local giro = CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5))
	peca("Pedra", v3(t, t * 0.6, t * 0.8), cf(x, t * 0.15, z) * giro, rgb(134, 128, 116), G.Slate)
end
for i = 0, 15 do
	local a = i / 16 * 2 * math.pi
	pedra(LAGO.x + math.cos(a) * (LAGO.raio + 1), LAGO.z + math.sin(a) * (LAGO.raio + 1) / 1.25, rng:NextNumber(1.6, 3.4))
end
local pedras = 0
while pedras < 18 do
	local x, z = rng:NextNumber(-130, 130), rng:NextNumber(-150, 55)
	if livre(x, z) then
		pedras += 1
		pedra(x, z, rng:NextNumber(0.8, 2.2))
	end
end

for _, p in { { -14, -100, 0 }, { -18, -103, 1.2 }, { -15, -105, 0.4 }, { 16, -100, 1.6 }, { 20, -103, 0.2 } } do
	local onde = cf(p[1], 1.6, p[2]) * CFrame.Angles(0, p[3], 0)
	local rolo = peca("Feno", v3(4, 3.2, 3.2), onde, rgb(204, 166, 76), G.Grass)
	rolo.Shape = Enum.PartType.Cylinder
	rolo.CanCollide, rolo.CastShadow = true, true
	for _, x in { -1.2, 1.2 } do
		peca("Amarra", v3(0.25, 3.3, 3.3), onde * cf(x, 0, 0), rgb(120, 88, 48)).Shape = Enum.PartType.Cylinder
	end
end
pasta.Parent = mapa

------------------------------------------------------------------ Guardar o terreno

local antigo = mapa:FindFirstChild("Relevo")
if antigo then
	antigo:Destroy()
end
local de = Vector3int16.new(X1 / 4, -2, Z1 / 4)
local ate = Vector3int16.new(X2 / 4 - 1, 0, Z2 / 4 - 1)
local regiao = terreno:CopyRegion(Region3int16.new(de, ate))
regiao.Name = "Relevo"
regiao:SetAttribute("Canto", v3(de.X, de.Y, de.Z))
regiao.Parent = mapa
terreno:Clear()

local n = 0
for _, d in pasta:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return `Fazenda montada: {n} peças`
