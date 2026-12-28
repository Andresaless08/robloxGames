-- Monta o lobby (um sítio) em ServerStorage.Mapas.MapaLobby: relevo, lago com cachoeira,
-- caminhos, morros, árvores, plantações, vacas e os caminhões das equipes (rode antes
-- ferramentas/montar-caminhoes.luau).
-- Uso: rodar no Studio (barra de comandos ou conector), no modo de edição. Refaz tudo o que
-- é dele e não mexe nos Models "Vila" (ferramentas/montar-vila.luau) e "Ranking"
-- (ferramentas/montar-ranking.luau) nem na "Mimosa" (ferramentas/montar-mimosa.luau).
-- O relevo (Terrain) é guardado em MapaLobby.Relevo e o mundo fica sem Terrain: quem o põe e
-- tira é lobby/Cenario.luau, para a partida não ficar com o lago no meio.
-- O código acha as caminhonetes pela tag "Caminhonete" (piso da carroceria, com o atributo
-- Indice). A traseira da caçamba é o lado +Z da peça.
--
-- Planta (+X leste, -Z norte): praça no centro; fazenda ao norte; caminhões a leste; lago,
-- ponte e cachoeira a oeste; fogueira a sudoeste, ranking ao sul, escola a sudeste.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local v3 = Vector3.new
local terreno = workspace.Terrain
local sorteio = Random.new(20261213)

local mapas = ServerStorage:FindFirstChild("Mapas")
if not mapas then
	mapas = Instance.new("Folder")
	mapas.Name = "Mapas"
	mapas.Parent = ServerStorage
end
local mapa = mapas:FindFirstChild("MapaLobby") or workspace:FindFirstChild("MapaLobby")
if not mapa then
	mapa = Instance.new("Folder")
	mapa.Name = "MapaLobby"
end
for _, filho in mapa:GetChildren() do
	if filho.Name ~= "Vila" and filho.Name ~= "Ranking" and filho.Name ~= "Mimosa" then
		filho:Destroy()
	end
end
mapa.Parent = mapas

local function pasta(nome: string): Folder
	local p = Instance.new("Folder")
	p.Name = nome
	p.Parent = mapa
	return p
end

local function peca(nome: string, pai: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

------------------------------------------------------------------ Relevo

terreno:Clear()
terreno.WaterColor = rgb(58, 148, 168)
terreno.WaterTransparency = 0.45
terreno.WaterReflectance = 0.35
terreno.WaterWaveSize = 0.1
terreno.WaterWaveSpeed = 8
-- capim curto, para não engolir pisos, bancos e flores
terreno.GrassLength = 0.15
terreno.Decoration = true
terreno:SetMaterialColor(Enum.Material.Grass, rgb(100, 156, 70))
terreno:SetMaterialColor(Enum.Material.Ground, rgb(168, 130, 88))
terreno:SetMaterialColor(Enum.Material.Mud, rgb(122, 88, 60))
terreno:SetMaterialColor(Enum.Material.Cobblestone, rgb(160, 148, 132))
terreno:SetMaterialColor(Enum.Material.Rock, rgb(128, 122, 112))
terreno:SetMaterialColor(Enum.Material.Sand, rgb(216, 194, 142))

local G = Enum.Material

local function bloco(x1: number, x2: number, z1: number, z2: number, y1: number, y2: number, material: Enum.Material)
	terreno:FillBlock(CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), v3(x2 - x1, y2 - y1, z2 - z1), material)
end

local function disco(x: number, z: number, raio: number, y1: number, y2: number, material: Enum.Material)
	terreno:FillCylinder(CFrame.new(x, (y1 + y2) / 2, z), y2 - y1, raio, material)
end

-- caminho de um ponto a outro, rente ao chão
local function trilha(x1: number, z1: number, x2: number, z2: number, largura: number, material: Enum.Material)
	local de, ate = v3(x1, -2, z1), v3(x2, -2, z2)
	local meio = (de + ate) / 2
	terreno:FillBlock(CFrame.lookAt(meio, ate), v3(largura, 4, (ate - de).Magnitude), material)
	disco(x1, z1, largura / 2, -4, 0, material)
	disco(x2, z2, largura / 2, -4, 0, material)
end

bloco(-256, 256, -256, 256, -16, 0, G.Grass)
task.wait()

-- praça e caminhos
disco(0, 20, 24, -4, 0, G.Cobblestone)
trilha(-10, 0, -10, -68, 10, G.Ground) -- oficina
trilha(20, 14, 68, 10, 10, G.Ground) -- caminhões
trilha(0, 40, 0, 74, 10, G.Ground) -- fogueira e ranking
trilha(-20, 22, -44, 22, 10, G.Ground) -- ponte
trilha(18, 36, 48, 80, 9, G.Ground) -- escola
trilha(-18, 36, -52, 75, 9, G.Ground) -- oficina
-- palco em volta da fogueira
disco(0, 94, 31, -4, 0, G.Cobblestone)
disco(0, 90, 21, -4, 0, G.Ground)
bloco(68, 116, -82, 82, -4, 0, G.Ground) -- pátio dos caminhões
trilha(116, 0, 210, 0, 14, G.Ground) -- estrada de saída
trilha(18, 4, 34, -4, 8, G.Ground) -- cozinha de treino
-- chão de pedra por baixo da cozinha de treino (senão o mato atravessa o piso)
bloco(12, 72, -58, 0, -4, 0, G.Cobblestone)
-- sem capim por baixo do celeiro, da escola e da fogueira
bloco(-78, -34, 72, 112, -4, 0, G.Ground)
bloco(-68, -44, 110, 125, -4, 0, G.Ground)
bloco(30, 82, 76, 110, -4, 0, G.Cobblestone)
-- roças (terra escura)
bloco(-60, -30, -76, -44, -4, 0, G.Mud)
bloco(-28, 4, -96, -68, -4, 0, G.Mud)
task.wait()

-- lago: três círculos juntos, com beirada de areia e fundo de pedra
local LAGO = { { -85, -14, 30 }, { -85, 12, 36 }, { -85, 36, 28 } }
for _, c in LAGO do
	disco(c[1], c[2], c[3] + 5, -4, 0, G.Sand)
end
for _, c in LAGO do
	disco(c[1], c[2], c[3] + 3, -16, -8, G.Sand)
end
-- a água não substitui chão: primeiro cava, depois enche
for _, c in LAGO do
	disco(c[1], c[2], c[3], -8, 4, G.Air)
end
for _, c in LAGO do
	disco(c[1], c[2], c[3], -8, 0, G.Water)
end
task.wait()

-- penhasco da cachoeira, na quina noroeste do lago
local PEDRAS = {
	{ -101, 2, -50, 13 }, { -111, 6, -46, 12 }, { -91, 3, -50, 11 }, { -102, 12, -50, 11 },
	{ -110, 14, -50, 8 }, { -93, 12, -52, 8 }, { -102, 18, -52, 9 }, { -120, 2, -42, 9 },
	{ -84, 1, -54, 9 }, { -100, 6, -60, 14 }, { -116, 4, -58, 12 }, { -86, 3, -62, 10 },
}
for _, q in PEDRAS do
	terreno:FillBall(v3(q[1], q[2], q[3]), q[4], G.Rock)
end
for _, q in { { -108, 22, -54, 7 }, { -94, 20, -58, 7 }, { -116, 12, -56, 7 }, { -86, 10, -60, 6 } } do
	terreno:FillBall(v3(q[1], q[2], q[3]), q[4], G.Grass)
end
-- parede lisa onde a água desce, e a calha no alto
bloco(-108, -92, -48, -40, 0, 24, G.Rock)
bloco(-106, -94, -52, -40, 24, 28, G.Water)
-- nenhuma pedra passa à frente da queda d'água
bloco(-108, -92, -40, -28, 0, 40, G.Air)
task.wait()

-- morros em volta (fora da cerca invisível)
for i = 1, 46 do
	local angulo = i / 46 * 2 * math.pi
	local x = math.cos(angulo) * sorteio:NextNumber(184, 214)
	local z = math.sin(angulo) * sorteio:NextNumber(176, 208) - 4
	-- a estrada de saída passa entre os morros
	if not (x > 100 and math.abs(z) < 34) then
		terreno:FillBall(v3(x, sorteio:NextNumber(-14, -4), z), sorteio:NextNumber(28, 40), G.Grass)
		if i % 5 == 0 then
			terreno:FillBall(v3(x * 0.98, sorteio:NextNumber(12, 18), z * 0.98), sorteio:NextNumber(10, 14), G.Rock)
		end
	end
	if i % 6 == 0 then
		task.wait()
	end
end

-- O preenchimento deixa o chão 2 studs acima do zero (os pisos e bancos ficavam enterrados):
-- a camada de cima passa a meia ocupação, e a superfície fica em y = 0.
do
	local base = Region3.new(v3(-256, -4, -256), v3(256, 4, 256))
	local materiais, ocupacao = terreno:ReadVoxels(base, 4)
	for x = 1, #materiais do
		for z = 1, #materiais[x][1] do
			if materiais[x][1][z] ~= G.Air and ocupacao[x][1][z] > 0.5 and materiais[x][2][z] == G.Air then
				ocupacao[x][1][z] = 0.5
			end
		end
	end
	terreno:WriteVoxels(base, 4, materiais, ocupacao)
	task.wait(1)
end

------------------------------------------------------------------ Enfeites da água

local agua = pasta("Agua")

-- pedras em volta do lago (menos onde passa a ponte e sob o penhasco)
local function noLago(x: number, z: number, folga: number): boolean
	for _, c in LAGO do
		if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < (c[3] + folga) ^ 2 then
			return true
		end
	end
	return false
end
local CINZAS = { rgb(148, 142, 132), rgb(126, 122, 116), rgb(170, 162, 148) }
for _, c in LAGO do
	for i = 1, math.floor(c[3] * 0.9) do
		local angulo = i / math.floor(c[3] * 0.9) * 2 * math.pi
		local x, z = c[1] + math.cos(angulo) * (c[3] + 1), c[2] + math.sin(angulo) * (c[3] + 1)
		local naPonte = math.abs(z - 22) < 8
		if not noLago(x, z, -1.5) and not naPonte and z > -36 then
			local t = sorteio:NextNumber(2.2, 4.6)
			local p = peca(
				"Pedra",
				agua,
				v3(t, t * sorteio:NextNumber(0.55, 0.85), t * sorteio:NextNumber(0.8, 1.2)),
				CFrame.new(x, 0.3, z) * CFrame.Angles(sorteio:NextNumber(-0.3, 0.3), sorteio:NextNumber(0, 6), sorteio:NextNumber(-0.3, 0.3)),
				CINZAS[sorteio:NextInteger(1, 3)],
				Enum.Material.Slate
			)
			p.Shape = Enum.PartType.Block
		end
	end
end
-- vitórias-régias
for _, q in { { -70, -4 }, { -74, -1 }, { -96, 44 }, { -92, 47 }, { -100, 2 }, { -68, 38 }, { -108, 14 } } do
	local folha = peca("Folha", agua, v3(0.15, 2.6, 2.6), CFrame.new(q[1], 0.15, q[2]) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 140, 60))
	folha.Shape = Enum.PartType.Cylinder
	if sorteio:NextNumber() < 0.6 then
		local flor = peca("Flor", agua, v3(0.8, 0.8, 0.8), CFrame.new(q[1] + 0.3, 0.55, q[2]), rgb(240, 150, 180))
		flor.Shape = Enum.PartType.Ball
	end
end

-- a queda d'água: lâminas claras, gotas caindo e névoa embaixo
local function lamina(x: number, largura: number, z: number, transparencia: number)
	local p = peca("Queda", agua, v3(largura, 26, 0.3), CFrame.new(x, 13, z), rgb(176, 226, 240))
	p.Transparency = transparencia
end
lamina(-100, 9, -39.4, 0.45)
lamina(-102.5, 3, -39.0, 0.3)
lamina(-97.5, 2.2, -38.9, 0.35)
local borda = peca("Espuma", agua, v3(10, 1, 1.6), CFrame.new(-100, 26.2, -39.8), rgb(235, 250, 255))
borda.Transparency = 0.2

local function emissor(nome: string, cf: CFrame, tamanho: Vector3): (Part, ParticleEmitter)
	local p = peca(nome, agua, tamanho, cf, rgb(255, 255, 255))
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(rgb(225, 245, 255))
	e.LightEmission = 0.3
	e.LightInfluence = 0.6
	e.Parent = p
	return p, e
end
local _, gotas = emissor("Gotas", CFrame.new(-100, 26, -38.4), v3(9, 0.5, 0.5))
gotas.EmissionDirection = Enum.NormalId.Bottom
gotas.Rate = 45
gotas.Lifetime = NumberRange.new(0.9, 1.1)
gotas.Speed = NumberRange.new(8, 10)
gotas.Acceleration = v3(0, -38, 0)
gotas.Size = NumberSequence.new(1.1, 2)
gotas.Squash = NumberSequence.new(1.2)
gotas.Transparency = NumberSequence.new(0.35, 0.8)
gotas.Orientation = Enum.ParticleOrientation.VelocityParallel
local _, nevoa = emissor("Nevoa", CFrame.new(-100, 0.8, -37), v3(11, 1, 3))
nevoa.Rate = 18
nevoa.Lifetime = NumberRange.new(1.4, 2.2)
nevoa.Speed = NumberRange.new(1, 3)
nevoa.SpreadAngle = Vector2.new(50, 50)
nevoa.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
nevoa.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
nevoa.RotSpeed = NumberRange.new(-20, 20)
nevoa.Rotation = NumberRange.new(0, 360)

------------------------------------------------------------------ Verde

local verde = pasta("Verde")
local modelos = ServerStorage:WaitForChild("Modelos")

local raios = RaycastParams.new()
raios.FilterType = Enum.RaycastFilterType.Include
raios.FilterDescendantsInstances = { terreno }
raios.IgnoreWater = false

local function alturaDoChao(x: number, z: number): (number?, Enum.Material?)
	local bateu = workspace:Raycast(v3(x, 120, z), v3(0, -160, 0), raios)
	if bateu then
		return bateu.Position.Y, bateu.Material
	end
	return nil, nil
end

local ARVORES = { "Arvore1", "Arvore2", "Arvore3" }
local plantadas = 0
local function arvore(x: number, z: number, escala: number, qual: number?)
	local y, material = alturaDoChao(x, z)
	if not y or material ~= Enum.Material.Grass then
		return
	end
	local nome = ARVORES[qual or sorteio:NextInteger(1, 3)]
	local copia = (modelos:FindFirstChild(nome) :: Model):Clone()
	copia:ScaleTo(escala)
	copia:PivotTo(CFrame.new(x, y - 0.3, z) * CFrame.Angles(0, sorteio:NextNumber(0, 2 * math.pi), 0))
	copia.Parent = verde
	plantadas += 1
	if plantadas % 12 == 0 then
		task.wait()
	end
end

-- mata nos morros
for i = 1, 96 do
	local angulo = i / 96 * 2 * math.pi + sorteio:NextNumber(-0.03, 0.03)
	local raio = sorteio:NextNumber(156, 186)
	local x, z = math.cos(angulo) * raio * 1.04, math.sin(angulo) * raio * 0.96 - 4
	if not (x > 100 and math.abs(z) < 24) then
		arvore(x, z, sorteio:NextNumber(1.1, 1.7))
	end
end
-- bosques dentro do sítio: { x, z, escala }
for _, q in {
	{ -134, -30, 1.2 }, { -140, -6, 1 }, { -138, 46, 1.15 }, { -126, 62, 0.95 }, { -112, 74, 1.1 }, { -96, 92, 1.2 },
	{ -78, 98, 0.9 }, { -20, 112, 1.1 }, { 22, 114, 1 }, { 84, 106, 1.2 }, { 104, 96, 1 }, { 128, 80, 1.15 },
	{ 134, 46, 0.9 }, { 136, -44, 1 }, { 124, -82, 1.2 }, { 100, -100, 1 }, { 72, -112, 1.15 }, { 56, -90, 0.85 },
	{ 8, -126, 1.2 }, { -20, -124, 1 }, { -72, -130, 1.1 }, { -118, -108, 1.25 }, { -132, -78, 1.05 }, { -140, -54, 1.2 },
	{ -36, 102, 1 }, { -68, 108, 1.1 }, { 40, -124, 1.05 }, { -124, -20, 0.9 }, { 62, 56, 0.8 }, { -28, -26, 0.75 },
	{ -30, 54, 0.7 }, { 34, 50, 0.75 },
} do
	arvore(q[1], q[2], q[3])
end

-- arbustos
local VERDES = { rgb(74, 140, 62), rgb(58, 118, 52), rgb(104, 166, 76) }
for _, q in {
	{ -24, -4 }, { 4, -10 }, { -24, -40 }, { 4, -44 }, { 26, 2 }, { 46, 22 }, { 60, -2 }, { -14, 56 }, { 14, 60 }, { -30, 10 },
	{ -32, 34 }, { -42, 4 }, { -44, 44 }, { -66, 66 }, { -30, 90 }, { -64, 90 }, { 24, 68 }, { 56, 74 }, { 64, 82 }, { -64, -36 },
	{ -54, -40 }, { 12, -38 }, { -120, 40 }, { -124, -4 }, { -78, -36 }, { -72, -40 }, { 60, -84 }, { 118, 40 }, { 120, -40 },
} do
	local y, material = alturaDoChao(q[1], q[2])
	if y and material == Enum.Material.Grass then
		for k = 1, 3 do
			local t = sorteio:NextNumber(1.8, 3.2)
			local b = peca("Arbusto", verde, v3(t, t, t), CFrame.new(q[1] + (k - 2) * 1.5, y + t * 0.3, q[2] + sorteio:NextNumber(-1, 1)), VERDES[k], Enum.Material.Grass)
			b.Shape = Enum.PartType.Ball
		end
	end
end

-- flores em tufos
local CORES_DE_FLOR = { rgb(240, 110, 120), rgb(250, 205, 70), rgb(170, 130, 220), rgb(255, 250, 240), rgb(244, 150, 60) }
local function tufo(x: number, z: number)
	local cor = CORES_DE_FLOR[sorteio:NextInteger(1, #CORES_DE_FLOR)]
	for _ = 1, 4 do
		local px, pz = x + sorteio:NextNumber(-1.6, 1.6), z + sorteio:NextNumber(-1.6, 1.6)
		local y, material = alturaDoChao(px, pz)
		if y and material == Enum.Material.Grass then
			peca("Cabo", verde, v3(0.12, 0.9, 0.12), CFrame.new(px, y + 0.45, pz), rgb(80, 140, 60))
			local f = peca("Flor", verde, v3(0.55, 0.55, 0.55), CFrame.new(px, y + 1, pz), cor)
			f.Shape = Enum.PartType.Ball
		end
	end
end
for z = -60, -12, 12 do
	tufo(-18, z)
	tufo(-2, z)
end
for x = 30, 60, 10 do
	tufo(x, 2)
	tufo(x, 21)
end
for z = 50, 74, 8 do
	tufo(-8, z)
	tufo(8, z)
end
for _, q in { { -26, 14 }, { -26, 30 }, { 26, 26 }, { 14, -4 }, { -44, 60 }, { -52, 96 }, { -66, 74 }, { 20, 82 }, { 28, 108 }, { -46, -20 }, { -52, 36 } } do
	tufo(q[1], q[2])
end
task.wait()

------------------------------------------------------------------ Roças e pasto

local fazenda = pasta("Fazenda")

local function plantar(nome: string, x1: number, x2: number, z1: number, z2: number, passo: number)
	local molde = modelos:FindFirstChild(nome) :: Model?
	if not molde then
		return
	end
	local _, tamanho = molde:GetBoundingBox()
	for x = x1 + passo / 2, x2, passo do
		for z = z1 + passo / 2, z2, passo do
			local pe = molde:Clone()
			-- o pivô das plantas fica no meio
			pe:PivotTo(CFrame.new(x, tamanho.Y / 2 - 0.1, z) * CFrame.Angles(0, sorteio:NextNumber(0, 2 * math.pi), 0))
			for _, p in pe:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
				end
			end
			pe.Parent = fazenda
		end
		task.wait()
	end
end
plantar("PeDeTrigo", -59, -31, -75, -45, 4)
plantar("PeDeMilho", -27, 3, -95, -69, 4.6)

local vaca = modelos:FindFirstChild("Vaca") :: Model?
if vaca then
	for _, q in { { -92, -104, 0.6 }, { -76, -96, 2.4 }, { -96, -86, -1.2 }, { -72, -110, 3.6 } } do
		local copia = vaca:Clone()
		copia:PivotTo(CFrame.new(q[1], 0, q[2]) * CFrame.Angles(0, q[3], 0))
		for _, p in copia:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			end
		end
		copia.Parent = fazenda
	end
end

------------------------------------------------------------------ Caminhões

local cores = { rgb(31, 138, 132), rgb(244, 166, 58), rgb(76, 175, 80), rgb(90, 130, 200), rgb(150, 100, 180), rgb(228, 120, 80) }
local molde = ServerStorage.Modelos.CaminhaoGado

local function caminhonete(indice: number, posicao: Vector3, giro: number)
	local modelo = molde:Clone()
	modelo.Name = "Caminhonete" .. indice
	modelo:PivotTo(CFrame.new(posicao) * CFrame.Angles(0, giro, 0))
	for _, parte in modelo:GetDescendants() do
		if parte:IsA("BasePart") and parte:GetAttribute("Pintura") then
			parte.Color = cores[indice]
		end
	end
	local piso = modelo:FindFirstChild("Piso", true)
	piso:SetAttribute("Indice", indice)
	CollectionService:AddTag(piso, "Caminhonete")
	modelo.Parent = mapa
end

-- em fila no lado leste, de frente para a estrada (traseira virada para a praça)
for i = 1, 6 do
	caminhonete(i, v3(94, 0, -65 + (i - 1) * 26), -math.pi / 2)
end

------------------------------------------------------------------ Cozinha de brincar

-- As máquinas são as do jogo: aqui ficam só os blocos invisíveis que marcam o lugar de cada
-- uma (lobby/Treino.luau monta a arte em cima) e o trigal. A frente de cada máquina é +Z do
-- bloco; a geladeira abre para -X. A cozinha toda: x 14..80, z -80..-4 (montar-vila.luau).
local treino = pasta("Treino")
local function estacao(nome: string, tamanho: Vector3, x: number, z: number, giro: number?): Part
	local p = peca("Treino_" .. nome, treino, tamanho, CFrame.new(x, tamanho.Y / 2, z) * CFrame.Angles(0, math.rad(giro or 0), 0), rgb(255, 255, 255))
	p.Transparency = 1
	p.CanCollide = nome ~= "trigo"
	p:SetAttribute("Estacao", nome)
	CollectionService:AddTag(p, "EstacaoDeTreino")
	return p
end
-- carne: geladeira -> moedor -> fritadeira -> mesa de montagem
estacao("geladeira", v3(7, 5.6, 7), 76, -56)
estacao("moedor", v3(5, 3.4, 4.8), 77.5, -66, -90)
estacao("fritadeira", v3(9, 3.6, 4), 67, -77.5)
estacao("mesa", v3(12, 3, 4), 56, -56)
-- pão: trigo -> moinho -> mesa de massa -> forno -> mesa de montagem
estacao("trigo", v3(10, 0.6, 10), 24, -70)
estacao("moinho", v3(8, 8, 8), 22, -56)
estacao("massa", v3(9, 3, 5), 36, -76.5)
-- o forno tem o mesmo tamanho do bloco do jogo (a porta fica a +3,05 do centro)
local forno = estacao("forno", v3(10, 8, 6), 51, -76)
-- balcão, refrigerante e lixeira
estacao("balcao", v3(16, 3.2, 2.4), 47, -26)
estacao("refri", v3(3.4, 5.4, 2.4), 66, -30, -90)
estacao("lixeira", v3(3, 3.4, 3), 20, -24)
-- o forno do jogo tem a arte pronta no mapa da partida
local partida = mapas:FindFirstChild("MapaPartida")
local original = partida and partida:FindFirstChild("Forno", true)
local arte = original and original.Parent and original.Parent:FindFirstChild("FornoVisual")
if arte and original then
	local copia = arte:Clone()
	copia:PivotTo(forno.CFrame * original.CFrame:ToObjectSpace(arte:GetPivot()))
	copia.Parent = treino
end
plantar("PeDeTrigo", 19.5, 28.5, -75, -65, 2.5)
for _, filho in fazenda:GetChildren() do
	local p = filho:GetPivot().Position
	if p.X > 15 and p.X < 30 and p.Z > -76 and p.Z < -64 then
		filho:PivotTo(filho:GetPivot() + v3(0, 0.5, 0)) -- em cima do canteiro
		filho.Parent = treino
	end
end

------------------------------------------------------------------ Limites e nascimento

local limites = pasta("Limites")
local function muro(tamanho: Vector3, posicao: Vector3)
	local m = peca("Muro", limites, tamanho, CFrame.new(posicao), rgb(255, 255, 255))
	m.Transparency = 1
	m.CanCollide = true
end
muro(v3(2, 80, 290), v3(-152, 40, -5))
muro(v3(2, 80, 290), v3(152, 40, -5))
muro(v3(306, 80, 2), v3(0, 40, -144))
muro(v3(306, 80, 2), v3(0, 40, 134))

local nascimento = Instance.new("SpawnLocation")
nascimento.Anchored = true
nascimento.Size = v3(12, 1, 10)
nascimento.Position = v3(0, 0.5, 28)
nascimento.Transparency = 1
nascimento.CanCollide = false
nascimento.Duration = 0
nascimento.Parent = mapa

------------------------------------------------------------------ Guardar o relevo

task.wait()
local de, ate = Vector3int16.new(-64, -4, -64), Vector3int16.new(63, 11, 63)
local regiao = terreno:CopyRegion(Region3int16.new(de, ate))
regiao.Name = "Relevo"
regiao:SetAttribute("Canto", v3(de.X, de.Y, de.Z))
regiao.Parent = mapa
terreno:Clear()

local total = 0
for _, d in mapa:GetDescendants() do
	if d:IsA("BasePart") then
		total += 1
	end
end
return `Lobby montado: {total} peças, {plantadas} árvores`
