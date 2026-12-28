-- Modelos do que o jogador constrói (um para cada id do Catalogo) e dos acabamentos automáticos.
-- Vão para ReplicatedStorage.Moldes. Todos em volta da origem: frente em -Z, base em y 0, e uma peça
-- invisível "Base" no centro, que é o ponto por onde o jogo os coloca.
-- O que muda durante o jogo tem nome com número (Bun1, Wheat7...): Cliente/Producao mostra e esconde.
local roblox = require("@lune/roblox")
local P = require("./pecas")
local Predios = require("./predios")
local Campo = require("./campo")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb

local O = CFrame.identity
local ALT = 11 -- altura das paredes

------------------------------------------------------------------ paredes

local ESTILOS = {
	brick = { cor = C.tijolo, mat = M.Brick, friso = C.guia, madeira = C.madeiraEscura },
	cream = { cor = rgb(238, 224, 198), mat = M.Plaster, friso = C.madeira, madeira = C.madeira, lambri = C.verdeEscuro },
}

local function faixa(m, e, y1, y2)
	P.bloco(m, v3(4, y2 - y1, 0.8), cf(0, (y1 + y2) / 2, 0), e.cor, e.mat, "Wall", true)
end
local function lambri(m, e)
	if e.lambri then
		P.bloco(m, v3(4, 2.6, 0.96), cf(0, 1.3, 0), e.lambri, M.WoodPlanks, "Trim")
		P.bloco(m, v3(4, 0.25, 1.1), cf(0, 2.7, 0), e.friso, M.Wood, "Trim")
	end
end
local function parede(m, e)
	faixa(m, e, 0, ALT)
	lambri(m, e)
end
local function janela(m, e)
	faixa(m, e, 0, 3)
	faixa(m, e, 8.4, ALT)
	lambri(m, e)
	local vidro = P.bloco(m, v3(4, 5.4, 0.2), cf(0, 5.7, 0), C.quente, M.Glass, "Glass", true)
	vidro.Transparency = 0.7
	for _, x in { -1.82, 1.82 } do
		P.bloco(m, v3(0.35, 5.4, 1), cf(x, 5.7, 0), e.madeira, M.Wood, "Frame")
	end
	P.bloco(m, v3(0.22, 5.4, 0.5), cf(0, 5.7, 0), e.madeira, M.Wood, "Frame")
	for _, y in { 3.1, 6.9, 8.3 } do
		P.bloco(m, v3(4, 0.32, 1.1), cf(0, y, 0), e.madeira, M.Wood, "Frame")
	end
end
local function porta(m, e)
	faixa(m, e, 8.3, ALT)
	for _, x in { -1.85, 1.85 } do
		P.bloco(m, v3(0.3, 8, 1.1), cf(x, 4, 0), C.creme, M.Wood, "Frame", true)
	end
	P.bloco(m, v3(4, 0.5, 1.2), cf(0, 8.1, 0), C.creme, M.Wood, "Frame", true)
	P.bloco(m, v3(4, 0.1, 1.4), cf(0, 0.37, 0), C.guia, M.Concrete, "Sill")
end

------------------------------------------------------------------ pisos (o de cima fica em y 0.35)

local function piso(m, cor, mat)
	P.bloco(m, v3(4, 0.4, 4), cf(0, 0.15, 0), cor, mat, "Floor", true)
end

------------------------------------------------------------------ cozinha

local function armario(m, larg, fundo, cor)
	P.bloco(m, v3(larg - 0.3, 0.4, fundo - 0.4), cf(0, 0.2, 0.05), C.preto, M.SmoothPlastic, "Foot")
	P.bloco(m, v3(larg, 2.7, fundo - 0.2), cf(0, 1.75, 0.1), cor, M.Metal, "Body", true)
	P.bloco(m, v3(larg + 0.1, 0.25, fundo), cf(0, 3.2, 0), C.inox, M.Metal, "Top", true)
	local n = math.max(1, math.floor(larg / 2))
	for i = 1, n do
		local x = -larg / 2 + (i - 0.5) * larg / n
		P.bloco(m, v3(larg / n - 0.25, 2.2, 0.1), cf(x, 1.75, -fundo / 2 + 0.17), C.inox, M.Metal, "Door")
		P.bloco(m, v3(0.8, 0.12, 0.14), cf(x, 2.6, -fundo / 2 + 0.06), C.preto, M.Metal, "Handle")
	end
	return 3.33
end

local function pao(m, x, y, z, nome)
	local p = P.modelo(m, nome)
	P.empe(p, 0.92, 0.2, cf(x, y + 0.1, z), rgb(194, 118, 46), nil, "Bread")
	P.empe(p, 1, 0.24, cf(x, y + 0.3, z), C.pao, nil, "Bread")
	P.empe(p, 0.84, 0.16, cf(x, y + 0.48, z), rgb(214, 132, 52), nil, "Bread")
	P.empe(p, 0.54, 0.1, cf(x, y + 0.6, z), rgb(198, 112, 36), nil, "Bread")
end
local function bife(m, x, y, z, nome, cor)
	P.empe(m, 0.8, 0.18, cf(x, y, z), cor, M.Slate, nome)
end

local FAZER = {
	counter = function(m)
		P.bloco(m, v3(4, 0.4, 1.2), cf(0, 0.2, 0.1), C.preto, nil, "Foot")
		P.bloco(m, v3(4, 2.7, 1.5), cf(0, 1.75, 0), C.madeiraEscura, M.Wood, "Body", true)
		for _, x in { -1, 1 } do
			P.bloco(m, v3(1.7, 2.1, 0.15), cf(x, 1.75, -0.8), C.madeira, M.WoodPlanks, "Panel")
			P.bloco(m, v3(1.8, 0.14, 0.22), cf(x, 2.85, -0.8), C.madeiraClara, M.Wood, "Panel")
			P.bloco(m, v3(1.8, 0.14, 0.22), cf(x, 0.65, -0.8), C.madeiraClara, M.Wood, "Panel")
		end
		P.bloco(m, v3(4, 0.28, 2), cf(0, 3.24, 0), C.pedra, M.Marble, "Top", true)
		P.bloco(m, v3(4, 0.07, 0.1), cf(0, 3.02, -0.9), C.quente, M.Neon, "Strip")
	end,
	dough = function(m)
		for _, x in { -1.75, 1.75 } do
			for _, z in { -1.2, 1.2 } do
				P.bloco(m, v3(0.35, 3, 0.35), cf(x, 1.5, z), C.madeiraEscura, M.Wood, "Leg")
			end
		end
		P.bloco(m, v3(4, 0.35, 3), cf(0, 3.15, 0), C.madeiraClara, M.Wood, "Top", true)
		P.bloco(m, v3(3.6, 0.2, 2.6), cf(0, 1, 0), C.madeira, M.WoodPlanks, "Shelf")
		P.colisor(m, v3(4, 3, 3), cf(0, 1.5, 0))
		for i, x in { -1.1, 0.4 } do -- sacos de farinha
			P.bloco(m, v3(1.2, 1.4, 1.1), cf(x, 1.8, 0.4) * CFrame.Angles(0, i * 0.4, 0), C.creme, M.Fabric, "Sack" .. i)
		end
		P.bloco(m, v3(2.4, 0.03, 1.6), cf(0.3, 3.34, 0), rgb(250, 246, 236), M.Sand, "Flour")
		for i, q in { { -0.4, -0.2 }, { 0.7, 0.3 }, { 1.2, -0.5 } } do
			P.bloco(m, v3(0.8, 0.5, 0.8), cf(q[1], 3.5, q[2]), rgb(244, 222, 180), nil, "Dough" .. i).Shape = Enum.PartType.Ball
		end
		local rolo = P.bloco(m, v3(1.7, 0.4, 0.4), cf(-1.1, 3.55, -0.7) * CFrame.Angles(0, 0.5, 0), C.madeira, M.Wood, "Pin")
		rolo.Shape = Enum.PartType.Cylinder
	end,
	oven = function(m)
		P.bloco(m, v3(4, 5.6, 2.8), cf(0, 2.8, 0.1), C.tijoloEscuro, M.Brick, "Body", true)
		P.bloco(m, v3(4.1, 0.3, 3), cf(0, 5.7, 0), C.inoxEscuro, M.Metal, "Top")
		P.bloco(m, v3(3.4, 2.4, 0.2), cf(0, 2.9, -1.35), C.preto, M.Metal, "Door")
		local fogo = P.bloco(m, v3(2.6, 1.4, 0.1), cf(0, 2.9, -1.46), rgb(255, 140, 50), M.Neon, "Fire")
		P.luz(fogo, 9, 1, rgb(255, 170, 90))
		for i = 1, 2 do
			pao(m, -1.6 + i * 1.05, 2.3, -1.75, "Baked" .. i)
		end
		P.bloco(m, v3(2.6, 0.12, 1), cf(0, 2.24, -1.8), C.inoxEscuro, M.Metal, "Tray")
		P.bloco(m, v3(2.8, 0.2, 0.3), cf(0, 4.3, -1.5), C.latao, M.Metal, "Handle")
		P.bloco(m, v3(3.6, 0.9, 0.12), cf(0, 0.95, -1.36), C.inox, M.Metal, "Drawer")
		for i = 0, 2 do
			P.empe(m, 0.35, 0.2, cf(-0.9 + i * 0.9, 5, -1.4) * CFrame.Angles(rad(90), 0, 0), if i == 0 then C.telha else C.creme, nil, "Knob")
		end
		P.empe(m, 1.3, 4.2, cf(1, 7.9, 0.5), C.inoxEscuro, M.Metal, "Chimney")
		P.empe(m, 1.6, 0.3, cf(1, 6, 0.5), C.latao, M.Metal, "Chimney")
	end,
	rack = function(m)
		for _, x in { -1.85, 1.85 } do
			P.bloco(m, v3(0.3, 6, 1.9), cf(x, 3, 0), C.madeiraEscura, M.Wood, "Side", true)
		end
		P.bloco(m, v3(4, 6, 0.15), cf(0, 3, 0.9), C.madeira, M.WoodPlanks, "Back", true)
		for i = 0, 3 do
			local y = 0.7 + i * 1.6
			P.bloco(m, v3(3.5, 0.2, 1.7), cf(0, y, 0), C.madeiraClara, M.Wood, "Shelf")
			if i < 3 then
				for x = 1, 3 do
					pao(m, -2.2 + x * 1.1, y + 0.1, 0, "Bun" .. i * 3 + x)
				end
			end
		end
		P.colisor(m, v3(4, 6, 2), cf(0, 3, 0))
	end,
	grinder = function(m)
		local y = armario(m, 3, 3, C.inoxEscuro)
		P.bloco(m, v3(1.5, 1.3, 1.9), cf(0, y + 0.65, 0.2), C.inox, M.Metal, "Machine")
		P.empe(m, 1.7, 0.3, cf(0, y + 1.75, 0.2), C.inox, M.Metal, "Funnel")
		P.empe(m, 1.1, 0.5, cf(0, y + 1.45, 0.2), C.inoxEscuro, M.Metal, "Funnel")
		P.empe(m, 0.8, 0.9, cf(0, y + 0.7, -1) * CFrame.Angles(rad(90), 0, 0), C.inoxEscuro, M.Metal, "Mouth")
		P.bloco(m, v3(0.2, 0.2, 1), cf(0.95, y + 0.9, 0.2), C.telha, nil, "Crank")
		P.empe(m, 1.3, 0.12, cf(0, y + 0.06, -1.1), C.creme, nil, "Tray")
		P.bola(m, 0.6, cf(0, y + 0.3, -1.15), rgb(196, 76, 66), nil, "Meat1")
	end,
	fridge = function(m)
		P.bloco(m, v3(4, 7, 2.8), cf(0, 3.5, 0.1), C.inox, M.Metal, "Body", true)
		P.bloco(m, v3(4.1, 0.4, 3), cf(0, 7.1, 0), C.azul, M.Metal, "Top")
		for _, x in { -1, 1 } do
			P.bloco(m, v3(1.8, 6, 0.15), cf(x, 3.6, -1.33), rgb(220, 226, 232), M.Metal, "Door")
			P.bloco(m, v3(1.3, 3, 0.05), cf(x, 4.6, -1.42), rgb(120, 190, 225), M.Neon, "Glass").Transparency = 0.35
			P.bloco(m, v3(0.15, 1.6, 0.25), cf(x * 0.2, 3.2, -1.5), C.preto, M.Metal, "Handle")
		end
	end,
	fryer = function(m)
		local y = armario(m, 4, 3, C.inoxEscuro)
		P.bloco(m, v3(4, 1.6, 0.3), cf(0, y + 0.8, 1.3), C.inox, M.Metal, "Panel")
		for i, x in { -1, 1 } do
			P.bloco(m, v3(1.6, 0.12, 1.9), cf(x, y + 0.02, 0), rgb(222, 160, 50), M.Neon, "Oil").Transparency = 0.25
			P.bloco(m, v3(1.8, 0.2, 0.15), cf(x, y + 0.1, -1.02), C.inoxEscuro, M.Metal, "Rim")
			P.bloco(m, v3(1.3, 0.5, 1.5), cf(x, y + 0.35, 0), C.preto, M.DiamondPlate, "Basket").Transparency = 0.35
			P.bloco(m, v3(0.2, 0.2, 1.4), cf(x, y + 0.7, -1.2), C.telha, nil, "Handle")
			bife(m, x, y + 0.66, 0, "Patty" .. i, rgb(150, 74, 50))
			P.empe(m, 0.4, 0.15, cf(x, y + 1.1, 1.1) * CFrame.Angles(rad(90), 0, 0), if i == 1 then rgb(90, 214, 107) else C.laranja, M.Neon, "Lamp")
		end
	end,
	assembly = function(m)
		local y = armario(m, 5, 3, C.verdeEscuro)
		P.bloco(m, v3(4.6, 0.15, 1.5), cf(0, y + 0.05, -0.5), C.madeiraClara, M.Wood, "Board")
		for i, cor in { rgb(108, 176, 62), rgb(214, 66, 50), rgb(255, 196, 56), rgb(240, 236, 220) } do
			local x = -1.8 + (i - 1) * 1.2
			P.bloco(m, v3(1, 0.5, 0.9), cf(x, y + 0.2, 0.95), C.inoxEscuro, M.Metal, "Tub")
			P.bloco(m, v3(0.8, 0.2, 0.7), cf(x, y + 0.42, 0.95), cor, M.Fabric, "Food")
		end
		local h = P.modelo(m, "Burger")
		Predios.hamburguer(h, O, 0.22)
		P.levar(h, cf(0.9, y + 0.15, -0.5))
		pao(m, -1.9, y + 0.12, -0.75, "Bun1")
		pao(m, -1.9, y + 0.12, 0.25, "Bun2")
		for i = 1, 4 do -- a bandeja de carne frita
			bife(m, -0.55, y + 0.05 + i * 0.18, -0.5, "Cooked" .. i, rgb(112, 60, 32))
		end
		for i, cor in { C.telha, C.laranja } do
			P.empe(m, 0.35, 0.9, cf(1.7 + i * 0.4 - 0.4, y + 0.5, -0.2), cor, nil, "Sauce")
		end
	end,
	table = function(m)
		Predios.mesa(m, O)
		for i = 0, 3 do
			P.colisor(m, v3(1.9, 1.8, 1.9), CFrame.Angles(0, rad(90 * i), 0) * cf(0, 0.9, 3.4))
		end
	end,
	trash_can = function(m)
		P.empe(m, 1.7, 2.6, cf(0, 1.5, 0), C.verdeEscuro, M.Metal, "Body", true)
		P.empe(m, 1.8, 0.2, cf(0, 0.2, 0), C.preto, M.Metal, "Rim")
		P.empe(m, 1.84, 0.22, cf(0, 2.8, 0), C.inox, M.Metal, "Rim")
		P.bola(m, 1.72, cf(0, 2.86, 0), C.verdeEscuro, M.Metal, "Lid")
		P.bloco(m, v3(1, 0.55, 0.5), cf(0, 3.2, -0.62), C.preto, nil, "Mouth")
		for i = -1, 1 do
			P.bloco(m, v3(0.14, 2, 0.1), cf(i * 0.42, 1.5, -0.84 + math.abs(i) * 0.1), C.inox, M.Metal, "Stripe")
		end
	end,
	sidewalk_sign = function(m)
		for _, s in { -1, 1 } do -- cavalete: duas tábuas que se encontram em cima
			local g = cf(0, 1.85, s * 0.42) * CFrame.Angles(rad(12 * -s), 0, 0)
			P.bloco(m, v3(2.7, 3.7, 0.16), g, C.madeiraEscura, M.Wood, "Frame", true)
			P.bloco(m, v3(2.3, 3, 0.1), g * cf(0, 0.1, s * 0.08), rgb(44, 58, 54), M.Slate, "Board")
			local h = P.modelo(m, "Picture")
			Predios.hamburguer(h, O, 0.2)
			P.levar(h, g * cf(0, 0.25, s * 0.3) * CFrame.Angles(0, if s == 1 then rad(180) else 0, 0))
			for i, cor in { C.laranja, C.creme } do
				P.bloco(m, v3(1.9 - i * 0.4, 0.12, 0.06), g * cf(0, -0.6 - i * 0.32, s * 0.15), cor, nil, "Chalk")
			end
		end
	end,
	cash_register = function(m)
		P.bloco(m, v3(2, 2.9, 1.8), cf(0, 1.45, 0), C.madeiraEscura, M.Wood, "Stand", true)
		P.bloco(m, v3(2.05, 0.2, 2), cf(0, 3, 0), C.pedra, M.Marble, "Top")
		P.bloco(m, v3(1.7, 0.45, 1.5), cf(0, 3.32, 0), C.telha, M.Metal, "Drawer")
		P.bloco(m, v3(1.5, 0.12, 0.08), cf(0, 3.32, -0.78), C.latao, M.Metal, "Handle")
		P.bloco(m, v3(1.6, 0.9, 0.7), cf(0, 3.95, 0.3), C.telha, M.Metal, "Body")
		P.bloco(m, v3(1.5, 0.16, 0.9), cf(0, 3.68, -0.28) * CFrame.Angles(rad(-18), 0, 0), C.creme, nil, "Keys")
		for x = -1, 1 do
			for z = 0, 1 do
				P.empe(m, 0.26, 0.14, cf(x * 0.42, 3.74 + z * 0.12, -0.48 + z * 0.36) * CFrame.Angles(rad(-18), 0, 0), if x == 1 then rgb(90, 214, 107) else C.inoxEscuro, nil, "Key")
			end
		end
		P.bloco(m, v3(1.3, 0.55, 0.3), cf(0, 4.65, 0.3), C.preto, nil, "Display")
		P.bloco(m, v3(1.1, 0.35, 0.05), cf(0, 4.65, 0.13), rgb(90, 214, 107), M.Neon, "Digits")
	end,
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
		P.bloco(m, v3(3.8, 1, 1.2), cf(0, 1.9, -0.6), C.madeira, M.WoodPlanks, "Box")
		for i = 0, 3 do
			local x = -1.4 + i * 0.93
			P.bola(m, 1.1, cf(x, 2.7, -0.6), rgb(78, 134, 60), M.Grass, "Leaf")
			P.bola(m, 0.45, cf(x + 0.2, 3.2, -0.9), if i % 3 == 0 then rgb(248, 200, 70) else rgb(222, 74, 66), nil, "Flower")
		end
	end,
	Lamp = function(m)
		P.bloco(m, v3(0.12, 2.6, 0.12), cf(0, ALT - 1.3, 0), C.preto, M.Metal, "Wire")
		P.empe(m, 1.8, 0.5, cf(0, ALT - 2.6, 0), C.verdeEscuro, M.Metal, "Shade")
		P.luz(P.bola(m, 0.9, cf(0, ALT - 3, 0), C.quente, M.Neon, "Bulb"), 20, 1)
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
		FAZER["wall_" .. estilo] = function(m)
			parede(m, ESTILOS[estilo])
		end
		FAZER["window_" .. estilo] = function(m)
			janela(m, ESTILOS[estilo])
		end
		FAZER["door_" .. estilo] = function(m)
			porta(m, ESTILOS[estilo])
		end
	end
	FAZER.field_wheat = function(m)
		Campo.canteiro(m, O, 9, "trigo", numeros.trigoValores[1] * 2)
	end
	FAZER.field_corn = function(m)
		Campo.canteiro(m, O, 9, "milho", numeros.milhoValores[1])
	end
	FAZER.mill = function(m)
		Campo.moinho(m, O, 0.62)
		for i = 1, 3 do -- feixes esperando a vez, à esquerda da porta; sacos prontos, à direita
			P.malha(m, "Sheaf" .. i, "134789666093123", "138076751508639", v3(1.4, 2.206, 0.884), 0.9, cf(-2.5 - i * 0.35, 1.2, -3.9 + i * 0.75) * CFrame.Angles(0, i, rad(12)))
		end
		for i, q in { { 2.3, 0, -4 }, { 3.4, 0, -3.2 }, { 2.9, 1.15, -3.6 } } do
			P.empe(m, 1.15, 1.1, cf(q[1], q[2] + 0.6, q[3]), rgb(226, 205, 160), M.Fabric, "Bag" .. i)
			P.empe(m, 0.55, 0.3, cf(q[1], q[2] + 1.28, q[3]), rgb(206, 184, 140), M.Fabric, "Bag" .. i)
		end
	end
	FAZER.pen = function(m)
		local vacas = { { -4, 1, 30 }, { 3, -3, 200 }, { 0, 4, 100 } }
		Campo.curral(m, O, 18, { table.unpack(vacas, 1, numeros.boisValores[1]) })
	end
	local function guardar(nome, faz, larg, fundo)
		local m = P.modelo(pai, nome)
		local base = P.bloco(m, v3(larg, 0.1, fundo), O, C.creme, M.SmoothPlastic, "Base")
		base.Transparency, base.CastShadow = 1, false
		faz(m, texto)
		m.PrimaryPart = base
	end
	for _, item in catalogo.ITENS do
		assert(FAZER[item.id], "falta o desenho de " .. item.id)
		guardar(item.id, FAZER[item.id], item.largura or 4, item.fundo or (if item.tipo == "piso" then 4 else 0.8))
	end
	for nome, faz in AUTO do
		guardar(nome, faz, 4, 1)
	end
end

return Moldes
