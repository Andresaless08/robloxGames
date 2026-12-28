-- Monta o mapa de blocos da partida em ServerStorage.Mapas.MapaPartida.
-- Uso: rodar no Studio (barra de comandos ou conector), no modo de edição.
-- Apaga o mapa anterior e monta de novo. O mapa fica salvo no lugar.
-- Os scripts acham as peças pelas tags e pelos nomes em "Pontos",
-- então dá para redesenhar o mapa sem mexer no código.
-- Planta do documento 08: norte (-Z) fazenda, meio restaurante, sul rua; frigorífico além da rua.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local mapas = ServerStorage:FindFirstChild("Mapas")
if not mapas then
	mapas = Instance.new("Folder")
	mapas.Name = "Mapas"
	mapas.Parent = ServerStorage
end
for _, pai in { mapas, workspace } do
	local antigo = pai:FindFirstChild("MapaPartida")
	if antigo then
		antigo:Destroy()
	end
end

local mapa = Instance.new("Folder")
mapa.Name = "MapaPartida"

local function pasta(nome: string, pai: Instance): Folder
	local p = Instance.new("Folder")
	p.Name = nome
	p.Parent = pai
	return p
end

local function peca(nome: string, pai: Instance, tamanho: Vector3, posicao: Vector3, cor: Color3): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tamanho
	p.Position = posicao
	p.Color = cor
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

local function invisivel(nome: string, pai: Instance, posicao: Vector3): Part
	local p = peca(nome, pai, Vector3.new(1, 0.2, 1), posicao, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

local rgb = Color3.fromRGB
local v3 = Vector3.new

-- nome escrito numa face do bloco, enquanto ele não tem arte
local function escrever(parte: BasePart, texto: string, face: Enum.NormalId?)
	local tela = Instance.new("SurfaceGui")
	tela.Face = face or Enum.NormalId.Top
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 20
	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.fromScale(1, 1)
	rotulo.BackgroundTransparency = 1
	rotulo.Font = Enum.Font.FredokaOne
	rotulo.TextColor3 = rgb(58, 42, 32)
	rotulo.TextScaled = true
	rotulo.Text = texto
	rotulo.Parent = tela
	tela.Parent = parte
end

local cenario = pasta("Cenario", mapa)
local estacoes = pasta("Estacoes", mapa)
local lotes = pasta("Lotes", mapa)
local pontos = pasta("Pontos", mapa)

-- chão: cada parte com uma cor, para a planta se ler de longe
local function piso(nome: string, x1: number, x2: number, z1: number, z2: number, cor: Color3, altura: number?)
	local p = peca(nome, cenario, v3(x2 - x1, 0.2, z2 - z1), v3((x1 + x2) / 2, altura or 0.1, (z1 + z2) / 2), cor)
	p.CanCollide = false
	return p
end
local TERRA = rgb(176, 142, 100)
piso("Rua", -100, 100, 76, 90, rgb(90, 90, 95))
piso("Calcada", -72, 34, 64, 76, rgb(200, 195, 185)).Material = Enum.Material.Concrete -- liso refletia o céu
for i, x in { 56, 84 } do
	piso("Entrada_Frigorifico" .. i, x - 6, x + 6, 90, 96, rgb(90, 90, 95))
end

-- Estradas e caminhos: todos no mesmo nível (0,09 de base), para os cruzamentos não ter degrau.
-- Cada faixa lisa leva um grupo "<nome>_Detalhes" com pedrinhas e tufos (sem colisão, sem sombra).
-- Os tufos ficam do lado de fora; as pedrinhas da borda são irregulares.
local CAPIM = { rgb(92, 142, 66), rgb(74, 124, 56), rgb(110, 156, 76) }
local PEDRAS = { rgb(150, 138, 122), rgb(182, 172, 156), rgb(118, 108, 96) }

local function enfeitePeq(pai: Instance, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, forma: Enum.PartType?): Part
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
	p.CFrame = cf
	if forma then
		p.Shape = forma
	end
	p.Parent = pai
	return p
end

-- caminho de terra batida: chão de terra e, nas bordas, pedrinhas e tufos de capim
-- `evitar` são faixas de X (de, ate) onde não se põe nada nos lados que correm em X
local function caminhoDeTerra(nome: string, x1: number, x2: number, z1: number, z2: number, semente: number, evitar: { { number } })
	local base = piso(nome, x1, x2, z1, z2, TERRA, 0.09)
	base.Material = Enum.Material.Ground
	local grupo = pasta(nome .. "_Detalhes", cenario)
	local sorteio = Random.new(semente)

	local function livre(x: number): boolean
		for _, faixa in evitar do
			if x >= faixa[1] and x <= faixa[2] then
				return false
			end
		end
		return true
	end
	local function tufo(x: number, z: number)
		for _ = 1, 2 do
			local cf = CFrame.new(x + sorteio:NextNumber(-0.3, 0.3), 0.4, z + sorteio:NextNumber(-0.3, 0.3))
				* CFrame.Angles(math.rad(sorteio:NextNumber(-18, 18)), sorteio:NextNumber(0, 6.28), math.rad(sorteio:NextNumber(-18, 18)))
			enfeitePeq(grupo, "Capim", v3(0.3, 0.9, 0.06), cf, CAPIM[sorteio:NextInteger(1, #CAPIM)], Enum.Material.Grass)
		end
	end
	-- um lado comprido do caminho: `fixo` é a coordenada parada, `fora` o sentido de fora
	local function lado(fixo: number, de: number, ate: number, correX: boolean, fora: number)
		local t = de + 2
		while t < ate - 1 do
			local j1, j2 = sorteio:NextNumber(-0.5, 0.5), sorteio:NextNumber(-0.35, 0.35)
			local tam = sorteio:NextNumber(0.35, 0.7)
			local x = if correX then t + j1 else fixo + j2
			local z = if correX then fixo + j2 else t + j1
			if not correX or livre(x) then
				enfeitePeq(grupo, "Pedra", v3(tam, tam, tam), CFrame.new(x, 0.12, z), PEDRAS[sorteio:NextInteger(1, #PEDRAS)], Enum.Material.Pebble, Enum.PartType.Ball)
			end
			if sorteio:NextNumber() < 0.5 and (not correX or livre(t)) then
				local dist = fixo + fora * sorteio:NextNumber(0.9, 1.6)
				if correX then
					tufo(t, dist)
				else
					tufo(dist, t)
				end
			end
			t += 4
		end
	end

	-- as bordas compridas: a faixa é mais larga em X ou em Z
	if x2 - x1 > z2 - z1 then
		lado(z1, x1, x2, true, -1)
		lado(z2, x1, x2, true, 1)
	else
		lado(x1, z1, z2, false, -1)
		lado(x2, z1, z2, false, 1)
	end

	-- pedrinhas soltas no chão de terra
	local area = (x2 - x1) * (z2 - z1)
	for _ = 1, math.floor(area / 60) do
		local tam = sorteio:NextNumber(0.25, 0.4)
		local x = sorteio:NextNumber(x1 + 0.5, x2 - 0.5)
		local z = sorteio:NextNumber(z1 + 0.5, z2 - 0.5)
		enfeitePeq(grupo, "Pedrinha", v3(tam, tam, tam), CFrame.new(x, 0.2, z), PEDRAS[sorteio:NextInteger(1, #PEDRAS)], Enum.Material.Pebble, Enum.PartType.Ball)
	end
	return base
end

-- estrada dos caminhões: cascalho com dois sulcos de pneu e acostamento de grama
local function estrada()
	local base = piso("Estrada", 35, 45, -12, 76, rgb(150, 140, 126), 0.09)
	base.Material = Enum.Material.Ground
	local grupo = pasta("Estrada_Detalhes", cenario)
	local sorteio = Random.new(77)

	for _, x in { 37.6, 42.4 } do
		enfeitePeq(grupo, "Sulco", v3(1.4, 0.03, 88), CFrame.new(x, 0.2, 32), rgb(94, 90, 84), Enum.Material.Ground)
	end
	-- acostamento: uma faixa de cada lado (o trecho do oeste pula a saída da cozinha, em z 13 a 21)
	for _, faixa in { { 45, 47, -12, 76 }, { 33, 35, -12, 23 }, { 33, 35, 31, 76 } } do
		piso("Acostamento", faixa[1], faixa[2], faixa[3], faixa[4], rgb(112, 150, 72), 0.07).Material = Enum.Material.Grass
	end
	-- cascalho solto na pista e pedras na beira (a área da doca fica livre)
	for _ = 1, 55 do
		local tam = sorteio:NextNumber(0.25, 0.45)
		local x, z = sorteio:NextNumber(35.6, 44.4), sorteio:NextNumber(-11, 75)
		if not (z < -1 and x > 35 and x < 45) then
			enfeitePeq(grupo, "Cascalho", v3(tam, tam, tam), CFrame.new(x, 0.2, z), PEDRAS[sorteio:NextInteger(1, #PEDRAS)], Enum.Material.Pebble, Enum.PartType.Ball)
		end
	end
	for _, x in { 35, 45 } do
		for z = -10, 74, 6 do
			local tam = sorteio:NextNumber(0.35, 0.63)
			enfeitePeq(grupo, "PedraBeira", v3(tam, tam, tam), CFrame.new(x + sorteio:NextNumber(-0.3, 0.3), 0.12, z + sorteio:NextNumber(-1, 1)), PEDRAS[sorteio:NextInteger(1, #PEDRAS)], Enum.Material.Pebble, Enum.PartType.Ball)
		end
	end
	return base
end
estrada()

-- os caminhos de terra (o do norte começa na borda do caminho dos campos, sem sobrepor)
caminhoDeTerra("CaminhoNorte", -8, 0, -57, 6, 11, {})
caminhoDeTerra("CaminhoCampos", -92, 92, -63, -57, 12, { { -9, 1 }, { -38, -29 } })
caminhoDeTerra("CaminhoPasto", 0, 66, -22, -16, 13, {})
caminhoDeTerra("CaminhoCarne", 22, 35, 23, 31, 14, {})
caminhoDeTerra("CaminhoTrigo", -37, -30, -57, 6, 15, {}) -- porteira do trigo até o moinho

------------------------------------------------------------------ Restaurante
-- Paredes altas (13) com tijolo por fora, lambri e reboco por dentro, janelas e portas.
-- Peças com a etiqueta `ParedeSome` ficam transparentes no aparelho do jogador quando
-- estão entre a câmera e o personagem (Cliente/Paredes).

local TIJOLO = rgb(172, 90, 68)
local REBOCO = rgb(244, 234, 212)
local LAMBRI = rgb(148, 102, 68)
local FRISO = rgb(100, 70, 48)
local TEAL = rgb(31, 138, 132)
local TEAL_ESCURO = rgb(22, 98, 94)
local CREME = rgb(255, 246, 229)
local VINHO = rgb(186, 74, 60)
local ESCURO = rgb(48, 44, 42)
local INOX = rgb(198, 204, 210)
local LATAO = rgb(201, 162, 90)
local ALTURA = 16

local predio = pasta("Restaurante", cenario)

local function enfeite(nome: string, tamanho: Vector3, posicao: Vector3, cor: Color3, material: Enum.Material?): Part
	local p = peca(nome, predio, tamanho, posicao, cor)
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

local function cilindro(nome: string, diametro: number, altura: number, posicao: Vector3, cor: Color3, material: Enum.Material?): Part
	local p = enfeite(nome, v3(altura, diametro, diametro), posicao, cor, material)
	p.Shape = Enum.PartType.Cylinder
	p.Orientation = v3(0, 0, 90)
	return p
end

-- `eixo` é o que a parede atravessa ("X" ou "Z"), `plano` é onde ela está nesse eixo.
local function some(p: BasePart, eixo: string, plano: number, de: number, ate: number)
	p:SetAttribute("Eixo", eixo)
	p:SetAttribute("Plano", plano)
	p:SetAttribute("De", de)
	p:SetAttribute("Ate", ate)
	CollectionService:AddTag(p, "ParedeSome")
end

-- `dentro` = para que lado do eixo fica o salão (0: parede interna, com os dois lados de dentro)
type Muro = { eixo: string, plano: number, dentro: number, de: number, ate: number, foraDe: number, foraAte: number }

-- pedaço de parede de `a` até `b` (ao longo dela), de y1 a y2, afastado `desvio` do meio
local function placa(m: Muro, a: number, b: number, y1: number, y2: number, desvio: number, espessura: number, cor: Color3, material: Enum.Material?): Part
	local comprimento, altura = b - a, y2 - y1
	local p
	if m.eixo == "Z" then
		p = peca("Parede", predio, v3(comprimento, altura, espessura), v3((a + b) / 2, (y1 + y2) / 2, m.plano + desvio), cor)
	else
		p = peca("Parede", predio, v3(espessura, altura, comprimento), v3(m.plano + desvio, (y1 + y2) / 2, (a + b) / 2), cor)
	end
	p.Material = material or Enum.Material.SmoothPlastic
	some(p, m.eixo, m.plano, m.foraDe, m.foraAte)
	return p
end

local function friso(m: Muro, a: number, b: number, y1: number, y2: number, desvio: number, espessura: number, cor: Color3, material: Enum.Material?)
	local p = placa(m, a, b, y1, y2, desvio, espessura, cor, material)
	p.CanCollide = false
	p.CanQuery = false
end

local function trecho(m: Muro, a: number, b: number, y1: number, y2: number)
	local lados = if m.dentro == 0 then { -1, 1 } else { m.dentro }
	if m.dentro ~= 0 then
		local fa = if a == m.de then m.foraDe else a
		local fb = if b == m.ate then m.foraAte else b
		placa(m, fa, fb, y1, y2, -m.dentro * 0.25, 0.5, TIJOLO, Enum.Material.Brick)
	end
	for _, lado in lados do
		if y1 < 4 then
			placa(m, a, b, y1, math.min(y2, 4), lado * 0.25, 0.5, LAMBRI, Enum.Material.WoodPlanks)
		end
		if y2 > 4 then
			placa(m, a, b, math.max(y1, 4), y2, lado * 0.25, 0.5, REBOCO, Enum.Material.Plaster)
		end
		if y1 == 0 then
			friso(m, a, b, 0, 0.45, lado * 0.54, 0.12, FRISO, Enum.Material.Wood)
			friso(m, a, b, 3.9, 4.15, lado * 0.54, 0.12, FRISO, Enum.Material.Wood)
		end
	end
end

local function janela(m: Muro, a: number, b: number)
	trecho(m, a, b, 0, 3.5)
	trecho(m, a, b, 12.5, ALTURA)
	local vidro = placa(m, a, b, 3.5, 12.5, 0, 0.2, rgb(188, 222, 240), Enum.Material.Glass)
	vidro.Transparency = 0.6
	local meio = (a + b) / 2
	friso(m, a - 0.3, b + 0.3, 3.3, 3.65, 0, 1.5, CREME)
	friso(m, a - 0.2, b + 0.2, 12.35, 12.7, 0, 1.2, CREME)
	friso(m, a - 0.15, a + 0.2, 3.6, 12.4, 0, 1.2, CREME)
	friso(m, b - 0.2, b + 0.15, 3.6, 12.4, 0, 1.2, CREME)
	friso(m, meio - 0.09, meio + 0.09, 3.6, 12.4, 0, 0.36, CREME)
	friso(m, a, b, 7.92, 8.1, 0, 0.36, CREME)
end

local function porta(m: Muro, a: number, b: number)
	trecho(m, a, b, 11, ALTURA)
	friso(m, a - 0.3, a + 0.1, 0, 11, 0, 1.25, TEAL)
	friso(m, b - 0.1, b + 0.3, 0, 11, 0, 1.25, TEAL)
	friso(m, a - 0.3, b + 0.3, 10.9, 11.45, 0, 1.3, TEAL)
end

-- `vaos` em ordem: {"porta" | "janela" | "balcao", a, b}
local function muro(m: Muro, vaos: { { any } }, cornija: number)
	local de = m.de
	for _, vao in vaos do
		local tipo, a, b = vao[1], vao[2], vao[3]
		if a > de then
			trecho(m, de, a, 0, ALTURA)
		end
		if tipo == "porta" then
			porta(m, a, b)
		elseif tipo == "janela" then
			janela(m, a, b)
		else
			trecho(m, a, b, 9, ALTURA) -- a fachada em cima do balcão
		end
		de = b
	end
	if m.ate > de then
		trecho(m, de, m.ate, 0, ALTURA)
	end
	friso(m, m.foraDe, m.foraAte, ALTURA, cornija, 0, 1.4, TEAL)
	-- ninguém pula por cima
	local barreira = placa(m, m.foraDe, m.foraAte, cornija, 28, 0, 1, rgb(255, 255, 255))
	barreira.Name = "Barreira"
	barreira.Transparency = 1
	barreira.CastShadow = false
	CollectionService:RemoveTag(barreira, "ParedeSome")
end

local norte: Muro = { eixo = "Z", plano = 20, dentro = 1, de = -67.5, ate = 21.5, foraDe = -68.5, foraAte = 22.5 }
local sul: Muro = { eixo = "Z", plano = 64, dentro = -1, de = -67.5, ate = 21.5, foraDe = -68.5, foraAte = 22.5 }
local oeste: Muro = { eixo = "X", plano = -68, dentro = 1, de = 20, ate = 64, foraDe = 20, foraAte = 64 }
local leste: Muro = { eixo = "X", plano = 22, dentro = -1, de = 20, ate = 64, foraDe = 20, foraAte = 64 }
local divisa: Muro = { eixo = "X", plano = -14, dentro = 0, de = 20, ate = 64, foraDe = 20, foraAte = 64 }

-- um pé-direito alto: janelas e portas grandes. Portas: a da fazenda (norte), a da frente (entrada),
-- a da direita (saída) e a do caminhão de carne (leste).
muro(norte, { { "janela", -63, -55 }, { "janela", -49, -41 }, { "janela", -35, -27 }, { "janela", -22, -16 }, { "porta", 10, 18 } }, 16.6)
muro(sul, { { "porta", -64, -57 }, { "janela", -53, -45 }, { "janela", -41, -33 }, { "porta", -25.5, -15.5 }, { "janela", -11, -3 }, { "janela", 1, 9 }, { "janela", 13, 19 } }, 16.6)
muro(oeste, { { "janela", 24, 34 }, { "janela", 38, 48 }, { "janela", 52, 62 } }, 16.56)
muro(leste, { { "porta", 23, 31 }, { "janela", 57.5, 62.5 } }, 16.56)
-- divisa entre o salão e a cozinha: passagem dos funcionários e o balcão virado para o salão
muro(divisa, { { "porta", 39.5, 46 }, { "balcao", 46, 64 } }, 16.52)

-- entre o tampo do balcão e a parede de cima não se passa
local barreira = enfeite("BarreiraDoBalcao", v3(3.6, 5.4, 18), v3(-14, 6.3, 55), rgb(255, 255, 255))
barreira.Transparency = 1
barreira.CanCollide = true
barreira.CastShadow = false
barreira.CastShadow = false

------------------------------------------------------------------ Fachada do balcão

local function daFachada(p: BasePart): BasePart
	some(p, "X", -14, 46, 64)
	return p
end

local function cartaz(nome: string, tamanho: Vector3, posicao: Vector3, fundo: Color3, texto: string, cor: Color3, face: Enum.NormalId): Part
	local p = enfeite(nome, tamanho, posicao, fundo)
	escrever(p, texto, face)
	local tela = p:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
	tela.PixelsPerStud = 40;
	(tela:FindFirstChildOfClass("TextLabel") :: TextLabel).TextColor3 = cor
	return p
end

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

-- parede do balcão, do lado do salão: moldura, logo e cartazes por cima do balcão
daFachada(enfeite("Moldura", v3(0.12, 2.5, 14), v3(-14.56, 13.4, 55), LATAO, Enum.Material.Metal))
comLogo(daFachada(enfeite("Letreiro", v3(0.14, 2, 13.4), v3(-14.64, 13.4, 55), ESCURO)), Enum.NormalId.Left)
daFachada(cartaz("Cardapio", v3(0.14, 3, 6), v3(-14.6, 11, 49.5), ESCURO, "CARDÁPIO\n🍔 Hambúrguer\npão + carne", CREME, Enum.NormalId.Left))
daFachada(cartaz("Retirada", v3(0.14, 3, 6), v3(-14.6, 11, 60.5), ESCURO, "PEÇA AQUI\ne retire\nno balcão", CREME, Enum.NormalId.Left))

-- lâmpadas penduradas em cima do balcão, do lado do salão
for _, z in { 50, 59 } do
	enfeite("Fio", v3(0.08, 1.4, 0.08), v3(-17.5, 15.3, z), ESCURO)
	cilindro("Cupula", 1.3, 0.45, v3(-17.5, 14.5, z), TEAL, Enum.Material.Metal)
	local bulbo = enfeite("Bulbo", v3(0.45, 0.45, 0.45), v3(-17.5, 14.2, z), rgb(255, 226, 170), Enum.Material.Neon)
	bulbo.Shape = Enum.PartType.Ball
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 214, 160)
	luz.Range = 9
	luz.Brightness = 0.6
	luz.Parent = bulbo
end

------------------------------------------------------------------ Frente para a rua

local placaDaRua = enfeite("PlacaDaRua", v3(16, 2.4, 0.3), v3(-20.5, 14.2, 64.75), ESCURO)
comLogo(placaDaRua, Enum.NormalId.Back)
some(placaDaRua, "Z", 64, -68.5, 22.5)
local placaDaSaida = enfeite("PlacaDaSaida", v3(8, 1.6, 0.3), v3(-60.5, 12.6, 64.75), ESCURO)
escrever(placaDaSaida, "SAÍDA", Enum.NormalId.Back)
some(placaDaSaida, "Z", 64, -68.5, 22.5)

-- toldos listrados em cima das duas portas da frente
local function toldo(x0: number, n: number, cor1: Color3)
	for i = 0, n - 1 do
		local x = x0 + i * 2
		local cor = if i % 2 == 0 then cor1 else CREME
		local pano = enfeite("ToldoDaPorta", v3(2, 0.18, 2.2), v3(x, 11.6, 65.4), cor, Enum.Material.Fabric)
		pano.CFrame = CFrame.new(x, 11.6, 65.4) * CFrame.Angles(math.rad(20), 0, 0)
		some(pano, "Z", 64, -68.5, 22.5)
	end
end
toldo(-24.5, 5, TEAL)
toldo(-63, 4, VINHO)

-- lanternas do lado de fora: quem acende à noite é o aparelho do jogador
for _, lugar in { { -66.2, 64.85 }, { -49, 64.85 }, { -37, 64.85 }, { -28.5, 64.85 }, { -12.5, 64.85 }, { 3.5, 64.85 }, { 20.5, 64.85 } } do
	local vidro = enfeite("Lanterna", v3(0.7, 1, 0.7), v3(lugar[1], 7.6, lugar[2]), rgb(255, 214, 140))
	vidro.CastShadow = false
	some(vidro, "Z", 64, -68.5, 22.5)
	some(enfeite("Chapeu", v3(1, 0.2, 1), v3(lugar[1], 8.2, lugar[2]), ESCURO, Enum.Material.Metal), "Z", 64, -68.5, 22.5)
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 196, 120)
	luz.Range = 16
	luz.Brightness = 0.8
	luz.Enabled = false
	luz.Parent = vidro
	CollectionService:AddTag(vidro, "LuzDaNoite")
end

------------------------------------------------------------------ Piso

-- cozinha: ladrilho de inox em xadrez
local pisoCozinha = piso("PisoCozinha", -14, 22, 20, 64, rgb(168, 174, 180))
pisoCozinha.Material = Enum.Material.CeramicTiles
for coluna = 0, 8 do
	for linha = 0, 10 do
		if (coluna + linha) % 2 == 0 then
			enfeite("Xadrez", v3(4, 0.04, 4), v3(-12 + coluna * 4, 0.2, 22 + linha * 4), rgb(112, 120, 128), Enum.Material.CeramicTiles)
		end
	end
end
-- salão: tábuas de madeira
local pisoSalao = piso("PisoSalao", -68, -14, 20, 64, rgb(160, 112, 74))
pisoSalao.Material = Enum.Material.WoodPlanks

-- faixa quadriculada na frente do balcão (do lado do salão)
for coluna = 0, 8 do
	for linha = 0, 1 do
		local cor = if (coluna + linha) % 2 == 0 then CREME else TEAL
		enfeite("Ladrilho", v3(1.1, 0.06, 2), v3(-16.65 - linha * 1.1, 0.22, 47 + coluna * 2), cor, Enum.Material.CeramicTiles)
	end
end

local capacho = enfeite("Capacho", v3(3.4, 0.06, 10), v3(-20.5, 0.29, 61.6), VINHO, Enum.Material.Fabric)
capacho.Orientation = v3(0, 90, 0)
escrever(capacho, "BEM-VINDO")

------------------------------------------------------------------ Vigas e luminárias

for _, z in { 30, 42, 54 } do
	local viga = enfeite("Viga", v3(90, 0.55, 0.6), v3(-23, 15.4, z), FRISO, Enum.Material.Wood)
	some(viga, "Y", 12, -68, 22)
end

for _, lugar in { { -58, 32 }, { -42, 32 }, { -26, 32 }, { -58, 52 }, { -42, 52 }, { -26, 52 }, { -4, 32 }, { 12, 32 }, { -4, 52 }, { 12, 52 } } do
	local x, z = lugar[1], lugar[2]
	for _, p in
		{
			enfeite("Fio", v3(0.09, 2.8, 0.09), v3(x, 14.65, z), ESCURO),
			cilindro("Cupula", 1.9, 0.5, v3(x, 13.1, z), TEAL, Enum.Material.Metal),
			cilindro("Topo", 0.9, 0.4, v3(x, 13.5, z), TEAL_ESCURO, Enum.Material.Metal),
		}
	do
		some(p, "Y", 12, -68, 22)
	end
	local bulbo = enfeite("Bulbo", v3(0.55, 0.55, 0.55), v3(x, 12.75, z), rgb(255, 226, 170), Enum.Material.Neon)
	bulbo.Shape = Enum.PartType.Ball
	some(bulbo, "Y", 12, -68, 22)
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 214, 160)
	luz.Range = 19
	luz.Brightness = 0.7
	luz.Parent = bulbo
end

------------------------------------------------------------------ Decoração

-- arandelas nas paredes do salão
for _, lugar in { { -67.3, 36, "X", -68 }, { -67.3, 50, "X", -68 }, { -43, 63.3, "Z", 64 }, { -29.5, 63.3, "Z", 64 } } do
	local x, z = lugar[1] :: number, lugar[2] :: number
	local base = enfeite("Arandela", v3(0.5, 0.3, 0.5), v3(x, 6.6, z), LATAO, Enum.Material.Metal)
	local cupula = enfeite("Cupula", v3(0.6, 0.8, 0.6), v3(x, 7.15, z), rgb(255, 226, 170), Enum.Material.Neon)
	cupula.Transparency = 0.15
	for _, p in { base, cupula } do
		some(p, lugar[3] :: string, lugar[4] :: number, if lugar[3] == "X" then 20 else -68.5, if lugar[3] == "X" then 64 else 22.5)
	end
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 204, 140)
	luz.Range = 11
	luz.Brightness = 0.6
	luz.Parent = cupula
end

-- quadros entre as janelas da parede oeste
for _, lugar in { { -67.45, 36, "🍔" }, { -67.45, 50, "🌽" } } do
	local x, z = lugar[1] :: number, lugar[2] :: number
	local moldura = enfeite("Moldura", v3(0.16, 3.2, 3.2), v3(x, 7.3, z), FRISO, Enum.Material.Wood)
	local quadro = enfeite("Quadro", v3(0.18, 2.7, 2.7), v3(x + 0.04, 7.3, z), CREME)
	escrever(quadro, lugar[3] :: string, Enum.NormalId.Right)
	some(moldura, "X", -68, 20, 64)
	some(quadro, "X", -68, 20, 64)
end

-- vasos de planta nos cantos
for _, lugar in { { -66, 22 }, { -66, 61.6 }, { -16.4, 22 } } do
	local x, z = lugar[1], lugar[2]
	local vaso = cilindro("Vaso", 2, 2, v3(x, 1, z), rgb(176, 96, 66))
	vaso.CanCollide = true
	cilindro("Terra", 1.75, 0.1, v3(x, 2.02, z), rgb(90, 62, 42))
	for _, folha in { { 0, 3.3, 0, 2.2 }, { 0.6, 2.8, 0.3, 1.4 }, { -0.6, 2.9, -0.2, 1.5 }, { 0.1, 4.2, -0.2, 1.4 } } do
		local bola = enfeite("Folhas", v3(folha[4], folha[4], folha[4]), v3(x + folha[1], folha[2], z + folha[3]), rgb(70, 140, 72), Enum.Material.Grass)
		bola.Shape = Enum.PartType.Ball
	end
end

------------------------------------------------------------------ Móveis da cozinha
-- a arte e o estoque deles (partida/Moveis e Fritadeira) são montados com o jogo rodando

local camara = peca("CamaraFria", cenario, v3(5, 8.2, 7.4), v3(18.8, 4.1, 42), rgb(225, 240, 248))
escrever(camara, "GELADEIRA")
CollectionService:AddTag(camara, "DocaCarne") -- o caminhão entrega as caixas aqui

local armario = peca("Prateleira", cenario, v3(3.2, 4, 9), v3(-11.6, 2, 33), rgb(160, 120, 85))
escrever(armario, "PÃES")
CollectionService:AddTag(armario, "Armario")

-- lixeira de salão: canto noroeste (x -27.6, z 37), de frente para o salão (+X).
-- Enfeite sem colisão; quem colide é o bloco invisível "Colisao".
do
	local lixeira = Instance.new("Model")
	lixeira.Name = "Lixeira"
	lixeira.Parent = predio
	local base = CFrame.new(-66, 0, 56) * CFrame.Angles(0, math.rad(90), 0)
	local MADEIRA_L = rgb(176, 126, 78)
	local MADEIRA_ESC_L = rgb(104, 70, 46)
	local INOX_L = rgb(198, 204, 210)
	local INOX_ESC_L = rgb(128, 134, 142)
	local BOCA = rgb(48, 44, 42)
	local CREME_L = rgb(255, 246, 229)
	local VINHO_L = rgb(186, 74, 60)

	local function pc(nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = nome
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = material or Enum.Material.SmoothPlastic
		p.Color = cor
		p.Size = tamanho
		p.CFrame = base * cf
		p.Parent = lixeira
		return p
	end

	-- pés, plinto, corpo e molduras nos cantos
	for _, x in { -0.8, 0.8 } do
		for _, z in { -0.8, 0.8 } do
			pc("Pe", v3(0.2, 0.1, 0.2), CFrame.new(x, 0.05, z), INOX_ESC_L, Enum.Material.Metal)
		end
	end
	pc("Plinto", v3(1.9, 0.2, 1.9), CFrame.new(0, 0.2, 0), MADEIRA_ESC_L, Enum.Material.Wood)
	pc("Corpo", v3(1.8, 2.4, 1.8), CFrame.new(0, 1.5, 0), MADEIRA_L, Enum.Material.Wood)
	for _, x in { -0.9, 0.9 } do
		for _, z in { -0.9, 0.9 } do
			pc("Moldura", v3(0.2, 2.4, 0.2), CFrame.new(x, 1.5, z), MADEIRA_ESC_L, Enum.Material.Wood)
		end
	end
	pc("Tampo", v3(1.95, 0.15, 1.95), CFrame.new(0, 2.775, 0), MADEIRA_ESC_L, Enum.Material.Wood)

	-- boca na frente, com tampa basculante (presa em cima, com a ponta solta para fora)
	pc("Boca", v3(1.3, 1.0, 0.04), CFrame.new(0, 1.9, 0.92), BOCA)
	local tampa = CFrame.new(0, 2.42, 0.95) * CFrame.Angles(math.rad(-15), 0, 0) * CFrame.new(0, -0.5, 0)
	pc("Tampa", v3(1.3, 1.0, 0.06), tampa, INOX_L, Enum.Material.Metal)
	pc("Puxador", v3(0.7, 0.08, 0.08), tampa * CFrame.new(0, -0.42, 0.06), INOX_ESC_L, Enum.Material.Metal)

	-- faixa vinho com a palavra na frente
	-- mais estreita que o corpo para não ficar atrás dos pilares da moldura
	local faixa = pc("Faixa", v3(1.6, 0.36, 0.06), CFrame.new(0, 0.85, 0.94), VINHO_L)
	-- no Roblox a face "Back" é a de +Z (a frente desta peça, que olha para o salão)
	local tela = Instance.new("SurfaceGui")
	tela.Face = Enum.NormalId.Back
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 120
	local palavra = Instance.new("TextLabel")
	palavra.Size = UDim2.fromScale(1, 1)
	palavra.BackgroundTransparency = 1
	palavra.Font = Enum.Font.FredokaOne
	palavra.TextColor3 = CREME_L
	palavra.TextScaled = true
	palavra.Text = "OBRIGADO"
	palavra.Parent = tela
	tela.Parent = faixa

	-- bandejas empilhadas no tampo, cada uma um pouco torta
	for k, giro in { 0, 6, -4 } do
		local tcf = CFrame.new(0, 2.85 + (k - 1) * 0.14, 0) * CFrame.Angles(0, math.rad(giro), 0)
		pc("Bandeja", v3(1.3, 0.05, 0.9), tcf * CFrame.new(0, 0.025, 0), INOX_L, Enum.Material.Metal)
		for _, x in { -0.625, 0.625 } do
			pc("BordaBandeja", v3(0.05, 0.12, 0.9), tcf * CFrame.new(x, 0.06, 0), INOX_L, Enum.Material.Metal)
		end
		for _, z in { -0.425, 0.425 } do
			pc("PontaBandeja", v3(1.3, 0.12, 0.05), tcf * CFrame.new(0, 0.06, z), INOX_L, Enum.Material.Metal)
		end
	end

	-- colisão: bloco invisível de 2 x 3 studs
	local colisao = Instance.new("Part")
	colisao.Name = "Colisao"
	colisao.Anchored = true
	colisao.CanCollide = true
	colisao.CanTouch = false
	colisao.Transparency = 1
	colisao.Size = v3(1.9, 3, 1.9)
	colisao.CFrame = base * CFrame.new(0, 1.5, 0)
	colisao.Parent = lixeira
end

------------------------------------------------------------------ Mesas
-- só o lugar de cada uma; quem desenha e vende é partida/Salao. São 16 lugares: as 4 primeiras
-- vêm montadas e o jogador escolhe qual das outras comprar.
local MESAS = {
	{ -31.7, 46.6 }, { -31.7, 36 }, { -31.7, 57.2 }, { -42.2, 46.6 },
	{ -42.2, 36 }, { -42.2, 57.2 }, { -31.7, 25.4 }, { -42.2, 25.4 },
	{ -52.6, 46.6 }, { -52.6, 36 }, { -52.6, 57.2 }, { -52.6, 25.4 },
	{ -63, 46.6 }, { -63, 36 }, { -63, 25.4 }, { -21.4, 25.4 },
}
for i, lugar in MESAS do
	local ponto = invisivel("Mesa" .. i, pontos, v3(lugar[1], 1, lugar[2]))
	ponto:SetAttribute("Fora", false)
end

-- lotes: o número diz a ordem de compra (o lote 1 é o mais perto)
local function criarLote(tag: string, indice: number, tamanho: number, posicao: Vector3)
	local p = peca(tag .. indice, lotes, v3(tamanho, 0.4, tamanho), posicao, rgb(176, 154, 122))
	p.CanCollide = false
	p:SetAttribute("Indice", indice)
	CollectionService:AddTag(p, tag)
end

-- trigo: 8 campos de 16 x 16 a oeste; milho: 5 campos a leste; pasto: 5 de 22 x 22
local TRIGO = { { -20, -24 }, { -40, -24 }, { -20, -44 }, { -60, -24 }, { -40, -44 }, { -80, -24 }, { -60, -44 }, { -80, -44 } }
local MILHO = { { 66, -46 }, { 46, -46 }, { 86, -46 }, { 26, -46 }, { 106, -46 } }
local PASTO = { { 90, 4 }, { 90, 28 }, { 116, 16 }, { 90, 52 }, { 116, 40 } }
for i, c in TRIGO do
	criarLote("LoteTrigo", i, 16, v3(c[1], 0.2, c[2]))
end
for i, c in MILHO do
	criarLote("LoteMilho", i, 16, v3(c[1], 0.2, c[2]))
end
for i, c in PASTO do
	criarLote("LotePasto", i, 22, v3(c[1], 0.2, c[2]))
end


-- estações
local function estacao(tag: string, tamanho: Vector3, posicao: Vector3, cor: Color3): Part
	local p = peca(tag, estacoes, tamanho, posicao, cor)
	CollectionService:AddTag(p, tag)
	return p
end

-- blocos que olham para o oeste (o salão): a frente (+Z do bloco) aponta para -X do mundo
-- e o comprimento (X do bloco) corre ao longo de Z do mundo
local function paraOeste(p: Part, posicao: Vector3)
	p.CFrame = CFrame.lookAt(posicao, posicao + v3(1, 0, 0))
end

-- forno: contra a parede norte da cozinha
local forno = estacao("Forno", v3(10, 8, 6), v3(-6.5, 4, 24), rgb(196, 98, 60))
local chamine = peca("Chamine", estacoes, v3(2, 5, 2), v3(-8.5, 10.5, 22), rgb(110, 70, 55))
-- com a arte em ServerStorage.Modelos, o bloco fica invisível (só botão e colisão)
local modelos = ServerStorage:FindFirstChild("Modelos")
local arteForno = modelos and modelos:FindFirstChild("Forno")
if arteForno then
	local visual = arteForno:Clone()
	visual.Name = "FornoVisual"
	local centro = v3(-6.5, visual.PrimaryPart.Size.Y / 2, 24)
	-- a boca do forno (frente do modelo) olha para dentro da cozinha
	visual:PivotTo(CFrame.lookAt(centro, centro + v3(0, 0, 1)))
	visual.Parent = estacoes
	forno.Transparency = 1
	chamine.Transparency = 1
	chamine.CanCollide = false
end
-- moinho atrás da cozinha (depósito de trigo): bloco invisível; partida/Deposito monta a arte
estacao("DepositoDeTrigo", v3(8, 8, 8), v3(-2, 4, 7), rgb(176, 126, 78))
-- mesa de massa, ao lado do forno
escrever(estacao("MesaDeMassa", v3(9, 3, 5), v3(4, 1.5, 23.4), rgb(244, 234, 212)), "MESA DE MASSA")
-- mesa de montagem em pé (norte-sul), no meio da cozinha
local montagem = estacao("Cozinha", v3(14, 3, 4.6), v3(4, 1.5, 43), rgb(31, 138, 132))
paraOeste(montagem, v3(4, 1.5, 43))
escrever(montagem, "MONTAGEM")
-- balcão no meio do prédio, virado para o salão
local balcao = estacao("Balcao", v3(17.4, 3.6, 3.2), v3(-14, 1.8, 55), rgb(31, 138, 132))
paraOeste(balcao, v3(-14, 1.8, 55))
-- encostados na parede leste: moedor, geladeira (a câmara fria, abaixo) e fritadeira
escrever(estacao("Moedor", v3(5, 3.4, 4.8), v3(18.8, 1.7, 35), rgb(198, 204, 210)), "MOEDOR")
local fritadeira = estacao("Fritadeira", v3(9, 3.6, 4), v3(18.8, 1.8, 51), rgb(198, 204, 210))
paraOeste(fritadeira, v3(18.8, 1.8, 51))
escrever(fritadeira, "FRITADEIRA")

-- curral de embarque (vacas prontas): só o bloco e a etiqueta; partida/Curral monta a arte
local doca = estacao("Doca", v3(10, 0.6, 10), v3(40, 0.3, -6), rgb(178, 140, 96))
doca.CanCollide = false

-- quadro de pedidos: bloco invisível na calçada, de frente para a rua (partida/Quadro monta a arte)
local quadro = estacao("Quadro", v3(3.6, 7.4, 0.9), v3(14, 3.7, 71), rgb(120, 80, 55))
quadro.CFrame = CFrame.new(14, 3.7, 71) * CFrame.Angles(0, math.pi, 0)
quadro.CanCollide = false

-- frigorífico, do outro lado da rua. O bloco só marca o lugar e o tamanho: quem
-- desenha (oco, com os portões por onde os caminhões entram) é partida/Frigorifico.
local frigorifico = peca("Frigorifico", cenario, v3(56, 18, 40), v3(70, 9, 116), rgb(205, 214, 222))
frigorifico.Transparency = 1
frigorifico.CanCollide = false
frigorifico.CanQuery = false

-- cerca invisível: ninguém sai do lote (a linha das árvores e a beira da rua)
for _, lado in
	{
		{ v3(281, 40, 1), v3(0, 20, 76.5) },
		{ v3(281, 40, 1), v3(0, 20, -160) },
		{ v3(1, 40, 236.5), v3(-140, 20, -41.75) },
		{ v3(1, 40, 236.5), v3(140, 20, -41.75) },
	}
do
	local muro = peca("CercaDoLote", cenario, lado[1], lado[2], rgb(255, 255, 255))
	muro.Transparency = 1
	muro.CastShadow = false
	muro.CanQuery = false
	muro.CanTouch = false
end

-- caixa d'água elevada de fazenda: pés de aço com travessas em X, plataforma com
-- guarda-corpo, tanque de madeira com cintas de metal, telhado em degraus, escada e cano.
-- Só enfeite; quem colide é o bloco invisível "ColisaoCaixa" no meio dos pés.
-- Usa só as partes e cores do próprio script, então dá para colar igual no Studio.
local function caixaDagua(pai: Instance, cx: number, cz: number)
	local grupo = Instance.new("Folder")
	grupo.Name = "CaixaDAgua"
	grupo.Parent = pai
	local O = v3(cx, 0, cz)
	local ACO = rgb(128, 134, 142)
	local MADEIRA = rgb(176, 126, 78)
	local MADEIRA_CLARA = rgb(202, 156, 104)
	local MADEIRA_ESCURA = rgb(104, 70, 46)
	local VINHO = rgb(186, 74, 60)
	local LATAO = rgb(201, 162, 90)
	local CONCRETO = rgb(214, 210, 200)

	local function p(x: number, y: number, z: number): Vector3
		return O + v3(x, y, z)
	end
	local function pc(nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material): Part
		local q = Instance.new("Part")
		q.Name = nome
		q.Anchored = true
		q.CanCollide = false
		q.CanTouch = false
		q.CanQuery = false
		q.TopSurface = Enum.SurfaceType.Smooth
		q.BottomSurface = Enum.SurfaceType.Smooth
		q.Material = material
		q.Color = cor
		q.Size = tamanho
		q.CFrame = cf
		q.Parent = grupo
		return q
	end
	-- cilindro em pé (eixo na vertical)
	local function cilindro(nome: string, diametro: number, altura: number, pos: Vector3, cor: Color3, material: Enum.Material): Part
		local q = pc(nome, v3(altura, diametro, diametro), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, material)
		q.Shape = Enum.PartType.Cylinder
		return q
	end
	-- barra reta entre dois pontos
	local function barra(nome: string, p1: Vector3, p2: Vector3, espessura: number, cor: Color3, material: Enum.Material)
		local d = p2 - p1
		local meio = (p1 + p2) / 2
		local cf = CFrame.lookAt(meio, meio + d) * CFrame.Angles(-math.pi / 2, 0, 0)
		return pc(nome, v3(espessura, d.Magnitude, espessura), cf, cor, material)
	end

	local A, ALT = 2.8, 11 -- meia distância entre os pés e altura da plataforma

	-- base de concreto e quatro pés de aço
	pc("Base", v3(8.4, 0.3, 8.4), CFrame.new(p(0, 0.15, 0)), CONCRETO, Enum.Material.Concrete)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			pc("Perna", v3(0.5, ALT, 0.5), CFrame.new(p(sx * A, ALT / 2, sz * A)), ACO, Enum.Material.Metal)
		end
	end
	-- travessas em X em cada face e anéis de ligação
	for _, s in { -1, 1 } do
		barra("Travessa", p(-A, 0.6, s * A), p(A, 10.4, s * A), 0.22, ACO, Enum.Material.Metal)
		barra("Travessa", p(-A, 10.4, s * A), p(A, 0.6, s * A), 0.22, ACO, Enum.Material.Metal)
		barra("Travessa", p(s * A, 0.6, -A), p(s * A, 10.4, A), 0.22, ACO, Enum.Material.Metal)
		barra("Travessa", p(s * A, 10.4, -A), p(s * A, 0.6, A), 0.22, ACO, Enum.Material.Metal)
		for _, y in { 4, 8 } do
			pc("Anel", v3(2 * A, 0.2, 0.2), CFrame.new(p(0, y, s * A)), ACO, Enum.Material.Metal)
			pc("Anel", v3(0.2, 0.2, 2 * A), CFrame.new(p(s * A, y, 0)), ACO, Enum.Material.Metal)
		end
	end

	-- plataforma de tábuas (8 x 8) com guarda-corpo; o lado da escada (x positivo) fica livre
	for i, x in { -3.2, -1.6, 0, 1.6, 3.2 } do
		pc("Tabua", v3(1.5, 0.4, 8), CFrame.new(p(x, ALT + 0.2, 0)), if i % 2 == 0 then MADEIRA else MADEIRA_CLARA, Enum.Material.WoodPlanks)
	end
	local G = 3.9 -- guarda-corpo, por dentro da borda
	for _, pos in { { -G, -G }, { -G, 0 }, { -G, G }, { 0, G }, { G, G }, { 0, -G }, { G, -G } } do
		pc("Mao", v3(0.3, 1, 0.3), CFrame.new(p(pos[1], 11.9, pos[2])), MADEIRA_ESCURA, Enum.Material.Wood)
	end
	pc("Corrimao", v3(0.2, 0.2, 8), CFrame.new(p(-G, 12.3, 0)), MADEIRA_ESCURA, Enum.Material.Wood)
	pc("Corrimao", v3(0.14, 0.14, 8), CFrame.new(p(-G, 11.8, 0)), MADEIRA_ESCURA, Enum.Material.Wood)
	for _, z in { G, -G } do
		pc("Corrimao", v3(8, 0.2, 0.2), CFrame.new(p(0, 12.3, z)), MADEIRA_ESCURA, Enum.Material.Wood)
		pc("Corrimao", v3(8, 0.14, 0.14), CFrame.new(p(0, 11.8, z)), MADEIRA_ESCURA, Enum.Material.Wood)
	end

	-- tanque: 16 tábuas em volta, três cintas de metal e a tampa
	local R = 3.85
	for k = 0, 15 do
		local t = 2 * math.pi * k / 16
		local pos = p(R * math.cos(t), 11.4 + 3, R * math.sin(t))
		local cor = if k % 2 == 0 then MADEIRA else MADEIRA_CLARA
		pc("Tabua", v3(1.55, 6, 0.35), CFrame.new(pos) * CFrame.Angles(0, math.pi / 2 - t, 0), cor, Enum.Material.Wood)
	end
	for _, y in { 12.1, 14.4, 16.7 } do
		cilindro("Cinta", 8.3, 0.3, p(0, y, 0), ACO, Enum.Material.Metal)
	end
	cilindro("Tampa", 8, 0.2, p(0, 17.5, 0), MADEIRA_ESCURA, Enum.Material.Wood)

	-- telhado em degraus (um disco menor a cada degrau) e ponteira
	for k = 0, 7 do
		cilindro("Telha", 9.4 - 1.2 * k, 0.4, p(0, 17.8 + 0.4 * k, 0), VINHO, Enum.Material.SmoothPlastic)
	end
	local ponta = pc("Ponteira", v3(0.6, 0.6, 0.6), CFrame.new(p(0, 21, 0)), LATAO, Enum.Material.Metal)
	ponta.Shape = Enum.PartType.Ball

	-- escada de ferro, do chão até a plataforma, do lado sem guarda-corpo
	for _, z in { -0.35, 0.35 } do
		pc("Montante", v3(0.15, ALT + 0.4, 0.15), CFrame.new(p(4.2, (ALT + 0.4) / 2, z)), ACO, Enum.Material.Metal)
	end
	for k = 1, 11 do
		pc("Degrau", v3(0.12, 0.12, 0.8), CFrame.new(p(4.2, 0.9 * k, 0)), ACO, Enum.Material.Metal)
	end

	-- cano de descida com duas abraçadeiras, num canto de fora da guarda
	cilindro("Cano", 0.5, 11.1, p(-4.6, 5.85, -4.6), ACO, Enum.Material.Metal)
	for _, y in { 2.5, 7.5 } do
		cilindro("Abracadeira", 0.7, 0.15, p(-4.6, y, -4.6), ACO, Enum.Material.Metal)
	end

	-- bloco invisível que segura o jogador do lado de dentro dos pés
	local colisao = pc("ColisaoCaixa", v3(5.4, ALT, 5.4), CFrame.new(p(0, ALT / 2, 0)), ACO, Enum.Material.Metal)
	colisao.Transparency = 1
	colisao.CanCollide = true
end
caixaDagua(cenario, -104, -34)

-- enfeites da fazenda
-- moinho de vento: torre de pedra que afina, telhado em degraus e quatro pás de grade
do
	local grupo = Instance.new("Folder")
	grupo.Name = "Moinho"
	grupo.Parent = cenario
	local O = CFrame.new(0, 0, -86)
	local PEDRA, PEDRA2 = rgb(188, 176, 156), rgb(168, 156, 138)
	local MADEIRA, ESCURA = rgb(150, 106, 64), rgb(92, 62, 40)
	local TELHA, PANO = rgb(128, 46, 40), rgb(226, 214, 186)
	local function pc(nome, tamanho, cf, cor, material)
		local q = Instance.new("Part")
		q.Name = nome
		q.Anchored = true
		q.CanCollide = false
		q.CanTouch = false
		q.CanQuery = false
		q.TopSurface = Enum.SurfaceType.Smooth
		q.BottomSurface = Enum.SurfaceType.Smooth
		q.Material = material or Enum.Material.SmoothPlastic
		q.Color = cor
		q.Size = tamanho
		q.CFrame = O * cf
		q.Parent = grupo
		return q
	end
	local function disco(nome, diametro, altura, y, cor, material)
		local q = pc(nome, v3(altura, diametro, diametro), CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), cor, material)
		q.Shape = Enum.PartType.Cylinder
		return q
	end
	-- torre: sete anéis, cada um um pouco mais fino
	for k = 0, 6 do
		disco("Torre", 10 - 0.55 * k, 2.4, 1.2 + 2.4 * k, if k % 2 == 0 then PEDRA else PEDRA2, Enum.Material.Cobblestone)
	end
	disco("Cinta", 10.6, 0.5, 0.25, PEDRA2, Enum.Material.Slate)
	disco("Varanda", 9, 0.4, 16.9, MADEIRA, Enum.Material.WoodPlanks)
	disco("Parede", 6.4, 2.6, 18.4, MADEIRA, Enum.Material.WoodPlanks)
	for k = 0, 5 do
		disco("Telha", 7.8 - 1.25 * k, 0.7, 20 + 0.7 * k, TELHA, Enum.Material.WoodPlanks)
	end
	-- porta e janelas, do lado do restaurante
	pc("Batente", v3(3.2, 4.8, 0.5), CFrame.new(0, 2.4, 4.85), ESCURA, Enum.Material.Wood)
	pc("Porta", v3(2.5, 4.3, 0.3), CFrame.new(0, 2.15, 5.05), MADEIRA, Enum.Material.WoodPlanks)
	for _, j in { { 8, 4.15 }, { 13, 3.6 } } do
		pc("Moldura", v3(2, 2.2, 0.5), CFrame.new(0, j[1], j[2]), ESCURA, Enum.Material.Wood)
		pc("Vidro", v3(1.5, 1.7, 0.2), CFrame.new(0, j[1], j[2] + 0.25), rgb(232, 188, 104))
	end
	-- eixo e as quatro pás: braço, moldura e travessas sobre o pano
	local centro = CFrame.new(0, 18.4, 4.6)
	pc("Eixo", v3(1.2, 1.2, 2.4), centro * CFrame.new(0, 0, -0.6), ESCURA, Enum.Material.Wood)
	for i = 0, 3 do
		local pa = centro * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, 0, math.rad(45 + 90 * i))
		pc("Braco", v3(0.5, 11.5, 0.4), pa * CFrame.new(0, 5.75, 0), ESCURA, Enum.Material.Wood)
		pc("Pano", v3(2.4, 8, 0.1), pa * CFrame.new(1.45, 7.2, -0.1), PANO, Enum.Material.Fabric)
		pc("Borda", v3(0.2, 8, 0.25), pa * CFrame.new(2.65, 7.2, 0), MADEIRA, Enum.Material.Wood)
		for k = 0, 4 do
			pc("Travessa", v3(2.5, 0.2, 0.25), pa * CFrame.new(1.45, 3.2 + 2 * k, 0), MADEIRA, Enum.Material.Wood)
		end
	end
	local miolo = pc("Miolo", v3(1.6, 1.6, 1.6), centro * CFrame.new(0, 0, 0.8), TELHA)
	miolo.Shape = Enum.PartType.Ball
	-- quem colide é um bloco invisível
	local colisao = pc("ColisaoMoinho", v3(7.6, 17, 7.6), CFrame.new(0, 8.5, 0), PEDRA)
	colisao.Transparency = 1
	colisao.CanCollide = true
end

-- a cerca entre a fazenda e o restaurante é montada com o jogo rodando (partida/Cerca.luau)

-- caminho dos clientes: entram pela porta da frente (esquerda) e saem pela porta da direita
invisivel("Entrada", pontos, v3(-20.5, 1, 80))
invisivel("Saida", pontos, v3(-60.5, 1, 80))
invisivel("Porta", pontos, v3(-20.5, 1, 66))
invisivel("PortaSaida", pontos, v3(-60.5, 1, 66))
-- uma fila só, ao longo do balcão (virado para o salão), de dentro para a porta
for i, z in { 49, 52.6, 56.2, 59.8, 62.6 } do
	invisivel("Fila" .. i, pontos, v3(-17.6, 1, z))
end

-- as árvores da borda não são criadas aqui: ferramentas/montar-cidade.luau põe as árvores
-- (e a cidade em volta) depois deste script

-- ponto onde os jogadores nascem (um por mapa, nenhum solto no mundo)
local solto = workspace:FindFirstChildOfClass("SpawnLocation")
if solto then
	solto:Destroy()
end
local nascimento = Instance.new("SpawnLocation")
nascimento.Anchored = true
nascimento.Size = v3(10, 1, 10)
nascimento.Position = v3(-4, 0.5, -10)
nascimento.Transparency = 1
nascimento.CanCollide = false
nascimento.Duration = 0
nascimento.Parent = mapa
CollectionService:AddTag(nascimento, "Nascimento")

mapa.Parent = mapas

local chao = workspace:FindFirstChild("Baseplate")
if chao then
	chao.Color = rgb(140, 198, 101)
	chao.Material = Enum.Material.Grass
	for _, filho in chao:GetChildren() do
		if filho:IsA("Texture") then
			filho:Destroy()
		end
	end
end

return `Mapa montado: {#mapa:GetDescendants()} objetos`
