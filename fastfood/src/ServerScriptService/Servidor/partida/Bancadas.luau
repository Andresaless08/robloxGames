-- Bancadas da cozinha que eram só blocos: a mesa de massa e o moedor.
-- O bloco do mapa fica invisível (botão, placa e colisão); aqui é desenhado o que aparece.
-- Mostra o que acontece de verdade: farinha na mesa e carne no moedor. Só visual.

local CollectionService = game:GetService("CollectionService")

local Pecas = require(script.Parent.Pecas)
local Aparelhos = require(script.Parent.Aparelhos)

local Bancadas = {}

local peca, deitado, empe = Pecas.bloco, Pecas.deitado, Pecas.empe
local rgb, v3, CF = Color3.fromRGB, Vector3.new, CFrame.new

local METAL = Enum.Material.Metal
local MARMORE = Enum.Material.Marble
local MADEIRA_LISA = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks
local INOX, INOX_ESCURO = rgb(198, 204, 210), rgb(128, 134, 142)
local LATAO = rgb(201, 162, 90)
local PRETO = rgb(48, 44, 42)
local CREME = rgb(255, 246, 229)
local AZUL = rgb(80, 180, 255)

local pasta: Folder
local farinhaNaMesaBola: BasePart? = nil
local farinhaLigada = false
local moedorLuz: BasePart? = nil
local moedorBolas: { BasePart } = {}
local moedorMoida: { BasePart } = {}
local moedorLigado = false
local moedorChao: CFrame? = nil -- base do moedor (frente = +Z)
local moedorNivel: number? = nil -- nível desenhado agora
local moedorExtras: Folder? = nil -- peças extras do nível (refeitas quando o nível muda)

-- o bloco do mapa só marca o lugar: tira o desenho e o texto dele, mantém botão e colisão
local function esconder(parte: BasePart)
	parte.Transparency = 1
	for _, filho in parte:GetChildren() do
		if filho:IsA("SurfaceGui") then
			filho:Destroy()
		end
	end
end

-- a peça com a etiqueta que está dentro do mapa desta partida (não a cópia guardada)
local function achar(mapa: Instance, tag: string): BasePart?
	for _, parte in CollectionService:GetTagged(tag) do
		if parte:IsA("BasePart") and parte:IsDescendantOf(mapa) then
			return parte
		end
	end
	return nil
end

------------------------------------------------------------------ Mesa de massa

-- de tampo de mármore, gavetas na frente (+Z, do lado de quem sova, como o forno)
local function mesaDeMassa(parte: BasePart)
	esconder(parte)
	local MADEIRA, MADEIRA_ESCURA, MADEIRA_CLARA = rgb(176, 126, 78), rgb(104, 70, 46), rgb(202, 156, 104)
	local CREME, FARINHA = rgb(236, 232, 224), rgb(246, 244, 238)
	local INOX = rgb(198, 204, 210)
	local largura, altura, fundo = parte.Size.X, parte.Size.Y, parte.Size.Z
	local chao = parte.CFrame * CF(0, -altura / 2, 0)
	local frente = fundo / 2

	-- pés, travessa de baixo e tampo de tábua com friso de inox
	for _, x in { -largura / 2 + 0.4, largura / 2 - 0.4 } do
		for _, z in { -frente + 0.4, frente - 0.4 } do
			peca(pasta, v3(0.5, altura - 0.3, 0.5), chao * CF(x, (altura - 0.3) / 2, z), MADEIRA_ESCURA, MADEIRA_LISA)
		end
	end
	peca(pasta, v3(largura - 0.6, 0.18, fundo - 0.6), chao * CF(0, 0.9, 0), MADEIRA, TABUA)
	peca(pasta, v3(largura, 0.34, fundo), chao * CF(0, altura - 0.17, 0), MADEIRA_CLARA, TABUA)
	peca(pasta, v3(largura - 0.4, 0.14, 0.12), chao * CF(0, altura - 0.38, frente + 0.02), INOX, METAL)

	-- três gavetas na frente, com puxador de inox
	for _, x in { -2.8, 0, 2.8 } do
		peca(pasta, v3(2.6, 1, 0.12), chao * CF(x, 1.75, frente - 0.15), MADEIRA, TABUA)
		peca(pasta, v3(0.9, 0.12, 0.16), chao * CF(x, 2.1, frente - 0.01), INOX, METAL)
	end

	-- tampo de mármore
	peca(pasta, v3(largura - 0.8, 0.06, fundo - 0.8), chao * CF(0, altura + 0.03, 0), CREME, MARMORE)
	local tampo = chao * CF(0, altura, 0)

	-- farinha espalhada, rolo, tigela com farinha
	for _, p in { { -2.6, -1.2, 1.5 }, { -1.6, 0.8, 1.1 }, { 2.4, 1.0, 1.3 }, { 3.0, -0.8, 0.9 } } do
		empe(pasta, p[3], 0.1, tampo * CF(p[1], 0.1, p[2]), FARINHA)
	end
	deitado(pasta, 0.5, 3.2, tampo * CF(1.2, 0.3, 1.5) * CFrame.Angles(0, math.rad(12), 0), MADEIRA_CLARA, MADEIRA_LISA)
	empe(pasta, 1.7, 0.7, tampo * CF(-3.3, 0.45, 0.9), rgb(120, 170, 200), METAL)
	empe(pasta, 1.4, 0.2, tampo * CF(-3.3, 0.76, 0.9), FARINHA)

	-- o monte de farinha que aparece quando alguém põe farinha na mesa
	local monte = peca(pasta, v3(1.6, 1.6, 1.6), tampo * CF(0.2, 0.9, 0.3), FARINHA)
	monte.Shape = Enum.PartType.Ball
	monte.Transparency = 1
	farinhaNaMesaBola = monte

	-- dois sacos de farinha em pé, do lado de fora da mesa
	for i = 0, 1 do
		local saco = peca(pasta, v3(1.5, 2.1, 1.1), chao * CF(largura / 2 + 1.1, 1.05 + i * 0.1, -0.8 + i * 1.3) * CFrame.Angles(0, i * 0.25, 0), rgb(236, 224, 196), Enum.Material.Fabric)
		peca(pasta, v3(1.2, 0.5, 0.06), saco.CFrame * CF(0, 0.1, -0.58), rgb(186, 74, 60))
	end
end

------------------------------------------------------------------ Moedor

-- encostado na parede leste: a frente (+Z do desenho) olha para -X, como a fritadeira
local function moedor(parte: BasePart)
	esconder(parte)
	local INOX, INOX_ESCURO, ESCURO = rgb(198, 204, 210), rgb(128, 134, 142), rgb(48, 44, 42)
	local base = parte.Position - v3(0, parte.Size.Y / 2, 0)
	local chao = CFrame.lookAt(base, base + v3(1, 0, 0))
	moedorChao = chao

	-- base, corpo e tampa
	peca(pasta, v3(4.6, 0.4, 4.2), chao * CF(0, 0.2, 0), ESCURO)
	peca(pasta, v3(4.4, 1.9, 4), chao * CF(0, 1.35, 0), INOX, METAL)
	peca(pasta, v3(4.7, 0.25, 4.3), chao * CF(0, 2.4, 0), INOX_ESCURO, METAL)

	-- portinha com puxador
	peca(pasta, v3(3, 1.4, 0.08), chao * CF(-0.4, 1.3, 2.03), INOX_ESCURO, METAL)
	peca(pasta, v3(1.2, 0.14, 0.18), chao * CF(-0.4, 1.85, 2.12), INOX, METAL)

	-- funil de boca larga em cima, com a carne caindo dentro
	local topo = chao * CF(-0.4, 2.55, 0)
	for _, lado in { -1, 1 } do
		peca(pasta, v3(3.4, 2, 0.14), topo * CF(0, 1.0, lado * 1.25) * CFrame.Angles(lado * math.rad(16), 0, 0), INOX, METAL)
		peca(pasta, v3(0.14, 2, 2.9), topo * CF(lado * 1.55, 1.0, 0) * CFrame.Angles(0, 0, -lado * math.rad(16)), INOX, METAL)
	end
	peca(pasta, v3(2.6, 0.1, 2.4), topo * CF(0, 1.4, 0), rgb(40, 24, 24))
	for i, p in { { -0.6, 0 }, { 0.5, 0.5 }, { 0.1, -0.6 }, { -0.2, 0.7 } } do
		local bola = peca(pasta, v3(0.9, 0.7, 0.9), topo * CF(p[1], 1.65 + i * 0.05, p[2]), rgb(214, 96, 104), Enum.Material.SmoothPlastic)
		bola.Shape = Enum.PartType.Ball
		bola.Transparency = 1
		table.insert(moedorBolas, bola)
	end

	-- bico na frente e bandeja onde a carne moída cai
	peca(pasta, v3(1.6, 0.9, 1.1), chao * CF(0.9, 1.6, 2.35), INOX, METAL)
	peca(pasta, v3(2.6, 0.12, 1.6), chao * CF(0.9, 0.95, 2.7), INOX, METAL)
	for _, lado in { -1, 1 } do
		peca(pasta, v3(0.1, 0.3, 1.6), chao * CF(0.9 + lado * 1.3, 1.1, 2.7), INOX_ESCURO, METAL)
	end
	for i = 1, 6 do
		local tira = peca(pasta, v3(0.9, 0.18, 0.28), chao * CF(0.2 + (i % 3) * 0.7, 1.08 + (i // 4) * 0.12, 2.35 + (i % 2) * 0.5) * CFrame.Angles(0, i * 0.8, 0), rgb(222, 104, 112))
		tira.Transparency = 1
		table.insert(moedorMoida, tira)
	end

	-- motor atrás e a luz que mostra o que ele está fazendo
	empe(pasta, 1.5, 1.6, chao * CF(1.5, 3.3, -1.1), ESCURO, METAL)
	moedorLuz = peca(pasta, v3(0.5, 0.3, 0.1), chao * CF(1.4, 1.95, 2.06), rgb(70, 70, 76))
end

------------------------------------------------------------------ Melhorias

-- Peças extras do moedor por nível (Loja). Feitas de novo quando o nível muda; no nível 1 não sobra nada.
-- Nível 2: parafusos e anel de cromo no funil. Nível 3: carcaça maior atrás e luz azul.
-- Nível 4: detalhes de latão. Em todos (do 2 para cima), plaquinha "NÍVEL n" em cima, à direita.
local function montarExtrasMoedor(nivel: number)
	if moedorExtras then
		moedorExtras:Destroy()
		moedorExtras = nil
	end
	moedorNivel = nivel
	if nivel <= 1 or not moedorChao then
		return
	end

	local extra = Instance.new("Folder")
	extra.Name = "ExtrasMoedor"
	extra.Parent = pasta
	moedorExtras = extra
	local chao = moedorChao
	local function p(tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?): Part
		return peca(extra, tamanho, chao * cf, cor, material)
	end

	if nivel >= 2 then
		-- parafusos de cromo nos cantos da frente
		for _, x in { -2.05, 2.05 } do
			for _, y in { 0.8, 2.0 } do
				local parafuso = p(v3(0.24, 0.24, 0.24), CF(x, y, 2.1), INOX, METAL)
				parafuso.Shape = Enum.PartType.Ball
			end
		end
		-- funil maior: anel de cromo em volta da boca de cima
		empe(extra, 3.6, 0.14, chao * CF(-0.4, 2.6, 0), INOX, METAL)
	end

	if nivel >= 3 then
		-- carcaça do motor, mais volume, em cima e atrás (a parede fica logo atrás: não passa dela)
		p(v3(2.5, 1.5, 1.6), CF(1.4, 3.2, -1.3), INOX_ESCURO, METAL)
		-- luz azul no lado do motor (a luz laranja da frente continua a de sempre)
		p(v3(0.06, 0.3, 0.6), CF(2.67, 3.2, -1.3), AZUL, Enum.Material.Neon)
	end

	if nivel >= 4 then
		-- detalhes dourados: anel do funil e puxador de latão
		empe(extra, 3.7, 0.08, chao * CF(-0.4, 2.71, 0), LATAO, METAL)
		p(v3(1.3, 0.16, 0.2), CF(-0.4, 1.85, 2.2), LATAO, METAL)
	end

	-- plaquinha pequena, em pé em cima do corpo, à direita (a frente é +Z)
	local placa = p(v3(1.0, 0.7, 0.12), CF(1.85, 2.875, 1.2), PRETO)
	Pecas.escrever(placa, Enum.NormalId.Back, "NÍVEL " .. nivel, if nivel >= 4 then LATAO else CREME)
end

------------------------------------------------------------------ Ligar

-- Monta as duas bancadas na partida. Chamado depois de Moveis.preparar.
function Bancadas.preparar(mapa: Instance, visual: Instance)
	pasta = Instance.new("Folder")
	pasta.Name = "Bancadas"
	pasta.Parent = visual
	farinhaNaMesaBola, moedorLuz = nil, nil
	farinhaLigada, moedorLigado = false, false
	table.clear(moedorBolas)
	table.clear(moedorMoida)
	moedorChao, moedorNivel, moedorExtras = nil, nil, nil

	local mesa = achar(mapa, "MesaDeMassa")
	if mesa then
		mesaDeMassa(mesa)
	end
	local maquina = achar(mapa, "Moedor")
	if maquina then
		moedor(maquina)
	end
end

-- Mostra o estado de verdade: farinha na mesa e carne sendo moída (luz laranja).
function Bancadas.mostrar(farinhaNaMesa: number, carneNoMoedor: number)
	local nivel = Aparelhos.nivel("moedor")
	if nivel ~= moedorNivel then
		montarExtrasMoedor(nivel)
	end

	local comFarinha = farinhaNaMesa > 0
	if farinhaNaMesaBola and comFarinha ~= farinhaLigada then
		farinhaLigada = comFarinha
		farinhaNaMesaBola.Transparency = if comFarinha then 0 else 1
	end

	local moendo = carneNoMoedor > 0
	if moendo ~= moedorLigado then
		moedorLigado = moendo
		if moedorLuz then
			moedorLuz.Color = if moendo then rgb(255, 170, 60) else rgb(70, 70, 76)
			moedorLuz.Material = if moendo then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
		for _, bola in moedorBolas do
			bola.Transparency = if moendo then 0 else 1
		end
		for _, tira in moedorMoida do
			tira.Transparency = if moendo then 0 else 1
		end
	end
end

return Bancadas
