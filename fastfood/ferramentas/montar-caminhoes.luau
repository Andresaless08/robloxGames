-- Monta os caminhões CaminhaoGado (transporte de gado) e CaminhaoFrio (frigorífico) em ServerStorage.Modelos.
-- Uso: rodar no Studio, no modo de edição. Idempotente: só apaga e refaz esses dois moldes.
-- Frente do caminhão = -Z. Raiz no chão, no centro. As tábuas e faixas que mudam de cor levam o atributo Pintura.

local ServerStorage = game:GetService("ServerStorage")

local Modelos = ServerStorage:FindFirstChild("Modelos")
if not Modelos then
	Modelos = Instance.new("Folder")
	Modelos.Name = "Modelos"
	Modelos.Parent = ServerStorage
end

local rgb, v3 = Color3.fromRGB, Vector3.new
local MAT = Enum.Material
local CIL = Enum.PartType.Cylinder

local VERDE_ESC = rgb(22, 98, 94)
local MADEIRA = rgb(150, 108, 68)
local CREME, PRETO, VERMELHO = rgb(255, 246, 229), rgb(48, 44, 42), rgb(200, 40, 40)
local INOX, INOX_ESC = rgb(198, 204, 210), rgb(128, 134, 142)
local BRANCO, AZUL = rgb(246, 246, 244), rgb(30, 84, 160)
local PAPELAO = rgb(190, 146, 92)

local function solta(p: BasePart)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
end

local function peca(pai, nome, tam, cf, cor, material, forma)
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
	p.Material = material or MAT.SmoothPlastic
	p.Parent = pai
	return p
end

-- bloco com o centro em pos
local function bloco(pai, nome, tam, pos, cor, material)
	return peca(pai, nome, tam, CFrame.new(pos), cor, material)
end

-- cilindro com o eixo no Z (comprimento em Z)
local function cilZ(pai, nome, diam, comp, pos, cor, material)
	return peca(pai, nome, v3(comp, diam, diam), CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0), cor, material, CIL)
end

local function invisivel(p)
	p.Transparency = 1
	return p
end

local function pintado(p)
	p:SetAttribute("Pintura", true)
	return p
end

-- texto numa face da peça (letreiro)
local function escrever(parte: BasePart, face, texto, cor)
	local tela = Instance.new("SurfaceGui")
	tela.Face = face
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 40
	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.fromScale(1, 1)
	rotulo.BackgroundTransparency = 1
	rotulo.Font = Enum.Font.BuilderSansExtraBold
	rotulo.TextColor3 = cor
	rotulo.TextScaled = true
	rotulo.Text = texto
	rotulo.Parent = tela
	tela.Parent = parte
end

-- molde com a Raiz invisível no chão, no centro (ainda sem pai)
local function novoModelo(nome)
	local velho = Modelos:FindFirstChild(nome)
	if velho then
		velho:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = nome
	local raiz = invisivel(peca(m, "Raiz", v3(1, 0.2, 1), CFrame.new(0, 0.1, 0), BRANCO))
	m.PrimaryPart = raiz
	return m
end

local function contar(m)
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- peça de malha (cabines e rodas geradas por IA no Studio, sem marca)
local AssetService = game:GetService("AssetService")
local moldes: { [string]: MeshPart } = {}
local function malha(pai, nome, id, textura, tam, cf)
	if not moldes[id] then
		moldes[id] = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. id), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
		})
	end
	local p = moldes[id]:Clone()
	p.Name = nome
	solta(p)
	p.TextureID = "rbxassetid://" .. textura
	p.Material = MAT.SmoothPlastic
	p.Size = tam
	p.CFrame = cf
	p.Parent = pai
	return p
end

-- roda: Eixo (invisível, no centro, sem rotação) + a malha, que gira junto
local function roda(pasta, c, por)
	local m = Instance.new("Model")
	m.Name = "Roda" .. (#pasta:GetChildren() + 1)
	m.PrimaryPart = invisivel(peca(m, "Eixo", v3(1, 0.2, 1), CFrame.new(c), PRETO))
	por(m, c, if c.X < 0 then -1 else 1)
	m.Parent = pasta
end

local function novasRodas(m)
	local pasta = Instance.new("Folder")
	pasta.Name = "Rodas"
	pasta.Parent = m
	return pasta
end

-- letreiro numa placa lateral (lado = -1 esquerda, 1 direita)
local function face(lado)
	return if lado < 0 then Enum.NormalId.Left else Enum.NormalId.Right
end

---------------- CAMINHÃO DE GADO (cabine antiga, carroceria de ripas aberta; a cabine fica no -Z)
local function caminhaoGado()
	local m = novoModelo("CaminhaoGado")
	local E = 1.1 -- escala da cabine
	local PISO = 3.1 -- altura do piso da carroceria

	malha(m, "Cabine", "136985494601506", "102479044302768", v3(6.710, 5.946, 6.978) * E, CFrame.new(0, 4.97, -6.15))

	-- chassi, travessas, tanque e para-lamas de trás
	for _, s in ipairs({ -1, 1 }) do
		bloco(m, "Chassi", v3(0.45, 0.7, 14.6), v3(s * 1.5, 2.15, 2.5), PRETO, MAT.Metal)
		bloco(m, "ParaBarro", v3(1.5, 1.5, 0.1), v3(s * 2.95, 1.35, 9.75), PRETO, MAT.Rubber)
		bloco(m, "Estribo", v3(0.9, 0.18, 2.6), v3(s * 3.1, 1.75, -0.6), INOX_ESC, MAT.DiamondPlate)
	end
	for _, z in ipairs({ -1.0, 2.2, 6.4, 9.4 }) do
		bloco(m, "Travessa", v3(6.8, 0.3, 0.35), v3(0, 2.65, z), PRETO, MAT.Metal)
	end
	cilZ(m, "Tanque", 1.5, 2.6, v3(-2.9, 1.75, 2.4), INOX, MAT.Metal)
	for _, z in ipairs({ 1.6, 3.2 }) do
		cilZ(m, "Cinta", 1.6, 0.14, v3(-2.9, 1.75, z), PRETO, MAT.Metal)
	end
	bloco(m, "CaixaDeFerramenta", v3(1.2, 1.1, 2.4), v3(3.0, 1.95, 2.4), INOX_ESC, MAT.DiamondPlate)

	-- piso de tábuas
	local piso = bloco(m, "Piso", v3(7.2, 0.3, 12), v3(0, PISO - 0.15, 4), MADEIRA, MAT.WoodPlanks)
	piso.CanCollide = true
	for _, s in ipairs({ -1, 1 }) do
		bloco(m, "Perfil", v3(0.16, 0.45, 12.1), v3(s * 3.66, PISO - 0.15, 4), INOX_ESC, MAT.Metal)
		for _, z in ipairs({ -1.2, 2, 5.2, 8.6 }) do
			bloco(m, "Refletor", v3(0.05, 0.16, 0.4), v3(s * 3.76, PISO - 0.15, z), rgb(255, 150, 40), MAT.Neon)
		end
	end

	-- colisão invisível: laterais e frente (traseira aberta)
	for _, dados in ipairs({
		{ v3(0.2, 3.7, 12), v3(-3.5, PISO + 1.85, 4) },
		{ v3(0.2, 3.7, 12), v3(3.5, PISO + 1.85, 4) },
		{ v3(7.2, 3.7, 0.2), v3(0, PISO + 1.85, -1.9) },
	}) do
		local col = bloco(m, "Colisao", dados[1], dados[2], PRETO)
		col.Transparency = 1
		col.CanCollide = true
	end

	-- laterais: montantes de ferro e ripas gastas, com frestas; frente fechada
	local tons = { rgb(150, 104, 64), rgb(168, 120, 76), rgb(140, 96, 58), rgb(160, 114, 72) }
	for _, s in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1.9, 1.0, 4.0, 7.0, 9.9 }) do
			bloco(m, "Montante", v3(0.18, 3.9, 0.3), v3(s * 3.6, PISO + 1.8, z), PRETO, MAT.Metal)
		end
		for k, y in ipairs({ 0.4, 1.15, 2.75, 3.5 }) do
			bloco(m, "Ripa", v3(0.16, 0.52, 12), v3(s * 3.44, PISO + y, 4), tons[k], MAT.Wood)
		end
		-- a tábua do letreiro é pintada (no lobby, cada caminhão tem a sua cor)
		local placa = pintado(bloco(m, "Letreiro", v3(0.18, 0.9, 11.6), v3(s * 3.58, PISO + 1.95, 4), VERDE_ESC, MAT.SmoothPlastic))
		escrever(placa, face(s), "TRANSPORTE DE GADO", CREME)
		bloco(m, "Corrimao", v3(0.34, 0.18, 12.2), v3(s * 3.52, PISO + 3.85, 4), INOX_ESC, MAT.Metal)
	end
	for k, y in ipairs({ 0.4, 1.15, 1.95, 2.75, 3.5 }) do
		bloco(m, "RipaFrente", v3(7.0, 0.62, 0.16), v3(0, PISO + y, -1.95), tons[(k - 1) % 4 + 1], MAT.Wood)
	end
	bloco(m, "Corrimao", v3(7.3, 0.18, 0.34), v3(0, PISO + 3.85, -1.95), INOX_ESC, MAT.Metal)

	-- traseira: para-choque, lanternas redondas e placa
	bloco(m, "ParaChoqueTras", v3(7.0, 0.4, 0.35), v3(0, 1.75, 9.9), INOX_ESC, MAT.Metal)
	for _, s in ipairs({ -1, 1 }) do
		cilZ(m, "LanternaTras", 0.6, 0.16, v3(s * 2.9, 2.45, 10.05), VERMELHO, MAT.Neon)
		cilZ(m, "AroLanterna", 0.74, 0.1, v3(s * 2.9, 2.45, 10.0), INOX, MAT.Metal)
	end

	-- rampa abaixada: dobradiça no fim do piso
	local rampa = Instance.new("Model")
	rampa.Name = "Rampa"
	rampa.Parent = m
	rampa.PrimaryPart = invisivel(bloco(rampa, "Dobradica", v3(6.4, 0.2, 0.2), v3(0, PISO, 10.0), PRETO))
	local ang, comp = math.atan2(PISO, 4.6), math.sqrt(PISO * PISO + 4.6 * 4.6)
	local base = CFrame.new(0, PISO, 10.0) * CFrame.Angles(ang, 0, 0)
	local tabua = peca(rampa, "Tabua", v3(6.6, 0.2, comp), base * CFrame.new(0, -0.1, comp / 2), MADEIRA, MAT.WoodPlanks)
	tabua.CanCollide = true
	for k = 1, 7 do
		peca(rampa, "Travessa", v3(6.2, 0.14, 0.2), base * CFrame.new(0, 0.06, k * comp / 7.6), INOX_ESC, MAT.Metal)
	end
	for _, s in ipairs({ -1, 1 }) do
		peca(rampa, "Borda", v3(0.22, 0.42, comp), base * CFrame.new(s * 3.35, 0.1, comp / 2), PRETO, MAT.Metal)
	end

	-- vagas invisíveis para as vacas (da cabine até a rampa), 4 studs entre elas
	for i, z in ipairs({ 0.1, 4.0, 7.9 }) do
		invisivel(bloco(m, "Vaga" .. i, v3(1, 0.2, 1), v3(0, PISO + 0.1, z), PRETO))
	end

	local rodas = novasRodas(m)
	local function comEscala(k)
		return function(pai, c, lado)
			if lado < 0 then
				malha(pai, "Pneu", "120404108277976", "129699461228371", v3(1.332, 2.841, 2.912) * k, CFrame.new(c))
			else
				malha(pai, "Pneu", "136480187228384", "85259645449169", v3(1.337, 2.835, 2.914) * k, CFrame.new(c))
			end
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		roda(rodas, v3(s * 3.2, 1.56, -7.53), comEscala(1.1))
		for _, z in ipairs({ 5.1, 8.1 }) do
			roda(rodas, v3(s * 2.95, 1.33, z), comEscala(0.94))
		end
	end
	return m
end

---------------- CAMINHÃO FRIGORÍFICO (cabine moderna, baú branco oco, portas traseiras, caixas)
local PISO_FRIO, TETO_FRIO = 3.0, 9.0
local LARG = 7.2
local ALUMINIO = rgb(176, 182, 190)

local function porta(nome, s)
	local p = Instance.new("Model")
	p.Name = nome
	local alt = TETO_FRIO - PISO_FRIO + 0.2
	local yc = (TETO_FRIO + PISO_FRIO) / 2
	p.PrimaryPart = invisivel(bloco(p, "Dobradica", v3(0.2, 0.2, 0.2), v3(s * 3.55, yc, 10.0), PRETO))
	local xc = s * 1.78
	bloco(p, "Painel", v3(3.5, alt, 0.24), v3(xc, yc, 10.12), BRANCO)
	for _, y in ipairs({ -1, 1 }) do
		bloco(p, "Borracha", v3(3.5, 0.12, 0.06), v3(xc, yc + y * (alt / 2 - 0.1), 10.26), PRETO, MAT.Rubber)
		bloco(p, "Dobra", v3(0.5, 0.3, 0.14), v3(s * 3.2, yc + y * 1.9, 10.3), ALUMINIO, MAT.Metal)
	end
	bloco(p, "Dobra", v3(0.5, 0.3, 0.14), v3(s * 3.2, yc, 10.3), ALUMINIO, MAT.Metal)
	bloco(p, "Borracha", v3(0.1, alt, 0.06), v3(s * 0.08, yc, 10.26), PRETO, MAT.Rubber)
	for _, x in ipairs({ 0.75, 2.1 }) do
		bloco(p, "Tranca", v3(0.13, alt - 0.3, 0.13), v3(s * x, yc, 10.34), ALUMINIO, MAT.Metal)
		bloco(p, "Alavanca", v3(0.75, 0.13, 0.13), v3(s * (x + 0.3), yc - 1.0, 10.46), ALUMINIO, MAT.Metal)
	end
	pintado(bloco(p, "Faixa", v3(3.5, 0.5, 0.05), v3(xc, PISO_FRIO + 0.75, 10.26), AZUL))
	return p
end

-- caixa de carne: papelão, fita e rótulo na traseira (sem carne à mostra)
local function caixa(pasta, n, pos)
	local m = Instance.new("Model")
	m.Name = "Caixa" .. n
	m.PrimaryPart = bloco(m, "Corpo", v3(1.9, 1.6, 3.6), pos, PAPELAO, MAT.Cardboard)
	bloco(m, "Fita", v3(0.5, 0.06, 3.7), pos + v3(0, 0.83, 0), CREME)
	local rotulo = bloco(m, "Rotulo", v3(1.2, 0.6, 0.06), pos + v3(0, 0.1, 1.83), CREME)
	escrever(rotulo, Enum.NormalId.Back, "CARNE", PRETO)
	m.Parent = pasta
end

local function caminhaoFrio()
	local m = novoModelo("CaminhaoFrio")
	local E = 2.0
	local CAB = -6.7

	-- a malha da cabine veio torta 9,77 graus: aqui ela é endireitada
	local reta = CFrame.Angles(0, math.rad(9.773), 0)
	malha(m, "Cabine", "110326256204614", "138159029754264", v3(3.7286, 3.0522, 2.3661) * E, CFrame.new(0, 4.09, CAB) * reta)

	-- chassi, tanque, proteção lateral e para-barros
	for _, s in ipairs({ -1, 1 }) do
		bloco(m, "Chassi", v3(0.45, 0.7, 15), v3(s * 1.4, 1.9, 2.3), PRETO, MAT.Metal)
		bloco(m, "ParaBarro", v3(1.2, 1.5, 0.1), v3(s * 3.0, 1.3, 9.75), PRETO, MAT.Rubber)
		for _, y in ipairs({ 1.3, 2.0 }) do
			bloco(m, "Protecao", v3(0.12, 0.25, 6.2), v3(s * 3.45, y, 0.2), ALUMINIO, MAT.Metal)
		end
		for _, z in ipairs({ -2.6, 0.2, 3.0 }) do
			bloco(m, "SuporteProtecao", v3(0.14, 1.4, 0.2), v3(s * 3.36, 1.9, z), PRETO, MAT.Metal)
		end
	end
	cilZ(m, "Tanque", 1.4, 2.8, v3(-2.6, 1.75, 0), ALUMINIO, MAT.Metal)
	bloco(m, "Bateria", v3(1.2, 1.1, 1.6), v3(2.6, 1.8, -1), PRETO, MAT.Metal)

	-- baú oco
	local Z0, Z1 = -4.2, 10.0
	local comp, zc = Z1 - Z0, (Z0 + Z1) / 2
	local alt, yc = TETO_FRIO - PISO_FRIO, (TETO_FRIO + PISO_FRIO) / 2
	bloco(m, "PisoBau", v3(LARG, 0.5, comp), v3(0, PISO_FRIO - 0.25, zc), rgb(120, 124, 130), MAT.DiamondPlate)
	bloco(m, "Teto", v3(LARG, 0.2, comp), v3(0, TETO_FRIO + 0.1, zc), BRANCO)
	bloco(m, "FrenteBau", v3(LARG, alt, 0.2), v3(0, yc, Z0 + 0.1), BRANCO)
	for _, s in ipairs({ -1, 1 }) do
		bloco(m, "Lateral", v3(0.2, alt, comp), v3(s * (LARG / 2 - 0.1), yc, zc), BRANCO)
		-- cantoneiras de alumínio
		bloco(m, "Cantoneira", v3(0.14, 0.3, comp + 0.1), v3(s * (LARG / 2 + 0.03), TETO_FRIO + 0.05, zc), ALUMINIO, MAT.Metal)
		bloco(m, "Cantoneira", v3(0.14, 0.5, comp + 0.1), v3(s * (LARG / 2 + 0.03), PISO_FRIO - 0.2, zc), ALUMINIO, MAT.Metal)
		for _, z in ipairs({ Z0 + 0.1, Z1 - 0.1 }) do
			bloco(m, "Cantoneira", v3(0.14, alt, 0.25), v3(s * (LARG / 2 + 0.03), yc, z), ALUMINIO, MAT.Metal)
		end
		-- luzes de posição
		for _, z in ipairs({ Z0 + 0.6, zc, Z1 - 0.6 }) do
			bloco(m, "LuzLateral", v3(0.06, 0.16, 0.4), v3(s * (LARG / 2 + 0.12), PISO_FRIO - 0.2, z), rgb(255, 150, 40), MAT.Neon)
		end
		-- pintura: faixa azul larga e fina, e o letreiro
		pintado(bloco(m, "Faixa", v3(0.05, 1.0, comp - 0.3), v3(s * (LARG / 2 + 0.02), PISO_FRIO + 0.75, zc), AZUL))
		bloco(m, "FaixaFina", v3(0.05, 0.18, comp - 0.3), v3(s * (LARG / 2 + 0.02), PISO_FRIO + 1.5, zc), rgb(110, 190, 230))
		local placa = bloco(m, "Letreiro", v3(0.04, 2.2, 10), v3(s * (LARG / 2 + 0.02), yc + 0.9, zc), BRANCO)
		escrever(placa, face(s), "FRIGORÍFICO ❄", AZUL)
		-- traseira
		bloco(m, "LanternaTras", v3(0.9, 0.35, 0.14), v3(s * 2.9, 2.3, 10.0), VERMELHO, MAT.Neon)
		bloco(m, "LuzAlta", v3(0.4, 0.16, 0.1), v3(s * 3.0, TETO_FRIO + 0.12, 10.05), VERMELHO, MAT.Neon)
	end
	bloco(m, "ParaChoqueTras", v3(6.8, 0.35, 0.35), v3(0, 1.4, 9.9), ALUMINIO, MAT.Metal)

	-- aparelho de refrigeração em cima da cabine
	bloco(m, "Refrigeracao", v3(5.0, 1.7, 1.2), v3(0, 8.05, Z0 - 0.6), BRANCO)
	bloco(m, "Grelha", v3(4.4, 1.1, 0.08), v3(0, 8.0, Z0 - 1.22), PRETO, MAT.Metal)
	for k = 0, 4 do
		bloco(m, "Aleta", v3(4.4, 0.08, 0.1), v3(0, 7.56 + k * 0.22, Z0 - 1.27), ALUMINIO, MAT.Metal)
	end

	-- portas traseiras, fechadas (cada uma gira na própria dobradiça)
	porta("PortaEsq", -1).Parent = m
	porta("PortaDir", 1).Parent = m

	-- 12 caixas de carne: 2 fileiras (1 = mais perto da cabine), 3 colunas, 2 camadas
	local caixas = Instance.new("Folder")
	caixas.Name = "Caixas"
	caixas.Parent = m
	for r = 0, 1 do
		for l = 0, 1 do
			for c = 0, 2 do
				caixa(caixas, r * 6 + l * 3 + c + 1, v3(-2.0 + c * 2.0, PISO_FRIO + 0.8 + l * 1.6, 3.2 + r * 4.2))
			end
		end
	end

	-- colisão invisível: um bloco do tamanho do baú e da cabine
	local col = bloco(m, "Colisao", v3(7.0, 7.4, 18.6), v3(0, 5.1, 0.7), PRETO)
	col.Transparency = 1
	col.CanCollide = true

	local rodas = novasRodas(m)
	for _, s in ipairs({ -1, 1 }) do
		for _, z in ipairs({ CAB + 0.77, 5.2, 8.0 }) do
			roda(rodas, v3(s * (if z < 0 then 2.7 else 2.95), 1.32, z), function(pai, c, lado)
				malha(pai, "Pneu", "76743047024311", "86880194453186", v3(2.64, 2.64, 1.05), CFrame.new(c) * CFrame.Angles(0, lado * math.pi / 2, 0))
			end)
		end
	end
	return m
end

---------------- MONTAGEM
local gado = caminhaoGado()
gado.Parent = Modelos
local frio = caminhaoFrio()
frio.Parent = Modelos

return "Modelos montados: CaminhaoGado (" .. contar(gado) .. " peças), CaminhaoFrio (" .. contar(frio) .. " peças)"
