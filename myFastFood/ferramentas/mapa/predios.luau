-- Prédios de tijolo, lanchonete inicial, frigorífico e caminhão. Frente sempre em -Z do `lugar`.
-- Estilo de montar-cidade, Frigorifico e montar-caminhoes do Last Burguer.
local roblox = require("@lune/roblox")
local P = require("./pecas")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb

local Predios = {}

-- vidro aceso, moldura creme e peitoril; `g` é o meio da janela, na parede
function Predios.janela(pai, g, larg, alt, acesa, floreira)
	P.bloco(pai, v3(larg + 0.6, alt + 0.6, 0.3), g * cf(0, 0, -0.1), C.creme, M.Wood, "Moldura")
	P.bloco(pai, v3(larg, alt, 0.2), g * cf(0, 0, -0.2), if acesa then C.vidroAceso else rgb(66, 88, 108), if acesa then M.Neon else M.Glass, "Vidro")
	P.bloco(pai, v3(0.18, alt, 0.16), g * cf(0, 0, -0.32), C.creme, M.Wood, "Moldura")
	P.bloco(pai, v3(larg, 0.18, 0.16), g * cf(0, alt * 0.12, -0.32), C.creme, M.Wood, "Moldura")
	P.bloco(pai, v3(larg + 1, 0.3, 0.8), g * cf(0, -alt / 2 - 0.4, -0.3), C.pedra, M.Concrete, "Peitoril")
	if floreira then
		P.bloco(pai, v3(larg + 0.2, 0.7, 0.8), g * cf(0, -alt / 2 - 0.1, -0.8), C.madeiraEscura, M.Wood, "Floreira")
		for i = 0, 4 do
			local x = -larg / 2 + 0.3 + i * (larg - 0.6) / 4
			P.bola(pai, 0.8, g * cf(x, -alt / 2 + 0.4, -0.8), rgb(74, 128, 58), M.Grass, "Folha")
			P.bola(pai, 0.4, g * cf(x + 0.1, -alt / 2 + 0.75, -1), if i % 2 == 0 then rgb(222, 74, 66) else rgb(248, 200, 70), nil, "Flor")
		end
	end
end

function Predios.toldo(pai, g, larg, prof, cor)
	local n = math.floor(larg / 1.4)
	local passo = larg / n
	for i = 0, n - 1 do
		local tom = if i % 2 == 0 then cor else C.creme
		local x = -larg / 2 + (i + 0.5) * passo
		P.bloco(pai, v3(passo, 0.2, prof), g * cf(x, 0, -prof / 2) * CFrame.Angles(rad(-20), 0, 0), tom, M.Fabric, "Toldo")
		P.bloco(pai, v3(passo, 0.7, 0.15), g * cf(x, -prof * 0.18 - 0.35, -prof * 0.97), tom, M.Fabric, "Toldo")
	end
end

function Predios.arandela(pai, g, comLuz)
	P.bloco(pai, v3(0.25, 0.25, 1.1), g * cf(0, 0.7, -0.5), C.preto, M.Metal, "Arandela")
	local vidro = P.noturna(P.bloco(pai, v3(0.7, 1, 0.7), g * cf(0, 0, -1), C.quente, M.Neon, "Lampada"))
	P.bloco(pai, v3(1.1, 0.2, 1.1), g * cf(0, 0.6, -1), C.preto, M.Metal, "Arandela")
	if comLuz then
		P.luz(vidro, 14, 1)
	end
end

local function letreiro(pai, g, larg, alt, texto, codigo, cor)
	P.bloco(pai, v3(larg + 0.8, alt + 0.8, 0.5), g, C.madeira, M.Wood, "MolduraLetreiro")
	P.bloco(pai, v3(larg + 0.7, alt + 0.7, 0.1), g * cf(0, 0, 0.28), C.madeiraEscura, M.WoodPlanks, "Verso")
	local tabua = P.bloco(pai, v3(larg, alt, 0.5), g * cf(0, 0, -0.15), cor or C.marrom, M.Wood, "Letreiro")
	P.escrever(tabua, "Front", texto, C.creme, codigo)
	return tabua
end
Predios.letreiro = letreiro

-- sobrado de tijolo com vitrine. `o`: larg, prof, andares, tijolo, toldo, texto, codigo, sorteio, porta (x)
function Predios.sobrado(pai, g, o)
	local r = o.sorteio
	local w, d, base, andar = o.larg, o.prof, 9, 7
	local alt = base + o.andares * andar
	local corpo = P.bloco(pai, v3(w, alt, d), g * cf(0, alt / 2, d / 2), o.tijolo, M.Brick, "Corpo", true)
	corpo.CastShadow = true
	-- cunhais de pedra, faixas e cornija
	for _, s in { -1, 1 } do
		for y = 1, alt - 1.4, 2.4 do
			P.bloco(pai, v3(1.3, 1.1, 1.3), g * cf(s * (w / 2 - 0.45), y, 0.45), C.guia, M.Concrete, "Cunhal")
		end
	end
	P.bloco(pai, v3(w + 0.5, 1.2, 0.6), g * cf(0, 0.6, 0), C.pedraEscura, M.Slate, "Rodape")
	P.bloco(pai, v3(w + 0.6, 0.7, 0.9), g * cf(0, base, 0), C.guia, M.Concrete, "Faixa")
	P.bloco(pai, v3(w + 1.2, 0.9, d + 1.2), g * cf(0, alt + 0.3, d / 2), C.guia, M.Concrete, "Cornija")
	P.bloco(pai, v3(w + 0.4, 1.4, d + 0.4), g * cf(0, alt + 1.2, d / 2), o.tijolo, M.Brick, "Platibanda")
	P.bloco(pai, v3(w + 0.9, 0.35, d + 0.9), g * cf(0, alt + 2, d / 2), C.pedraEscura, M.Slate, "Tampa")
	for x = -w / 2 + 1, w / 2 - 1, 1.6 do
		P.bloco(pai, v3(0.6, 0.7, 0.7), g * cf(x, alt - 0.45, -0.3), C.guia, M.Concrete, "Dente")
	end
	-- térreo: vitrines acesas dos dois lados da porta
	local px = o.porta or 0
	local function vitrine(x1, x2)
		if x2 - x1 < 3 then
			return
		end
		local meio, larg = (x1 + x2) / 2, x2 - x1
		P.bloco(pai, v3(larg + 0.6, 5.8, 0.4), g * cf(meio, 4.1, -0.15), C.madeiraEscura, M.Wood, "MolduraVitrine")
		P.bloco(pai, v3(larg, 5, 0.3), g * cf(meio, 4.2, -0.3), C.vidroAceso, M.Neon, "Vidro")
		local frente = P.bloco(pai, v3(larg, 5, 0.1), g * cf(meio, 4.2, -0.6), rgb(255, 226, 180), M.Glass, "Vidro")
		frente.Transparency = 0.35
		for i = 1, math.floor(larg / 3) do
			P.bloco(pai, v3(0.2, 5, 0.3), g * cf(x1 + i * larg / (math.floor(larg / 3) + 1), 4.2, -0.6), C.madeiraEscura, M.Wood, "Montante")
		end
	end
	vitrine(-w / 2 + 2, px - 3)
	vitrine(px + 3, w / 2 - 2)
	P.bloco(pai, v3(4.6, 7.4, 0.5), g * cf(px, 3.7, -0.15), C.creme, M.Wood, "Batente")
	for _, s in { -1, 1 } do
		P.bloco(pai, v3(1.85, 6.6, 0.4), g * cf(px + s * 0.98, 3.4, -0.35), C.verdeEscuro, M.Wood, "Porta")
		P.bloco(pai, v3(1.2, 3.4, 0.2), g * cf(px + s * 0.98, 4.6, -0.55), C.vidroAceso, M.Neon, "Vidro")
		P.bloco(pai, v3(0.15, 1, 0.3), g * cf(px + s * 0.3, 3, -0.7), C.latao, M.Metal, "Puxador")
	end
	P.bloco(pai, v3(6, 0.5, 2.4), g * cf(px, 0.4, -1.2), C.pedra, M.Concrete, "Degrau", true)
	Predios.toldo(pai, g * cf(0, 8.3, -0.2), w - 1.5, 3, o.toldo)
	-- letreiro e arandelas
	letreiro(pai, g * cf(0, base + 2.1, -0.6), w * 0.74, 2.4, o.texto, o.codigo, o.corLetreiro)
	for _, s in { -1, 1 } do
		Predios.arandela(pai, g * cf(s * (w * 0.37 + 1.6), base + 2, 0), true)
	end
	-- janelas de cima
	local colunas = math.floor(w / 5.5)
	for a = 1, o.andares do
		for c = 1, colunas do
			local x = -w / 2 + (c - 0.5) * w / colunas
			local y = base + (a - 0.5) * andar + (if a == 1 then 1.9 else 0.3)
			if a > 1 or o.andares == 1 then
				Predios.janela(pai, g * cf(x, y, 0), 2.6, 3.6, r() < 0.65, r() < 0.5)
			end
		end
	end
	-- janelas dos lados, para não ficar um muro liso
	for _, s in { -1, 1 } do
		for a = 1, o.andares do
			for _, z in { d * 0.3, d * 0.72 } do
				Predios.janela(pai, g * cf(s * w / 2, base + (a - 0.5) * andar, z) * CFrame.Angles(0, rad(-90 * s), 0), 2.4, 3.4, r() < 0.5, false)
			end
		end
	end
	-- telhado: caixa d'água de madeira e chaminé
	P.empe(pai, 4.6, 5, g * cf(-w * 0.26, alt + 6, d * 0.6), C.madeiraEscura, M.WoodPlanks, "CaixaDagua")
	for i = 0, 3 do
		P.empe(pai, 5.2 - i * 1.3, 0.7, g * cf(-w * 0.26, alt + 8.8 + i * 0.65, d * 0.6), C.telha, M.Slate, "Tampa")
	end
	for _, sx in { -1.4, 1.4 } do
		for _, sz in { -1.4, 1.4 } do
			P.bloco(pai, v3(0.4, 2.4, 0.4), g * cf(-w * 0.26 + sx, alt + 2.8, d * 0.6 + sz), C.preto, M.Metal, "Pe")
		end
	end
	P.bloco(pai, v3(2, 4, 2), g * cf(w * 0.3, alt + 3.6, d * 0.7), o.tijolo, M.Brick, "Chamine")
	P.bloco(pai, v3(2.5, 0.5, 2.5), g * cf(w * 0.3, alt + 5.7, d * 0.7), C.guia, M.Concrete, "Chamine")
end

------------------------------------------------------------------ lanchonete inicial (28 x 24, chão em y 0)

function Predios.lanchonete(pai, g)
	local X, Z, ALT = 14, 12, 11
	local PISO_Y = 0.4
	-- piso xadrez e soleira
	P.bloco(pai, v3(28, 0.4, 24), g * cf(0, 0.2, 0), C.creme, M.CeramicTiles, "Piso", true)
	for i = 0, 13 do
		for j = 0, 11 do
			if (i + j) % 2 == 0 then
				P.bloco(pai, v3(2, 0.04, 2), g * cf(-13 + i * 2, PISO_Y + 0.02, -11 + j * 2), rgb(196, 78, 62), M.CeramicTiles, "Ladrilho")
			end
		end
	end
	local function parede(x1, x2, y1, y2, z, giro)
		local base = if giro then g * CFrame.Angles(0, rad(90), 0) else g
		local function faixa(a, b, cor, mat, extra)
			if b > a then
				P.bloco(pai, v3(x2 - x1, b - a, 0.8 + extra), base * cf((x1 + x2) / 2, (a + b) / 2, z), cor, mat, "Parede", true)
			end
		end
		faixa(y1, y2, C.tijolo, M.Brick, 0)
	end
	-- frente: porta no meio, vitrines largas
	local topoJanela, baseJanela = 8, 3
	parede(-X, X, 8.4, ALT, -Z)
	for _, s in { -1, 1 } do
		local a, b = math.min(s * 3, s * X), math.max(s * 3, s * X)
		parede(a, b, 0, baseJanela, -Z)
		parede(math.min(s * 12.4, s * X), math.max(s * 12.4, s * X), baseJanela, 8.4, -Z)
		parede(math.min(s * 3, s * 3.8), math.max(s * 3, s * 3.8), baseJanela, 8.4, -Z)
		local vidro = P.bloco(pai, v3(8.6, topoJanela - baseJanela + 0.4, 0.2), g * cf(s * 8.1, 5.7, -Z), C.quente, M.Glass, "Vidro", true)
		vidro.Transparency = 0.7
		for _, x in { 3.8, 6.7, 9.5, 12.4 } do
			P.bloco(pai, v3(0.35, 5.6, 1), g * cf(s * x, 5.7, -Z), C.madeiraEscura, M.Wood, "Caixilho")
		end
		for _, y in { baseJanela, 6.8, 8.4 } do
			P.bloco(pai, v3(9, 0.35, 1.1), g * cf(s * 8.1, y, -Z), C.madeiraEscura, M.Wood, "Caixilho")
		end
		-- floreira debaixo da vitrine
		P.bloco(pai, v3(8.6, 1, 1.2), g * cf(s * 8.1, 1.9, -Z - 1), C.madeira, M.WoodPlanks, "Floreira")
		for i = 0, 7 do
			P.bola(pai, 1.1, g * cf(s * (4.4 + i * 1.05), 2.7, -Z - 1), rgb(78, 134, 60), M.Grass, "Folha")
			P.bola(pai, 0.45, g * cf(s * (4.6 + i * 1.05), 3.2, -Z - 1.3), if i % 3 == 0 then rgb(248, 200, 70) else rgb(222, 74, 66), nil, "Flor")
		end
		Predios.arandela(pai, g * cf(s * 13.2, 6.8, -Z - 0.4), true)
	end
	-- lados com duas janelas, fundo com porta para a fazenda
	for _, s in { -1, 1 } do
		parede(-Z, Z, 0, ALT, s * X, true)
		for _, z in { -5.5, 5 } do
			Predios.janela(pai, g * cf(s * (X + 0.4), 5.8, z) * CFrame.Angles(0, rad(-90 * s), 0), 4, 4, true, true)
			Predios.janela(pai, g * cf(s * (X - 0.4), 5.8, z) * CFrame.Angles(0, rad(90 * s), 0), 4, 4, true, false)
		end
	end
	parede(-X, -3, 0, ALT, Z)
	parede(3, X, 0, ALT, Z)
	parede(-3, 3, 8, ALT, Z)
	-- vigas de madeira nos cantos e no alto
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P.bloco(pai, v3(1.3, ALT + 0.6, 1.3), g * cf(sx * X, ALT / 2, sz * Z), C.madeiraEscura, M.Wood, "Viga")
		end
		P.bloco(pai, v3(0.6, 8, 1.2), g * cf(sx * 3, 4, -Z), C.creme, M.Wood, "Batente")
		P.bloco(pai, v3(0.6, 8, 1.2), g * cf(sx * 3, 4, Z), C.creme, M.Wood, "Batente")
	end
	P.bloco(pai, v3(6.6, 0.6, 1.3), g * cf(0, 8.2, -Z), C.creme, M.Wood, "Batente")
	-- telhado plano com platibanda, e telha na beirada
	P.bloco(pai, v3(29, 0.6, 25), g * cf(0, ALT + 0.3, 0), C.pedraEscura, M.Slate, "Telhado", true)
	for _, s in { -1, 1 } do
		P.bloco(pai, v3(30, 1.6, 1), g * cf(0, ALT + 1.2, s * (Z + 0.4)), C.tijoloEscuro, M.Brick, "Platibanda")
		P.bloco(pai, v3(1, 1.6, 25.8), g * cf(s * (X + 0.4), ALT + 1.2, 0), C.tijoloEscuro, M.Brick, "Platibanda")
		P.bloco(pai, v3(30.6, 0.35, 1.5), g * cf(0, ALT + 2.1, s * (Z + 0.4)), C.guia, M.Concrete, "Tampa")
		P.bloco(pai, v3(1.5, 0.35, 26.4), g * cf(s * (X + 0.4), ALT + 2.1, 0), C.guia, M.Concrete, "Tampa")
	end
	Predios.toldo(pai, g * cf(0, 9.4, -Z - 0.4), 27, 3.4, C.verde)
	-- letreiro no alto, com um hambúrguer
	for _, x in { -8.5, 8.5 } do
		P.bloco(pai, v3(0.5, 4.4, 0.5), g * cf(x, ALT + 3.4, -Z + 0.4), C.preto, M.Metal, "Suporte")
	end
	letreiro(pai, g * cf(0, ALT + 4.6, -Z), 20, 3.4, "MY FAST FOOD", "game.name")
	for x = -10, 10, 2.5 do
		P.noturna(P.bola(pai, 0.55, g * cf(x, ALT + 6.9, -Z - 0.2), C.quente, M.Neon, "Lampada"))
	end
	Predios.hamburguer(pai, g * cf(0, ALT + 7.1, -Z + 0.2), 0.62)

	-- dentro: uma mesa de 4 cadeiras, balcão e as máquinas do começo
	Predios.mesa(pai, g * cf(-7.5, PISO_Y, -5))
	P.bloco(pai, v3(1.6, 3.2, 14), g * cf(3, PISO_Y + 1.6, -3.5), C.madeiraEscura, M.WoodPlanks, "Balcao", true)
	P.bloco(pai, v3(2.2, 0.3, 14.4), g * cf(3, PISO_Y + 3.35, -3.5), C.madeiraClara, M.Wood, "Balcao")
	P.bloco(pai, v3(1.2, 1, 1.4), g * cf(3, PISO_Y + 4, -8), C.preto, M.Metal, "Caixa")
	for i, z in { -9.5, -4.5, 0.5, 5.5 } do
		P.bloco(pai, v3(3, 3.3, 4.2), g * cf(11.8, PISO_Y + 1.65, z), C.inox, M.Metal, "Aparelho", true)
		P.bloco(pai, v3(3.2, 0.3, 4.4), g * cf(11.7, PISO_Y + 3.4, z), C.inoxEscuro, M.Metal, "Aparelho")
		if i == 2 then
			P.bloco(pai, v3(2.6, 2.6, 3.6), g * cf(12, PISO_Y + 4.9, z), C.inoxEscuro, M.Metal, "Forno")
			P.bloco(pai, v3(0.1, 1.4, 2.6), g * cf(10.65, PISO_Y + 4.9, z), rgb(255, 140, 50), M.Neon, "VidroDoForno")
		elseif i == 3 then
			P.empe(pai, 1.6, 1.8, g * cf(11.8, PISO_Y + 4.5, z), C.inox, M.Metal, "Moedor")
		elseif i == 4 then
			P.bloco(pai, v3(2, 0.4, 3), g * cf(11.8, PISO_Y + 3.6, z), rgb(210, 150, 50), M.SmoothPlastic, "Fritadeira")
		end
	end
	for _, p in { { -7.5, -5 }, { 7, -3 }, { -5, 6 } } do
		P.bloco(pai, v3(0.12, 2.6, 0.12), g * cf(p[1], ALT - 1.3, p[2]), C.preto, M.Metal, "Fio")
		P.empe(pai, 1.8, 0.5, g * cf(p[1], ALT - 2.6, p[2]), C.verdeEscuro, M.Metal, "Luminaria")
		local bola = P.bola(pai, 0.9, g * cf(p[1], ALT - 3, p[2]), C.quente, M.Neon, "Lampada")
		P.luz(bola, 20, 1)
	end
end

-- jogo de mesa com 4 cadeiras
function Predios.mesa(pai, g)
	P.empe(pai, 2.4, 0.3, g * cf(0, 0.15, 0), C.preto, M.Metal, "Mesa")
	P.empe(pai, 0.6, 2.6, g * cf(0, 1.4, 0), C.preto, M.Metal, "Mesa")
	P.bloco(pai, v3(4, 0.35, 4), g * cf(0, 2.8, 0), C.madeiraClara, M.Wood, "Mesa", true)
	P.bloco(pai, v3(1.2, 0.06, 1.2), g * cf(0, 3, 0), C.telha, M.Fabric, "Guardanapo")
	for i = 0, 3 do
		local c = g * CFrame.Angles(0, rad(90 * i), 0) * cf(0, 0, 3.4)
		P.bloco(pai, v3(1.9, 0.35, 1.8), c * cf(0, 1.7, 0), C.verde, M.Fabric, "Cadeira")
		P.bloco(pai, v3(1.9, 2, 0.3), c * cf(0, 2.9, 0.8), C.madeira, M.Wood, "Cadeira")
		for _, sx in { -0.75, 0.75 } do
			for _, sz in { -0.7, 0.7 } do
				P.bloco(pai, v3(0.22, 1.6, 0.22), c * cf(sx, 0.8, sz), C.madeiraEscura, M.Wood, "Cadeira")
			end
		end
	end
end

-- hambúrguer grande de enfeite, com a base em y 0
function Predios.hamburguer(pai, g, k)
	local function disco(d, h, y, cor, mat)
		P.empe(pai, d * k, h * k, g * cf(0, y * k, 0), cor, mat, "Hamburguer")
	end
	local function folha(lado, y, giro, h, cor, mat)
		P.bloco(pai, v3(lado * k, h * k, lado * k), g * cf(0, y * k, 0) * CFrame.Angles(0, rad(giro), 0), cor, mat, "Hamburguer")
	end
	disco(5.5, 0.4, 0.2, rgb(194, 118, 46))
	disco(6, 0.9, 0.8, C.pao)
	for i = 0, 2 do -- alface: três folhas giradas, para a borda ficar recortada
		folha(4.85, 1.36 + i * 0.09, i * 30, 0.2, if i == 1 then rgb(134, 196, 78) else rgb(98, 164, 54), M.Fabric)
	end
	disco(5.9, 0.28, 1.76, rgb(214, 66, 50))
	disco(6.35, 0.55, 2.25, rgb(112, 60, 32), M.Slate)
	disco(6, 0.8, 2.25, rgb(92, 48, 26), M.Slate)
	folha(4.8, 2.72, 18, 0.18, rgb(255, 196, 56))
	disco(6, 0.16, 2.86, rgb(150, 84, 30))
	P.cupula(pai, 6.2 * k, 2.3 * k, g * cf(0, 2.92 * k, 0), rgb(208, 126, 48), nil, "Hamburguer")
	for i = 0, 8 do -- gergelim, em cima da cúpula
		local raio = if i < 3 then 0.9 else 2
		local a = i * 2 * math.pi / (if i < 3 then 3 else 6) + (if i < 3 then 0.4 else 0)
		local y = 2.92 + 2.3 * math.sqrt(1 - (raio / 3.1) ^ 2)
		P.bola(pai, 0.3 * k, g * cf(math.cos(a) * raio * k, y * k, math.sin(a) * raio * k), C.creme, nil, "Gergelim")
	end
end

------------------------------------------------------------------ frigorífico (44 x 14, frente em z 0)

function Predios.frigorifico(pai, g)
	local m = P.modelo(pai, "MeatPlant")
	local PAREDE, FRISO, AZUL = rgb(214, 222, 229), rgb(186, 196, 207), C.azul
	local ESCURO = rgb(34, 62, 96)
	local W, H, D, VAO, VAOH = 44, 14, 26, 10, 9
	local function b(x1, x2, y1, y2, z1, z2, cor, mat, solido)
		return P.bloco(m, v3(x2 - x1, y2 - y1, z2 - z1), g * cf((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), cor, mat or M.Metal, nil, solido)
	end
	-- base de tijolo e chapas claras em cima, para combinar com a praça
	local PORTOES = { -11, 11 }
	for _, t in { { -22, -16 }, { -6, 6 }, { 16, 22 } } do
		b(t[1], t[2], 0, 4, 0, 0.8, C.tijolo, M.Brick, true)
		b(t[1], t[2], 4, H, 0.1, 0.7, PAREDE, M.Metal, true)
		b(t[1] - 0.05, t[2] + 0.05, 4, 4.4, -0.15, 0.7, C.guia, M.Concrete)
	end
	for _, x in PORTOES do
		b(x - 5, x + 5, VAOH, H, 0.1, 0.7, PAREDE, M.Metal, true)
		b(x - 5.6, x - 5, 0, VAOH + 0.5, -0.2, 0.9, ESCURO)
		b(x + 5, x + 5.6, 0, VAOH + 0.5, -0.2, 0.9, ESCURO)
		b(x - 5.6, x + 5.6, VAOH, VAOH + 0.6, -0.2, 0.9, ESCURO)
		b(x - 6, x + 6, VAOH + 0.7, VAOH + 1.2, -2.2, 0.2, AZUL)
		-- porta de enrolar: um modelo só com as ripas, para o jogo abrir
		local portao = P.modelo(m, "Gate")
		for i = 0, 9 do
			P.bloco(portao, v3(VAO, 0.84, 0.14), g * cf(x, 0.45 + i * 0.9, 0.5), if i % 2 == 0 then AZUL else rgb(56, 104, 152), M.Metal, "Ripa", true)
		end
		for _, s in { -1, 1 } do
			P.empe(m, 0.8, 2, g * cf(x + s * 6.4, 1, -2), rgb(240, 190, 50), M.Metal, "Pilarete", true)
			P.empe(m, 0.85, 0.4, g * cf(x + s * 6.4, 1.3, -2), C.preto, M.Metal, "Pilarete")
		end
		Predios.arandela(m, g * cf(x, VAOH + 2.4, 0), true)
	end
	-- casca
	b(-22, -21.4, 0, H, 0.7, D, PAREDE, M.Metal, true)
	b(21.4, 22, 0, H, 0.7, D, PAREDE, M.Metal, true)
	b(-22, 22, 0, H, D - 0.6, D, PAREDE, M.Metal, true)
	for _, s in { -1, 1 } do
		b(math.min(s * 22, s * 22.3), math.max(s * 22, s * 22.3), 0, 4, 0.1, D, C.tijolo, M.Brick)
		for z = 4, D - 2, 4 do
			b(math.min(s * 22, s * 22.2), math.max(s * 22, s * 22.2), 4, H - 2, z - 0.12, z + 0.12, FRISO)
		end
	end
	b(-22.4, 22.4, H - 1.6, H - 0.4, -0.15, D + 0.2, AZUL)
	b(-22.7, 22.7, H - 0.4, H + 0.3, -0.4, D + 0.4, ESCURO)
	-- porta de gente e letreiro
	b(-1.6, 1.6, 0, 6.2, -0.15, 0.4, ESCURO)
	b(-1, 1, 3.6, 5.6, -0.25, 0.4, C.vidroAceso, M.Neon)
	letreiro(m, g * cf(0, H + 2.2, 0.6), 18, 2.8, "MEAT PLANT", "lot.meat_plant", ESCURO)
	for _, x in { -7, 7 } do
		b(x - 0.2, x + 0.2, H, H + 1, 0.4, 0.8, C.preto)
	end
	-- máquinas de frio no telhado
	for _, x in { -13, 0, 13 } do
		b(x - 2.2, x + 2.2, H + 0.3, H + 2.2, 13, 17, C.inox)
		P.empe(m, 2.6, 0.3, g * cf(x, H + 2.3, 15), C.preto, M.Metal, "Ventilador")
	end
	-- paletes com caixas
	for _, s in { -1, 1 } do
		b(s * 19.5 - 1.6, s * 19.5 + 1.6, 0, 0.35, -4, -0.8, C.madeira, M.WoodPlanks)
		for _, c in { { -0.8, 0.95, -3.1 }, { 0.8, 0.95, -2.9 }, { -0.7, 0.95, -1.6 }, { 0, 2.15, -2.6 } } do
			P.bloco(m, v3(1.4, 1.2, 1.4), g * cf(s * 19.5 + c[1], c[2], c[3]), rgb(192, 148, 96), M.WoodPlanks, "Caixa")
		end
	end
	-- estrado onde o jogo põe as caixas de carne prontas (Tarefas.DOCA)
	b(-0.1, 3.7, 0, 0.35, -4, -1, C.madeira, M.WoodPlanks)
	return m
end

------------------------------------------------------------------ caminhão de entrega (cabine em -Z, chão em y 0)

function Predios.caminhao(pai, g, cor)
	local m = P.modelo(pai, "DeliveryTruck")
	local function b(tam, pos, tom, mat, solido)
		return P.bloco(m, tam, g * cf(pos), tom, mat, nil, solido)
	end
	local ALU, BRANCO = rgb(176, 182, 190), C.branco
	-- a malha da cabine veio torta; aqui ela é endireitada
	P.malha(m, "Cabine", "110326256204614", "138159029754264", v3(3.7286, 3.0522, 2.3661), 2, g * cf(0, 4.09, -6.7) * CFrame.Angles(0, rad(9.773), 0))
	b(v3(7.2, 6, 14.2), v3(0, 6, 2.9), BRANCO, nil, true)
	b(v3(7.5, 0.35, 14.4), v3(0, 9.05, 2.9), ALU, M.Metal)
	b(v3(7.5, 0.6, 14.4), v3(0, 2.9, 2.9), ALU, M.Metal)
	for _, s in { -1, 1 } do
		b(v3(0.1, 1.2, 14), v3(s * 3.62, 4.1, 2.9), cor, nil)
		local lona = b(v3(0.1, 2.6, 10.5), v3(s * 3.63, 6.6, 2.9), BRANCO, nil)
		P.escrever(lona, if s < 0 then "Left" else "Right", "MY FAST FOOD", C.telha, "game.name")
		b(v3(0.45, 0.7, 15), v3(s * 1.4, 1.9, 2.3), C.preto, M.Metal)
		b(v3(0.6, 0.6, 0.1), v3(s * 2.9, 2.2, 10.05), rgb(214, 50, 40), M.Neon)
		for _, z in { -6.6, 5, 7.8 } do
			for k, t in { { 2.8, 1, C.preto, M.Rubber }, { 1.5, 1.06, ALU, M.Metal }, { 0.5, 1.14, C.preto, M.Metal } } do
				local roda = P.bloco(m, v3(t[2], t[1], t[1]), g * cf(s * 2.95, 1.4, z), t[3], t[4], if k == 1 then "Pneu" else "Roda")
				roda.Shape = Enum.PartType.Cylinder
			end
		end
	end
	b(v3(0.1, 5.6, 0.1), v3(0, 6, 10.05), C.preto, M.Metal)
	return m
end

return Predios
