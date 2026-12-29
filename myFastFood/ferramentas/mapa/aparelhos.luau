-- Móveis e aparelhos do restaurante. O desenho é o do Último Hambúrguer (partida/Moveis, Bancadas,
-- Fritadeira, Salao, montar-modelos e montar-mapa), com as mesmas medidas. Cada aparelho cabe em 1 quadrado de 4 x 4.
-- Frente em -Z, base em y 0. O que muda durante o jogo tem nome com número (Bun1, Patty3...), e
-- "Level2" a "Level4" só aparecem com o aparelho melhorado: quem mostra e esconde é Cliente/Producao.
-- A vitrine da loja tira "LevelN" e "Chimney" (Ui.vitrine).
local roblox = require("@lune/roblox")
local P = require("./pecas")
local Predios = require("./predios")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb

local MADEIRA_BASE = rgb(112, 78, 50)
local FARINHA = rgb(246, 244, 238)
local VINHO = rgb(186, 74, 60)
local LED = rgb(90, 255, 140)

local function b(m, sx, sy, sz, x, y, z, cor, mat, nome)
	return P.bloco(m, v3(sx, sy, sz), cf(x, y, z), cor, mat, nome)
end
local function cil(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z), cor, mat, nome)
end
-- cilindro deitado, virado para a frente (botões)
local function botao(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z) * CFrame.Angles(rad(90), 0, 0), cor, mat, nome)
end
-- cilindro deitado, ao longo de X (barras e puxadores)
local function barra(m, d, comp, x, y, z, cor, mat, nome)
	local p = b(m, comp, d, d, x, y, z, cor, mat, nome)
	p.Shape = Enum.PartType.Cylinder
	return p
end

------------------------------------------------------------------ comida

-- brioche de cúpula lisa; `y` é onde ele encosta
local function pao(m, x, y, z, nome, d)
	d = d or 1
	local p = P.modelo(m, nome)
	cil(p, 0.89 * d, 0.07 * d, x, y + 0.035 * d, z, rgb(194, 118, 46), nil, "Bread")
	cil(p, 0.98 * d, 0.17 * d, x, y + 0.15 * d, z, rgb(226, 154, 70), nil, "Bread")
	cil(p, 0.93 * d, 0.04 * d, x, y + 0.25 * d, z, rgb(150, 84, 30), nil, "Bread")
	P.cupula(p, d, 0.42 * d, cf(x, y + 0.26 * d, z), rgb(204, 120, 42), nil, "Bread")
end

-- carne em dois discos, para a borda parecer arredondada
local function bife(m, x, y, z, nome, frita)
	cil(m, 0.84, 0.13, x, y + 0.09, z, if frita then rgb(112, 60, 32) else rgb(188, 80, 82), M.Slate, nome)
	cil(m, 0.76, 0.18, x, y + 0.09, z, if frita then rgb(92, 48, 26) else rgb(170, 66, 68), M.Slate, nome)
end

------------------------------------------------------------------ pedaços que se repetem

local function pes(m, larg, fundo, alt, grosso, cor, mat)
	for _, x in { -larg / 2 + grosso / 2, larg / 2 - grosso / 2 } do
		for _, z in { -fundo / 2 + grosso / 2, fundo / 2 - grosso / 2 } do
			b(m, grosso, alt, grosso, x, alt / 2, z, cor, mat, "Leg")
		end
	end
end

-- almofada de madeira com moldura nos quatro lados, na frente do móvel
local function almofada(m, larg, alt, x, y, z)
	b(m, larg, alt, 0.1, x, y, z, C.madeira, M.WoodPlanks, "Panel")
	for _, s in { -1, 1 } do
		b(m, larg, 0.13, 0.18, x, y + s * alt / 2, z - 0.02, C.madeiraClara, M.Wood, "Panel")
		b(m, 0.13, alt + 0.13, 0.18, x + s * larg / 2, y, z - 0.02, C.madeiraClara, M.Wood, "Panel")
	end
end

local function molhos(m, x, y, z)
	for i, cor in { VINHO, C.laranja } do
		local px = x + (i - 1.5) * 0.42
		cil(m, 0.34, 0.7, px, y + 0.35, z, cor, nil, "Sauce")
		cil(m, 0.13, 0.26, px, y + 0.83, z, C.creme, nil, "Sauce")
	end
end

-- peças do nível: um grupo que o jogo liga quando o aparelho chega lá
local function nivel(m, n)
	return P.modelo(m, "Level" .. n)
end

local A = {}

-- Estica em X sem deformar as coisas pequenas: tampos e tábuas crescem, o resto só se afasta.
local function alargar(m, k)
	for _, d in m:GetChildren() do
		if d:IsA("Model") then
			local a, z = P.caixa(d)
			P.levar(d, cf((a.X + z.X) / 2 * (k - 1), 0, 0))
		else
			local c = d.CFrame
			d.CFrame = c + v3(c.X * (k - 1), 0, 0)
			if d.Size.X > 1.2 and c.RightVector.X > 0.999 then
				d.Size = v3(d.Size.X * k, d.Size.Y, d.Size.Z)
			end
		end
	end
end

------------------------------------------------------------------ salão

-- registradora em cima de um balcão da altura `y`: gaveta, tela virada para quem atende e maquininha para o cliente
local function registradora(m, y)
	local function c(x, h, z)
		return cf(x, y + h, z)
	end
	b(m, 1.45, 0.34, 1.15, -0.2, y + 0.17, 0.2, C.preto, nil, "Drawer")
	b(m, 0.45, 0.08, 0.06, -0.2, y + 0.18, 0.8, C.inox, M.Metal, "Drawer")
	b(m, 0.18, 0.45, 0.18, -0.2, y + 0.54, 0.15, C.inoxEscuro, M.Metal, "Stem")
	local tela = c(-0.2, 1.06, 0.15) * CFrame.Angles(rad(-10), 0, 0)
	P.bloco(m, v3(1.35, 0.9, 0.14), tela, C.preto, nil, "Screen")
	P.bloco(m, v3(1.18, 0.72, 0.03), tela * cf(0, 0, 0.08), rgb(24, 40, 40), nil, "Screen")
	for i, cor in { LED, C.laranja, rgb(150, 220, 200) } do -- pedidos na tela
		P.bloco(m, v3(0.95 - i * 0.14, 0.09, 0.02), tela * cf(-i * 0.05, 0.38 - i * 0.18, 0.1), cor, M.Neon, "Screen")
	end
	local icone = P.modelo(m, "Logo") -- atrás da tela, o que o cliente vê
	Predios.hamburguer(icone, CFrame.identity, 0.085)
	P.levar(icone, tela * cf(0, -0.22, -0.1))
	local maquina = c(0.9, 0.16, -0.55) * CFrame.Angles(rad(-25), 0, 0)
	P.bloco(m, v3(0.42, 0.18, 0.7), maquina, C.preto, nil, "Card")
	P.bloco(m, v3(0.32, 0.03, 0.26), maquina * cf(0, 0.1, 0.15), rgb(150, 220, 200), nil, "Card")
	-- campainha e canudos
	cil(m, 0.42, 0.08, -1.2, y + 0.04, -0.6, C.preto, nil, "Bell")
	P.cupula(m, 0.36, 0.22, c(-1.2, 0.07, -0.6), C.latao, M.Metal, "Bell")
	cil(m, 0.08, 0.1, -1.2, y + 0.32, -0.6, C.inox, M.Metal, "Bell")
	cil(m, 0.34, 0.5, 1.3, y + 0.25, 0.5, C.inox, M.Metal, "Straws")
	for i = 1, 4 do
		P.bloco(m, v3(0.05, 0.55, 0.05), c(1.3 + math.cos(i * 1.6) * 0.08, 0.71, 0.5 + math.sin(i * 1.6) * 0.08) * CFrame.Angles(math.sin(i) * 0.2, 0, math.cos(i) * 0.2), if i % 2 == 0 then VINHO else C.creme, nil, "Straws")
	end
end

function A.counter(m)
	b(m, 4, 0.45, 1.3, 0, 0.22, 0.15, C.preto, nil, "Foot")
	b(m, 4, 2.45, 1.7, 0, 1.67, 0.05, MADEIRA_BASE, M.Wood, "Body")
	for _, x in { -0.94, 0.94 } do
		almofada(m, 1.56, 1.8, x, 1.72, -0.82)
	end
	for _, x in { -1.92, 1.92 } do -- pilastras: juntas, viram uma só entre dois balcões
		b(m, 0.16, 2.9, 1.86, x, 1.45, 0, C.verde, nil, "Post")
		b(m, 0.16, 0.3, 1.96, x, 0.15, 0, C.verdeEscuro, nil, "Post")
	end
	b(m, 4, 0.14, 2.05, 0, 3.03, 0, C.preto, nil, "Edge")
	b(m, 4, 0.28, 2.25, 0, 3.24, 0, C.pedra, M.Marble, "Top")
	b(m, 3.7, 0.07, 0.1, 0, 2.93, -0.95, C.quente, M.Neon, "Strip")
	-- apoio de pés de latão
	barra(m, 0.18, 4, 0, 0.62, -1.08, C.latao, M.Metal, "Rail")
	for _, x in { -1.4, 1.4 } do
		b(m, 0.12, 0.12, 0.4, x, 0.62, -0.92, C.latao, M.Metal, "Rail")
	end
	-- lado de quem atende: gaveta e portinhas
	b(m, 3.4, 0.5, 0.08, 0, 2.5, 0.92, C.madeira, M.WoodPlanks, "Drawer")
	b(m, 1, 0.1, 0.12, 0, 2.5, 1, C.inox, M.Metal, "Handle")
	for _, x in { -0.88, 0.88 } do
		b(m, 1.6, 1.5, 0.08, x, 1.4, 0.92, C.madeira, M.WoodPlanks, "Door")
		b(m, 0.1, 0.6, 0.12, x * 0.25, 1.6, 1, C.inox, M.Metal, "Handle")
	end
	b(m, 3.6, 0.03, 1.05, 0, 3.385, -0.1, C.inox, M.Metal, "Mat") -- onde ficam os lanches prontos
	P.colisor(m, v3(4, 3.38, 2), cf(0, 1.69, 0))
end

-- O caixa é um balcão com a registradora em cima e a placa de pedidos: encosta nos outros balcões.
function A.checkout(m, texto)
	A.counter(m)
	m:FindFirstChild("Mat"):Destroy()
	registradora(m, 3.38)
	for _, x in { -1.75, 1.75 } do
		b(m, 0.12, 4.2, 0.12, x, 5.48, 0.2, C.latao, M.Metal, "Pole")
	end
	local placa = b(m, 3.9, 0.85, 0.2, 0, 7.6, 0.2, C.verde, nil, "Sign")
	for _, lado in { "Front", "Back" } do
		P.escrever(placa, lado, texto("sign.order"), C.creme, "sign.order")
	end
	b(m, 4.05, 0.12, 0.28, 0, 8.07, 0.2, C.latao, M.Metal, "Pole")
end

-- Mesa e cadeiras com as medidas exatas do Último Hambúrguer (partida/Salao.luau).
-- Quem senta e o prato seguem estas alturas: ASSENTO e TAMPO em Cliente/Gente, distância em Servidor/Salao.
local MESA_MADEIRA, ESTOFADO, FERRO = rgb(176, 122, 72), rgb(31, 138, 132), rgb(58, 56, 58)
local DISTANCIA = 2.9 -- do centro da mesa ao da cadeira

local function cadeira(m, c)
	local function q(sx, sy, sz, x, y, z, cor, mat)
		P.bloco(m, v3(sx, sy, sz), c * cf(x, y, z), cor, mat, "Chair")
	end
	q(1.55, 0.18, 1.55, 0, 0.95, 0, C.madeiraEscura, M.Wood)
	q(1.4, 0.22, 1.4, 0, 1.11, 0, ESTOFADO, M.Fabric)
	for _, x in { -0.64, 0.64 } do
		for _, z in { -0.64, 0.64 } do
			q(0.18, 0.9, 0.18, x, 0.45, z, C.madeiraEscura, M.Wood)
		end
		q(0.2, 1.75, 0.2, x, 1.9, 0.72, C.madeiraEscura, M.Wood)
	end
	q(1.5, 0.55, 0.22, 0, 2.45, 0.72, ESTOFADO, M.Fabric)
	q(1.62, 0.14, 0.28, 0, 2.8, 0.72, MESA_MADEIRA, M.Wood)
	q(1.2, 0.14, 0.14, 0, 1.7, 0.72, MESA_MADEIRA, M.Wood)
end

function A.table(m)
	cil(m, 4.4, 0.22, 0, 2.49, 0, MESA_MADEIRA, M.Wood, "Top")
	cil(m, 4.56, 0.14, 0, 2.34, 0, C.madeiraEscura, M.Wood, "Edge")
	cil(m, 0.55, 2.2, 0, 1.2, 0, FERRO, M.Metal, "Stand")
	cil(m, 2.3, 0.18, 0, 0.19, 0, FERRO, M.Metal, "Stand")
	-- porta-guardanapos e vasinho
	b(m, 0.55, 0.4, 0.25, -0.25, 2.8, 0, FERRO, M.Metal, "Napkins")
	b(m, 0.42, 0.3, 0.16, -0.25, 2.96, 0, C.creme, nil, "Napkins")
	cil(m, 0.34, 0.45, 0.28, 2.83, 0, ESTOFADO, nil, "Vase")
	for i, cor in { VINHO, C.laranja, C.creme } do
		local a = i * 2.1
		b(m, 0.05, 0.3, 0.05, 0.28 + math.cos(a) * 0.1, 3.16, math.sin(a) * 0.1, rgb(80, 130, 60), nil, "Stem")
		P.bola(m, 0.24, cf(0.28 + math.cos(a) * 0.14, 3.34 + i * 0.04, math.sin(a) * 0.14), cor, nil, "Flower")
	end
	for i = 0, 3 do
		local g = CFrame.Angles(0, rad(90 * i), 0)
		cadeira(m, g * cf(0, 0, DISTANCIA))
		P.colisor(m, v3(1.6, 1.3, 1.6), g * cf(0, 0.65, DISTANCIA))
	end
	P.colisor(m, v3(3.6, 2.6, 3.6), cf(0, 1.3, 0))
end

------------------------------------------------------------------ pão

function A.dough(m, texto)
	pes(m, 4, 3, 2.9, 0.38, C.madeiraEscura, M.Wood)
	b(m, 3.6, 0.16, 2.6, 0, 0.7, 0, C.madeira, M.WoodPlanks, "Shelf")
	b(m, 4, 0.3, 3, 0, 3, 0, C.madeiraClara, M.WoodPlanks, "Top")
	b(m, 3.8, 0.1, 0.1, 0, 2.82, -1.5, C.inox, M.Metal, "Trim")
	b(m, 3.7, 0.06, 2.7, 0, 3.17, 0, rgb(236, 232, 224), M.Marble, "Marble")
	for _, x in { -0.85, 0.85 } do
		b(m, 1.55, 0.62, 0.12, x, 2.4, -1.36, C.madeira, M.WoodPlanks, "Drawer")
		b(m, 0.62, 0.1, 0.14, x, 2.55, -1.47, C.inox, M.Metal, "Handle")
		b(m, 1.5, 0.55, 2.3, x, 2.42, -0.15, C.madeiraEscura, M.Wood, "Drawer")
	end
	-- farinha espalhada, tigela e rolo com cabos
	for _, q in { { -0.7, -0.6, 0.9 }, { 0.5, 0.5, 1.2 }, { 1.2, -0.5, 0.7 } } do
		cil(m, q[3], 0.04, q[1], 3.21, q[2], FARINHA, nil, "Flour")
	end
	cil(m, 1.05, 0.5, -1.2, 3.45, 0.6, rgb(120, 170, 200), M.Metal, "Bowl")
	cil(m, 0.9, 0.1, -1.2, 3.68, 0.6, FARINHA, nil, "Bowl")
	P.cupula(m, 0.8, 0.26, cf(-1.2, 3.7, 0.6), FARINHA, nil, "Bowl")
	local g = cf(-0.75, 3.42, -0.85) * CFrame.Angles(0, rad(14), 0)
	for _, q in { { 1.35, 0.42, C.madeiraClara }, { 2, 0.18, VINHO } } do
		P.bloco(m, v3(q[1], q[2], q[2]), g, q[3], M.Wood, "Pin").Shape = Enum.PartType.Cylinder
	end
	for i, q in { { 0.35, -0.2 }, { 1.2, 0.35 }, { 0.55, 0.85 } } do -- massa esperando o forno
		P.cupula(m, 0.86, 0.46, cf(q[1], 3.2, q[2]), rgb(244, 222, 180), nil, "Dough" .. i)
	end
	for i, x in { -0.9, 0.75 } do -- sacos de farinha
		local s = P.modelo(m, "Sack" .. i)
		local c = cf(x, 0.78, 0.1) * CFrame.Angles(0, i * 0.3 - 0.45, 0)
		P.bloco(s, v3(1.15, 1, 0.95), c * cf(0, 0.5, 0), rgb(236, 224, 196), M.Fabric, "Cloth")
		P.bloco(s, v3(0.7, 0.2, 0.55), c * cf(0, 1.08, 0), rgb(214, 198, 164), M.Fabric, "Cloth")
		P.bloco(s, v3(0.85, 0.42, 0.06), c * cf(0, 0.5, -0.48), VINHO, nil, "Label")
		P.bloco(s, v3(0.5, 0.1, 0.03), c * cf(0, 0.5, -0.52), C.creme, nil, "Label")
	end
	P.colisor(m, v3(4, 3.2, 3), cf(0, 1.6, 0))
end

-- forno a gás industrial, de porta de vidro
function A.oven(m)
	local INOX, ESCURO, PRETO = rgb(196, 201, 207), rgb(122, 128, 136), rgb(45, 46, 50)
	for _, x in { -1.7, 1.7 } do
		for _, z in { -1.1, 1.1 } do
			cil(m, 0.36, 0.4, x, 0.2, z, PRETO, M.Metal, "Foot")
		end
	end
	b(m, 4, 1, 2.8, 0, 0.9, 0, INOX, M.Metal, "Base")
	b(m, 3.4, 0.06, 0.05, 0, 1.18, -1.42, ESCURO, M.Metal, "Trim")
	b(m, 3.4, 0.06, 0.05, 0, 0.55, -1.42, ESCURO, M.Metal, "Trim")
	barra(m, 0.16, 1.5, 0, 0.92, -1.52, PRETO, M.Metal, "Handle")
	-- câmara: lados com ventilação, fundo escuro, duas grades
	for _, s in { -1, 1 } do
		b(m, 0.36, 2.5, 2.8, s * 1.82, 2.65, 0, INOX, M.Metal, "Side")
		for i = -1, 1 do
			b(m, 0.05, 0.1, 1.3, s * 2.01, 2.65 + i * 0.3, 0.15, PRETO, nil, "Vent")
		end
	end
	b(m, 3.3, 2.5, 0.2, 0, 2.65, 1.3, INOX, M.Metal, "Back")
	b(m, 3.28, 2.5, 0.08, 0, 2.65, 1.16, rgb(70, 48, 40), nil, "Inside")
	b(m, 3.28, 0.06, 2.5, 0, 1.43, -0.1, PRETO, M.Metal, "Inside")
	for _, y in { 1.85, 2.9 } do
		for i = 0, 4 do
			b(m, 3.26, 0.05, 0.05, 0, y, -0.95 + i * 0.45, ESCURO, M.Metal, "Grid")
		end
	end
	for i = 1, 6 do
		pao(m, ((i - 1) % 3 - 1) * 1.04, if i <= 3 then 1.88 else 2.93, -0.35, "Baked" .. i, 0.9)
	end
	local fogo = b(m, 3, 0.1, 0.3, 0, 1.52, 0.85, rgb(255, 140, 50), M.Neon, "Fire")
	P.luz(fogo, 9, 1.3, rgb(255, 140, 60))
	-- porta de vidro com aro de inox e puxador
	for _, y in { 1.54, 3.76 } do
		b(m, 3.3, 0.28, 0.16, 0, y, -1.42, INOX, M.Metal, "Door")
	end
	for _, x in { -1.52, 1.52 } do
		b(m, 0.26, 2.5, 0.16, x, 2.65, -1.42, INOX, M.Metal, "Door")
	end
	b(m, 2.8, 1.96, 0.06, 0, 2.65, -1.42, rgb(90, 140, 160), M.Glass, "Glass").Transparency = 0.72
	barra(m, 0.18, 2.6, 0, 3.76, -1.68, PRETO, M.Metal, "Handle")
	for _, x in { -1.1, 1.1 } do
		b(m, 0.13, 0.13, 0.24, x, 3.76, -1.55, PRETO, M.Metal, "Handle")
	end
	-- painel: botões com marca, visor e lâmpada
	b(m, 4, 0.95, 2.8, 0, 4.38, 0, INOX, M.Metal, "Panel")
	for i = 0, 2 do
		local x = -1.55 + i * 0.52
		botao(m, 0.38, 0.18, x, 4.38, -1.48, PRETO, nil, "Knob")
		b(m, 0.05, 0.16, 0.03, x, 4.47, -1.58, rgb(255, 255, 255), nil, "Knob")
	end
	b(m, 1.05, 0.42, 0.06, 0.55, 4.38, -1.42, PRETO, nil, "Display")
	b(m, 0.66, 0.13, 0.03, 0.55, 4.38, -1.46, LED, M.Neon, "Digits")
	botao(m, 0.24, 0.08, 1.55, 4.38, -1.44, rgb(255, 60, 40), M.Neon, "Lamp")
	b(m, 4.1, 0.14, 2.9, 0, 4.92, 0, ESCURO, M.Metal, "Top")
	-- chaminé até o teto
	cil(m, 0.95, 0.5, 1.1, 5.2, 0.5, ESCURO, M.Metal, "Pipe")
	cil(m, 0.7, 8.4, 1.1, 9.4, 0.5, ESCURO, M.Metal, "Chimney")
	cil(m, 0.86, 0.14, 1.1, 7.4, 0.5, INOX, M.Metal, "Chimney")

	local n2 = nivel(m, 2) -- assadeiras em cima e filete de latão
	for i = 0, 2 do
		b(n2, 1.9, 0.07, 1.7, -0.75, 5.06 + i * 0.2, -0.1, INOX, M.Metal, "Tray")
		b(n2, 1.7, 0.1, 1.5, -0.75, 5.14 + i * 0.2, -0.1, ESCURO, M.Metal, "Tray")
	end
	b(n2, 4.02, 0.08, 0.08, 0, 4.88, -1.46, C.latao, M.Metal, "Brass")
	local n3 = nivel(m, 3) -- moldura dourada na porta
	for _, y in { 1.38, 3.94 } do
		b(n3, 3.46, 0.08, 0.1, 0, y, -1.46, C.latao, M.Metal, "Brass")
	end
	for _, x in { -1.69, 1.69 } do
		b(n3, 0.08, 2.6, 0.1, x, 2.66, -1.46, C.latao, M.Metal, "Brass")
	end
	local n4 = nivel(m, 4) -- luzes no painel e anéis de latão
	b(n4, 1.3, 0.06, 0.05, -1.05, 4.02, -1.43, rgb(255, 170, 60), M.Neon, "Glow")
	b(n4, 1.3, 0.06, 0.05, 1.05, 4.02, -1.43, LED, M.Neon, "Glow")
	cil(n4, 1.05, 0.12, 1.1, 5.4, 0.5, C.latao, M.Metal, "Brass")
	cil(n4, 1.05, 0.12, 1.1, 5.08, 0.5, C.latao, M.Metal, "Brass")
	P.colisor(m, v3(4, 5, 2.9), cf(0, 2.5, 0))
end

-- estante aberta; os pães aparecem conforme o estoque
function A.rack(m, texto)
	b(m, 4, 5, 0.16, 0, 2.5, 0.88, C.madeiraEscura, M.WoodPlanks, "Back")
	for _, x in { -1.86, 1.86 } do
		for _, z in { -0.8, 0.72 } do
			b(m, 0.28, 5.2, 0.28, x, 2.6, z, C.madeiraEscura, M.Wood, "Post")
		end
		for _, y in { 0.72, 2.17, 3.62 } do
			b(m, 0.12, 0.14, 1.3, x, y + 0.3, -0.04, C.madeira, M.Wood, "Side")
		end
	end
	for andar, y in { 0.7, 2.15, 3.6 } do
		b(m, 3.7, 0.16, 1.7, 0, y - 0.08, 0, C.madeira, M.WoodPlanks, "Shelf")
		b(m, 3.5, 0.26, 0.12, 0, y + 0.08, -0.84, C.madeiraClara, M.Wood, "Lip")
		for i = 1, 6 do -- primeiro a fileira da frente
			pao(m, ((i - 1) % 3 - 1) * 1.12, y, if i <= 3 then -0.3 else 0.42, "Bun" .. (andar - 1) * 6 + i, 1)
		end
	end
	b(m, 4.2, 0.2, 2, 0, 5.2, 0, C.madeiraEscura, M.WoodPlanks, "Top")
	b(m, 3.3, 0.85, 0.12, 0, 5.75, -0.6, C.madeiraEscura, nil, "Sign")
	P.escrever(b(m, 3.1, 0.65, 0.12, 0, 5.75, -0.66, C.creme, nil, "Sign"), "Front", texto("item.rack"), C.madeiraEscura, "item.rack")
	P.colisor(m, v3(4, 5.3, 2), cf(0, 2.65, 0))
	P.levar(m, cf(0, 0, 0.55)) -- encostada no fundo do quadrado
end

------------------------------------------------------------------ carne

function A.grinder(m)
	b(m, 2.9, 0.35, 2.7, 0, 0.17, 0.1, C.preto, nil, "Foot")
	b(m, 2.8, 2, 2.6, 0, 1.35, 0.1, C.inox, M.Metal, "Body")
	b(m, 3, 0.2, 2.8, 0, 2.45, 0.1, C.inoxEscuro, M.Metal, "Top")
	b(m, 1.7, 1.3, 0.08, -0.5, 1.3, -1.23, C.inoxEscuro, M.Metal, "Door")
	b(m, 0.8, 0.1, 0.14, -0.5, 1.75, -1.32, C.inox, M.Metal, "Handle")
	-- funil de boca larga, com a carne dentro
	for _, s in { -1, 1 } do
		P.bloco(m, v3(2.1, 1.35, 0.1), cf(-0.25, 3.2, 0.25 + s * 0.8) * CFrame.Angles(rad(16 * s), 0, 0), C.inox, M.Metal, "Funnel")
		P.bloco(m, v3(0.1, 1.35, 1.85), cf(-0.25 + s * 1, 3.2, 0.25) * CFrame.Angles(0, 0, rad(-16 * s)), C.inox, M.Metal, "Funnel")
	end
	b(m, 1.75, 0.08, 1.45, -0.25, 3.4, 0.25, rgb(40, 24, 24), nil, "Hole")
	for i, q in { { -0.4, 0 }, { 0.35, 0.32 }, { 0.08, -0.38 }, { -0.12, 0.45 } } do
		P.cupula(m, 0.75, 0.32, cf(-0.25 + q[1], 3.5 + i * 0.04, 0.25 + q[2]), rgb(214, 96, 104), nil, "Meat1")
	end
	-- bico e bandeja onde cai a carne moída
	b(m, 1, 0.65, 0.5, 0.75, 1.75, -1.35, C.inox, M.Metal, "Spout")
	botao(m, 0.55, 0.12, 0.75, 1.75, -1.62, C.inoxEscuro, M.Metal, "Spout")
	b(m, 1.35, 0.08, 0.75, 0.75, 1.05, -1.5, C.inox, M.Metal, "Tray")
	for _, s in { -1, 1 } do
		b(m, 0.06, 0.2, 0.75, 0.75 + s * 0.67, 1.14, -1.5, C.inoxEscuro, M.Metal, "Tray")
	end
	for i = 1, 6 do
		P.bloco(m, v3(0.5, 0.11, 0.16), cf(0.42 + (i % 3) * 0.32, 1.14 + i // 4 * 0.09, -1.62 + (i % 2) * 0.24) * CFrame.Angles(0, i * 0.8, 0), rgb(222, 104, 112), nil, "Meat1")
	end
	-- motor, botões e luz (laranja quando mói)
	cil(m, 0.85, 1.05, 1, 3.05, 0.95, C.preto, M.Metal, "Motor")
	cil(m, 0.95, 0.12, 1, 3.6, 0.95, C.inox, M.Metal, "Motor")
	b(m, 0.34, 0.2, 0.06, 1.15, 2.2, -1.23, rgb(70, 70, 76), nil, "Light")
	botao(m, 0.2, 0.1, 0.72, 2.2, -1.24, VINHO, nil, "Knob")

	local n2 = nivel(m, 2) -- parafusos e anel de cromo
	for _, x in { -1.28, 1.28 } do
		for _, y in { 0.55, 2.2 } do
			P.bola(n2, 0.17, cf(x, y, -1.22), C.inox, M.Metal, "Bolt")
		end
	end
	cil(n2, 2.3, 0.12, -0.25, 2.6, 0.25, C.inox, M.Metal, "Ring")
	local n3 = nivel(m, 3) -- carcaça e luz azul
	b(n3, 1.1, 1, 1, 0.92, 3.08, 0.95, C.inoxEscuro, M.Metal, "Case")
	b(n3, 0.05, 0.2, 0.5, 1.48, 3.1, 0.95, rgb(80, 180, 255), M.Neon, "Glow")
	local n4 = nivel(m, 4) -- latão
	cil(n4, 2.4, 0.07, -0.25, 2.7, 0.25, C.latao, M.Metal, "Brass")
	b(n4, 0.9, 0.12, 0.16, -0.5, 1.75, -1.34, C.latao, M.Metal, "Brass")
	P.colisor(m, v3(3, 3.8, 2.9), cf(0, 1.9, 0.05))
end

-- geladeira de duas portas de vidro, com as caixas de carne à vista
function A.fridge(m, texto)
	local BRANCO = rgb(232, 240, 245)
	b(m, 4, 0.4, 2.8, 0, 0.2, 0.05, C.inoxEscuro, M.Metal, "Base")
	b(m, 4, 6.2, 0.2, 0, 3.5, 1.35, BRANCO, nil, "Back")
	for _, s in { -1, 1 } do
		b(m, 0.2, 6.2, 2.7, s * 1.9, 3.5, 0.05, BRANCO, nil, "Side")
		b(m, 0.28, 6.2, 0.24, s * 1.88, 3.5, -1.3, C.inox, M.Metal, "Frame")
	end
	b(m, 4.1, 0.75, 2.9, 0, 6.95, 0.05, C.inox, M.Metal, "Header")
	for i, y in { 0.42, 2.2, 3.95 } do
		if i > 1 then
			b(m, 3.6, 0.08, 2.3, 0, y - 0.04, 0.1, C.inoxEscuro, M.Metal, "Shelf")
			b(m, 3.6, 0.14, 0.06, 0, y + 0.02, -1.05, C.inox, M.Metal, "Shelf")
		end
		for j, x in { -0.9, 0.9 } do
			local c = P.modelo(m, "Box" .. (i - 1) * 2 + j)
			b(c, 1.5, 1, 1.5, x, y + 0.5, 0.1, rgb(192, 148, 96), nil, "Carton")
			b(c, 1.54, 0.13, 1.54, x, y + 0.98, 0.1, rgb(160, 118, 74), nil, "Carton")
			b(c, 1, 0.52, 0.05, x, y + 0.45, -0.66, C.creme, nil, "Label")
			b(c, 1, 0.14, 0.06, x, y + 0.64, -0.67, VINHO, nil, "Label")
			botao(c, 0.26, 0.04, x, y + 0.38, -0.69, VINHO, nil, "Label")
		end
	end
	-- portas
	for _, s in { -1, 1 } do
		b(m, 1.72, 6, 0.06, s * 0.88, 3.5, -1.36, rgb(190, 228, 245), M.Glass, "Glass").Transparency = 0.84
		for _, y in { 0.52, 6.46 } do
			b(m, 1.74, 0.14, 0.12, s * 0.88, y, -1.38, C.inox, M.Metal, "Frame")
		end
		b(m, 0.1, 6, 0.12, s * 0.06, 3.5, -1.38, C.inox, M.Metal, "Frame")
		b(m, 0.11, 1.4, 0.12, s * 0.26, 3.4, -1.52, C.preto, nil, "Handle")
	end
	P.luz(b(m, 3.2, 0.1, 0.2, 0, 6.5, -0.9, rgb(210, 236, 255), M.Neon, "Lamp"), 8, 0.4, rgb(200, 232, 255))
	P.escrever(b(m, 3.2, 0.52, 0.08, 0, 6.95, -1.44, C.verdeEscuro, nil, "Sign"), "Front", texto("item.fridge"), C.creme, "item.fridge")
	-- motor em cima
	b(m, 2.2, 0.55, 1.7, 0.3, 7.6, 0.3, C.inoxEscuro, M.Metal, "Motor")
	for i = -1, 1 do
		b(m, 1.8, 0.06, 0.05, 0.3, 7.6 + i * 0.13, -0.57, C.preto, nil, "Vent")
	end
	P.colisor(m, v3(4, 7.3, 2.9), cf(0, 3.65, 0.05))
end

function A.fryer(m)
	b(m, 3.9, 0.35, 2.6, 0, 0.17, 0.1, C.preto, nil, "Foot")
	b(m, 4, 2.6, 2.7, 0, 1.65, 0.1, C.inox, M.Metal, "Body")
	b(m, 4.1, 0.16, 2.9, 0, 3.02, 0.05, C.inoxEscuro, M.Metal, "Top")
	for _, x in { -0.96, 0.96 } do
		b(m, 1.75, 1.7, 0.08, x, 1.3, -1.27, C.inoxEscuro, M.Metal, "Door")
		b(m, 1, 0.11, 0.14, x, 1.95, -1.36, C.inox, M.Metal, "Handle")
	end
	-- painel
	b(m, 4, 0.5, 0.1, 0, 2.6, -1.28, C.preto, nil, "Panel")
	for i = 0, 3 do
		botao(m, 0.27, 0.16, -1.7 + i * 0.44, 2.6, -1.4, C.inox, M.Metal, "Knob")
	end
	b(m, 1.05, 0.34, 0.05, 1.15, 2.6, -1.35, rgb(20, 24, 22), nil, "Display")
	b(m, 0.7, 0.12, 0.03, 1.15, 2.6, -1.39, LED, M.Neon, "Digits")
	-- duas cubas, cada uma com o cesto de arame
	for lado, x in { -0.98, 0.98 } do
		b(m, 1.8, 0.22, 2.3, x, 3.18, 0.1, C.inox, M.Metal, "Vat")
		local oleo = b(m, 1.62, 0.05, 2.1, x, 3.29, 0.1, rgb(214, 156, 42), nil, "Oil")
		oleo.Reflectance = 0.15
		local y = 3.55
		b(m, 1.46, 0.05, 1.86, x, y - 0.2, 0.1, C.inoxEscuro, M.Metal, "Basket").Transparency = 0.35
		for _, s in { -1, 1 } do
			for _, h in { 0, 0.36 } do
				b(m, 0.06, 0.06, 1.88, x + s * 0.73, y + h, 0.1, C.inox, M.Metal, "Basket")
				b(m, 1.5, 0.06, 0.06, x, y + h, 0.1 + s * 0.94, C.inox, M.Metal, "Basket")
			end
			for i = -1.5, 1.5 do
				b(m, 0.05, 0.6, 0.05, x + s * 0.73, y + 0.08, 0.1 + i * 0.6, C.inox, M.Metal, "Basket")
			end
		end
		b(m, 0.1, 0.1, 0.75, x, y + 0.38, -1.15, C.inox, M.Metal, "Handle")
		b(m, 0.24, 0.24, 0.62, x, y + 0.38, -1.7, C.preto, nil, "Handle")
		for i = 0, 3 do -- a 1ª num cesto, a 2ª no outro...
			local px, pz = x + (i % 2 - 0.5) * 0.7, 0.1 + (i // 2 - 0.5) * 0.86
			bife(m, px, y - 0.16, pz, "Patty" .. i * 2 + lado, false)
		end
	end
	-- parede de inox e coifa com chaminé
	b(m, 4, 3.6, 0.1, 0, 4.8, 1.42, C.inox, M.Metal, "Splash")
	b(m, 3.4, 0.08, 0.1, 0, 5.6, 1.32, C.inoxEscuro, M.Metal, "Hooks")
	for i, q in { { -1.1, 0.9 }, { -0.5, 1.1 }, { 0.2, 0.8 } } do -- utensílios pendurados
		b(m, 0.08, q[2], 0.05, q[1], 5.6 - q[2] / 2, 1.28, C.inox, M.Metal, "Tool")
		if i == 2 then
			b(m, 0.34, 0.4, 0.05, q[1], 5.45 - q[2], 1.28, C.preto, M.Metal, "Tool")
		else
			botao(m, 0.4, 0.06, q[1], 5.5 - q[2], 1.28, C.inox, M.Metal, "Tool")
		end
	end
	b(m, 4.2, 0.42, 3, 0, 6.8, 0, C.inox, M.Metal, "Hood")
	b(m, 4.24, 0.08, 3.04, 0, 6.6, 0, C.inoxEscuro, M.Metal, "Hood")
	b(m, 3.5, 0.7, 2.3, 0, 7.3, 0.3, C.inox, M.Metal, "Hood")
	b(m, 1.2, 6, 1.1, 0, 10.6, 0.8, C.inoxEscuro, M.Metal, "Chimney")
	P.luz(b(m, 2.8, 0.08, 0.3, 0, 6.54, -0.6, rgb(255, 232, 190), M.Neon, "HoodLamp"), 9, 0.4, rgb(255, 224, 180))
	for _, x in { -1.95, 1.95 } do
		cil(m, 0.14, 3.6, x, 4.85, 1.3, C.inoxEscuro, M.Metal, "Pole")
	end

	local n2 = nivel(m, 2)
	b(n2, 4.24, 0.1, 0.08, 0, 6.8, -1.53, C.latao, M.Metal, "Brass")
	b(n2, 4.12, 0.08, 0.08, 0, 3.02, -1.42, C.latao, M.Metal, "Brass")
	local n3 = nivel(m, 3)
	for _, x in { -0.96, 0.96 } do
		b(n3, 1.05, 0.13, 0.16, x, 1.95, -1.37, C.latao, M.Metal, "Brass")
	end
	b(n3, 3.55, 0.1, 2.35, 0, 7.02, 0.3, C.latao, M.Metal, "Brass")
	local n4 = nivel(m, 4)
	b(n4, 3.7, 0.06, 0.05, 0, 2.3, -1.33, LED, M.Neon, "Glow")
	b(n4, 3.7, 0.06, 0.05, 0, 6.96, -1.52, rgb(255, 170, 60), M.Neon, "Glow")
	P.colisor(m, v3(4, 3.1, 2.9), cf(0, 1.55, 0.05))
	P.colisor(m, v3(4.2, 1.1, 3), cf(0, 7.1, 0))
end

-- mesa de inox: pães de um lado, carne do outro, o meio para montar
function A.assembly(m)
	for _, x in { -2.3, 0, 2.3 } do
		for _, z in { -1.25, 1.25 } do
			b(m, 0.2, 2.95, 0.2, x, 1.47, z, C.inoxEscuro, M.Metal, "Leg")
			cil(m, 0.32, 0.12, x, 0.06, z, C.preto, nil, "Leg")
		end
	end
	b(m, 5.1, 0.2, 3.05, 0, 3.1, 0, C.inox, M.Metal, "Top")
	b(m, 5.14, 0.08, 3.1, 0, 2.97, 0, C.inoxEscuro, M.Metal, "Top")
	b(m, 4.7, 0.12, 2.7, 0, 0.85, 0, C.inox, M.Metal, "Shelf")
	-- embaixo: panelas e potes coloridos
	for _, x in { -1.7, -0.65 } do
		cil(m, 0.95, 0.65, x, 1.24, 0, C.inoxEscuro, M.Metal, "Pot")
		cil(m, 1.02, 0.1, x, 1.6, 0, C.inox, M.Metal, "Pot")
		cil(m, 0.24, 0.14, x, 1.71, 0, C.preto, nil, "Pot")
	end
	for i, cor in { C.verde, C.creme, C.laranja } do
		b(m, 0.72, 0.65, 1.2, -0.25 + i * 0.8, 1.24, 0, cor, nil, "Tub")
		b(m, 0.78, 0.1, 1.28, -0.25 + i * 0.8, 1.6, 0, C.preto, nil, "Tub")
	end
	local y = 3.2
	for _, x in { -1.72, 0, 1.72 } do
		b(m, 1.55, 0.12, 1.75, x, y + 0.06, -0.45, if x == 0 then C.madeiraClara else C.madeira, M.Wood, "Board")
	end
	for i = 1, 4 do
		pao(m, -1.72 + (if i % 2 == 1 then -0.38 else 0.38), y + 0.12, if i <= 2 then -0.85 else -0.05, "Bun" .. i, 0.78)
		bife(m, 1.72 + (i % 2) * 0.04, y + 0.12 + (i - 1) * 0.17, -0.45, "Cooked" .. i, true)
	end
	local h = P.modelo(m, "Burger")
	Predios.hamburguer(h, CFrame.identity, 0.22)
	P.levar(h, cf(0, y + 0.12, -0.45))
	-- atrás: cubas de recheio numa moldura de inox
	b(m, 3.5, 0.24, 0.95, -0.55, y + 0.12, 0.95, C.inoxEscuro, M.Metal, "Rail")
	for i, cor in { rgb(108, 176, 62), rgb(214, 66, 50), rgb(255, 196, 56), rgb(240, 236, 220) } do
		local x = -1.84 + (i - 1) * 0.86
		b(m, 0.76, 0.06, 0.76, x, y + 0.26, 0.95, C.inox, M.Metal, "Tray")
		for q = 0, 3 do -- recheio em pedaços
			local g = cf(x + (q % 2 - 0.5) * 0.32, y + 0.33 + q % 3 * 0.03, 0.95 + (q // 2 - 0.5) * 0.32) * CFrame.Angles(0, q * 0.7, rad(8 * (q % 2)))
			if i == 2 then
				P.empe(m, 0.36, 0.1, g, cor, nil, "Food")
			else
				P.bloco(m, v3(0.36, 0.09, 0.36), g, cor, if i == 1 then M.Fabric else nil, "Food")
			end
		end
	end
	-- faca, espátula e bisnagas
	b(m, 0.62, 0.04, 0.13, 0.2, y + 0.15, -1.18, C.inox, M.Metal, "Knife")
	b(m, 0.34, 0.09, 0.13, -0.28, y + 0.16, -1.18, C.preto, nil, "Knife")
	b(m, 0.42, 0.04, 0.36, 2.15, y + 0.03, 0.55, C.inox, M.Metal, "Spatula")
	b(m, 0.1, 0.07, 0.6, 2.15, y + 0.05, 1.02, C.preto, nil, "Spatula")
	molhos(m, 1.6, y, 1.05)
	P.colisor(m, v3(5, 3.2, 3), cf(0, 1.6, 0))
	alargar(m, 1.5) -- 2 quadrados
end

------------------------------------------------------------------ objetos entre as famas

function A.trash_can(m, texto)
	for _, x in { -0.8, 0.8 } do
		for _, z in { -0.8, 0.8 } do
			b(m, 0.2, 0.1, 0.2, x, 0.05, z, C.inoxEscuro, M.Metal, "Foot")
		end
		for _, z in { -0.88, 0.88 } do
			b(m, 0.2, 2.4, 0.2, x * 1.1, 1.5, z, C.madeiraEscura, M.Wood, "Corner")
		end
	end
	b(m, 1.9, 0.2, 1.9, 0, 0.2, 0, C.madeiraEscura, M.Wood, "Plinth")
	b(m, 1.8, 2.4, 1.8, 0, 1.5, 0, C.madeira, M.WoodPlanks, "Body")
	b(m, 1.98, 0.15, 1.98, 0, 2.78, 0, C.madeiraEscura, M.Wood, "Top")
	-- boca com tampa que balança
	b(m, 1.3, 1, 0.04, 0, 1.95, -0.92, C.preto, nil, "Mouth")
	local tampa = cf(0, 2.45, -0.95) * CFrame.Angles(rad(15), 0, 0) * cf(0, -0.5, 0)
	P.bloco(m, v3(1.3, 1, 0.06), tampa, C.inox, M.Metal, "Lid")
	P.bloco(m, v3(0.7, 0.08, 0.08), tampa * cf(0, -0.42, -0.06), C.inoxEscuro, M.Metal, "Lid")
	P.escrever(b(m, 1.6, 0.42, 0.06, 0, 0.85, -0.94, VINHO, nil, "Band"), "Front", texto("sign.thanks"), C.creme, "sign.thanks")
	for k, giro in { 0, 6, -4 } do -- bandejas empilhadas
		local g = cf(0, 2.87 + (k - 1) * 0.13, 0) * CFrame.Angles(0, rad(giro), 0)
		P.bloco(m, v3(1.4, 0.06, 1), g * cf(0, 0.03, 0), if k == 2 then VINHO else C.laranja, nil, "Tray")
		P.bloco(m, v3(1.22, 0.05, 0.82), g * cf(0, 0.07, 0), if k == 2 then rgb(160, 60, 48) else rgb(222, 146, 44), nil, "Tray")
	end
	P.colisor(m, v3(1.9, 2.9, 1.9), cf(0, 1.45, 0))
end

function A.sidewalk_sign(m, texto)
	for _, s in { -1, 1 } do -- cavalete: duas tábuas que se encontram em cima
		local g = cf(0, 1.85, s * 0.42) * CFrame.Angles(rad(12 * -s), 0, 0)
		local vira = CFrame.Angles(0, if s == 1 then rad(180) else 0, 0)
		P.bloco(m, v3(2.4, 3.3, 0.1), g * cf(0, 0.1, 0), rgb(44, 58, 54), M.Slate, "Board")
		for _, x in { -1.25, 1.25 } do
			P.bloco(m, v3(0.2, 3.8, 0.2), g * cf(x, 0, 0), C.madeira, M.Wood, "Frame")
		end
		for _, y in { -1.5, 1.72 } do
			P.bloco(m, v3(2.5, 0.2, 0.2), g * cf(0, y, 0), C.madeira, M.Wood, "Frame")
		end
		local tela = P.bloco(m, v3(2.1, 0.62, 0.05), g * cf(0, 1.2, s * 0.05), rgb(44, 58, 54), M.Slate, "Board")
		P.escrever(tela, if s == 1 then "Back" else "Front", texto("game.name"), C.creme, "game.name")
		local h = P.modelo(m, "Picture")
		Predios.hamburguer(h, CFrame.identity, 0.2)
		P.levar(h, g * cf(0, -0.35, s * 0.32) * vira)
		for i, cor in { C.laranja, C.creme } do
			P.bloco(m, v3(1.9 - i * 0.4, 0.09, 0.06), g * cf(0, -0.75 - i * 0.24, s * 0.06), cor, nil, "Chalk")
		end
	end
	barra(m, 0.16, 2.7, 0, 3.72, 0, C.latao, M.Metal, "Hinge")
	P.colisor(m, v3(2.7, 3.7, 1.8), cf(0, 1.85, 0))
end

-- pote de gorjetas numa mesinha: vidro com moedas, notas e um coração
function A.cash_register(m, texto)
	b(m, 1.8, 0.35, 1.6, 0, 0.17, 0, C.preto, nil, "Foot")
	b(m, 1.7, 2.2, 1.5, 0, 1.45, 0, MADEIRA_BASE, M.Wood, "Stand")
	almofada(m, 1.4, 1.6, 0, 1.5, -0.74)
	b(m, 2, 0.2, 1.8, 0, 2.65, 0, VINHO, nil, "Top")
	cil(m, 1.3, 0.1, 0, 2.8, 0, C.latao, M.Metal, "Base")
	local vidro = cil(m, 1.2, 1.5, 0, 3.6, 0, rgb(190, 226, 232), nil, "Jar")
	vidro.Transparency = 0.45
	cil(m, 1.28, 0.12, 0, 4.38, 0, C.latao, M.Metal, "Rim")
	for i = 1, 14 do -- moedas empilhadas sem ordem
		local a, r = i * 2.4, 0.12 + (i % 3) * 0.12
		cil(m, 0.42, 0.07, math.cos(a) * r, 2.9 + i * 0.045, math.sin(a) * r, if i % 3 == 0 then C.inox else C.latao, M.Metal, "Coin")
	end
	for i = 1, 3 do
		P.bloco(m, v3(0.5, 0.75, 0.03), cf(-0.3 + i * 0.16, 4 + i * 0.09, -0.1 + i * 0.08) * CFrame.Angles(rad(8), i * 0.7, rad(14 * (i - 2))), rgb(118, 168, 112), nil, "Bill")
	end
	P.escrever(b(m, 1.3, 0.5, 0.06, 0, 3.55, -0.62, C.creme, nil, "Label"), "Front", texto("sign.tips"), VINHO, "sign.tips")
	P.colisor(m, v3(2, 4.4, 1.8), cf(0, 2.2, 0))
end

-- luminária pendurada; `alt` é a altura do teto
function A.luminaria(m, alt)
	b(m, 0.09, 3.6, 0.09, 0, alt - 1.8, 0, C.preto, M.Metal, "Wire")
	cil(m, 1, 0.4, 0, alt - 3.65, 0, C.verdeEscuro, M.Metal, "Shade")
	cil(m, 2.1, 0.5, 0, alt - 4.05, 0, C.verde, M.Metal, "Shade")
	cil(m, 1.8, 0.06, 0, alt - 4.32, 0, C.creme, nil, "Shade")
	P.luz(P.bola(m, 0.65, cf(0, alt - 4.4, 0), C.quente, M.Neon, "Bulb"), 20, 0.4)
end

------------------------------------------------------------------ o que muda de cor

-- [id] = { cor do desenho, parte ("cor" ou "detalhe"), tom, só estas peças (nil = todas dessa cor) }.
-- O tom guarda a diferença entre as madeiras, para o móvel pintado não virar um bloco só.
local MADEIRAS = { { C.madeiraClara, 1.15 }, { C.madeira, 1 }, { MESA_MADEIRA, 1 }, { C.madeiraEscura, 0.62 }, { MADEIRA_BASE, 0.7 } }
local function madeiras(parte, resto)
	for _, q in MADEIRAS do
		table.insert(resto, { q[1], parte, q[2] })
	end
	return resto
end
local PINTA = {
	table = madeiras("detalhe", { { ESTOFADO, "cor", 1.3 } }),
	counter = madeiras("detalhe", { { C.verde, "cor", 1 }, { C.verdeEscuro, "cor", 0.72 } }),
	checkout = madeiras("detalhe", { { C.verde, "cor", 1 }, { C.verdeEscuro, "cor", 0.72 } }),
	dough = madeiras("cor", { { VINHO, "detalhe", 1 } }),
	rack = madeiras("cor", { { C.creme, "detalhe", 1 } }),
	trash_can = madeiras("cor", { { VINHO, "detalhe", 1 }, { rgb(160, 60, 48), "detalhe", 0.85 } }),
	sidewalk_sign = madeiras("cor", {}),
	cash_register = madeiras("cor", { { VINHO, "detalhe", 1 } }),
	oven = { { rgb(196, 201, 207), "cor", 1, { Base = true, Side = true, Panel = true, Door = true, Back = true } } },
	fridge = { { rgb(232, 240, 245), "cor", 1 }, { C.inox, "cor", 0.92, { Header = true, Frame = true } }, { C.verdeEscuro, "detalhe", 1 } },
	fryer = { { C.inox, "cor", 1, { Body = true, Hood = true } } },
	grinder = { { C.inox, "cor", 1, { Body = true, Funnel = true } } },
}

-- Marca as peças que Compartilhado/Cores vai pintar.
function A.marcar(m, id)
	for _, q in PINTA[id] or {} do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Color == q[1] and (not q[4] or q[4][d.Name]) then
				d:SetAttribute("Pinta", q[2])
				d:SetAttribute("Tom", q[3])
				m:SetAttribute("Pinta_" .. q[2], true)
			end
		end
	end
end

return A
