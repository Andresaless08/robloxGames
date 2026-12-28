-- Monta a Vila do lobby (o sítio). Uma função por objeto; cada uma vira um sub-Model da Vila.
-- Objetos: Celeiro (Oficina de Melhorias), Moinho, Silo, Espantalho, Trator, Fardos, Cerca,
-- Galinheiro, Fogueira, Ponte, Mirante, Escola (de Profissões), Patio (dos caminhões),
-- Placa (as placas de caminho), Arco (de boas-vindas), Bancos, Lampioes.
-- Uso: rodar no Studio em modo de edição. Cria `Vila` em ServerStorage.Mapas.MapaLobby,
-- apagando só a Vila anterior (o resto da pasta fica como está).
-- Para refazer um objeto só: escreva o nome dele em SOMENTE (ex.: "Moinho") e rode.
-- Tudo Anchored e só peças; enfeite sem colisão; colisão invisível onde o jogador não atravessa.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local SOMENTE: string? = nil

local rgb, v3, CF, ANG, RAD = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles, math.rad
local M = Enum.Material
local FORMA = Enum.PartType

local MADEIRA = rgb(176, 126, 78)
local MADEIRA_ESCURA = rgb(104, 70, 46)
local MADEIRA_CLARA = rgb(202, 156, 104)
local CREME = rgb(255, 246, 229)
local VINHO = rgb(186, 74, 60)
local VINHO_ESCURO = rgb(128, 46, 38)
local VERDE = rgb(31, 138, 132)
local VERDE_ESCURO = rgb(22, 98, 94)
local LARANJA = rgb(244, 166, 58)
local LATAO = rgb(201, 162, 90)
local PEDRA = rgb(233, 229, 221)
local INOX = rgb(198, 204, 210)
local INOX_ESCURO = rgb(128, 134, 142)
local PRETO = rgb(48, 44, 42)
local TIJOLO = rgb(172, 90, 68)
local TELHA = rgb(150, 60, 48)
local PAO = rgb(226, 154, 70)
local PALHA = rgb(222, 186, 96)
local VIDRO = rgb(170, 220, 235)
local NEON_QUENTE = rgb(255, 214, 140)

---------------------------------------------------------------- ferramentas

local function novo(nome: string): Model
	local m = Instance.new("Model")
	m.Name = nome
	return m
end

-- peça base: sempre ancorada, sem colisão, sem toque e sem clique
local function P(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = mat or M.SmoothPlastic
	p.Color = cor
	p.Size = tam
	p.CFrame = cf
	p.CastShadow = math.max(tam.X, tam.Y, tam.Z) > 3
	p.Parent = pai
	return p
end

-- chão ou degrau por onde se anda: tem colisão
local function piso(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material?): Part
	local p = P(pai, tam, cf, cor, mat)
	p.CanCollide = true
	return p
end

-- bloco invisível com colisão
local function invisivel(p: BasePart): BasePart
	p.Transparency = 1
	p.CanCollide = true
	return p
end

local function colisor(pai: Instance, tam: Vector3, cf: CFrame): Part
	return invisivel(P(pai, tam, cf, PEDRA))
end

-- cilindro em pé (eixo Y); cf é o centro
local function cilindro(pai: Instance, diametro: number, altura: number, cf: CFrame, cor: Color3, mat: Enum.Material?): Part
	local p = P(pai, v3(altura, diametro, diametro), cf * ANG(0, 0, RAD(90)), cor, mat)
	p.Shape = FORMA.Cylinder
	return p
end

-- cilindro com eixo X (deitado para o lado)
local function cilindroX(pai: Instance, comprimento: number, diametro: number, cf: CFrame, cor: Color3, mat: Enum.Material?): Part
	local p = P(pai, v3(comprimento, diametro, diametro), cf, cor, mat)
	p.Shape = FORMA.Cylinder
	return p
end

-- cilindro com eixo Z (aponta para frente/trás)
local function cilindroZ(pai: Instance, comprimento: number, diametro: number, cf: CFrame, cor: Color3, mat: Enum.Material?): Part
	local p = P(pai, v3(comprimento, diametro, diametro), cf * ANG(0, RAD(90), 0), cor, mat)
	p.Shape = FORMA.Cylinder
	return p
end

-- cilindro ligando dois pontos (Vector3)
local function cilindroEntre(pai: Instance, diametro: number, a: Vector3, b: Vector3, cor: Color3, mat: Enum.Material?): Part
	local meio = (a + b) / 2
	local dir = b - a
	local comp = dir.Magnitude
	local cf
	if math.abs(dir.Unit.Y) > 0.999 then
		cf = CF(meio) * ANG(0, 0, RAD(90))
	else
		cf = CFrame.lookAt(meio, b) * ANG(0, RAD(90), 0)
	end
	local p = P(pai, v3(comp, diametro, diametro), cf, cor, mat)
	p.Shape = FORMA.Cylinder
	return p
end

-- barra reta ligando dois pontos (largura e altura da seção)
local function barra(pai: Instance, a: Vector3, b: Vector3, larg: number, alt: number, cor: Color3, mat: Enum.Material?): Part
	return P(pai, v3(larg, alt, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), cor, mat)
end

local function esfera(pai: Instance, d: number, cf: CFrame, cor: Color3, mat: Enum.Material?): Part
	local p = P(pai, v3(d, d, d), cf, cor, mat)
	p.Shape = FORMA.Ball
	return p
end

-- etiqueta de parede que pode tapar a câmera (ver Cliente/Paredes.luau)
local function marcarParede(p: BasePart, eixo: string, plano: number, de: number, ate: number): BasePart
	p:SetAttribute("Eixo", eixo)
	p:SetAttribute("Plano", plano)
	p:SetAttribute("De", de)
	p:SetAttribute("Ate", ate)
	CollectionService:AddTag(p, "ParedeSome")
	return p
end

local function paredeCom(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, eixo: string?, plano: number?, de: number?, ate: number?): BasePart
	local p = P(pai, tam, cf, cor, M.WoodPlanks)
	colisor(pai, tam, cf)
	if eixo then
		marcarParede(p, eixo, plano :: number, de :: number, ate :: number)
	end
	return p
end

-- texto em uma face da peça
local function texto(parte: BasePart, face: Enum.NormalId, txt: string, cor: Color3)
	local tela = Instance.new("SurfaceGui")
	tela.Face = face
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 40
	local rotulo = Instance.new("TextLabel")
	rotulo.BackgroundTransparency = 1
	rotulo.Size = UDim2.fromScale(0.92, 0.84)
	rotulo.Position = UDim2.fromScale(0.04, 0.08)
	rotulo.Font = Enum.Font.FredokaOne
	rotulo.TextColor3 = cor
	rotulo.TextScaled = true
	rotulo.Text = txt
	rotulo.Parent = tela
	tela.Parent = parte
end

-- janela com moldura creme, vidro e divisórias; cf tem a frente (+Z local) para fora
local function janela(pai: Instance, cf: CFrame, larg: number, alt: number)
	P(pai, v3(larg + 0.6, alt + 0.6, 0.3), cf * CF(0, 0, 0.15), CREME, M.Wood)
	local vidro = P(pai, v3(larg, alt, 0.15), cf * CF(0, 0, 0.32), VIDRO, M.Glass)
	vidro.Transparency = 0.35
	P(pai, v3(0.2, alt, 0.25), cf * CF(0, 0, 0.36), CREME, M.Wood)
	P(pai, v3(larg, 0.2, 0.25), cf * CF(0, 0, 0.36), CREME, M.Wood)
end

local function luz(pai: Instance, cor: Color3, alcance: number, brilho: number)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance
	l.Brightness = brilho
	l.Shadows = false
	l.Parent = pai
	return l
end

-- lugar para sentar (Seat real, sólido)
local function assento(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material?): Seat
	local s = Instance.new("Seat")
	s.Anchored = true
	s.CanCollide = true
	s.CanTouch = true
	s.CanQuery = true
	s.CastShadow = false
	s.TopSurface = Enum.SurfaceType.Smooth
	s.BottomSurface = Enum.SurfaceType.Smooth
	s.Material = mat or M.Wood
	s.Color = cor
	s.Size = tam
	s.CFrame = cf
	s.Parent = pai
	return s
end

-- olha para o alvo, na mesma altura
local function mirar(pos: Vector3, alvo: Vector3): CFrame
	return CFrame.lookAt(pos, Vector3.new(alvo.X, pos.Y, alvo.Z))
end

-- banco de praça: frente é -Z (LookVector); cf tem o chão em y=0
local function banco(pai: Instance, cf: CFrame)
	local function q(x: number, y: number, z: number): CFrame
		return cf * CF(x, y, z)
	end
	for _, x in {-1.1, 1.1} do
		assento(pai, v3(2.0, 0.35, 1.3), q(x, 1.25, 0), MADEIRA_CLARA, M.Wood)
	end
	for _, x in {-2.0, 2.0} do
		P(pai, v3(0.25, 1.25, 1.7), q(x, 0.63, 0), PRETO, M.Metal)
		P(pai, v3(0.25, 1.9, 0.25), q(x, 1.85, 0.8), PRETO, M.Metal)
	end
	for _, y in {2.0, 2.6} do
		P(pai, v3(4.6, 0.25, 0.22), q(0, y, 0.85), MADEIRA_ESCURA, M.Wood)
	end
end

-- uma galinha de peças; cf no chão
local function galinha(pai: Instance, cf: CFrame, cor: Color3)
	local function q(x: number, y: number, z: number): CFrame
		return cf * CF(x, y, z)
	end
	esfera(pai, 1.5, q(0, 1.1, 0), cor)
	esfera(pai, 0.8, q(0.55, 1.95, 0), cor)
	P(pai, v3(0.25, 0.35, 0.5), q(0.55, 2.45, 0), VINHO)
	P(pai, v3(0.3, 0.2, 0.3), q(1.0, 1.9, 0), LARANJA)
	P(pai, v3(0.1, 0.7, 0.1), q(-0.15, 0.35, 0), LARANJA)
	P(pai, v3(0.1, 0.7, 0.1), q(0.15, 0.35, 0), LARANJA)
	P(pai, v3(0.5, 0.6, 0.25), q(-0.8, 1.6, 0) * ANG(0, 0, RAD(-25)), cor)
	P(pai, v3(0.9, 0.12, 0.8), q(-0.1, 1.7, 0), cor)
end

-- um lampião de praça: poste, lanterna de vidro neon e tampo; luz só em alguns
local function lampiao(pai: Instance, x: number, z: number, comLuz: boolean)
	cilindro(pai, 0.5, 6.6, CF(x, 3.3, z), MADEIRA_ESCURA, M.Wood)
	cilindro(pai, 1.1, 0.5, CF(x, 0.25, z), PEDRA, M.Brick)
	local cabeca = P(pai, v3(0.9, 1.2, 0.9), CF(x, 7.2, z), NEON_QUENTE, M.Neon)
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			P(pai, v3(0.14, 1.3, 0.14), CF(x + sx * 0.55, 7.2, z + sz * 0.55), PRETO, M.Metal)
		end
	end
	P(pai, v3(1.9, 0.25, 1.9), CF(x, 8.0, z), VINHO, M.Wood)
	esfera(pai, 0.5, CF(x, 8.4, z), LATAO, M.Metal)
	if comLuz then
		luz(cabeca, NEON_QUENTE, 14, 1.1)
	end
end

-- Aumenta o pé-direito em `extra`: o que vai do chão até o teto estica, o que está no alto sobe.
-- `dentro` diz quais peças são móveis de dentro (ficam onde estão).
local function levantar(m: Model, extra: number, dentro: ((BasePart) -> boolean)?)
	for _, p in m:GetDescendants() do
		if not p:IsA("BasePart") or (dentro and dentro(p)) then
			continue
		end
		local eixos = { p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector }
		local tamanho = { p.Size.X, p.Size.Y, p.Size.Z }
		local meia, emPe = 0, nil
		for i, eixo in eixos do
			meia += math.abs(eixo.Y) * tamanho[i] / 2
			if math.abs(eixo.Y) > 0.99 then
				emPe = i
			end
		end
		local baixo, topo = p.Position.Y - meia, p.Position.Y + meia
		if emPe and baixo <= 2.5 and topo >= 8.6 then
			tamanho[emPe] += extra
			p.Size = v3(tamanho[1], tamanho[2], tamanho[3])
			p.Position += v3(0, extra / 2, 0)
		elseif baixo >= 8 then
			p.Position += v3(0, extra, 0)
		end
	end
end

-- lâmpada pendurada: fio do teto até a bola acesa
local function pendurada(pai: Instance, pos: Vector3, teto: number, alcance: number, brilho: number)
	P(pai, v3(0.15, teto - pos.Y, 0.15), CF(pos.X, (teto + pos.Y) / 2, pos.Z), PRETO, M.Metal)
	cilindro(pai, 1.6, 0.4, CF(pos.X, pos.Y + 0.75, pos.Z), PRETO, M.Metal)
	local bola = esfera(pai, 1, CF(pos), NEON_QUENTE, M.Neon)
	luz(bola, NEON_QUENTE, alcance, brilho)
end

---------------------------------------------------------------- 1. Celeiro (Oficina de Melhorias)
-- centro (-10, -82); frente virada para o sul (+Z)

-- leva o celeiro para o lado sul, virado para o norte (meia volta em torno do centro antigo),
-- corrigindo as etiquetas das paredes que somem na frente da câmera
local function mudarCeleiro(m: Model)
	local T = CF(-56, 0, 92) * ANG(0, math.pi, 0) * CF(10, 0, 82)
	for _, p in m:GetDescendants() do
		if not p:IsA("BasePart") then
			continue
		end
		p.CFrame = T * p.CFrame
		local eixo = p:GetAttribute("Eixo")
		if eixo == "X" or eixo == "Z" then
			local plano, de, ate = p:GetAttribute("Plano"), p:GetAttribute("De"), p:GetAttribute("Ate")
			local espelho, aoLongo = -66, 10
			if eixo == "Z" then
				espelho, aoLongo = 10, -66
			end
			p:SetAttribute("Plano", espelho - plano)
			p:SetAttribute("De", aoLongo - ate)
			p:SetAttribute("Ate", aoLongo - de)
		end
	end
end

local function celeiro(): Model
	local m = novo("Celeiro")
	local c = CF(-10, 0, -82)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	local function b(tam: Vector3, x: number, y: number, z: number, cor: Color3, mat: Enum.Material?): Part
		return P(m, tam, q(x, y, z), cor, mat)
	end

	-- chão de tábuas (anda por cima) e degrau da entrada
	piso(m, v3(36, 0.4, 28), q(0, 0.2, 0), rgb(150, 104, 62), M.WoodPlanks)
	piso(m, v3(20, 0.4, 3), q(0, 0.2, 15.5), MADEIRA_CLARA, M.Wood)

	-- paredes vinho com colisão invisível; as que podem tapar a câmera levam ParedeSome
	paredeCom(m, v3(36, 12, 0.8), q(0, 6, -14), VINHO, "Z", -96, -28, 8)
	paredeCom(m, v3(0.8, 12, 28), q(-18, 6, 0), VINHO, "X", -28, -96, -68)
	paredeCom(m, v3(0.8, 12, 28), q(18, 6, 0), VINHO, "X", 8, -96, -68)
	paredeCom(m, v3(8, 12, 0.8), q(-14, 6, 14), VINHO, "Z", -68, -28, -20)
	paredeCom(m, v3(8, 12, 0.8), q(14, 6, 14), VINHO, "Z", -68, 0, 8)
	paredeCom(m, v3(20, 3, 0.8), q(0, 10.5, 14), VINHO, "Z", -68, -20, 0)

	-- tábuas escuras por fora
	for x = -16.5, 16.5, 3 do
		b(v3(0.25, 11.6, 0.1), x, 6, -14.45, VINHO_ESCURO, M.WoodPlanks)
	end
	for z = -12, 12, 3 do
		b(v3(0.1, 11.6, 0.25), -18.45, 6, z, VINHO_ESCURO, M.WoodPlanks)
		b(v3(0.1, 11.6, 0.25), 18.45, 6, z, VINHO_ESCURO, M.WoodPlanks)
	end

	-- empenas (triângulos laterais) feitas de tábuas empilhadas
	for yc = 12.5, 21.5, 1 do
		local meia = 14 - 1.4 * (yc - 12)
		for _, x in {-18, 18} do
			b(v3(0.8, 1, 2 * meia), x, yc, 0, VINHO, M.WoodPlanks)
		end
	end

	-- telhado de duas águas, cumeeira, beirais creme
	local inclinacao = RAD(33.7)
	P(m, v3(38, 0.6, 18.03), q(0, 17, 7.5) * ANG(inclinacao, 0, 0), TELHA, M.Slate)
	P(m, v3(38, 0.6, 18.03), q(0, 17, -7.5) * ANG(-inclinacao, 0, 0), TELHA, M.Slate)
	b(v3(38.4, 0.5, 1.0), 0, 22.2, 0, MADEIRA_ESCURA, M.Wood)
	b(v3(38.4, 1.0, 0.4), 0, 11.8, 15.4, CREME, M.Wood)
	b(v3(38.4, 1.0, 0.4), 0, 11.8, -15.4, CREME, M.Wood)

	-- mansarda (janelinha no telhado do sul)
	b(v3(5, 3.6, 4), -8, 17.6, 7.5, CREME, M.Wood)
	b(v3(2.6, 2.4, 0.12), -8, 17.5, 9.56, CREME, M.Wood)
	local vidroMansarda = b(v3(2.0, 1.8, 0.12), -8, 17.5, 9.62, VIDRO, M.Glass)
	vidroMansarda.Transparency = 0.3
	P(m, v3(5.4, 0.4, 2.4), q(-8, 20.4, 6.4) * ANG(-inclinacao, 0, 0), TELHA, M.Slate)
	P(m, v3(5.4, 0.4, 2.4), q(-8, 20.4, 8.6) * ANG(inclinacao, 0, 0), TELHA, M.Slate)

	-- janelas laterais e da frente
	for _, z in {-7, 7} do
		janela(m, q(-18.4, 6.5, z) * ANG(0, RAD(-90), 0), 3, 3.6)
		janela(m, q(18.4, 6.5, z) * ANG(0, RAD(90), 0), 3, 3.6)
	end
	janela(m, q(-14, 6.5, 14.4), 3.2, 3.4)
	janela(m, q(14, 6.5, 14.4), 3.2, 3.4)

	-- molduras da entrada e portas grandes abertas (encostadas nas paredes laterais, por dentro)
	for _, x in {-10.1, 10.1} do
		b(v3(0.6, 9, 0.5), x, 4.5, 14.3, CREME, M.Wood)
	end
	for _, x in {-17.4, 17.4} do
		b(v3(0.4, 8.6, 4), x, 4.7, 11.9, VINHO, M.WoodPlanks)
		b(v3(0.45, 0.3, 4.2), x, 9.0, 11.9, CREME, M.Wood)
		b(v3(0.45, 0.3, 4.2), x, 0.55, 11.9, CREME, M.Wood)
	end

	-- letreiro grande e lanternas
	b(v3(24.6, 0.25, 0.3), 0, 8.95, 14.6, CREME, M.Wood)
	local letreiro = b(v3(24, 2.6, 0.4), 0, 10.6, 14.6, VINHO, M.Wood)
	texto(letreiro, Enum.NormalId.Front, "OFICINA DE MELHORIAS", CREME)
	texto(letreiro, Enum.NormalId.Back, "OFICINA DE MELHORIAS", CREME)
	for _, x in {-12, 12} do
		b(v3(0.3, 0.3, 1.2), x, 7.2, 14.6, MADEIRA_ESCURA, M.Wood)
		local lampada = b(v3(0.9, 1.3, 0.9), x, 6.4, 15.1, NEON_QUENTE, M.Neon)
		b(v3(1.3, 0.25, 1.3), x, 7.2, 15.1, PRETO, M.Metal)
		luz(lampada, NEON_QUENTE, 9, 1.1)
	end

	-- chão de dentro: bancada com gavetas e morsa
	b(v3(18.2, 3.5, 2.2), -7, 1.75, -12.4, MADEIRA_ESCURA, M.Wood)
	b(v3(18.6, 0.45, 2.6), -7, 3.725, -12.3, MADEIRA_CLARA, M.Wood)
	invisivel(b(v3(18.4, 3.9, 2.6), -7, 1.95, -12.4, PEDRA))
	for _, y in {0.9, 2.4} do
		for _, x in {-13.1, -7.0, -0.9} do
			b(v3(5.6, 1.0, 0.15), x, y, -11.22, MADEIRA, M.Wood)
			esfera(m, 0.3, q(x, y, -11.05), LATAO, M.Metal)
		end
	end
	b(v3(1.8, 1.0, 1.4), -14, 4.45, -12.0, PRETO, M.Metal)
	b(v3(1.9, 0.5, 0.35), -14, 4.45, -11.0, PRETO, M.Metal)

	-- painel de ferramentas na parede de trás
	b(v3(18.2, 5.6, 0.2), -7, 7.6, -13.45, MADEIRA_CLARA, M.WoodPlanks)
	b(v3(0.3, 2.8, 0.12), -15.2, 7.5, -13.2, INOX_ESCURO, M.Metal)
	b(v3(0.3, 2.2, 0.12), -13.6, 8.0, -13.2, INOX_ESCURO, M.Metal)
	b(v3(0.22, 2.6, 0.22), -11.0, 7.4, -13.1, MADEIRA, M.Wood)
	b(v3(1.1, 0.55, 0.4), -11.0, 8.8, -13.1, PRETO, M.Metal)
	b(v3(2.8, 1.2, 0.08), -7.0, 7.6, -13.2, INOX, M.Metal)
	b(v3(0.6, 1.2, 0.25), -8.5, 7.6, -13.1, MADEIRA_ESCURA, M.Wood)
	b(v3(0.3, 3.2, 0.12), -4.4, 7.4, -13.2, LATAO, M.Metal)
	b(v3(0.8, 0.6, 0.12), -4.4, 9.0, -13.2, LATAO, M.Metal)

	-- engrenagens na parede (latão)
	local function engrenagem(cx: number, cy: number, raio: number, dentes: number)
		cilindroZ(m, 0.35, raio * 2, q(cx, cy, -13.3), LATAO, M.Metal)
		for k = 0, dentes - 1 do
			local a = k * math.pi * 2 / dentes
			b(v3(0.5, 0.5, 0.35), cx + math.cos(a) * (raio + 0.15), cy + math.sin(a) * (raio + 0.15), -13.3, LATAO, M.Metal)
		end
	end
	engrenagem(9.0, 8.2, 1.1, 8)
	engrenagem(11.6, 7.6, 0.7, 6)

	-- balcão no fundo, com sino e caixa
	b(v3(8, 3.5, 2.2), 12, 1.75, -12.4, MADEIRA_ESCURA, M.Wood)
	b(v3(8.6, 0.45, 2.7), 12, 3.725, -12.3, CREME, M.Marble)
	b(v3(7.6, 2.0, 0.2), 12, 1.6, -11.25, VINHO, M.Wood)
	invisivel(b(v3(8.4, 3.9, 2.6), 12, 1.95, -12.4, PEDRA))
	cilindro(m, 0.9, 0.15, q(14.4, 4.05, -12.4), LATAO, M.Metal)
	esfera(m, 0.7, q(14.4, 4.4, -12.4), LATAO, M.Metal)
	b(v3(1.8, 1.0, 1.2), 9.6, 4.45, -12.5, INOX, M.Metal)
	local placaBalcao = b(v3(4.4, 1.0, 0.2), 12.8, 5.0, -13.35, VINHO, M.Wood)
	texto(placaBalcao, Enum.NormalId.Back, "BALCÃO", CREME)
	texto(placaBalcao, Enum.NormalId.Front, "BALCÃO", CREME)

	-- toco com bigorna
	cilindro(m, 2.6, 2.2, q(-12, 1.5, -3), MADEIRA_ESCURA, M.Wood)
	b(v3(3.2, 1.3, 1.5), -12, 3.25, -3, INOX_ESCURO, M.Metal)
	b(v3(3.8, 0.4, 1.7), -12, 4.1, -3, INOX_ESCURO, M.Metal)
	b(v3(2.0, 0.5, 0.6), -9.6, 3.9, -3, INOX_ESCURO, M.Metal)
	invisivel(b(v3(3.8, 4.3, 2.8), -12, 2.15, -3, PEDRA))

	-- caixas empilhadas, sacos de farinha e barris
	local function caixa(x: number, y: number, z: number)
		b(v3(2.2, 2.2, 2.2), x, y, z, MADEIRA_CLARA, M.WoodPlanks)
		b(v3(2.3, 0.16, 0.12), x, y + 0.6, z - 1.13, MADEIRA_ESCURA, M.Wood)
		b(v3(2.3, 0.16, 0.12), x, y - 0.6, z - 1.13, MADEIRA_ESCURA, M.Wood)
	end
	caixa(-15.2, 1.5, 6.8)
	caixa(-15.2, 1.5, 9.2)
	caixa(-15.2, 3.7, 8.0)
	for _, p in {{-12.4, 11.0}, {-12.4, 12.9}, {-10.6, 10.2}} do
		esfera(m, 1.8, q(p[1], 1.3, p[2]), rgb(226, 205, 160), M.Fabric)
	end
	for _, p in {{2.5, 9.5}, {4.8, 10.3}} do
		cilindro(m, 2.2, 2.8, q(p[1], 1.8, p[2]), MADEIRA_ESCURA, M.Wood)
		cilindro(m, 2.3, 0.3, q(p[1], 1.0, p[2]), LATAO, M.Metal)
		cilindro(m, 2.3, 0.3, q(p[1], 2.6, p[2]), LATAO, M.Metal)
		cilindro(m, 2.0, 0.15, q(p[1], 3.25, p[2]), MADEIRA, M.Wood)
	end

	-- lugar onde o jogador chega para melhorar (sem colisão, sem aparecer)
	local posto = b(v3(6, 4, 3), -7, 2, -7.5, rgb(255, 255, 255))
	posto.Name = "PostoDeMelhorias"
	posto.Transparency = 1
	CollectionService:AddTag(posto, "PostoDeMelhorias")

	-- portas de dentro: são só visual (já estão encostadas)
	-- teto mais alto e luz por dentro
	levantar(m, 5, function(p: BasePart)
		local d = p.Position - c.Position
		return math.abs(d.X) < 17.2 and math.abs(d.Z) < 13.6 and p.Position.Y + p.Size.Y / 2 < 11
	end)
	for _, z in {-4, 7} do
		b(v3(36, 0.6, 0.6), 0, 17, z, MADEIRA_ESCURA, M.Wood)
	end
	for _, q2 in {{-9, -4}, {9, -4}, {0, 7}} do
		pendurada(m, (c * CF(q2[1], 12.5, q2[2])).Position, 17, 20, 0.6)
	end
	mudarCeleiro(m) -- centro (-56, 92)
	return m
end

---------------------------------------------------------------- 2. Cozinha de brincar
-- área x 14..80, z -80..-4 (66 × 76). As máquinas são montadas pelo jogo (lobby/Treino.luau)
-- em cima dos blocos de montar-lobby.luau; aqui ficam o piso, a parede de azulejo, o
-- pergolado, o arco de entrada e o salãozinho. Sul aberto (entrada), leste aberto de z -32 a -4
-- (caminho para os caminhões, que ficam a partir de x 87).

local function cozinhaTreino(): Model
	local m = novo("CozinhaTreino")

	-- piso: ladrilho claro; na cozinha, xadrez; no salãozinho, tábuas
	piso(m, v3(66, 0.4, 76), CF(47, 0, -42), PEDRA, M.CeramicTiles)
	local ESCURO_XADREZ = rgb(206, 198, 184)
	for i = 0, 10 do
		for j = 0, 7 do
			if (i + j) % 2 == 0 then
				P(m, v3(6, 0.05, 6), CF(17 + i * 6, 0.225, -77 + j * 6), ESCURO_XADREZ, M.CeramicTiles)
			end
		end
	end
	P(m, v3(66, 0.05, 24), CF(47, 0.225, -16), MADEIRA_CLARA, M.WoodPlanks)
	for z = -26, -6, 4 do
		P(m, v3(66, 0.07, 0.16), CF(47, 0.26, z), MADEIRA, M.Wood)
	end

	-- parede de azulejo atrás das máquinas
	P(m, v3(66, 7, 0.5), CF(47, 3.5, -80.25), CREME, M.Concrete)
	P(m, v3(66, 0.5, 0.9), CF(47, 7.25, -80.25), MADEIRA_ESCURA, M.Wood)
	for x = 14, 80, 4 do
		P(m, v3(0.1, 6.4, 0.55), CF(x, 3.6, -80.0), rgb(224, 214, 196), M.Concrete)
	end
	for y = 1.5, 6, 1.5 do
		P(m, v3(66, 0.1, 0.55), CF(47, y, -80.0), rgb(224, 214, 196), M.Concrete)
	end
	invisivel(P(m, v3(66, 14, 0.8), CF(47, 7, -80.6), PEDRA))

	-- cerquinha baixa (barreira alta e invisível por dentro)
	local function cerquinha(a: Vector3, b: Vector3)
		local n = math.floor((b - a).Magnitude / 4)
		for i = 0, n do
			P(m, v3(0.4, 1.4, 0.4), CF(a + (b - a) * (i / n) + v3(0, 0.7, 0)), MADEIRA, M.Wood)
		end
		for _, y in {0.5, 1.1} do
			barra(m, a + v3(0, y, 0), b + v3(0, y, 0), 0.3, 0.3, MADEIRA, M.Wood)
		end
		invisivel(barra(m, a + v3(0, 5, 0), b + v3(0, 5, 0), 0.5, 10, PEDRA))
	end
	cerquinha(v3(80, 0, -80), v3(80, 0, -32))
	cerquinha(v3(14, 0, -80), v3(14, 0, -46))

	-- pergolado sobre a cozinha (z -80..-60), altura 15
	for _, x in {14, 30.5, 47, 63.5, 80} do
		for _, z in {-80, -60} do
			P(m, v3(0.8, 15, 0.8), CF(x, 7.5, z), MADEIRA_ESCURA, M.Wood)
		end
		P(m, v3(0.8, 0.8, 20.8), CF(x, 15, -70), MADEIRA_ESCURA, M.Wood)
	end
	for _, z in {-80, -60} do
		P(m, v3(66.8, 0.8, 0.8), CF(47, 15.4, z), MADEIRA_ESCURA, M.Wood)
	end
	for z = -80, -60, 2.8 do
		P(m, v3(66, 0.25, 0.6), CF(47, 15.9, z), MADEIRA_CLARA, M.Wood)
	end
	for _, x in {22, 39, 55, 71} do
		pendurada(m, v3(x, 12, -68), 15.4, 14, 0.5)
	end

	-- arco de entrada no lado sul, vão de 18, com letreiro
	for _, x in {37.4, 56.6} do
		P(m, v3(1.2, 12, 1.2), CF(x, 6, -3), MADEIRA_ESCURA, M.Wood)
	end
	P(m, v3(20.4, 3, 1.2), CF(47, 13.5, -3), MADEIRA_ESCURA, M.Wood)
	local letreiro = P(m, v3(18.6, 2.6, 1.6), CF(47, 13.5, -3), VINHO, M.Wood)
	texto(letreiro, Enum.NormalId.Front, "COZINHA\nvenha brincar!", CREME)
	texto(letreiro, Enum.NormalId.Back, "COZINHA\nvenha brincar!", CREME)

	-- canteiro do trigo: terra com moldura, por cima do piso
	P(m, v3(10.6, 0.3, 10.6), CF(24, 0.3, -70), rgb(122, 88, 60), M.Ground)
	for _, lado in {-1, 1} do
		P(m, v3(11.4, 0.6, 0.4), CF(24, 0.45, -70 + lado * 5.5), MADEIRA, M.Wood)
		P(m, v3(0.4, 0.6, 10.6), CF(24 + lado * 5.5, 0.45, -70), MADEIRA, M.Wood)
	end

	-- salãozinho: mesas com banquinhos para os fregueses imaginários
	local function mesaDeSalao(x: number, z: number)
		cilindro(m, 0.7, 3, CF(x, 1.5, z), MADEIRA_ESCURA, M.Wood)
		cilindro(m, 2.2, 0.3, CF(x, 0.15, z), MADEIRA_ESCURA, M.Wood)
		cilindro(m, 4.6, 0.3, CF(x, 3.1, z), MADEIRA_CLARA, M.Wood)
		P(m, v3(1.2, 0.05, 1.2), CF(x, 3.27, z), VINHO, M.Fabric)
		for _, lado in {-1, 1} do
			cilindro(m, 1.7, 0.4, CF(x + lado * 3.3, 1.9, z), VINHO, M.Wood)
			cilindro(m, 0.4, 1.7, CF(x + lado * 3.3, 0.95, z), PRETO, M.Metal)
		end
		colisor(m, v3(4.6, 3.3, 4.6), CF(x, 1.65, z))
	end
	for _, p in {{24, -12}, {70, -12}, {24, -21}, {70, -21}} do
		mesaDeSalao(p[1], p[2])
	end

	-- enfeites nos cantos (longe das máquinas)
	local function vaso(x: number, z: number)
		cilindro(m, 1.6, 1.2, CF(x, 0.8, z), TIJOLO, M.Brick)
		esfera(m, 2.0, CF(x, 2.2, z), VERDE_ESCURO)
		esfera(m, 0.5, CF(x + 0.6, 2.6, z + 0.3), VINHO)
	end
	local function sacos(x: number, z: number)
		for _, p in {{0, 0}, {1.4, 0.3}, {0.7, -1.0}} do
			esfera(m, 1.6, CF(x + p[1], 1.0, z + p[2]), rgb(226, 205, 160), M.Fabric)
		end
	end
	local function caixotes(x: number, z: number)
		P(m, v3(2.2, 2.2, 2.2), CF(x, 1.3, z), MADEIRA_CLARA, M.WoodPlanks)
		P(m, v3(2.2, 2.2, 2.2), CF(x, 3.5, z), MADEIRA_CLARA, M.WoodPlanks)
	end
	vaso(17, -6)
	vaso(77, -6)
	sacos(17.5, -36)
	vaso(17, -42)
	caixotes(77, -46)
	return m
end

---------------------------------------------------------------- 3. Moinho
-- centro (36, -106); altura ~34; pás no lado sul (+Z), girando no eixo Z

local function moinho(): Model
	local m = novo("Moinho")
	local c = CF(36, 0, -106)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	local function raio(y: number): number
		return 6 - y * (2 / 28)
	end

	-- base de pedra e torre que afina (anéis de 2 em 2)
	cilindro(m, 13.4, 0.8, q(0, 0.4, 0), PEDRA, M.Brick)
	for i = 0, 13 do
		local y = i * 2 + 1
		cilindro(m, 2 * raio(y), 2, q(0, y, 0), PEDRA, M.Brick)
	end
	for _, y in {6, 12, 18, 24} do
		cilindro(m, 2 * raio(y) + 0.5, 0.5, q(0, y, 0), CREME, M.Brick)
	end
	invisivel(cilindro(m, 11.6, 28, q(0, 14, 0), PEDRA))

	-- porta no lado sul
	P(m, v3(2.4, 4.4, 0.3), q(0, 2.2, 6.0), MADEIRA_ESCURA, M.Wood)
	P(m, v3(2.9, 0.4, 0.35), q(0, 4.6, 6.05), CREME, M.Wood)
	for _, x in {-1.4, 1.4} do
		P(m, v3(0.4, 4.8, 0.35), q(x, 2.4, 6.05), CREME, M.Wood)
	end
	esfera(m, 0.25, q(0.8, 2.2, 6.25), LATAO, M.Metal)

	-- janelas (leste, oeste e norte)
	local r14 = raio(14)
	janela(m, q(r14, 14, 0) * ANG(0, RAD(90), 0), 1.4, 2.2)
	janela(m, q(-r14, 14, 0) * ANG(0, RAD(-90), 0), 1.4, 2.2)
	janela(m, q(0, 20, -raio(20)) * ANG(0, RAD(180), 0), 1.4, 2.2)

	-- telhado: discos que afinam até a ponta
	for i = 0, 7 do
		cilindro(m, 9.2 - i * 1.15, 0.8, q(0, 28.4 + i * 0.8, 0), TELHA, M.Slate)
	end
	cilindro(m, 9.8, 0.4, q(0, 28.2, 0), CREME, M.Wood)
	esfera(m, 0.9, q(0, 33.9, 0), LATAO, M.Metal)

	-- eixo e hélice (pás em volta do eixo Z)
	local helice = novo("Helice")
	helice.Parent = m
	local centro = q(0, 22, 8.2)
	local eixo = P(helice, v3(1.2, 1.2, 1.4), centro, MADEIRA_ESCURA, M.Wood)
	eixo.Name = "Eixo"
	helice.PrimaryPart = eixo
	cilindroZ(helice, 0.8, 2.6, centro, LATAO, M.Metal)
	for k = 0, 3 do
		local lamina = centro * ANG(0, 0, RAD(k * 90))
		P(helice, v3(0.45, 10, 0.45), lamina * CF(0, 6, 0), MADEIRA, M.Wood)
		P(helice, v3(2.6, 8.5, 0.12), lamina * CF(1.6, 5.8, 0.2), CREME, M.Fabric)
		for _, y in {3, 6, 9} do
			P(helice, v3(3.6, 0.25, 0.3), lamina * CF(0.5, y, 0), MADEIRA, M.Wood)
		end
	end
	CollectionService:AddTag(helice, "Gira")

	-- veio que liga a torre ao eixo
	local function vq(x: number, y: number, z: number): Vector3
		return (c * CF(x, y, z)).Position
	end
	cilindroEntre(m, 1.1, vq(0, 22, 4.2), vq(0, 22, 7.6), MADEIRA_ESCURA, M.Wood)
	return m
end

---------------------------------------------------------------- 4. Silo
-- centro (-40, -104); diâmetro 12, altura ~31

local function silo(): Model
	local m = novo("Silo")
	local c = CF(-40, 0, -104)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	cilindro(m, 12.8, 1.5, q(0, 0.75, 0), INOX_ESCURO, M.Metal)
	cilindro(m, 12, 24.5, q(0, 13.75, 0), INOX, M.Metal)
	for _, y in {4.5, 9.5, 14.5, 19.5, 24.5} do
		cilindro(m, 12.4, 0.5, q(0, y, 0), INOX_ESCURO, M.Metal)
	end
	esfera(m, 11.6, q(0, 25.2, 0), INOX, M.Metal)
	cilindro(m, 1.6, 1.2, q(0, 31.2, 0), INOX_ESCURO, M.Metal)

	-- escada de marinheiro do lado de fora
	for _, z in {-0.6, 0.6} do
		P(m, v3(0.25, 24.5, 0.25), q(6.25, 13.75, z), INOX_ESCURO, M.Metal)
	end
	for i = 0, 16 do
		P(m, v3(0.2, 0.2, 1.45), q(6.3, 2.0 + i * 1.45, 0), INOX_ESCURO, M.Metal)
	end
	invisivel(cilindro(m, 12, 26, q(0, 13, 0), INOX))
	return m
end

---------------------------------------------------------------- 5. Espantalho
-- centro (-45, -59), no meio do trigal

local function espantalho(): Model
	local m = novo("Espantalho")
	local c = CF(-45, 0, -59)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	P(m, v3(0.5, 8.6, 0.5), q(0, 4.3, 0), MADEIRA_ESCURA, M.Wood)
	P(m, v3(6.2, 0.4, 0.4), q(0, 6.9, 0), MADEIRA, M.Wood)
	P(m, v3(2.4, 2.8, 0.9), q(0, 6.2, 0), VINHO, M.Fabric)
	P(m, v3(2.5, 0.25, 0.95), q(0, 5.2, 0), CREME, M.Fabric)
	P(m, v3(2.5, 0.25, 0.95), q(0, 6.6, 0), CREME, M.Fabric)
	for _, x in {-1.6, 1.6} do
		P(m, v3(0.9, 2.6, 0.9), q(x, 6.0, 0), VINHO, M.Fabric)
		P(m, v3(0.3, 0.1, 0.6), q(x * 1.25, 5.0, 0.2), PALHA, M.Fabric)
	end
	P(m, v3(2.3, 2.6, 1.0), q(0, 3.4, 0), VERDE_ESCURO, M.Fabric)
	esfera(m, 1.9, q(0, 8.5, 0), PALHA, M.Fabric)
	esfera(m, 0.2, q(-0.4, 8.7, -0.95), PRETO)
	esfera(m, 0.2, q(0.4, 8.7, -0.95), PRETO)
	P(m, v3(0.5, 0.1, 0.1), q(0, 8.2, -0.95), PRETO)
	cilindro(m, 3.2, 0.2, q(0, 9.6, 0), MADEIRA_ESCURA, M.Wood)
	cilindro(m, 1.8, 1.2, q(0, 10.3, 0), MADEIRA_ESCURA, M.Wood)
	return m
end

---------------------------------------------------------------- 6. Trator
-- centro (16, -106); frente virada para o oeste (-X)

local function trator(): Model
	local m = novo("Trator")
	local c = CF(16, 0, -106) * ANG(0, RAD(90), 0)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	for _, x in {-2.1, 2.1} do
		cilindroX(m, 1.6, 6.0, q(x, 3.0, 2.4), PRETO, M.SmoothPlastic)
		cilindroX(m, 1.8, 2.4, q(x, 3.0, 2.4), LATAO, M.Metal)
		P(m, v3(2.6, 0.25, 3.6), q(x, 6.2, 2.4), VERDE_ESCURO, M.Metal)
		cilindroX(m, 1.1, 3.4, q(x * 0.9, 1.7, -4.6), PRETO, M.SmoothPlastic)
		cilindroX(m, 1.2, 1.4, q(x * 0.9, 1.7, -4.6), LATAO, M.Metal)
	end
	P(m, v3(3.6, 0.9, 7.2), q(0, 1.9, 0), VERDE, M.Metal)
	P(m, v3(3.0, 2.2, 3.6), q(0, 3.0, -1.0), VERDE, M.Metal)
	P(m, v3(2.8, 1.8, 4.8), q(0, 4.6, -3.1), VERDE, M.Metal)
	P(m, v3(2.6, 1.2, 0.2), q(0, 3.4, -5.6), PRETO, M.Metal)
	cilindroZ(m, 0.6, 1.2, q(-1.1, 4.3, -5.6), CREME)
	cilindroZ(m, 0.6, 1.2, q(1.1, 4.3, -5.6), CREME)
	cilindro(m, 0.5, 4.8, q(1.0, 4.4, -0.8), LATAO, M.Metal)
	cilindro(m, 0.75, 0.3, q(1.0, 6.95, -0.8), PRETO, M.Metal)
	P(m, v3(1.8, 0.4, 1.6), q(0, 5.0, 1.6), MADEIRA_ESCURA, M.Wood)
	P(m, v3(1.8, 1.6, 0.3), q(0, 5.9, 2.4), MADEIRA_ESCURA, M.Wood)
	P(m, v3(0.25, 2.0, 0.25), q(0, 5.8, -1.3), PRETO, M.Metal)
	cilindro(m, 2.0, 0.25, q(0, 6.9, -1.3), PRETO, M.Metal)
	P(m, v3(1.8, 0.5, 1.4), q(0, 1.2, 4.6), PRETO, M.Metal)
	invisivel(P(m, v3(4.4, 6.4, 8.6), q(0, 3.2, 0), PEDRA))
	return m
end

---------------------------------------------------------------- 7. Fardos, barris e caixotes
-- perto do celeiro, a leste

local function fardos(): Model
	local m = novo("Fardos")
	local FAIXA = rgb(110, 92, 50)
	local function fardo(x: number, y: number, z: number)
		P(m, v3(3.2, 1.5, 1.6), CF(x, y, z), PALHA, M.Fabric)
		P(m, v3(0.16, 1.56, 1.7), CF(x - 0.9, y, z), FAIXA, M.Fabric)
		P(m, v3(0.16, 1.56, 1.7), CF(x + 0.9, y, z), FAIXA, M.Fabric)
	end
	for _, x in {9.0, 12.2, 15.4} do
		fardo(x, 1.15, -74)
	end
	for _, x in {10.6, 13.8} do
		fardo(x, 2.65, -74)
	end
	fardo(12.2, 4.15, -74)
	invisivel(P(m, v3(9.6, 4.4, 1.6), CF(12.2, 2.2, -74), PEDRA))

	fardo(18.6, 1.15, -70.0)
	fardo(18.6, 1.15, -71.6)
	fardo(18.6, 2.65, -70.8)
	invisivel(P(m, v3(3.4, 3.2, 3.3), CF(18.6, 1.6, -70.8), PEDRA))

	for _, p in {{22.4, -72.2}, {24.8, -72.2}, {23.6, -74.6}} do
		cilindro(m, 2.2, 2.8, CF(p[1], 1.4, p[2]), MADEIRA_ESCURA, M.Wood)
		cilindro(m, 2.3, 0.3, CF(p[1], 0.7, p[2]), LATAO, M.Metal)
		cilindro(m, 2.3, 0.3, CF(p[1], 2.1, p[2]), LATAO, M.Metal)
		cilindro(m, 2.0, 0.15, CF(p[1], 2.88, p[2]), MADEIRA, M.Wood)
	end

	local function caixa(x: number, y: number, z: number)
		P(m, v3(2.2, 2.2, 2.2), CF(x, y, z), MADEIRA_CLARA, M.WoodPlanks)
		P(m, v3(2.3, 0.16, 0.12), CF(x, y + 0.6, z - 1.13), MADEIRA_ESCURA, M.Wood)
		P(m, v3(2.3, 0.16, 0.12), CF(x, y - 0.6, z - 1.13), MADEIRA_ESCURA, M.Wood)
	end
	caixa(14.6, 1.1, -66.5)
	caixa(16.9, 1.1, -66.5)
	caixa(15.75, 3.3, -66.5)
	m:TranslateBy(v3(-72.5, 0, 188.5)) -- continuam ao lado do celeiro
	return m
end

---------------------------------------------------------------- 8. Cerca do pasto e galinheiro

local function cerca(): Model
	local m = novo("Cerca")
	local function poste(x: number, z: number, alt: number)
		P(m, v3(0.6, alt, 0.6), CF(x, alt / 2, z), MADEIRA, M.Wood)
	end
	-- um lado: postes a cada 3 studs (sem repetir a última ponta) e dois fios
	local function lado(ax: number, az: number, bx: number, bz: number)
		local comp = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local n = math.floor(comp / 3)
		for i = 0, n - 1 do
			local t = i / n
			poste(ax + (bx - ax) * t, az + (bz - az) * t, 3.6)
		end
		for _, y in {1.2, 2.6} do
			barra(m, v3(ax, y, az), v3(bx, y, bz), 0.3, 0.3, MADEIRA, M.Wood)
		end
	end
	lado(-104, -118, -62, -118)
	lado(-62, -118, -62, -72)
	lado(-62, -72, -80, -72)
	lado(-84, -72, -104, -72)
	lado(-104, -72, -104, -118)
	poste(-80, -72, 3.6)

	-- porteira aberta no lado sul (abre para dentro do pasto)
	for _, y in {0.6, 1.9, 3.2} do
		barra(m, v3(-84, y, -72.2), v3(-84, y, -76.2), 0.3, 0.3, MADEIRA, M.Wood)
	end
	P(m, v3(0.3, 3.4, 0.3), CF(-84, 1.9, -72.2), MADEIRA, M.Wood)
	P(m, v3(0.3, 3.4, 0.3), CF(-84, 1.9, -76.2), MADEIRA, M.Wood)

	-- barreiras invisíveis (o buraco da porteira fica aberto)
	invisivel(P(m, v3(0.6, 4, 46.6), CF(-104, 2, -95), PEDRA))
	invisivel(P(m, v3(42.6, 4, 0.6), CF(-83, 2, -118), PEDRA))
	invisivel(P(m, v3(0.6, 4, 46.6), CF(-62, 2, -95), PEDRA))
	invisivel(P(m, v3(18.6, 4, 0.6), CF(-71, 2, -72), PEDRA))
	invisivel(P(m, v3(20.6, 4, 0.6), CF(-94, 2, -72), PEDRA))

	-- bebedouro de inox com água
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			P(m, v3(0.4, 1.2, 0.4), CF(-92 + sx * 3.0, 0.6, -100 + sz * 0.8), PRETO, M.Metal)
		end
	end
	P(m, v3(7.0, 1.4, 2.4), CF(-92, 1.9, -100), INOX, M.Metal)
	local agua = P(m, v3(6.4, 0.1, 1.8), CF(-92, 2.65, -100), rgb(70, 150, 210), M.Glass)
	agua.Transparency = 0.2
	invisivel(P(m, v3(7.2, 2.7, 2.6), CF(-92, 1.35, -100), PEDRA))

	-- comedouro de madeira com feno
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			P(m, v3(0.4, 1.2, 0.4), CF(-72 + sx * 2.4, 0.6, -106 + sz * 0.8), MADEIRA_ESCURA, M.Wood)
		end
	end
	P(m, v3(5.6, 0.3, 2.2), CF(-72, 1.35, -106), MADEIRA, M.Wood)
	for _, sz in {-1, 1} do
		P(m, v3(5.6, 1.6, 0.3), CF(-72, 2.3, -106 + sz * 1.0), MADEIRA, M.Wood)
	end
	for _, sx in {-1, 1} do
		P(m, v3(0.3, 1.6, 2.2), CF(-72 + sx * 2.65, 2.3, -106), MADEIRA, M.Wood)
	end
	P(m, v3(4.8, 0.6, 1.6), CF(-72, 1.9, -106), PALHA, M.Fabric)
	return m
end

local function galinheiro(): Model
	local m = novo("Galinheiro")
	local c = CF(-52, 0, -118)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	P(m, v3(6, 0.4, 5), q(0, 0.2, 0), MADEIRA_CLARA, M.Wood)
	P(m, v3(6, 3.6, 0.3), q(0, 2.2, -2.35), MADEIRA_CLARA, M.Wood)
	P(m, v3(0.3, 3.6, 5), q(-2.85, 2.2, 0), MADEIRA_CLARA, M.Wood)
	P(m, v3(0.3, 3.6, 5), q(2.85, 2.2, 0), MADEIRA_CLARA, M.Wood)
	P(m, v3(2.0, 3.6, 0.3), q(-2.0, 2.2, 2.35), MADEIRA_CLARA, M.Wood)
	P(m, v3(2.0, 3.6, 0.3), q(2.0, 2.2, 2.35), MADEIRA_CLARA, M.Wood)
	P(m, v3(2.0, 1.0, 0.3), q(0, 3.5, 2.35), MADEIRA_CLARA, M.Wood)
	P(m, v3(6.6, 0.25, 3.0), q(0, 4.8, 1.25) * ANG(RAD(32.6), 0, 0), VINHO, M.Slate)
	P(m, v3(6.6, 0.25, 3.0), q(0, 4.8, -1.25) * ANG(RAD(-32.6), 0, 0), VINHO, M.Slate)
	P(m, v3(4.5, 0.15, 0.2), q(0, 1.4, -1.9), MADEIRA, M.Wood)
	invisivel(P(m, v3(6.2, 4.0, 5.2), q(0, 2.0, 0), PEDRA))
	local cores = {CREME, LARANJA, rgb(150, 96, 52), CREME}
	for i, p in {{-4.5, 3.5}, {-3.0, 5.5}, {5.0, 4.5}, {6.5, -1.0}} do
		galinha(m, c * CF(p[1], 0, p[2]) * ANG(0, RAD(i * 70), 0), cores[i])
	end
	return m
end

---------------------------------------------------------------- 9. Fogueira
-- centro (-48, 76), raio ~18

local function fogueira(): Model
	local m = novo("Fogueira")
	local c = CF(-48, 0, 76)
	local function q(x: number, y: number, z: number): CFrame
		return c * CF(x, y, z)
	end
	local function w(x: number, y: number, z: number): Vector3
		return (c * CF(x, y, z)).Position
	end
	local function wv(v: Vector3): Vector3
		return (c * CF(v)).Position
	end

	-- anel de pedras, lenha cruzada e brasas
	for i = 0, 13 do
		local a = i * math.pi * 2 / 14
		P(m, v3(1.1, 0.7, 0.9), q(math.cos(a) * 2.6, 0.35, math.sin(a) * 2.6) * ANG(0, -a, 0), rgb(140, 136, 128), M.Slate)
	end
	cilindroEntre(m, 0.9, w(-1.8, 0.45, -1.8), w(1.8, 0.45, 1.8), MADEIRA_ESCURA, M.Wood)
	cilindroEntre(m, 0.9, w(1.8, 0.95, -1.8), w(-1.8, 0.95, 1.8), MADEIRA_ESCURA, M.Wood)
	P(m, v3(1.5, 0.35, 1.5), q(0, 0.25, 0), rgb(60, 30, 20), M.Slate)

	-- objeto de fogo (invisível) com efeito e luz laranja
	local fogo = P(m, v3(1.2, 1.2, 1.2), q(0, 0.9, 0), rgb(255, 140, 40), M.Neon)
	fogo.Name = "Fire"
	fogo.Transparency = 1
	local efeito = Instance.new("Fire")
	efeito.Heat = 9
	efeito.Size = 4
	efeito.Color = rgb(255, 120, 40)
	efeito.SecondaryColor = rgb(255, 200, 80)
	efeito.Parent = fogo
	luz(fogo, rgb(255, 150, 60), 16, 1.6)

	-- seis bancos de tronco em volta, com dois lugares cada, de frente para o fogo
	for k = 0, 5 do
		local a = k * math.pi / 3
		local px, pz = math.cos(a) * 7.2, math.sin(a) * 7.2
		local tx, tz = -math.sin(a), math.cos(a)
		cilindroEntre(m, 1.5, w(px - tx * 2, 0.75, pz - tz * 2), w(px + tx * 2, 0.75, pz + tz * 2), MADEIRA_ESCURA, M.Wood)
		for _, s in {-1, 1} do
			local pos = w(px + tx * s, 1.675, pz + tz * s)
			assento(m, v3(1.6, 0.35, 1.4), mirar(pos, c.Position), MADEIRA_CLARA, M.Wood)
		end
	end

	-- duas mesas de piquenique, com dois bancos (Seat) cada
	local function mesa(tx: number, tz: number)
		local centro = w(tx, 0, tz)
		P(m, v3(4.4, 0.3, 2.0), q(tx, 2.25, tz), MADEIRA_CLARA, M.Wood)
		for _, x in {-1.5, 1.5} do
			P(m, v3(0.25, 2.0, 2.0), q(tx + x, 1.05, tz), MADEIRA_ESCURA, M.Wood)
		end
		for _, s in {-1, 1} do
			local sp = w(tx, 1.2, tz + s * 1.6)
			assento(m, v3(4.2, 0.3, 0.9), mirar(sp, centro), MADEIRA_CLARA, M.Wood)
			for _, x in {-1.5, 1.5} do
				P(m, v3(0.25, 1.05, 0.9), q(tx + x, 0.525, tz + s * 1.6), MADEIRA_ESCURA, M.Wood)
			end
		end
	end
	mesa(-9, 7)
	mesa(12, -4)

	-- pilha de lenha e violão encostado
	for _, p in {{0.4, -0.85}, {0.4, 0}, {0.4, 0.85}, {1.1, -0.42}, {1.1, 0.42}, {1.8, 0}} do
		cilindroX(m, 3.2, 0.8, q(14, p[1], 6 + p[2]), MADEIRA, M.Wood)
	end
	local vx, vz = 17.4, 7.6
	cilindro(m, 2.3, 1.4, q(vx, 0.7, vz), rgb(170, 90, 40), M.Wood)
	cilindro(m, 1.9, 1.2, q(vx, 2.0, vz), rgb(170, 90, 40), M.Wood)
	P(m, v3(0.3, 2.6, 0.3), q(vx, 4.0, vz), MADEIRA_ESCURA, M.Wood)
	P(m, v3(0.6, 1.0, 0.25), q(vx, 6.0, vz), PRETO, M.Wood)

	-- quatro postes altos com cordões de luzes (a do meio de cada cordão ilumina)
	local postes = {{10, 10}, {-10, 10}, {-10, -10}, {10, -10}}
	for _, p in postes do
		cilindro(m, 0.8, 13, q(p[1], 6.5, p[2]), MADEIRA_ESCURA, M.Wood)
	end
	for i = 1, 4 do
		local A, B = postes[i], postes[i % 4 + 1]
		local pa = Vector3.new(A[1], 12.4, A[2])
		local pb = Vector3.new(B[1], 12.4, B[2])
		local anterior = pa
		for j = 1, 5 do
			local t = j / 6
			local base = pa:Lerp(pb, t)
			local pos = Vector3.new(base.X, 12.4 - 1.2 * math.sin(math.pi * t), base.Z)
			cilindroEntre(m, 0.12, wv(anterior), wv(pos), PRETO, M.Metal)
			local bola = esfera(m, 1.3, q(pos.X, pos.Y - 0.4, pos.Z), rgb(255, 210, 120), M.Neon)
			if j == 3 then
				luz(bola, rgb(255, 200, 120), 22, 1.2)
			end
			anterior = pos
		end
		cilindroEntre(m, 0.12, wv(anterior), wv(pb), PRETO, M.Metal)
	end
	m:TranslateBy(v3(48, 0, 14)) -- centro (0, 90), com o ranking em volta
	return m
end

---------------------------------------------------------------- 10. Ponte de madeira em arco
-- sobre o lago, eixo X em z=22, de x=-44 a -128, largura 9

local function ponte(): Model
	local m = novo("Ponte")
	local X0, COMP, ALT, Z0, LARG = -44, 84, 4.5, 22, 9
	local function altura(x: number): number
		return ALT * math.sin(math.pi * (X0 - x) / COMP)
	end

	-- tabuleiro: 42 trechos de 2 studs, cada um inclinado no seu lugar
	for i = 0, 41 do
		local xa, xb = X0 - 2 * i, X0 - 2 * (i + 1)
		local ya, yb = altura(xa), altura(xb)
		local meio = Vector3.new((xa + xb) / 2, (ya + yb) / 2 + 0.15, Z0)
		local seg = Vector3.new(xb - xa, yb - ya, 0)
		piso(m, v3(seg.Magnitude + 0.12, 0.5, LARG), CFrame.lookAt(meio, meio + seg) * ANG(0, RAD(90), 0), MADEIRA_CLARA, M.WoodPlanks)
	end

	-- pilares até y=-8 (dentro d'água)
	for k = 1, 10 do
		local x = X0 - 8 * k
		local topo = altura(x) + 0.15 - 0.25
		local alt = topo + 8
		for _, z in {Z0 - 3, Z0 + 3} do
			cilindro(m, 1.2, alt, CF(x, -8 + alt / 2, z), MADEIRA_ESCURA, M.Wood)
		end
	end

	-- corrimão dos dois lados: postes, dois fios e barreira invisível
	for _, z in {Z0 - LARG / 2 + 0.2, Z0 + LARG / 2 - 0.2} do
		local postesZ = {}
		for j = 0, 21 do
			local x = X0 - 4 * j
			local y = altura(x) + 0.4
			postesZ[j] = Vector3.new(x, y, z)
			P(m, v3(0.4, 3.6, 0.4), CF(x, y + 1.8, z), MADEIRA, M.Wood)
		end
		for j = 0, 20 do
			local a, b = postesZ[j], postesZ[j + 1]
			barra(m, a + v3(0, 3.2, 0), b + v3(0, 3.2, 0), 0.25, 0.3, MADEIRA, M.Wood)
			barra(m, a + v3(0, 1.6, 0), b + v3(0, 1.6, 0), 0.25, 0.3, MADEIRA, M.Wood)
			invisivel(barra(m, a + v3(0, 2, 0), b + v3(0, 2, 0), 0.6, 4, PEDRA))
		end
	end
	return m
end

---------------------------------------------------------------- 11. Mirante na ponta oeste
-- centro (-134, 22), 16 x 16

local function mirante(): Model
	local m = novo("Mirante")
	local mx, mz = -134, 22
	piso(m, v3(16, 0.5, 16), CF(mx, 0.15, mz), MADEIRA_CLARA, M.WoodPlanks)
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			P(m, v3(0.8, 9.6, 0.8), CF(mx + sx * 7.5, 5.2, mz + sz * 7.5), MADEIRA_ESCURA, M.Wood)
		end
	end
	P(m, v3(17, 0.6, 17), CF(mx, 10.3, mz), VINHO, M.Slate)
	local function corrimao(a: Vector3, b: Vector3)
		barra(m, a + v3(0, 1.6, 0), b + v3(0, 1.6, 0), 0.3, 0.3, MADEIRA, M.Wood)
		barra(m, a + v3(0, 3.0, 0), b + v3(0, 3.0, 0), 0.3, 0.3, MADEIRA, M.Wood)
	end
	corrimao(v3(-141.7, 0, 14.4), v3(-141.7, 0, 29.6))
	corrimao(v3(-141.6, 0, 14.4), v3(-126.4, 0, 14.4))
	corrimao(v3(-141.6, 0, 29.6), v3(-126.4, 0, 29.6))
	invisivel(P(m, v3(0.6, 4, 16.6), CF(-141.7, 2, 22), PEDRA))
	invisivel(P(m, v3(16.6, 4, 0.6), CF(-134, 2, 14.2), PEDRA))
	invisivel(P(m, v3(16.6, 4, 0.6), CF(-134, 2, 29.8), PEDRA))
	invisivel(P(m, v3(0.6, 4, 3.6), CF(-126.2, 2, 15.8), PEDRA))
	invisivel(P(m, v3(0.6, 4, 3.6), CF(-126.2, 2, 28.2), PEDRA))

	-- dois bancos olhando para o centro e uma lanterna
	banco(m, CFrame.lookAt(Vector3.new(-134, 0.4, 16.8), Vector3.new(-134, 0.4, 22)))
	banco(m, CFrame.lookAt(Vector3.new(-134, 0.4, 27.2), Vector3.new(-134, 0.4, 22)))
	local lanterna = P(m, v3(0.9, 1.0, 0.9), CF(mx, 9.4, mz), NEON_QUENTE, M.Neon)
	P(m, v3(1.2, 0.2, 1.2), CF(mx, 9.95, mz), PRETO, M.Metal)
	luz(lanterna, NEON_QUENTE, 10, 1.2)
	return m
end

---------------------------------------------------------------- 12. Escola de Profissões
-- centro (50, 94), 46 x 24; frente aberta para o norte (-Z); coordenadas do mundo

local function escola(): Model
	local m = novo("Escola")
	piso(m, v3(46, 0.8, 24), CF(50, 0, 94), MADEIRA_CLARA, M.WoodPlanks)

	-- colunas redondas (frente e fundo)
	for _, x in {28, 38, 48, 58, 68, 72} do
		for _, z in {82.8, 104.6} do
			cilindro(m, 1.7, 0.4, CF(x, 0.6, z), PEDRA, M.Marble)
			cilindro(m, 1.2, 8.5, CF(x, 5.05, z), MADEIRA_ESCURA, M.Wood)
			cilindro(m, 1.7, 0.4, CF(x, 9.5, z), MADEIRA_ESCURA, M.Wood)
		end
	end
	-- vigas da frente e do fundo, e vigas de amarração
	P(m, v3(46.8, 0.9, 0.9), CF(50, 9.8, 83), MADEIRA_ESCURA, M.Wood)
	P(m, v3(46.8, 0.9, 0.9), CF(50, 9.8, 104.6), MADEIRA_ESCURA, M.Wood)
	for _, x in {28, 38, 48, 58, 68, 72} do
		P(m, v3(0.6, 0.6, 22), CF(x, 10.1, 93.8), MADEIRA_ESCURA, M.Wood)
	end

	-- telhado de duas águas com beiral creme
	local t = math.atan(4.5 / 13.5)
	P(m, v3(48, 0.5, 14.3), CF(50, 12.25, 100.75) * ANG(t, 0, 0), VINHO, M.Slate)
	P(m, v3(48, 0.5, 14.3), CF(50, 12.25, 87.25) * ANG(-t, 0, 0), VINHO, M.Slate)
	P(m, v3(48.6, 0.5, 0.8), CF(50, 14.7, 94), MADEIRA_ESCURA, M.Wood)
	P(m, v3(48.6, 0.9, 0.4), CF(50, 9.6, 80.6), CREME, M.Wood)
	P(m, v3(48.6, 0.9, 0.4), CF(50, 9.6, 107.4), CREME, M.Wood)

	-- fundo fechado com ripas e duas janelas
	paredeCom(m, v3(46, 9.5, 0.6), CF(50, 4.75, 105.5), MADEIRA_CLARA, "Z", 105.5, 27, 73)
	for x = 28, 72, 2 do
		if math.abs(x - 40) > 2.5 and math.abs(x - 60) > 2.5 then
			P(m, v3(0.2, 7, 0.1), CF(x, 5.5, 105.9), MADEIRA_ESCURA, M.Wood)
		end
	end
	for _, x in {40, 60} do
		janela(m, CF(x, 5.5, 105.8) * ANG(0, 0, 0), 3.4, 2.6)
	end

	-- letreiro grande na frente, preso na viga por dois suportes
	local letreiro = P(m, v3(36, 1.8, 0.35), CF(50, 9.0, 82.0), VINHO, M.Wood)
	texto(letreiro, Enum.NormalId.Front, "ESCOLA DE PROFISSÕES", CREME)
	texto(letreiro, Enum.NormalId.Back, "ESCOLA DE PROFISSÕES", CREME)
	for _, x in {36, 64} do
		P(m, v3(0.35, 0.35, 0.5), CF(x, 9.6, 82.37), MADEIRA_ESCURA, M.Wood)
	end

	-- oito postos, de oeste para leste; o Papel diz o que se aprende
	local papeis = {"limpeza", "atendente", "trigo", "padeiro", "milho", "vaqueiro", "chapeiro", "montador"}
	for i, papel in papeis do
		local x = 32.5 + (i - 1) * 5
		local posto = P(m, v3(3.6, 0.8, 3.6), CF(x, 0.4, 97), MADEIRA_CLARA, M.Wood)
		posto.Name = "Posto"
		posto.CanCollide = true
		posto:SetAttribute("Papel", papel)
		CollectionService:AddTag(posto, "PostoDeClasse")
	end

	-- enfeites atrás de cada posto (z 100)
	local x1, x2, x3, x4, x5, x6, x7, x8 = 32.5, 37.5, 42.5, 47.5, 52.5, 57.5, 62.5, 67.5

	-- limpeza: vassoura e balde
	cilindro(m, 0.25, 4.2, CF(x1 - 0.9, 2.5, 100), MADEIRA, M.Wood)
	P(m, v3(1.6, 0.9, 0.5), CF(x1 - 0.9, 0.85, 100), rgb(230, 200, 120), M.Fabric)
	cilindro(m, 1.5, 1.4, CF(x1 + 0.9, 1.1, 100), VERDE, M.SmoothPlastic)
	cilindro(m, 1.6, 0.25, CF(x1 + 0.9, 1.9, 100), INOX, M.Metal)

	-- atendente: bandeja, copo e sino de balcão
	cilindro(m, 0.3, 1.0, CF(x2, 0.9, 100), INOX_ESCURO, M.Metal)
	cilindro(m, 2.2, 0.15, CF(x2, 1.5, 100), MADEIRA_CLARA, M.Wood)
	cilindro(m, 0.5, 0.7, CF(x2 - 0.5, 1.95, 100), CREME)
	cilindro(m, 0.9, 0.15, CF(x2 + 0.6, 1.6, 100), LATAO, M.Metal)
	esfera(m, 0.7, CF(x2 + 0.6, 2.0, 100), LATAO, M.Metal)

	-- trigo: feixe de hastes amarrado
	for k = 0, 8 do
		local a = k * math.pi * 2 / 9
		cilindro(m, 0.14, 2.6, CF(x3 + math.cos(a) * 0.35, 1.7, 100 + math.sin(a) * 0.35), rgb(222, 184, 96), M.SmoothPlastic)
	end
	cilindro(m, 0.95, 0.25, CF(x3, 1.4, 100), MADEIRA, M.Wood)

	-- padeiro: forno de barro com chaminé
	esfera(m, 3.0, CF(x4, 1.6, 100), TIJOLO, M.Brick)
	P(m, v3(1.3, 1.0, 0.3), CF(x4, 1.0, 98.4), PRETO, M.Metal)
	cilindro(m, 0.9, 1.4, CF(x4 + 0.9, 3.3, 100), TIJOLO, M.Brick)

	-- milho: três espigas penduradas num varal
	P(m, v3(0.25, 2.6, 0.25), CF(x5 - 1.9, 1.7, 100), MADEIRA, M.Wood)
	P(m, v3(0.25, 2.6, 0.25), CF(x5 + 1.9, 1.7, 100), MADEIRA, M.Wood)
	P(m, v3(4.2, 0.25, 0.25), CF(x5, 2.9, 100), MADEIRA, M.Wood)
	for _, dx in {-1.2, 0, 1.2} do
		cilindro(m, 0.85, 1.9, CF(x5 + dx, 1.85, 100), rgb(240, 190, 60), M.SmoothPlastic)
		cilindro(m, 0.95, 0.5, CF(x5 + dx, 0.95, 100), rgb(90, 150, 60), M.Fabric)
	end

	-- vaqueiro: laço enrolado e chapéu num cabide
	P(m, v3(0.3, 3.0, 0.3), CF(x6 + 0.6, 1.9, 100), MADEIRA, M.Wood)
	cilindro(m, 2.4, 0.18, CF(x6 + 0.6, 3.5, 100), MADEIRA_ESCURA, M.Wood)
	cilindro(m, 1.3, 0.9, CF(x6 + 0.6, 4.0, 100), MADEIRA_ESCURA, M.Wood)
	for _, y in {0.9, 1.06, 1.22} do
		cilindro(m, 1.5, 0.14, CF(x6 - 0.9, y, 100), MADEIRA, M.Wood)
	end

	-- chapeiro: chapa de ferro com espátula
	P(m, v3(2.6, 0.3, 1.6), CF(x7, 1.25, 100), INOX_ESCURO, M.Metal)
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			P(m, v3(0.2, 0.9, 0.2), CF(x7 + sx * 1.1, 0.85, 100 + sz * 0.6), PRETO, M.Metal)
		end
	end
	P(m, v3(0.5, 0.08, 0.9), CF(x7 + 1.7, 1.5, 100), INOX, M.Metal)
	P(m, v3(0.2, 0.2, 1.0), CF(x7 + 1.7, 1.52, 98.9), MADEIRA, M.Wood)

	-- montador: mesa de montagem com pães sobre um prato
	P(m, v3(3.0, 0.25, 1.6), CF(x8, 1.2, 100), MADEIRA_CLARA, M.Wood)
	for _, sx in {-1, 1} do
		P(m, v3(0.2, 0.8, 1.2), CF(x8 + sx * 1.2, 0.8, 100), MADEIRA_ESCURA, M.Wood)
	end
	cilindro(m, 1.6, 0.12, CF(x8, 1.4, 100), CREME)
	esfera(m, 1.0, CF(x8 - 0.6, 1.9, 100), PAO)
	esfera(m, 0.9, CF(x8 + 0.6, 1.85, 99.6), PAO)
	levantar(m, 5)
	for _, x in {36, 50, 64} do
		pendurada(m, v3(x, 12, 94), 19.5, 20, 0.6)
	end
	m:TranslateBy(v3(6, 0, 0))
	return m
end

---------------------------------------------------------------- 13. Pátio dos caminhões (com arco de saída)
-- vagas em x=92, z = -65..65; traseira para o oeste; números em x=112

local function patio(): Model
	local m = novo("Patio")
	local vagas = {-65, -39, -13, 13, 39, 65}

	-- poste com lanterna nas laterais entre as vagas, e cerquinha baixa (sem colisão)
	for _, z in {-78, -52, -26, 0, 26, 52, 78} do
		P(m, v3(0.5, 7.0, 0.5), CF(96, 3.5, z), MADEIRA_ESCURA, M.Wood)
		P(m, v3(1.2, 1.2, 1.2), CF(96, 7.6, z), NEON_QUENTE, M.Neon)
		P(m, v3(1.5, 0.25, 1.5), CF(96, 8.4, z), VINHO, M.Wood)
		barra(m, v3(96, 0.6, z), v3(108, 0.6, z), 0.3, 0.3, MADEIRA, M.Wood)
		barra(m, v3(96, 1.2, z), v3(108, 1.2, z), 0.3, 0.3, MADEIRA, M.Wood)
		for _, x in {102, 108} do
			P(m, v3(0.3, 1.6, 0.3), CF(x, 0.8, z), MADEIRA, M.Wood)
		end
	end

	-- número de cada vaga, em placa de madeira em pé (1 é z=-65)
	for i, zc in vagas do
		local placa = P(m, v3(0.35, 3.2, 2.6), CF(112, 2.6, zc), MADEIRA_CLARA, M.Wood)
		texto(placa, Enum.NormalId.Left, tostring(i), VINHO)
		texto(placa, Enum.NormalId.Right, tostring(i), VINHO)
		for _, dz in {-0.9, 0.9} do
			P(m, v3(0.3, 1.5, 0.3), CF(112, 0.75, zc + dz), MADEIRA, M.Wood)
		end
	end

	-- arco de saída "PARA O RESTAURANTE" em x=126, atravessado no eixo Z
	for _, z in {-12, 12} do
		P(m, v3(1.4, 13.5, 1.4), CF(126, 6.75, z), PEDRA, M.Brick)
		P(m, v3(1.8, 0.5, 1.8), CF(126, 13.2, z), CREME, M.Marble)
		invisivel(P(m, v3(1.4, 14, 1.4), CF(126, 7, z), PEDRA))
	end
	P(m, v3(1.4, 2.5, 25.4), CF(126, 14.75, 0), MADEIRA_ESCURA, M.Wood)
	local placaE = P(m, v3(0.2, 1.9, 22), CF(126.8, 14.75, 0), VINHO, M.Wood)
	texto(placaE, Enum.NormalId.Right, "PARA O RESTAURANTE", CREME)
	local placaO = P(m, v3(0.2, 1.9, 22), CF(125.2, 14.75, 0), VINHO, M.Wood)
	texto(placaO, Enum.NormalId.Left, "PARA O RESTAURANTE", CREME)
	for _, z in {-10.5, 10.5} do
		P(m, v3(1.2, 1.2, 1.2), CF(126, 16.6, z), NEON_QUENTE, M.Neon)
		P(m, v3(1.5, 0.25, 1.5), CF(126, 17.3, z), VINHO, M.Wood)
	end
	return m
end

---------------------------------------------------------------- 14. Placas de caminho
-- Uma em cada saída da praça, ao lado do caminho (nada no meio dela): a frente diz para onde o
-- caminho vai e o verso, para quem volta, aponta a praça.

local function placa(): Model
	local m = novo("Placa")
	-- {texto, pé da placa, rumo do caminho saindo da praça}
	local placas = {
		{"FAZENDA", v3(-1, 0, -7), v3(0, 0, -1)},
		{"CAMINHÕES", v3(36, 0, 21), v3(48, 0, -4)},
		{"LAGO", v3(-36, 0, 14), v3(-1, 0, 0)},
		{"FOGUEIRA E RANKING", v3(9, 0, 57), v3(0, 0, 1)},
		{"PROFISSÕES", v3(26, 0, 59), v3(30, 0, 44)},
		{"OFICINA", v3(-39, 0, 49), v3(-34, 0, 39)},
		{"COZINHA", v3(14, 0, -5), v3(16, 0, -8)},
	}
	for _, s in placas do
		local txt, pe, rumo = s[1], s[2], s[3].Unit
		local base = CFrame.lookAt(pe, pe - rumo)
		for _, x in {-3, 3} do
			P(m, v3(0.4, 4.8, 0.4), base * CF(x, 2.4, 0), MADEIRA_ESCURA, M.Wood)
		end
		P(m, v3(7.2, 1.9, 0.2), base * CF(0, 3.9, 0), CREME, M.Wood)
		local tabua = P(m, v3(6.8, 1.5, 0.35), base * CF(0, 3.9, 0), VINHO, M.Wood)
		texto(tabua, Enum.NormalId.Front, txt .. "  ↑", CREME)
		texto(tabua, Enum.NormalId.Back, "PRAÇA  ↑", CREME)
	end
	return m
end

---------------------------------------------------------------- 15. Arco de boas-vindas
-- centro (-10, -14), em cima do caminho da fazenda, atravessado no eixo X, vão de 18, altura 15

local function comLogo(parte: BasePart, face: Enum.NormalId)
	local tela = Instance.new("SurfaceGui")
	tela.Face = face
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 50
	tela.LightInfluence = 0.35 -- continua legível à noite
	local imagem = Instance.new("ImageLabel")
	imagem.BackgroundTransparency = 1
	imagem.Position = UDim2.fromScale(0.02, 0.04)
	imagem.Size = UDim2.fromScale(0.96, 0.92)
	imagem.ScaleType = Enum.ScaleType.Fit
	imagem.Image = "rbxassetid://109317060705815" -- o mesmo de Config.Logo.faixa
	imagem.Parent = tela
	tela.Parent = parte
end

local function arco(): Model
	local m = novo("Arco")
	for _, x in {-9.8, 9.8} do
		P(m, v3(1.6, 12.5, 1.6), CF(x, 6.25, -10), PEDRA, M.Brick)
	end
	P(m, v3(21.2, 2.5, 1.6), CF(0, 13.75, -10), MADEIRA, M.Wood)
	local frente = P(m, v3(19.5, 2.1, 0.3), CF(0, 13.75, -10.95), MADEIRA_ESCURA, M.Wood)
	comLogo(frente, Enum.NormalId.Front)
	local tras = P(m, v3(19.5, 2.1, 0.3), CF(0, 13.75, -9.05), MADEIRA_ESCURA, M.Wood)
	comLogo(tras, Enum.NormalId.Back)

	-- hambúrguer grande em cima: pão, carne, queijo e pão com gergelim
	local base = 15
	cilindro(m, 6.2, 0.5, CF(0, base + 0.25, -10), rgb(194, 118, 46))
	cilindro(m, 6.0, 0.9, CF(0, base + 0.95, -10), PAO)
	cilindro(m, 5.6, 0.8, CF(0, base + 1.8, -10), rgb(112, 60, 32), M.Slate)
	cilindro(m, 5.9, 0.25, CF(0, base + 2.33, -10), rgb(255, 200, 60))
	local topo = {{6.0, 17.7}, {5.6, 18.2}, {4.8, 18.7}, {3.6, 19.2}, {2.2, 19.7}}
	for _, p in topo do
		cilindro(m, p[1], 0.5, CF(0, p[2], -10), PAO)
	end
	for k = 0, 7 do
		local a = k * math.pi / 4
		esfera(m, 0.3, CF(math.cos(a) * 2.6, 18.3, -10 + math.sin(a) * 2.6), CREME)
	end
	m:TranslateBy(v3(-10, 0, -4))
	return m
end

---------------------------------------------------------------- 16. Bancos de praça (8)
-- cada banco fica ao lado do caminho (6 studs), olhando para ele

local function bancos(): Model
	local m = novo("Bancos")
	local lista = {
		{Vector3.new(36, 0, 4), Vector3.new(36, 0, 10)},
		{Vector3.new(56, 0, 16), Vector3.new(56, 0, 10)},
		{Vector3.new(-4, 0, -40), Vector3.new(-10, 0, -40)},
		{Vector3.new(-16, 0, -58), Vector3.new(-10, 0, -58)},
		{Vector3.new(6, 0, 52), Vector3.new(0, 0, 52)},
		{Vector3.new(-6, 0, 68), Vector3.new(0, 0, 68)},
		{Vector3.new(-33, 0, 28), Vector3.new(-33, 0, 22)},
		{Vector3.new(-14, 0, 14), Vector3.new(0, 0, 20)},
	}
	for _, par in lista do
		banco(m, mirar(par[1], par[2]))
	end
	return m
end

---------------------------------------------------------------- 17. Lampiões (14; 6 com luz)

local function lampioes(): Model
	local m = novo("Lampioes")
	local lista = {
		{16, 20, true}, {-16, 20, true}, {8, 0, true}, {10, 40, true},
		{-4, -14, false}, {-16, -34, false}, {-4, -62, false},
		{30, 16, true}, {46, 4, false}, {62, 16, true},
		{6, 64, false}, {-6, 46, false},
		{-30, 16, false}, {-40, 28, false},
	}
	for _, d in lista do
		lampiao(m, d[1], d[2], d[3])
	end
	return m
end

---------------------------------------------------------------- Montagem

local FUNCOES = {
	{"Celeiro", celeiro}, {"Moinho", moinho}, {"Silo", silo}, {"Espantalho", espantalho},
	{"Trator", trator}, {"Fardos", fardos}, {"Cerca", cerca}, {"Galinheiro", galinheiro},
	{"Fogueira", fogueira}, {"Ponte", ponte}, {"Mirante", mirante}, {"Escola", escola},
	{"Patio", patio}, {"Placa", placa}, {"Arco", arco}, {"Bancos", bancos}, {"Lampioes", lampioes},
	{"CozinhaTreino", cozinhaTreino},
}

local mapas = ServerStorage:FindFirstChild("Mapas")
if not mapas then
	mapas = Instance.new("Folder")
	mapas.Name = "Mapas"
	mapas.Parent = ServerStorage
end
local mapaLobby = mapas:FindFirstChild("MapaLobby")
if not mapaLobby then
	mapaLobby = Instance.new("Folder")
	mapaLobby.Name = "MapaLobby"
	mapaLobby.Parent = mapas
end

local vila = mapaLobby:FindFirstChild("Vila")
if SOMENTE == nil and vila then
	vila:Destroy()
	vila = nil
end
if not vila then
	vila = Instance.new("Model")
	vila.Name = "Vila"
	vila.Parent = mapaLobby
end

for _, par in FUNCOES do
	if SOMENTE == nil or SOMENTE == par[1] then
		local velho = vila:FindFirstChild(par[1])
		if velho then
			velho:Destroy()
		end
		local objeto = par[2]()
		objeto.Parent = vila
		task.wait()
	end
end

local pecas, luzes = 0, 0
for _, d in vila:GetDescendants() do
	if d:IsA("BasePart") then
		pecas += 1
	elseif d:IsA("PointLight") then
		luzes += 1
	end
end
return "Vila: " .. pecas .. " peças, " .. luzes .. " luzes"
