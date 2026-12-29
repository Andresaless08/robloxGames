-- Moldes do cardápio que cresce: "menu_<item>", um para cada linha de RegrasEventos.CARDAPIO.
-- Aparecem na bandeja, na mesa, no balão do pedido, no anúncio e no quadro do cardápio (Cliente/Cardapio).
-- No tamanho do hambúrguer da mesa de montagem (1,36 de largura), com a base em y 0. O copo listrado é o
-- do ícone do Último Hambúrguer. Quem chama é montar-mapa.luau.
local roblox = require("@lune/roblox")
local P = require("../pecas")
local Predios = require("../predios")
local CFrame, Enum = roblox.CFrame, roblox.Enum
local v3, cf, rad = roblox.Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb
local VERMELHO, BRANCO, QUEIJO = rgb(214, 66, 50), rgb(250, 248, 242), rgb(255, 196, 56)

local function cil(m, d, h, y, cor, mat, nome)
	return P.empe(m, d, h, cf(0, y, 0), cor, mat, nome)
end
-- canudo com a ponta dobrada, saindo da tampa na altura `y`
local function canudo(m, y, cor)
	P.empe(m, 0.09, 0.5, cf(0.1, y + 0.2, 0) * CFrame.Angles(0, 0, rad(-8)), cor, nil, "Straw")
	P.empe(m, 0.09, 0.26, cf(0.23, y + 0.48, 0) * CFrame.Angles(0, 0, rad(-60)), cor, nil, "Straw")
end

local FAZER = {}

function FAZER.classic(m)
	Predios.hamburguer(m, CFrame.identity, 0.22)
end

function FAZER.soda(m) -- copo de papel: cada faixa um pouco mais larga que a de baixo
	for i = 0, 4 do
		cil(m, 0.56 + i * 0.045, 0.21, 0.105 + i * 0.21, if i % 2 == 0 then BRANCO else VERMELHO, nil, "Cup")
	end
	cil(m, 0.82, 0.1, 1.1, VERMELHO, nil, "Lid")
	cil(m, 0.62, 0.06, 1.18, rgb(176, 46, 38), nil, "Lid")
	canudo(m, 1.18, VERMELHO)
end

function FAZER.fries(m)
	P.bloco(m, v3(0.78, 0.62, 0.4), cf(0, 0.31, 0), VERMELHO, nil, "Box")
	P.bloco(m, v3(0.82, 0.3, 0.05), cf(0, 0.72, 0.2), VERMELHO, nil, "Box") -- as costas da caixinha, mais altas
	P.bloco(m, v3(0.3, 0.3, 0.03), cf(0, 0.32, -0.205) * CFrame.Angles(0, 0, rad(45)), QUEIJO, nil, "Box")
	for i = 0, 8 do -- palitos em duas fileiras, abrindo para os lados
		local x = (i % 5 - (if i < 5 then 2 else 1.5)) * 0.16
		local alto = 0.62 + (i * 5 % 4) * 0.07
		P.bloco(m, v3(0.11, alto, 0.11), cf(x, 0.45 + alto / 2, if i < 5 then 0.07 else -0.09) * CFrame.Angles(rad(if i < 5 then 4 else -6), 0, rad(-x * 28)),
			if i % 2 == 0 then rgb(250, 206, 92) else rgb(240, 184, 66), nil, "Fry")
	end
end

function FAZER.cheese(m) -- o de sempre, com queijo derretido escorrendo pela borda
	Predios.hamburguer(m, CFrame.identity, 0.22)
	P.empe(m, 1.42, 0.07, cf(0, 0.6, 0), QUEIJO, nil, "Cheese")
	for i, alto in { 0.3, 0.2, 0.34, 0.22, 0.28 } do
		P.bloco(m, v3(0.24, alto, 0.07), CFrame.Angles(0, rad(i * 72 + 20), 0) * cf(0, 0.62 - alto / 2, -0.7), QUEIJO, nil, "Cheese")
	end
end

function FAZER.shake(m) -- taça alta: morango, chantili e cereja
	cil(m, 0.6, 0.08, 0.04, rgb(226, 236, 240), nil, "Glass")
	cil(m, 0.2, 0.14, 0.13, rgb(226, 236, 240), nil, "Glass")
	for i = 0, 3 do
		cil(m, 0.5 + i * 0.07, 0.24, 0.32 + i * 0.24, if i % 2 == 0 then rgb(246, 158, 178) else rgb(250, 182, 196), nil, "Shake")
	end
	cil(m, 0.78, 0.07, 1.18, rgb(226, 236, 240), nil, "Glass")
	P.cupula(m, 0.7, 0.3, cf(0, 1.2, 0), rgb(255, 250, 240), nil, "Cream")
	P.cupula(m, 0.42, 0.24, cf(0, 1.42, 0), rgb(255, 250, 240), nil, "Cream")
	P.bola(m, 0.2, cf(-0.02, 1.72, 0), rgb(206, 34, 44), nil, "Cherry")
	P.empe(m, 0.09, 0.8, cf(0.22, 1.6, 0.06) * CFrame.Angles(0, 0, rad(-14)), C.verde, nil, "Straw")
end

function FAZER.golden(m) -- pão dourado, duas carnes, e um palito com uma bola dourada
	local OURO, OURO_ESCURO = rgb(255, 204, 60), rgb(214, 150, 30)
	local function disco(d, h, y, cor, mat)
		return cil(m, d, h, y, cor, mat, "Golden")
	end
	disco(1.22, 0.09, 0.045, OURO_ESCURO)
	disco(1.34, 0.2, 0.19, OURO).Reflectance = 0.12
	for i = 0, 1 do
		local y = 0.29 + i * 0.27
		disco(1.42, 0.13, y + 0.075, rgb(112, 60, 32), M.Slate)
		disco(1.34, 0.18, y + 0.08, rgb(92, 48, 26), M.Slate)
		P.bloco(m, v3(1.08, 0.05, 1.08), cf(0, y + 0.19, 0) * CFrame.Angles(0, rad(18 + i * 40), 0), QUEIJO, nil, "Cheese")
	end
	for i = 0, 1 do -- alface recortada, por cima das carnes
		P.bloco(m, v3(1.1, 0.05, 1.1), cf(0, 0.8, 0) * CFrame.Angles(0, rad(i * 45), 0), if i == 0 then rgb(134, 196, 78) else rgb(98, 164, 54), M.Fabric, "Lettuce")
	end
	disco(1.32, 0.05, 0.84, OURO_ESCURO)
	P.cupula(m, 1.36, 0.5, cf(0, 0.86, 0), OURO, nil, "Golden").Reflectance = 0.12
	P.empe(m, 0.05, 0.4, cf(0, 1.5, 0), C.madeiraClara, M.Wood, "Pick")
	P.bola(m, 0.2, cf(0, 1.74, 0), OURO, nil, "Pick").Reflectance = 0.2
end

return function(ctx)
	for _, q in ctx.modulo("RegrasEventos").CARDAPIO do
		local m = P.modelo(ctx.moldes, "menu_" .. q.item)
		-- peça invisível no centro da base: por ela o jogo coloca e solda
		local base = P.bloco(m, v3(0.1, 0.1, 0.1), CFrame.identity, BRANCO, nil, "Base")
		base.Transparency, base.CastShadow = 1, false
		FAZER[q.item](m)
		m.PrimaryPart = base
	end
end
