-- Modelos do que o jogador constrói (um para cada id do Catalogo) e dos acabamentos automáticos.
-- Vão para ReplicatedStorage.Moldes. Todos em volta da origem: frente em -Z, base em y 0, e uma peça
-- invisível "Base" no centro, que é o ponto por onde o jogo os coloca.
-- O que muda durante o jogo tem nome com número (Bun1, Wheat7...): Cliente/Producao mostra e esconde.
local roblox = require("@lune/roblox")
local P = require("./pecas")
local Predios = require("./predios")
local Campo = require("./campo")
local Aparelhos = require("./aparelhos")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb

local O = CFrame.identity
local ALT = 14 -- altura das paredes; a mesma de Planta.ALTURA
-- Proporções das casas de Roblox que o dono mostrou: a pessoa tem 5, a porta 9, e a janela vai de quase o chão até perto do teto
local PEITORIL, PORTA, VERGA = 2, 9, 11.4 -- onde começa a janela, onde acaba a folha da porta, onde acabam os vidros

------------------------------------------------------------------ paredes

local ESTILOS = {
	brick = { cor = C.tijolo, mat = M.Brick },
	cream = { cor = rgb(244, 234, 212), mat = M.Plaster, lambri = rgb(148, 102, 68) },
}
local FRISO = rgb(100, 70, 48)

-- `l` = largura: 4 (um quadrado) ou 8 (dois)
local function faixa(m, e, l, y1, y2)
	P.bloco(m, v3(l, y2 - y1, 0.8), cf(0, (y1 + y2) / 2, 0), e.cor, e.mat, "Wall", true)
end
-- rodapé, lambri (na parede creme) e a cornija verde, dos dois lados
local function acabar(m, e, l, chao)
	P.bloco(m, v3(l, 0.4, 1.1), cf(0, ALT - 0.1, 0), C.verde, nil, "Cornice")
	P.bloco(m, v3(l, 0.12, 1), cf(0, ALT - 0.4, 0), C.verdeEscuro, nil, "Cornice")
	if not chao then
		return
	end
	if e.lambri then
		P.bloco(m, v3(l, chao - 0.1, 0.94), cf(0, (chao - 0.1) / 2, 0), e.lambri, M.WoodPlanks, "Trim")
		P.bloco(m, v3(l, 0.24, 1.08), cf(0, chao - 0.12, 0), FRISO, M.Wood, "Trim")
	end
	P.bloco(m, v3(l, 0.45, 1.06), cf(0, 0.5, 0), FRISO, M.Wood, "Trim")
end
local function parede(m, e, l)
	faixa(m, e, l, 0, ALT)
	acabar(m, e, l, PEITORIL)
end
local VIDRO = rgb(188, 222, 240)
local function janela(m, e, l)
	local alto, meio = VERGA - PEITORIL, (VERGA + PEITORIL) / 2
	faixa(m, e, l, 0, PEITORIL)
	faixa(m, e, l, VERGA, ALT)
	acabar(m, e, l, PEITORIL)
	local vidro = P.bloco(m, v3(l, alto, 0.2), cf(0, meio, 0), VIDRO, M.Glass, "Glass", true)
	vidro.Transparency = 0.7
	for _, x in { -l / 2 + 0.2, l / 2 - 0.2 } do
		P.bloco(m, v3(0.4, alto, 1.3), cf(x, meio, 0), C.creme, nil, "Frame")
	end
	if l == 8 then
		P.bloco(m, v3(0.4, alto, 0.7), cf(0, meio, 0), C.creme, nil, "Frame")
	end
	P.bloco(m, v3(l, 0.34, 0.6), cf(0, PORTA + 0.3, 0), C.creme, nil, "Frame") -- na linha do alto da porta
	P.bloco(m, v3(l, 0.36, 1.7), cf(0, PEITORIL + 0.12, 0), C.creme, nil, "Sill")
	P.bloco(m, v3(l, 0.4, 1.4), cf(0, VERGA - 0.1, 0), C.creme, nil, "Frame")
end
-- Folha de porta com vidro. A dobradiça ("Hinge") é o eixo: Cliente/Cenario abre quando alguém chega perto.
local function folha(m, x, lado, larg)
	local f = P.modelo(m, "Leaf")
	local function q(sx, sy, sz, dx, y, cor, mat, nome)
		return P.bloco(f, v3(sx, sy, sz), cf(x + lado * dx, y, 0), cor, mat, nome or "Door")
	end
	f.PrimaryPart = q(0.1, 0.1, 0.1, 0, 4.1, C.verde, nil, "Hinge")
	f.PrimaryPart.Transparency = 1
	for _, dx in { 0.2, larg - 0.2 } do
		q(0.36, PORTA - 0.42, 0.3, dx, (PORTA + 0.42) / 2, C.verde)
	end
	for _, y in { 0.62, 3, PORTA - 0.2 } do
		q(larg - 0.4, 0.4, 0.3, larg / 2, y, C.verde)
	end
	q(larg - 0.6, 2.1, 0.16, larg / 2, 1.8, C.verdeEscuro)
	q(larg - 0.6, PORTA - 3.6, 0.1, larg / 2, (PORTA + 2.8) / 2, VIDRO, M.Glass, "Glass").Transparency = 0.6
	q(0.14, 1.5, 0.62, larg - 0.24, 4, C.latao, M.Metal, "Handle")
	f:SetAttribute("Lado", lado)
	f:AddTag("DoorLeaf")
end
local function porta(m, e, l)
	faixa(m, e, l, VERGA, ALT)
	acabar(m, e, l, nil)
	for _, x in { -l / 2 + 0.15, l / 2 - 0.15 } do
		P.bloco(m, v3(0.3, VERGA, 1.3), cf(x, VERGA / 2, 0), C.verde, nil, "Frame", true)
	end
	-- em cima da folha, uma faixa de vidro até a altura das janelas
	P.bloco(m, v3(l, 0.5, 1.3), cf(0, PORTA + 0.3, 0), C.verde, nil, "Frame", true)
	P.bloco(m, v3(l - 0.6, VERGA - PORTA - 0.8, 0.2), cf(0, (VERGA + PORTA + 0.3) / 2, 0), VIDRO, M.Glass, "Glass", true).Transparency = 0.6
	if l == 8 then
		P.bloco(m, v3(0.3, VERGA - PORTA - 0.8, 0.6), cf(0, (VERGA + PORTA + 0.3) / 2, 0), C.verde, nil, "Frame")
	end
	P.bloco(m, v3(l, 0.4, 1.4), cf(0, VERGA - 0.1, 0), C.verdeEscuro, nil, "Frame")
	P.bloco(m, v3(l, 0.1, 1.4), cf(0, 0.37, 0), C.guia, M.Concrete, "Sill")
	folha(m, -l / 2 + 0.32, 1, if l == 8 then 3.65 else 3.36)
	if l == 8 then
		folha(m, l / 2 - 0.32, -1, 3.65)
	end
end

------------------------------------------------------------------ pisos (o de cima fica em y 0.35)

local function piso(m, cor, mat)
	P.bloco(m, v3(4, 0.4, 4), cf(0, 0.15, 0), cor, mat, "Floor", true)
end

local FAZER = {
	floor_checker = function(m)
		piso(m, C.creme, M.CeramicTiles)
		for _, s in { -1, 1 } do
			P.bloco(m, v3(2, 0.04, 2), cf(s, 0.36, s), rgb(196, 78, 62), M.CeramicTiles, "Tile")
		end
	end,
	floor_wood = function(m)
		piso(m, C.madeira, M.WoodPlanks)
	end,
	floor_stone = function(m)
		piso(m, rgb(178, 168, 150), M.Cobblestone)
	end,
}

------------------------------------------------------------------ acabamentos que o jogo põe sozinho

local AUTO = {
	Awning = function(m)
		Predios.toldo(m, O, 4, 3.4, C.verde)
	end,
	FlowerBox = function(m)
		P.bloco(m, v3(3.8, 1, 1.2), cf(0, 1.05, -0.6), C.madeira, M.WoodPlanks, "Box")
		for i = 0, 3 do
			local x = -1.4 + i * 0.93
			P.bola(m, 1.1, cf(x, 1.8, -0.6), rgb(78, 134, 60), M.Grass, "Leaf")
			P.bola(m, 0.45, cf(x + 0.2, 2.3, -0.9), if i % 3 == 0 then rgb(248, 200, 70) else rgb(222, 74, 66), nil, "Flower")
		end
	end,
	Lamp = function(m)
		Aparelhos.luminaria(m, ALT)
	end,
	Sign = function(m, texto)
		for _, x in { -6, 6 } do
			P.bloco(m, v3(0.5, 4.4, 0.5), cf(x, ALT + 3.4, 0.4), C.preto, M.Metal, "Post")
		end
		Predios.letreiro(m, cf(0, ALT + 4.6, 0), 15, 2.8, texto("game.name"), "game.name")
		for x = -7.5, 7.5, 2.5 do
			P.noturna(P.bola(m, 0.55, cf(x, ALT + 6.6, -0.2), C.quente, M.Neon, "Bulb"))
		end
		Predios.hamburguer(m, cf(0, ALT + 6.8, 0.2), 0.62)
	end,
}

------------------------------------------------------------------

local Moldes = {}

-- `numeros` = Numeros.luau; `texto` = função que dá o texto em inglês
function Moldes.montar(pai, catalogo, numeros, texto)
	for i = 1, 2 do
		local estilo = ({ "brick", "cream" })[i]
		for sufixo, l in { [""] = 4, ["2"] = 8 } do
			for nome, faz in { wall = parede, window = janela, door = porta } do
				FAZER[`{nome}{sufixo}_{estilo}`] = function(m)
					faz(m, ESTILOS[estilo], l)
				end
			end
		end
	end
	for id in catalogo.porId do
		FAZER[id] = Aparelhos[id] or FAZER[id]
	end
	FAZER.field_wheat = function(m)
		Campo.canteiro(m, O, 11, "trigo", numeros.trigoValores[1] * 2)
	end
	FAZER.field_corn = function(m)
		Campo.canteiro(m, O, 11, "milho", numeros.milhoValores[1])
	end
	FAZER.mill = function(m)
		Campo.moinho(m, O, 0.72)
		for i = 1, 3 do -- feixes esperando a vez, à esquerda da porta; sacos prontos, à direita
			P.malha(m, "Sheaf" .. i, "134789666093123", "138076751508639", v3(1.4, 2.206, 0.884), 0.9, cf(-3 - i * 0.35, 1.2, -4.5 + i * 0.75) * CFrame.Angles(0, i, rad(12)))
		end
		for i, q in { { 2.8, 0, -4.6 }, { 3.9, 0, -3.8 }, { 3.4, 1.15, -4.2 } } do
			P.empe(m, 1.15, 1.1, cf(q[1], q[2] + 0.6, q[3]), rgb(226, 205, 160), M.Fabric, "Bag" .. i)
			P.empe(m, 0.55, 0.3, cf(q[1], q[2] + 1.28, q[3]), rgb(206, 184, 140), M.Fabric, "Bag" .. i)
		end
	end
	FAZER.pen = function(m)
		local vacas = { { -4, 1, 30 }, { 3, -3, 200 }, { 0, 4, 100 } }
		Campo.curral(m, O, 18, { table.unpack(vacas, 1, numeros.boisValores[1]) })
	end
	function Moldes.guardar(nome, faz, larg, fundo)
		local m = P.modelo(pai, nome)
		local base = P.bloco(m, v3(larg, 0.1, fundo), O, C.creme, M.SmoothPlastic, "Base")
		base.Transparency, base.CastShadow = 1, false
		faz(m, texto)
		Aparelhos.marcar(m, nome)
		m.PrimaryPart = base
	end
	for _, item in catalogo.ITENS do
		if FAZER[item.id] then -- o resto vem das novidades; montar-mapa confere se faltou algum
			Moldes.guardar(item.id, FAZER[item.id], item.largura or (item.quadrados or 1) * 4, item.fundo or (if item.tipo == "piso" then 4 else 0.8))
		end
	end
	for nome, faz in AUTO do
		Moldes.guardar(nome, faz, 4, 1)
	end
end

return Moldes
