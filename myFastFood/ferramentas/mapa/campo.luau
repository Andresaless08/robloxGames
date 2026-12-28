-- Cerca, canteiros, currais, moinho, árvores e lampiões. Medidas em volta do `lugar`, com y 0 no chão.
-- Vem de partida/Cerca, partida/Canteiros, partida/Plantas, montar-vila e montar-cidade do Last Burguer.
local roblox = require("@lune/roblox")
local P = require("./pecas")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb

local Campo = {}
local sorte = P.sorteio(11)

------------------------------------------------------------------ cerca rústica

local MADEIRA = "10196966704"
local POSTE, RIPA = v3(71.3, 316.4, 75.7), v3(313.4, 113, 360) -- a malha original é 100 vezes maior
local VAO, GIRO = 4.45, rad(40.1)

-- tom de madeira quente por cima da textura cinza
local function tingir(p)
	local s = roblox.Instance.new("SurfaceAppearance")
	s.ColorMap = "rbxassetid://" .. MADEIRA
	s.Color = rgb(214, 172, 128)
	s.Parent = p
end

function Campo.cerca(pai, g, a, b, k: number?, solida: boolean?)
	k = k or 1
	local comp = (b - a).Magnitude
	local vaos = math.max(1, math.floor(comp / (VAO * k) + 0.5))
	local vao = comp / vaos
	local linha = g * CFrame.lookAt(a, b)
	for i = 0, vaos do
		local giro = CFrame.Angles(rad(sorte(-1.5, 1.5)), math.pi / 2 * math.floor(sorte(0, 3.99)), rad(sorte(-1.5, 1.5)))
		tingir(P.malha(pai, "FencePost", "10196966523", MADEIRA, POSTE, 0.01 * k, linha * cf(0, 1.48 * k, -vao * i) * giro))
		if i < vaos then
			for _, y in { 1.05, 2.3 } do
				local lado = if sorte() < 0.5 then 0 else math.pi
				tingir(P.malha(pai, "FenceRail", "10196991804", MADEIRA, RIPA, 0.0122 * vao / VAO, linha * cf(0, y * k, -vao * (i + 0.5)) * CFrame.Angles(rad(sorte(-1.5, 1.5)), lado + GIRO, 0)))
			end
		end
	end
	if solida then
		P.colisor(pai, v3(0.5, 4, comp), linha * cf(0, 2, -comp / 2))
	end
end

------------------------------------------------------------------ canteiros

local TERRA, LEIRA, TABUA, PE = rgb(112, 78, 50), rgb(91, 61, 39), rgb(150, 106, 64), rgb(116, 80, 48)

function Campo.canteiro(pai, g, lado, tipo, plantas)
	local m = P.modelo(pai, if tipo == "trigo" then "WheatField" else "CornField")
	P.bloco(m, v3(lado, 0.4, lado), g * cf(0, 0.2, 0), TERRA, M.Ground, "Soil", true)
	local topo = g * cf(0, 0.4, 0)
	local colunas = if tipo == "trigo" then 4 else 3
	local util = lado - 1.8
	for c = 1, colunas do
		local x = -util / 2 + util / colunas * (c - 0.5)
		local leira = P.bloco(m, v3(lado - 0.9, 1.3, 1.3), topo * cf(x, -0.3, 0) * CFrame.Angles(0, rad(90), 0), LEIRA, M.Ground, "Leira")
		leira.Shape = Enum.PartType.Cylinder
	end
	for _, s in { -1, 1 } do
		P.bloco(m, v3(lado + 0.5, 0.8, 0.45), topo * cf(0, 0.2, s * lado / 2), TABUA, M.WoodPlanks, "Moldura")
		P.bloco(m, v3(0.45, 0.8, lado - 0.4), topo * cf(s * lado / 2, 0.2, 0), TABUA, M.WoodPlanks, "Moldura")
		for _, t in { -1, 1 } do
			P.bloco(m, v3(0.7, 1.3, 0.7), topo * cf(s * lado / 2, 0.45, t * lado / 2), PE, M.Wood, "Canto")
			P.bloco(m, v3(0.9, 0.18, 0.9), topo * cf(s * lado / 2, 1.18, t * lado / 2), LEIRA, M.Wood, "Canto")
		end
	end
	local linhas = math.ceil(plantas / colunas)
	for i = 0, plantas - 1 do
		local x = -util / 2 + util / colunas * (i % colunas + 0.5) + sorte(-0.15, 0.15)
		local z = -util / 2 + util / linhas * (i // colunas + 0.5) + sorte(-0.15, 0.15)
		local k = sorte(0.9, 1.12) * (if tipo == "trigo" then 1.25 else 1)
		local giro = CFrame.Angles(0, sorte(0, 6.28), 0)
		if tipo == "trigo" then
			P.malha(m, "Wheat" .. i + 1, "134789666093123", "138076751508639", v3(1.4, 2.206, 0.884), k, topo * cf(x, 0.3 + 1.1 * k, z) * giro)
		else
			P.malha(m, "Corn" .. i + 1, "79280937242698", "131942910862699", v3(2.6, 4.03, 2.419), k, topo * cf(x, 0.3 + 2 * k, z) * giro)
		end
	end
	return m
end

------------------------------------------------------------------ curral

function Campo.curral(pai, g, lado, vacas)
	local m = P.modelo(pai, "Pen")
	P.bloco(m, v3(lado, 0.3, lado), g * cf(0, 0.12, 0), rgb(98, 134, 62), M.Grass, "Pasture", true)
	local h, k = lado / 2, 0.85
	-- porteira aberta na frente (-Z)
	Campo.cerca(m, g, v3(-h, 0, h), v3(h, 0, h), k, true)
	Campo.cerca(m, g, v3(-h, 0, -h), v3(-h, 0, h), k, true)
	Campo.cerca(m, g, v3(h, 0, -h), v3(h, 0, h), k, true)
	Campo.cerca(m, g, v3(-h, 0, -h), v3(-2.6, 0, -h), k, true)
	Campo.cerca(m, g, v3(2.6, 0, -h), v3(h, 0, -h), k, true)
	Campo.cerca(m, g, v3(-2.6, 0, -h), v3(-3.6, 0, -h - 4.2), k)
	-- cocho com milho
	local c = g * cf(0, 0, h - 2.2)
	for _, x in { -3, 3 } do
		P.bloco(m, v3(0.4, 1.2, 1.8), c * cf(x, 0.6, 0), C.madeiraEscura, M.Wood, "Cocho")
	end
	P.bloco(m, v3(8, 0.3, 2), c * cf(0, 1.3, 0), C.madeira, M.WoodPlanks, "Cocho", true)
	for _, s in { -1, 1 } do
		P.bloco(m, v3(8, 1, 0.3), c * cf(0, 1.8, s), C.madeira, M.WoodPlanks, "Cocho")
		P.bloco(m, v3(0.3, 1, 2), c * cf(s * 4, 1.8, 0), C.madeira, M.WoodPlanks, "Cocho")
	end
	P.bloco(m, v3(7.4, 0.3, 1.6), c * cf(0, 1.8, 0), rgb(240, 196, 70), M.Pebble, "Milho")
	-- bebedouro
	local a = g * cf(h - 2.2, 0, -1)
	P.bloco(m, v3(2, 1.6, 5), a * cf(0, 0.95, 0), C.inox, M.Metal, "Bebedouro", true)
	local agua = P.bloco(m, v3(1.5, 0.1, 4.5), a * cf(0, 1.76, 0), rgb(70, 150, 210), M.Glass, "Agua")
	agua.Transparency = 0.2
	-- fardos
	for _, f in { { 0, 0.75 }, { 0.2, 2.2 } } do
		P.bloco(m, v3(3.2, 1.5, 1.7), g * cf(-h + 2.6 + f[1], f[2] + 0.2, h - 4.6), C.palha, M.Grass, "Feno")
		for _, x in { -0.9, 0.9 } do
			P.bloco(m, v3(0.16, 1.56, 1.76), g * cf(-h + 2.6 + f[1] + x, f[2] + 0.2, h - 4.6), rgb(110, 92, 50), M.Fabric, "Corda")
		end
	end
	for i, p in vacas do
		P.malha(m, "Cow" .. i, "120358734712544", "77155392276945", v3(2.61, 4.549, 6), 0.95, g * cf(p[1], 0.27 + 2.16, p[2]) * CFrame.Angles(0, rad(p[3]), 0))
	end
	return m
end

------------------------------------------------------------------ moinho (torre de pedra; `k` = tamanho)

function Campo.moinho(pai, g, k)
	local m = P.modelo(pai, "Mill")
	local function em(d, h, x, y, z, cor, mat, solido)
		return P.empe(m, d * k, h * k, g * cf(x * k, y * k, z * k), cor, mat, nil, solido)
	end
	local function b(pai2, tam, onde, cor, mat)
		return P.bloco(pai2, tam * k, g * ((onde - onde.Position) + onde.Position * k), cor, mat)
	end
	local function raio(y)
		return 6 - y * (2 / 28)
	end
	em(14, 1, 0, 0.5, 0, C.pedraEscura, M.Slate)
	for i = 0, 13 do
		em(2 * raio(i * 2 + 1), 2, 0, i * 2 + 1, 0, C.pedra, M.Brick, true)
	end
	for _, y in { 6, 12, 18, 24 } do
		em(2 * raio(y) + 0.5, 0.5, 0, y, 0, C.guia, M.Concrete)
	end
	for i = 0, 7 do
		em(9.6 - i * 1.18, 0.85, 0, 28.5 + i * 0.8, 0, C.telha, M.Slate)
	end
	P.bola(m, 1 * k, g * cf(0, 34.4 * k, 0), C.latao, M.Metal)
	-- porta e janelas acesas, viradas para a frente (-Z)
	b(m, v3(3, 4.8, 0.6), cf(0, 2.4, -5.9), C.madeiraEscura, M.Wood)
	b(m, v3(3.8, 0.5, 0.8), cf(0, 5, -5.9), C.creme, M.Wood)
	for _, j in { { 0, 12, 0 }, { 90, 14, 0 }, { -90, 14, 0 } } do
		local giro = CFrame.Angles(0, rad(j[1]), 0)
		b(m, v3(2.4, 3, 0.4), giro * cf(0, j[2], -raio(j[2])), C.creme, M.Wood)
		b(m, v3(1.8, 2.4, 0.5), giro * cf(0, j[2], -raio(j[2]) - 0.05), C.vidroAceso, M.Neon)
	end
	-- pás: o cliente gira o modelo "Blades" em volta do eixo
	local pas = P.modelo(m, "Blades")
	pas:AddTag("Blades")
	local centro = cf(0, 22, -7.4)
	local eixo = b(pas, v3(1.6, 1.6, 4), centro * cf(0, 0, 1.2), C.madeiraEscura, M.Wood)
	eixo.Name = "Axle"
	for i = 0, 3 do
		local l = centro * CFrame.Angles(0, 0, rad(i * 90 + 18))
		b(pas, v3(0.5, 11, 0.5), l * cf(0, 6, 0), C.madeiraEscura, M.Wood)
		b(pas, v3(2.8, 8.6, 0.14), l * cf(1.6, 6, -0.1), C.creme, M.Fabric)
		for y = 2.4, 10, 1.9 do
			b(pas, v3(3.4, 0.22, 0.3), l * cf(1.4, y, -0.2), C.madeira, M.Wood)
		end
		b(pas, v3(0.22, 8.8, 0.3), l * cf(3, 6, -0.2), C.madeira, M.Wood)
	end
	return m
end

------------------------------------------------------------------ árvores, pedras e lampiões

-- carvalhos e pinheiros realistas do Último Hambúrguer: malhas gratuitas da loja do Roblox
-- (98950444096614 e 115795547297569), guardadas em arte/arvores.rbxm
local moldes = { carvalho = {}, pinheiro = {} }
function Campo.usarArvores(lista)
	for _, m in lista do
		-- as malhas vêm acinzentadas; aqui ganham o verde da grama e tronco quente
		for _, d in m:GetDescendants() do
			if d:IsA("SurfaceAppearance") then
				d.Color = if d.AlphaMode == Enum.AlphaMode.Transparency then rgb(226, 255, 150) else rgb(214, 178, 140)
			elseif m.Name == "Pine1" then
				d.Color = if d.Material == M.Grass then rgb(52, 112, 58) else rgb(112, 74, 48)
			end
		end
		local a, b = P.caixa(m)
		table.insert(moldes[if m.Name:sub(1, 3) == "Oak" then "carvalho" else "pinheiro"], { m = m, altura = b.Y - a.Y })
	end
end

-- `k` 1 = uns 20 studs de altura. `sombra` só para as que ficam perto do jogador.
function Campo.arvore(pai, g, k, tipo, sombra: boolean?)
	local lista = moldes[tipo or "carvalho"]
	local molde = lista[math.floor(sorte(1, #lista + 0.99))]
	local m = P.copiar(molde.m, pai, g * cf(0, -0.4 * k, 0) * CFrame.Angles(0, sorte(0, 6.28), 0), 20 * k / molde.altura)
	m.Name = "Tree"
	for _, p in P.partes(m) do
		p.CastShadow = sombra == true
	end
	if sombra then
		P.colisor(m, v3(1.8, 9, 1.8), g * cf(0, 4.5, 0)).Name = "TrunkWall"
	end
	return m
end

function Campo.pedra(pai, g, t)
	local giro = CFrame.Angles(sorte(-0.4, 0.4), sorte(0, 6), sorte(-0.4, 0.4))
	P.bloco(pai, v3(t, t * 0.65, t * 0.8), g * cf(0, t * 0.15, 0) * giro, rgb(134, 128, 116), M.Slate, "Rock")
end

-- lampião de madeira com telhadinho, o da praça do Last Burguer
function Campo.lampiao(pai, g, comLuz)
	local m = P.modelo(pai, "Lamp")
	P.empe(m, 1.5, 0.7, g * cf(0, 0.35, 0), C.guia, M.Brick)
	P.empe(m, 0.55, 8, g * cf(0, 4, 0), C.madeiraEscura, M.Wood, nil, true)
	local vidro = P.noturna(P.bloco(m, v3(1, 1.4, 1), g * cf(0, 8.6, 0), C.quente, M.Neon, "Bulb"))
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P.bloco(m, v3(0.15, 1.5, 0.15), g * cf(sx * 0.6, 8.6, sz * 0.6), C.preto, M.Metal)
		end
	end
	P.bloco(m, v3(2.1, 0.3, 2.1), g * cf(0, 9.5, 0), C.telha, M.Wood)
	P.bloco(m, v3(1.2, 0.3, 1.2), g * cf(0, 9.8, 0), C.telha, M.Wood)
	P.bola(m, 0.5, g * cf(0, 10.15, 0), C.latao, M.Metal)
	if comLuz then
		P.luz(vidro, 22, 1.2)
	end
	return m
end

-- banco de praça, frente em -Z
function Campo.banco(pai, g)
	local m = P.modelo(pai, "Bench")
	for _, x in { -1.6, 1.6 } do
		local s = roblox.Instance.new("Seat")
		s.Anchored, s.CanCollide = true, true
		s.Material, s.Color, s.Size, s.CFrame = M.Wood, C.madeiraClara, v3(3, 0.35, 1.7), g * cf(x, 1.5, 0)
		s.TopSurface, s.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		s.Parent = m
	end
	for _, x in { -2.7, 2.7 } do
		P.bloco(m, v3(0.3, 1.4, 1.9), g * cf(x, 0.7, 0), C.preto, M.Metal)
		P.bloco(m, v3(0.3, 2.2, 0.3), g * cf(x, 2.4, 0.95), C.preto, M.Metal)
	end
	for _, y in { 2.4, 3.1 } do
		P.bloco(m, v3(6.2, 0.45, 0.25), g * cf(0, y, 0.95), C.madeiraClara, M.Wood)
	end
	return m
end

return Campo
