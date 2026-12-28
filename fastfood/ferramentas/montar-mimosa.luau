-- Monta a Dona Mimosa, a vaca fantasiada de festa do lobby, com a plaquinha "PRESENTE DA MIMOSA".
-- Uso: rodar no Studio (barra de comandos ou conector), no modo de edição. Refaz só o Model "Mimosa"
-- dentro de ServerStorage.Mapas.MapaLobby; o resto do lobby não é tocado.
-- Frente = +Z (olha para o ponto de nascimento). Pé em (0, 0, 13). O Posto (botão do presente)
-- fica em (0, 4, 14.5), é o PrimaryPart e tem a etiqueta "PostoDoPremio".
-- Só peças Anchored, sem colisão, exceto a "Colisao" invisível (para o jogador não atravessar).
-- Se rodar ferramentas/montar-lobby.luau de novo, ele apaga a Mimosa: rode este script depois.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local rgb, v3 = Color3.fromRGB, Vector3.new
local ORIGEM_Z = 13 -- o pé fica em z = 13; tudo é montado em volta da origem e deslocado no fim

local creme = rgb(255, 246, 229)
local verdeAz = rgb(31, 138, 132)
local verdeEscuro = rgb(22, 98, 94)
local laranja = rgb(244, 166, 58)
local preto = rgb(48, 44, 42)
local rosa = rgb(240, 150, 165)
local osso = rgb(233, 229, 221)
local madClara = rgb(202, 156, 104)
local madEscura = rgb(104, 70, 46)
local vinho = rgb(186, 74, 60)

local G = Enum.Material

local mapas = ServerStorage:FindFirstChild("Mapas")
local mapa = mapas and mapas:FindFirstChild("MapaLobby")
if not mapa then
	mapa = workspace:FindFirstChild("MapaLobby")
end
assert(mapa, "MapaLobby não achado em ServerStorage.Mapas")

local velho = mapa:FindFirstChild("Mimosa")
if velho then
	velho:Destroy()
end

local m = Instance.new("Model")
m.Name = "Mimosa"

local function solta(p: BasePart)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
end

-- peça base; tudo é montado no pai `m` com a origem em (0, 0, 0)
local function peca(nome: string, tam: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = nome
	solta(p)
	if forma then
		p.Shape = forma
	end
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = material or G.SmoothPlastic
	p.Parent = m
	return p
end

local function bloco(nome: string, tam: Vector3, pos: Vector3, cor: Color3, material: Enum.Material?, giro: CFrame?): Part
	return peca(nome, tam, CFrame.new(pos) * (giro or CFrame.new()), cor, material)
end

local function bola(nome: string, diam: number, pos: Vector3, cor: Color3, material: Enum.Material?): Part
	return peca(nome, v3(diam, diam, diam), CFrame.new(pos), cor, material, Enum.PartType.Ball)
end

-- cilindro em pé (eixo Y), centrado em `pos`
local function cilindroEmPe(nome: string, diam: number, alt: number, pos: Vector3, cor: Color3, material: Enum.Material?): Part
	return peca(nome, v3(alt, diam, diam), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, material, Enum.PartType.Cylinder)
end

-- tubo reto ligando dois pontos (para braços, chifres e rabo)
local function tubo(nome: string, a: Vector3, b: Vector3, diam: number, cor: Color3, material: Enum.Material?): Part
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	return peca(nome, v3((b - a).Magnitude, diam, diam), cf, cor, material, Enum.PartType.Cylinder)
end

-- texto das duas faces da placa: título e a linha do prêmio
local function letreiro(parte: BasePart, face: Enum.NormalId)
	local tela = Instance.new("SurfaceGui")
	tela.Face = face
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 40
	tela.Parent = parte

	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.BackgroundTransparency = 1
	titulo.Position = UDim2.fromScale(0.04, 0.1)
	titulo.Size = UDim2.fromScale(0.92, 0.42)
	titulo.Font = Enum.Font.FredokaOne
	titulo.TextColor3 = vinho
	titulo.TextScaled = true
	titulo.Text = "PRESENTE DA MIMOSA"
	titulo.Parent = tela

	local linha = Instance.new("TextLabel")
	linha.Name = "Premio"
	linha.BackgroundTransparency = 1
	linha.Position = UDim2.fromScale(0.04, 0.56)
	linha.Size = UDim2.fromScale(0.92, 0.32)
	linha.Font = Enum.Font.FredokaOne
	linha.TextColor3 = verdeEscuro
	linha.TextScaled = true
	linha.Text = "+$100 para sua equipe"
	linha.Parent = tela
end

---------------- PÉS E PERNAS: cascos pretos e calça branca
for _, s in { -1, 1 } do
	bloco("Casco", v3(1.1, 0.6, 1.5), v3(s * 0.55, 0.3, 0.2), preto)
	cilindroEmPe("Perna", 0.95, 1.45, v3(s * 0.55, 1.175, 0), creme, G.Fabric)
end

---------------- CORPO: branco com manchas pretas e avental verde-azulado
bloco("Corpo", v3(2.6, 2.2, 1.5), v3(0, 2.9, 0), creme, G.Fabric)
-- manchas (peças finas na frente, nas laterais e atrás)
bloco("Mancha", v3(0.4, 0.45, 0.06), v3(1.12, 3.3, 0.77), preto)
bloco("Mancha", v3(0.4, 0.5, 0.06), v3(-1.15, 2.2, 0.77), preto)
bloco("Mancha", v3(0.06, 0.6, 0.7), v3(1.32, 2.6, -0.3), preto)
bloco("Mancha", v3(0.06, 0.5, 0.6), v3(-1.32, 3.3, 0.2), preto)
bloco("Mancha", v3(0.8, 0.6, 0.06), v3(0.4, 3.3, -0.77), preto)
bloco("Mancha", v3(0.6, 0.5, 0.06), v3(-0.6, 2.2, -0.77), preto)
-- avental: placa, friso creme, bolso e uma faixa
bloco("Avental", v3(1.9, 2.0, 0.12), v3(0, 2.85, 0.81), verdeAz, G.Fabric)
bloco("AventalFriso", v3(1.95, 0.1, 0.14), v3(0, 3.87, 0.82), creme)
bloco("AventalFriso", v3(1.95, 0.1, 0.14), v3(0, 1.83, 0.82), creme)
for _, s in { -1, 1 } do
	bloco("AventalFriso", v3(0.1, 2.0, 0.14), v3(s * 0.93, 2.85, 0.82), creme)
end
bloco("Bolso", v3(0.9, 0.5, 0.06), v3(0, 2.2, 0.93), verdeEscuro)

---------------- BRAÇOS E LUVAS: segurando a caixa de presente
for _, s in { -1, 1 } do
	tubo("Braco", v3(s * 1.45, 3.6, 0), v3(s * 1.1, 2.9, 2.2), 0.8, creme, G.Fabric)
	bola("Luva", 0.9, v3(s * 1.1, 2.9, 2.2), creme, G.Fabric)
end

---------------- CABEÇA GRANDE DE PELÚCIA
bola("Cabeca", 2.6, v3(0, 4.8, 0), creme, G.Fabric)
-- manchas na cabeça
bola("Mancha", 0.7, v3(-0.95, 5.25, 0.55), preto, G.Fabric)
bola("Mancha", 0.7, v3(0.75, 5.5, 0.7), preto, G.Fabric)
-- focinho cor-de-rosa com narinas
peca("Focinho", v3(0.5, 1.0, 1.0), CFrame.new(0, 4.25, 1.25) * CFrame.Angles(0, math.rad(90), 0), rosa, G.SmoothPlastic, Enum.PartType.Cylinder)
for _, s in { -1, 1 } do
	bola("Narina", 0.16, v3(s * 0.22, 4.25, 1.52), preto)
	-- olhos grandes com brilho
	bola("Olho", 0.62, v3(s * 0.5, 5.0, 1.17), preto)
	bola("Brilho", 0.2, v3(s * 0.5 + 0.1, 5.14, 1.42), creme)
	-- bochechas
	bola("Bochecha", 0.42, v3(s * 0.85, 4.45, 0.95), rosa)
end

---------------- ORELHAS E CHIFRINHOS
for _, s in { -1, 1 } do
	local giro = CFrame.Angles(0, 0, math.rad(s * 20))
	bloco("Orelha", v3(1.0, 0.6, 0.18), v3(s * 1.75, 4.7, 0), creme, G.Fabric, giro)
	bloco("Orelha", v3(0.6, 0.36, 0.05), v3(s * 1.75, 4.7, 0.1), rosa, G.Fabric, giro)
	tubo("Chifre", v3(s * 1.05, 5.2, 0), v3(s * 1.6, 5.95, 0), 0.3, osso)
end

---------------- CHAPÉU DE COZINHEIRO
cilindroEmPe("Faixa", 2.0, 0.5, v3(0, 5.85, 0), verdeAz)
bola("Gorro", 2.0, v3(0, 6.6, 0), creme)

---------------- RABO com pontinha preta
tubo("Rabo", v3(0, 1.8, -0.8), v3(0.35, 1.3, -1.3), 0.22, creme, G.Fabric)
bola("PontaRabo", 0.45, v3(0.4, 1.2, -1.38), preto, G.Fabric)

---------------- CAIXA DE PRESENTE: verde-azulado, fita laranja e laço
bloco("Caixa", v3(2.0, 1.5, 1.5), v3(0, 3.0, 2.6), laranja)
bloco("Fita", v3(0.3, 1.5, 0.05), v3(0, 3.0, 3.375), verdeAz)
bloco("Fita", v3(0.3, 0.05, 1.5), v3(0, 3.775, 2.6), verdeAz)
bloco("Laco", v3(0.8, 0.48, 0.12), v3(-0.36, 4.02, 3.4), verdeAz, nil, CFrame.Angles(0, 0, math.rad(25)))
bloco("Laco", v3(0.8, 0.48, 0.12), v3(0.36, 4.02, 3.4), verdeAz, nil, CFrame.Angles(0, 0, math.rad(-25)))
bola("No", 0.34, v3(0, 3.95, 3.42), verdeAz)

---------------- PLAQUINHA DE MADEIRA ao lado (de frente para a praça), nas duas faces
-- placa: madeira, com um painel creme em cada face para o texto ler de longe
bloco("Placa", v3(6, 2.4, 0.3), v3(4.7, 4.6, 0.9), madClara, G.Wood)
bloco("Tampa", v3(6.2, 0.2, 0.36), v3(4.7, 5.9, 0.9), madEscura, G.Wood)
bloco("Pe", v3(0.4, 3.4, 0.4), v3(2.6, 1.7, 0.9), madEscura, G.Wood)
bloco("Pe", v3(0.4, 3.4, 0.4), v3(6.8, 1.7, 0.9), madEscura, G.Wood)
local painelFrente = bloco("Painel", v3(5.4, 2.0, 0.08), v3(4.7, 4.6, 1.09), creme)
local painelVerso = bloco("Painel", v3(5.4, 2.0, 0.08), v3(4.7, 4.6, 0.71), creme)
letreiro(painelFrente, Enum.NormalId.Back) -- Back = +Z, para fora da placa
letreiro(painelVerso, Enum.NormalId.Front)

---------------- COLISÃO INVISÍVEL: o jogador para na frente da caixa
local colisao = bloco("Colisao", v3(3.2, 7.6, 4.4), v3(0, 3.8, 1.3), creme)
colisao.Transparency = 1
colisao.CanCollide = true

---------------- POSTO: onde põe o botão do presente (sem colisão, sem toque, sem clique)
local posto = bloco("Posto", v3(2, 2, 2), v3(0, 4, 1.5), creme)
posto.Transparency = 1

-- desloca tudo para o pé em z = 13
for _, p in m:GetChildren() do
	p.CFrame = CFrame.new(0, 0, ORIGEM_Z) * p.CFrame
end

m.PrimaryPart = posto
CollectionService:AddTag(posto, "PostoDoPremio")
m.Parent = mapa

local contagem = 0
for _, d in m:GetDescendants() do
	if d:IsA("BasePart") then
		contagem += 1
	end
end
return "Mimosa montada: " .. contagem .. " peças, " .. string.format("%.1f", m:GetExtentsSize().Y) .. " studs de altura"
