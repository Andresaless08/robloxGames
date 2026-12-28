-- Árvores e cidade em volta do lote da partida (o lobby é outro: montar-lobby.luau).
-- Uso: rodar no Studio (conector ou barra de comandos), no modo de edição, depois de
-- ferramentas/montar-mapa.luau. Apaga e refaz as pastas Arvores e Cidade de MapaPartida.
-- A cidade é só vista (o jogador não sai do lote): fileiras de prédios de tijolo escuro,
-- uma textura só. Nada tem etiqueta nem sombra; só o tronco das árvores colide.

local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local v3 = Vector3.new
local cf = CFrame.new
local PI = math.pi
local DEITADO = CFrame.Angles(0, 0, math.rad(90)) -- cilindro com o eixo na vertical

local TIJOLOS = {
	rgb(122, 58, 46), rgb(92, 66, 52), rgb(138, 82, 52), rgb(88, 72, 80),
	rgb(64, 76, 94), rgb(126, 100, 68), rgb(102, 46, 50),
}
local PEDRA = rgb(176, 164, 142)
local PEDRA_ESCURA = rgb(78, 70, 66)
local VIDRO = rgb(42, 56, 76)
local VIDRO_ACESO = rgb(232, 188, 104)
local PORTA = rgb(60, 40, 30)
local TOLDOS = { rgb(122, 36, 38), rgb(30, 84, 78), rgb(152, 108, 40), rgb(44, 58, 96) }
local CALCADA = rgb(138, 134, 128)
local ASFALTO = rgb(64, 64, 70)
local FAIXA = rgb(214, 208, 192)
local TRONCO = rgb(112, 80, 52)
local VERDES = { rgb(64, 128, 52), rgb(46, 104, 46), rgb(92, 154, 66) }
local PINHEIROS = { rgb(34, 84, 50), rgb(44, 102, 56), rgb(56, 116, 62) }
local ANDAR = 6

local RNG = Random.new(20261224)

local function peca(pai, nome, tamanho, posicao, cor, material, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = cor
	if forma then
		p.Shape = forma
	end
	p.Size = tamanho
	p.CFrame = posicao
	p.Parent = pai
	return p
end

------------------------------------------------------------------ Árvores

local function molde(nome)
	local m = Instance.new("Model")
	m.Name = nome
	local caixa = peca(m, "Caixa", v3(1, 0.2, 1), cf(), rgb(255, 255, 255))
	caixa.Transparency = 1
	m.PrimaryPart = caixa
	return m
end

local function cilindro(pai, nome, x, y0, z, altura, diametro, cor, material)
	return peca(pai, nome, v3(altura, diametro, diametro), cf(x, y0 + altura / 2, z) * DEITADO, cor, material, Enum.PartType.Cylinder)
end

local function bola(pai, nome, x, y, z, diametro, cor, material)
	return peca(pai, nome, v3(diametro, diametro, diametro), cf(x, y, z), cor, material, Enum.PartType.Ball)
end

local function tronco(m, altura, diametro)
	local t = cilindro(m, "Tronco", 0, 0, 0, altura, diametro, TRONCO, Enum.Material.Wood)
	t.CanCollide = true
end

local function arvore1()
	local m = molde("Arvore1")
	tronco(m, 5, 1.4)
	bola(m, "Copa", 0, 6.6, 0, 5.2, VERDES[1])
	bola(m, "Copa", -1.8, 8.4, 0.9, 3.6, VERDES[2])
	bola(m, "Copa", 1.9, 8.6, -0.8, 3.8, VERDES[3])
	bola(m, "Copa", 0.2, 10.4, 0.2, 3.2, VERDES[1])
	return m
end

local function arvore2()
	local m = molde("Arvore2")
	tronco(m, 6.4, 1.2)
	bola(m, "Copa", 0, 7.4, 0, 3.8, VERDES[2])
	bola(m, "Copa", 0.4, 9.4, -0.2, 3.2, VERDES[1])
	bola(m, "Copa", -0.2, 11.2, 0.2, 2.6, VERDES[3])
	return m
end

local function arvore3()
	local m = molde("Arvore3")
	tronco(m, 4, 1.0)
	cilindro(m, "Copa", 0, 3, 0, 2.4, 5.6, PINHEIROS[1])
	cilindro(m, "Copa", 0, 5.2, 0, 2.4, 4.2, PINHEIROS[2])
	cilindro(m, "Copa", 0, 7.4, 0, 2.4, 2.8, PINHEIROS[3])
	bola(m, "Ponta", 0, 9.4, 0, 1.4, PINHEIROS[1])
	return m
end

------------------------------------------------------------------ Prédios

-- `g` é o meio da fachada no chão; o +Z local aponta para onde a fachada olha
local function fixo(pai, nome, g, w, h, d, x, y, z, cor, material)
	return peca(pai, nome, v3(w, h, d), g * cf(x, y, z), cor, material)
end

local function predio(pai, g, largura, andares)
	local tijolo = TIJOLOS[RNG:NextInteger(1, #TIJOLOS)]
	local altura = 7 + andares * ANDAR
	fixo(pai, "Corpo", g, largura, altura, 11, 0, altura / 2, -5.5, tijolo, Enum.Material.Brick)
	fixo(pai, "Cornija", g, largura + 0.6, 1.1, 12, 0, altura + 0.4, -5.5, PEDRA)
	fixo(pai, "Faixa", g, largura + 0.2, 0.7, 0.6, 0, 7, 0.1, PEDRA)
	-- térreo: vitrine, porta e toldo
	fixo(pai, "Base", g, largura + 0.2, 1, 0.5, 0, 0.5, 0.1, PEDRA_ESCURA)
	fixo(pai, "Vitrine", g, largura - 6, 3.6, 0.2, -2, 3, 0.1, VIDRO)
	fixo(pai, "Porta", g, 3, 4.8, 0.3, largura / 2 - 2.8, 2.4, 0.1, PORTA)
	if RNG:NextNumber() < 0.6 then
		local toldo = TOLDOS[RNG:NextInteger(1, #TOLDOS)]
		local t = fixo(pai, "Toldo", g, largura - 5, 0.25, 2.4, -2, 5.5, 1, toldo)
		t.CFrame *= CFrame.Angles(math.rad(22), 0, 0)
	end
	local colunas = math.floor(largura / 5.5)
	local passo = largura / colunas
	for andar = 1, andares do
		local y = 7 + (andar - 0.5) * ANDAR
		for c = 1, colunas do
			local x = -largura / 2 + (c - 0.5) * passo
			fixo(pai, "Moldura", g, 2.8, 3.8, 0.2, x, y, 0.05, PEDRA)
			fixo(pai, "Vidro", g, 2.2, 3.2, 0.2, x, y, 0.12, if RNG:NextNumber() < 0.15 then VIDRO_ACESO else VIDRO)
		end
	end
	-- um objeto no telhado
	local r = RNG:NextNumber()
	if r < 0.3 then
		cilindro(pai, "CaixaDagua", 0, 0, 0, 3.4, 3.6, rgb(104, 74, 52)).CFrame = g * cf(RNG:NextNumber(-4, 4), altura + 2.6, -5.5) * DEITADO
	elseif r < 0.7 then
		fixo(pai, "Chamine", g, 1.8, 2.8, 1.8, RNG:NextNumber(-6, 6), altura + 2.2, -6, PEDRA_ESCURA)
	end
end

-- enche o trecho de `de` até `ate` com prédios encostados; `quadro(t)` dá o CFrame
local function fileira(pai, de, ate, quadro)
	local t = de
	while ate - t >= 12 do
		local largura = math.min(RNG:NextInteger(15, 22), ate - t)
		if ate - t - largura < 12 then
			largura = ate - t
		end
		predio(pai, quadro(t + largura / 2), largura - 0.2, RNG:NextInteger(2, 4))
		t += largura
		-- um vão de vez em quando, para a rua respirar
		if RNG:NextNumber() < 0.45 then
			t += RNG:NextInteger(6, 12)
		end
	end
end

-- segunda linha, mais alta e bem simples: só fecha o horizonte
local function fundo(pai, de, ate, quadro)
	local t = de
	while ate - t >= 20 do
		local largura = math.min(RNG:NextInteger(22, 32), ate - t)
		local altura = RNG:NextInteger(34, 48)
		local g = quadro(t + largura / 2)
		fixo(pai, "Fundo", g, largura - 2, altura, 10, 0, altura / 2, -5, TIJOLOS[RNG:NextInteger(1, #TIJOLOS)], Enum.Material.Brick)
		fixo(pai, "Cornija", g, largura - 1.4, 1, 10.6, 0, altura + 0.3, -5, PEDRA)
		for _, x in { -largura / 4, 0, largura / 4 } do
			fixo(pai, "Janelas", g, 2.6, altura - 8, 0.2, x, altura / 2 + 2, 0.05, VIDRO)
		end
		t += largura
	end
end

local function chao(pai, x1, x2, z1, z2, cor, y)
	peca(pai, "Chao", v3(x2 - x1, 0.2, z2 - z1), cf((x1 + x2) / 2, y, (z1 + z2) / 2), cor)
end

local function cidade(pai)
	-- a rua principal continua para os dois lados (o trecho do lote é do montar-mapa)
	for _, lado in { { -360, -100 }, { 100, 360 } } do
		chao(pai, lado[1], lado[2], 76, 90, ASFALTO, 0.1)
		for x = lado[1], lado[2] - 8, 20 do
			chao(pai, x, x + 8, 82.7, 83.3, FAIXA, 0.14)
		end
	end
	-- calçada debaixo das fileiras
	chao(pai, -200, 30, 90, 97, CALCADA, 0.12)
	chao(pai, 110, 200, 90, 97, CALCADA, 0.12)

	local SUL = function(z)
		return function(x)
			return cf(x, 0, z) * CFrame.Angles(0, PI, 0)
		end
	end
	-- outro lado da rua (o frigorífico fica entre x 34 e 106)
	fileira(pai, -190, 30, SUL(97))
	fileira(pai, 110, 190, SUL(97))
	fundo(pai, -200, 30, SUL(132))
	fundo(pai, 110, 200, SUL(132))
	-- norte e lados, de frente para o lote
end

-- ao norte e a oeste, floresta; a leste (atrás do curral e dos pastos), um rochedo.
-- Os pinheiros são malhas gratuitas da loja (115795547297569 e 96840747743272), sem nada
-- além das peças, guardadas em ServerStorage.Modelos como Pinheiro1 e Pinheiro2.
local function natureza(pai)
	local rng = Random.new(77)
	local modelos = ServerStorage:WaitForChild("Modelos")
	local function pinheiro(x, y, z, fator)
		local qual = if rng:NextNumber() < 0.65 then 1 else 2
		local c = modelos:FindFirstChild("Pinheiro" .. qual):Clone()
		c:ScaleTo((if qual == 1 then rng:NextNumber(0.8, 1.35) else rng:NextNumber(2, 2.9)) * (fator or 1))
		local _, tam = c:GetBoundingBox()
		local meio = c:GetBoundingBox()
		c:PivotTo(c:GetPivot() + (v3(x, y + tam.Y / 2 - 0.3, z) - meio.Position))
		c:PivotTo(c:GetPivot() * CFrame.Angles(0, rng:NextNumber(0, 2 * PI), 0))
		c.Parent = pai
	end
	local function mata(x1, x2, z1, z2)
		peca(pai, "ChaoDaMata", v3(x2 - x1 + 16, 0.2, z2 - z1 + 16), cf((x1 + x2) / 2, 0.06, (z1 + z2) / 2), rgb(66, 104, 50), Enum.Material.Grass)
		for x = x1, x2, 16 do
			for z = z1, z2, 17 do
				pinheiro(x + rng:NextNumber(-5, 5), 0, z + rng:NextNumber(-5, 5))
			end
		end
	end
	mata(-224, 144, -232, -176)
	mata(-228, -162, -158, 58)

	local ROCHAS = { rgb(122, 108, 94), rgb(104, 94, 86), rgb(138, 122, 104) }
	local function rocha(x, y, z, w, h, d)
		local giro = CFrame.Angles(math.rad(rng:NextNumber(-7, 7)), math.rad(rng:NextNumber(-25, 25)), math.rad(rng:NextNumber(-9, 9)))
		peca(pai, "Rocha", v3(w, h, d), cf(x, y + h / 2 - 2, z) * giro, ROCHAS[rng:NextInteger(1, 3)], Enum.Material.Slate)
	end
	for z = -230, 60, 17 do
		local alto = rng:NextNumber(24, 40)
		local x = 172 + rng:NextNumber(-3, 3)
		rocha(x + 16, 0, z, 30, alto + 6, 22)
		rocha(x, 0, z + 4, 20, alto * 0.7, 18)
		rocha(x - 9, 0, z - 5, 11, rng:NextNumber(7, 13), 12)
		rocha(x - 13, 0, z + 7, 6, rng:NextNumber(4, 7), 7)
		peca(pai, "Topo", v3(26, 1.6, 20), cf(x + 16, alto + 4.4, z), rgb(84, 126, 58), Enum.Material.Grass)
		pinheiro(x + 12 + rng:NextNumber(-6, 8), alto + 4.6, z + rng:NextNumber(-6, 6), 0.7)
	end
end

------------------------------------------------------------------ Execução

local modelos = ServerStorage:WaitForChild("Modelos")
for _, m in { arvore1(), arvore2(), arvore3() } do
	local antigo = modelos:FindFirstChild(m.Name)
	if antigo then
		antigo:Destroy()
	end
	m.Parent = modelos
end
local antigos = ServerStorage:FindFirstChild("MoldesCidade")
if antigos then
	antigos:Destroy()
end

local mapa = ServerStorage:WaitForChild("Mapas"):WaitForChild("MapaPartida")
for _, nome in { "Arvores", "Cidade" } do
	local velho = mapa:FindFirstChild(nome)
	if velho then
		velho:Destroy()
	end
end

local arvores = Instance.new("Folder")
arvores.Name = "Arvores"
local function plantar(x, z)
	local c = modelos:FindFirstChild("Arvore" .. RNG:NextInteger(1, 3)):Clone()
	c:PivotTo(cf(x, 0, z) * CFrame.Angles(0, RNG:NextNumber(0, 2 * PI), 0))
	c:ScaleTo(RNG:NextNumber(0.9, 1.15))
	c.Parent = arvores
end
-- borda do lote, sem árvore na frente da rua
for x = -120, 120, 20 do
	plantar(x, -159)
end
for z = -160, 60, 20 do
	plantar(-139, z)
	plantar(139, z)
end
arvores.Parent = mapa

local pasta = Instance.new("Folder")
pasta.Name = "Cidade"
cidade(pasta)
natureza(pasta)
pasta.Parent = mapa

local function contar(p)
	local n = 0
	for _, d in p:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end
return `Cidade: {contar(pasta)} peças. Árvores: {contar(arvores)} peças.`
