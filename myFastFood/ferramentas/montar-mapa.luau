-- Monta o mapa do My Fast Food e grava o arquivo do Studio, sem precisar do Studio aberto.
--   lune run ferramentas/montar-mapa.luau [saida.rbxlx] [camera]
-- Sem argumentos grava MyFastFood.rbxlx. ATENÇÃO: refaz o arquivo inteiro; o que foi mudado à mão
-- dentro do Studio se perde.
-- Lê (nunca grava) ../vilaFeliz/Vila Feliz.rbxl para copiar árvores, flores, carro e bicicleta.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local P = require("./mapa/pecas")
local Predios = require("./mapa/predios")
local Campo = require("./mapa/campo")
local Terreno = require("./mapa/terreno")
local Arquivo = require("./mapa/arquivo")
local Moldes = require("./mapa/moldes")
local Itens = require("./mapa/itens")

local Vector3, CFrame, Enum, Instance = roblox.Vector3, roblox.CFrame, roblox.Enum, roblox.Instance
local v3, cf, rad, M, C, rgb = Vector3.new, CFrame.new, math.rad, Enum.Material, P.COR, P.rgb

-- a pasta do projeto, a partir de onde este arquivo está
local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."

-- roda um módulo do jogo aqui fora: as medidas do mapa são as mesmas que o jogo usa
local modulo
local PASTA = {} -- faz o papel de script.Parent: um módulo pode pedir o outro
function PASTA:WaitForChild(nome)
	return nome
end
local function carregar(nome)
	local fonte = fs.readFile(`{RAIZ}/src/ReplicatedStorage/Compartilhado/{nome}.luau`)
	return luau.load(fonte, { debugName = nome, environment = {
		Vector3 = Vector3, CFrame = CFrame, warn = warn, script = { Parent = PASTA }, require = function(outro)
			return modulo(outro)
		end,
	} })()
end
local prontos = {}
function modulo(nome)
	if not prontos[nome] then
		prontos[nome] = carregar(nome)
	end
	return prontos[nome]
end
local Mapa, Numeros, Textos, Catalogo = modulo("Mapa"), modulo("Numeros"), modulo("Textos"), modulo("Catalogo")
assert(Mapa.qualLote((Mapa.lote(3) * cf(10, 0, -20)).Position) == 3, "Mapa.qualLote errado")

local jogo = Instance.new("DataModel")
local W = jogo:GetService("Workspace")
local mundo = P.pasta(W, "Map")
local vila = Arquivo.abrir(`{RAIZ}/../vilaFeliz/Vila Feliz.rbxl`)
local KIT = vila:GetService("ServerStorage"):FindFirstChild("KitCidade")
Campo.usarArvores(roblox.deserializeModel(fs.readFile(`{RAIZ}/arte/arvores.rbxm`)))
local VEICULOS = vila:GetService("ReplicatedStorage"):FindFirstChild("ModelosVeiculos")
local sorte = P.sorteio(2027)

local function texto(codigo, valores)
	return Textos.t(codigo, "en", valores)
end
local function kit(nome, pai, g, k)
	return P.copiar(KIT:FindFirstChild(nome), pai, g, k)
end
-- lugar no chão a `r` do centro, no ângulo dado, olhando (-Z) para o centro
local function emVolta(graus, r)
	local a = rad(graus)
	local fora = v3(math.cos(a), 0, math.sin(a))
	return CFrame.fromMatrix(fora * r, Vector3.yAxis:Cross(fora), Vector3.yAxis, fora)
end
local PASSO = 360 / Mapa.LOTES
local LADO, FRENTE, PRACA, RUA = Mapa.LOTE, Mapa.FRENTE, Mapa.PRACA, Mapa.RUA
local METADE = LADO / 2

------------------------------------------------------------------ praça

local praca = P.pasta(mundo, "Plaza")
P.empe(praca, PRACA * 2 + 1, 0.5, cf(0, 0.2, 0), rgb(150, 140, 126), M.Cobblestone, "PlazaFloor", true)
P.empe(praca, 72, 0.5, cf(0, 0.26, 0), rgb(112, 84, 70), M.Brick, "PlazaRing", true)
P.empe(praca, 69, 0.5, cf(0, 0.32, 0), rgb(178, 168, 150), M.Cobblestone, "PlazaRing", true)
P.empe(praca, 41, 0.5, cf(0, 0.38, 0), rgb(112, 84, 70), M.Brick, "PlazaRing", true)
-- faixas de tijolo em direção a cada estrada
for i = 0, Mapa.LOTES - 1 do
	local g = emVolta(i * PASSO, 35)
	for _, x in { -5.5, 5.5 } do
		P.bloco(praca, v3(1.2, 0.5, 29), g * cf(x, 0.36, 0), rgb(112, 84, 70), M.Brick, "PlazaPath", true)
	end
end
-- guia de pedra em volta, aberta nas estradas
for i = 0, 89 do
	local a = i * 4
	local perto = math.abs((a + PASSO / 2) % PASSO - PASSO / 2)
	local naEntrada = math.abs((a - PASSO / 2 + 90) % 180 - 90) < 12
	if perto > 18 and not naEntrada then
		P.bloco(praca, v3(3.7, 1, 1.1), emVolta(a, PRACA + 0.3) * cf(0, 0.4, 0), C.guia, M.Concrete, "Curb", true)
	end
end

-- o meio: degraus redondos, pódio, dois murais e o letreiro, de frente para quem nasce (+Z)
local hall = P.modelo(praca, "Ranking")
P.empe(hall, 38, 0.7, cf(0, 0.75, 0), C.guia, M.Concrete, "Step", true)
P.empe(hall, 35, 0.7, cf(0, 1.3, 0), rgb(128, 70, 56), M.Brick, "Step", true)
P.empe(hall, 33, 0.72, cf(0, 1.34, 0), rgb(190, 178, 158), M.Cobblestone, "Step", true)
local R = cf(0, 1.7, -1.5) * CFrame.Angles(0, math.pi, 0)
P.bloco(hall, v3(19.6, 0.5, 7), R * cf(0, 0.25, 0), C.latao, M.Metal, "PodiumBase", true)
for lugar, d in { { 5.4, 0, C.telha }, { 4, 6.2, C.verde }, { 2.8, -6.2, C.verde } } do
	local topo, x = d[1], d[2]
	local corpo = P.bloco(hall, v3(6, topo, 6), R * cf(x, topo / 2 + 0.3, 0), d[3], M.SmoothPlastic, "Podium" .. lugar, true)
	P.escrever(corpo, "Front", tostring(lugar), C.creme)
	P.bloco(hall, v3(6.3, 0.35, 6.3), R * cf(x, topo + 0.4, 0), C.madeiraClara, M.Wood, "PodiumTop", true)
	P.bloco(hall, v3(6.1, 0.25, 0.2), R * cf(x, topo - 0.2, -3.05), C.latao, M.Metal, "PodiumTrim")
end
local function mural(g, codigo, tipo)
	P.bloco(hall, v3(12.6, 2, 3), g * cf(0, 1, 0), C.tijolo, M.Brick, "BoardBase", true)
	P.bloco(hall, v3(13, 0.4, 3.4), g * cf(0, 2.1, 0), C.guia, M.Concrete, "BoardBase")
	P.bloco(hall, v3(12.6, 14, 1), g * cf(0, 9.2, 0), C.madeiraEscura, M.Wood, "BoardFrame", true)
	for _, s in { -1, 1 } do
		P.bloco(hall, v3(0.8, 14.6, 1.7), g * cf(s * 6.1, 9.2, 0), C.madeira, M.Wood, "BoardFrame")
		P.bloco(hall, v3(13, 0.8, 1.7), g * cf(0, 9.2 + s * 7, 0), C.madeira, M.Wood, "BoardFrame")
	end
	P.bloco(hall, v3(14.4, 0.5, 3), g * cf(0, 17, 0), C.telha, M.Slate, "BoardRoof")
	for lado, face in { [0] = "Front", [1] = "Front" } do
		local h = g * CFrame.Angles(0, lado * math.pi, 0)
		local titulo = P.bloco(hall, v3(11.2, 2, 0.3), h * cf(0, 14.9, -0.6), C.verdeEscuro, M.Wood, "BoardTitle")
		P.escrever(titulo, face, texto(codigo), C.creme, codigo)
		local tela = P.bloco(hall, v3(11.2, 10.8, 0.3), h * cf(0, 8.3, -0.6), C.creme, M.SmoothPlastic, "RankingBoard")
		tela:SetAttribute("Tipo", tipo)
	end
end
mural(R * cf(12.4, 0, 1.5) * CFrame.Angles(0, rad(24), 0), "plaza.all_time", "vida")
mural(R * cf(-12.4, 0, 1.5) * CFrame.Angles(0, rad(-24), 0), "plaza.week", "semana")
for _, x in { -9.6, 9.6 } do
	P.empe(hall, 1.3, 19, R * cf(x, 9.5, 5), C.madeiraEscura, M.Wood, "SignPost", true)
end
for _, g in { R * cf(0, 19.8, 4.6), R * cf(0, 19.8, 5.4) * CFrame.Angles(0, math.pi, 0) } do
	Predios.letreiro(hall, g, 25, 3.2, texto("plaza.hall"), "plaza.hall")
end
for x = -12, 12, 3 do
	P.noturna(P.bola(hall, 0.7, R * cf(x, 22.2, 5), C.laranja, M.Neon, "Bulb"))
end
Predios.hamburguer(hall, R * cf(0, 22, 5), 1.5)

-- bancos, canteiros floridos e lampiões nos seis cantos entre as estradas
for i = 0, Mapa.LOTES - 1 do
	local a = (i + 0.5) * PASSO
	local canto = P.modelo(praca, "Garden")
	local g = emVolta(a, 45.5)
	local entrada = i % 3 == 0 -- em frente à loja e à central fica livre
	if not entrada then
		P.bloco(canto, v3(11, 1.5, 3.4), g * cf(0, 1, 0), C.tijolo, M.Brick, "Planter", true)
		P.bloco(canto, v3(11.6, 0.35, 4), g * cf(0, 1.85, 0), C.guia, M.Concrete, "Planter")
		P.bloco(canto, v3(10.4, 0.3, 2.8), g * cf(0, 1.95, 0), rgb(92, 64, 44), M.Ground, "Planter")
		for j, x in { -3.8, 0, 3.8 } do
			kit(if (i + j) % 2 == 0 then "arbustoflor_1" else "arbustoflor_2", canto, g * cf(x, 1.9, 0), 0.72)
		end
	end
	for _, s in { -1, 1 } do
		Campo.banco(canto, emVolta(a + s * (if entrada then 13.5 else 11.5), 44.5) * cf(0, 0.45, 0))
		Campo.lampiao(praca, emVolta(a + s * 17, 46.5) * cf(0, 0.4, 0), i % 2 == 0)
	end
	kit("lixeira_1", canto, emVolta(a + 6.6, 46) * cf(0, 0.45, 0), 0.85)
end

-- loja de veículos e central de entregas, uma em frente à outra
local function sobradoDaPraca(graus, codigo, cor, tijolo)
	local g = emVolta(graus, 63)
	P.bloco(praca, v3(31, 0.5, 30), g * cf(0, 0.17, 1), C.calcada, M.Pavement, "Sidewalk", true)
	Predios.sobrado(P.modelo(praca, codigo:gsub("plaza%.", "")), g * cf(0, 0.4, 0), {
		larg = 28, prof = 15, andares = 2, tijolo = tijolo, toldo = cor, texto = texto(codigo), codigo = codigo, sorteio = sorte, porta = 0,
	})
	return g
end
local loja = sobradoDaPraca(PASSO / 2, "plaza.vehicles", C.laranja, C.tijolo)
local central = sobradoDaPraca(PASSO / 2 + 180, "plaza.delivery", C.verde, rgb(118, 64, 50))

-- só a pintura rosa muda de cor
local function pintar(m, cor)
	for _, p in P.partes(m) do
		if p.Name == "Carroceria" or p.Name == "Quadro" or p.Name:find("Paralama") then
			p.Color = cor
		end
	end
end
local carro = P.copiar(VEICULOS:FindFirstChild("carro"), praca, loja * cf(-9.4, 0.5, -5.2) * CFrame.Angles(0, rad(74), 0), 0.8)
pintar(carro, C.verde)
local bici = P.copiar(VEICULOS:FindFirstChild("bicicleta"), praca, loja * cf(9.6, 0.5, -4.6) * CFrame.Angles(0, rad(60), 0), 1)
pintar(bici, C.telha)
P.copiar(VEICULOS:FindFirstChild("bicicleta"), praca, central * cf(9.4, 0.5, -4.6) * CFrame.Angles(0, rad(-60), 0), 1)

-- jardins nos outros quatro cantos
for i = 0, Mapa.LOTES - 1 do
	local a = (i + 0.5) * PASSO
	if i % 3 ~= 0 then
		local jardim = P.modelo(praca, "Grove")
		for _, q in { { -10, 62, 1.05 }, { 10, 63, 0.95 }, { 0, 73, 1.25 } } do
			Campo.arvore(jardim, emVolta(a, q[2]) * cf(q[1], 0, 0), q[3], nil, true)
		end
		for j = -2, 2 do
			local g = emVolta(a, 55) * cf(j * 4.4, 0.05, sorte(-1, 1))
			kit(({ "flores_1", "arbusto_1", "flores_2", "arbusto_2", "flores_1" })[j + 3], jardim, g, sorte(0.7, 0.95))
		end
	end
end

------------------------------------------------------------------ estradas (no eixo do lote)

local PATIO, CALCADA = Mapa.ESTACIONAMENTO, Mapa.CALCADA
local TINTA = rgb(214, 208, 192)

local function estrada(n)
	local g = Mapa.lote(n)
	local pasta = P.pasta(mundo, "Road" .. n)
	local z1, z2 = PRACA - 4 - FRENTE - METADE, -METADE - PATIO.Z -- da praça até o estacionamento
	local comp, meio = z2 - z1, (z1 + z2) / 2
	P.bloco(pasta, v3(RUA, 0.4, comp), g * cf(0, 0.12, meio), C.asfalto, M.Asphalt, "Asphalt", true)
	for z = z1 + 14, z2 - 5, 11 do
		P.bloco(pasta, v3(0.5, 0.05, 5), g * cf(0, 0.34, z), rgb(232, 200, 110), M.SmoothPlastic, "Line")
	end
	for _, s in { -1, 1 } do
		P.bloco(pasta, v3(0.3, 0.05, comp - 8), g * cf(s * (RUA / 2 - 0.8), 0.34, meio + 4), TINTA, M.SmoothPlastic, "Line")
		-- calçada
		local c, m = comp - 4, meio + 2
		P.bloco(pasta, v3(0.7, 0.7, c), g * cf(s * (RUA / 2 + 0.3), 0.25, m), C.guia, M.Concrete, "Curb", true)
		P.bloco(pasta, v3(5, 0.6, c), g * cf(s * (RUA / 2 + 3.1), 0.25, m), C.calcada, M.Pavement, "Sidewalk", true)
		for k = 0, 2 do
			local z = z1 + 18 + k * 30 + (if s > 0 then 0 else 15)
			if z < z2 - 6 then
				Campo.lampiao(pasta, g * cf(s * (RUA / 2 + 7), 0, z), k % 2 == 0)
			end
		end
		for k = 0, 1 do
			local z = z1 + 44 + k * 20 + sorte(-2, 2)
			local x = s * (RUA / 2 + 15 + sorte(-1.5, 2) + (if s < 0 and k == 1 then 13 else 0)) -- longe da placa
			Campo.arvore(pasta, g * cf(x, 0, z), sorte(0.95, 1.2), nil, true)
			kit(if k == 0 then "arbusto_1" else "arbustoflor_2", pasta, g * cf(x - s * 4, 0, z + 8), 0.9)
		end
	end
end

------------------------------------------------------------------ estacionamento na frente de cada lote

local function estacionamento(n)
	local g = Mapa.lote(n)
	local pasta = P.pasta(mundo, "Parking" .. n)
	local larg = PATIO.X
	local fundo, frente = -METADE - PATIO.Z, -METADE - CALCADA -- do lado da estrada; do lado do lote
	local function risco(x1, x2, za, zb, cor)
		P.bloco(pasta, v3(math.max(0.35, x2 - x1), 0.05, math.max(0.35, zb - za)), g * cf((x1 + x2) / 2, 0.34, (za + zb) / 2), cor or TINTA, M.SmoothPlastic, "Line")
	end
	local mais = Mapa.PATIO_DELIVERY
	P.bloco(pasta, v3(larg + mais, 0.4, frente - fundo), g * cf(mais / 2, 0.12, (fundo + frente) / 2), rgb(72, 72, 78), M.Asphalt, "Asphalt", true)
	P.bloco(pasta, v3(larg + mais, 0.6, CALCADA), g * cf(mais / 2, 0.25, -METADE - CALCADA / 2), C.calcada, M.Pavement, "Sidewalk", true)
	for s, ate in { [-1] = larg / 2, [1] = larg / 2 + mais } do
		P.bloco(pasta, v3(0.7, 0.7, PATIO.Z), g * cf(s * (ate + 0.35), 0.25, -METADE - PATIO.Z / 2), C.guia, M.Concrete, "Curb", true)
		local c = ate - RUA / 2
		P.bloco(pasta, v3(c, 0.7, 0.7), g * cf(s * (RUA / 2 + c / 2), 0.25, fundo - 0.1), C.guia, M.Concrete, "Curb", true)
		for _, z in { fundo + 3, frente - 2 } do
			Campo.lampiao(pasta, g * cf(s * (ate + 3), 0, z), z > fundo + 4)
		end
	end
	-- vagas de carro, com batente e risco dos dois lados
	local LV, PV = 11, 16
	for _, v in Mapa.VAGAS do
		for _, s in { -1, 1 } do
			risco(v.X + s * LV / 2, v.X + s * LV / 2, v.Z - PV / 2, v.Z + PV / 2)
		end
		P.bloco(pasta, v3(5.5, 0.5, 0.7), g * cf(v.X, 0.55, frente - 1.6), C.creme, M.Concrete, "WheelStop", true)
	end
	-- vagas do delivery, em amarelo: bicicleta, van e dois caminhões (lugares em RegrasEntregas.VEICULOS)
	for _, x in { 27.45, 30.35, 36.4, 43.6, 50.8 } do
		risco(x, x, -85, frente - 0.6, rgb(232, 200, 110))
	end
	-- faixa de pedestre até a entrada
	for z = frente - 22, frente - 2, 3 do
		risco(-3.4, 3.4, z, z + 1.4)
	end
	-- lugar das bicicletas
	for k = 0, 3 do
		local q = g * cf(-40.6, 0, frente - 3 - k * 3.2)
		for _, s in { -1, 1 } do
			P.empe(pasta, 0.25, 2.6, q * cf(s * 1.3, 1.5, 0), C.preto, M.Metal, "BikeRack")
		end
		P.bloco(pasta, v3(2.85, 0.25, 0.25), q * cf(0, 2.8, 0), C.preto, M.Metal, "BikeRack")
	end
	-- postes na entrada: a pessoa passa entre eles, o carro não
	for _, x in { -10, -6, -2, 2, 6, 10 } do
		P.empe(pasta, 0.9, 3, g * cf(x, 1.9, frente + 0.9), C.verdeEscuro, M.Metal, "Bollard", true)
		P.empe(pasta, 1, 0.35, g * cf(x, 2.9, frente + 0.9), C.laranja, M.Neon, "Bollard")
	end
	for _, x in { -39, -31, -15, 17, 25, 33, 40 } do
		kit(if x % 2 == 0 then "arbustoflor_2" else "arbustoflor_1", pasta, g * cf(x, 0.5, -METADE - 2.6), 0.62)
	end
	-- barreira invisível só para veículos: atravessa o setor inteiro, de cerca a cerca
	local meia = (FRENTE - CALCADA) * math.tan(rad(PASSO / 2))
	local barreira = P.bloco(pasta, v3(meia * 2, 40, 1), g * cf(0, 18, frente + 0.5), C.pedra, M.SmoothPlastic, "VehicleWall")
	barreira.Transparency, barreira.CastShadow = 1, false
	barreira:AddTag("VehicleWall")
	-- placa na chegada
	local s = g * cf(-21, 0, fundo - 3)
	for _, x in { -4, 4 } do
		P.bloco(pasta, v3(0.5, 6, 0.5), s * cf(x, 3, 0), C.madeiraEscura, M.Wood, "SignPost")
	end
	Predios.letreiro(pasta, s * cf(0, 4.9, -0.1), 10, 2.4, texto("lot.parking"), "lot.parking", C.azul)
end

------------------------------------------------------------------ cercas altas entre os lotes

local cercas = P.pasta(mundo, "Fences")
-- a cerca tem uns 7 studs; a parede invisível em cima dela não deixa pular
local function muro(g, a, b)
	Campo.cerca(cercas, g, a, b, 2.2)
	local comp = (b - a).Magnitude
	P.colisor(cercas, v3(1, 40, comp), g * CFrame.lookAt(a, b) * cf(0, 18, -comp / 2)).Name = "FenceWall"
end
for i = 0, Mapa.LOTES - 1 do
	-- entre dois lotes, da praça até o pé das montanhas
	local g = emVolta((i + 0.5) * PASSO, 0)
	muro(g, v3(0, 0, Mapa.CERCA_INICIO), v3(0, 0, Mapa.CERCA_FIM))
	-- dos lados do lote, na linha da frente, até a cerca do vizinho
	local meia = FRENTE * math.tan(rad(PASSO / 2))
	for _, s in { -1, 1 } do
		muro(Mapa.lote(i + 1), v3(s * METADE, 0, -METADE), v3(s * meia, 0, -METADE))
	end
end
-- em volta de tudo, antes de o chão subir
for i = 0, 35 do
	local a, b = emVolta(i * 10 - 30, Mapa.CERCA_FIM).Position, emVolta(i * 10 - 20, Mapa.CERCA_FIM).Position
	muro(CFrame.identity, a, b)
end

------------------------------------------------------------------ lotes

local function lote(n)
	local g = Mapa.lote(n)
	local pasta = P.pasta(mundo, "Lot" .. n)
	pasta:SetAttribute("Lote", n)
	local h = LADO / 2
	-- cerca baixa, aberta na frente e no fundo (frigorífico)
	local k = 0.8
	Campo.cerca(pasta, g, v3(-h, 0, -h), v3(-10, 0, -h), k)
	Campo.cerca(pasta, g, v3(10, 0, -h), v3(h, 0, -h), k)
	Campo.cerca(pasta, g, v3(-h, 0, -h), v3(-h, 0, h), k)
	Campo.cerca(pasta, g, v3(h, 0, -h), v3(h, 0, h), k)
	Campo.cerca(pasta, g, v3(-h, 0, h), v3(-8, 0, h), k)
	Campo.cerca(pasta, g, v3(8, 0, h), v3(h, 0, h), k)
	-- portal de entrada: dois pilares de tijolo com lanterna
	for _, s in { -1, 1 } do
		local p = g * cf(s * 11, 0, -h)
		P.bloco(pasta, v3(2.4, 6, 2.4), p * cf(0, 3, 0), C.tijolo, M.Brick, "GatePillar", true)
		P.bloco(pasta, v3(3, 0.5, 3), p * cf(0, 6.2, 0), C.guia, M.Concrete, "GatePillar")
		local vidro = P.noturna(P.bloco(pasta, v3(1.1, 1.4, 1.1), p * cf(0, 7.2, 0), C.quente, M.Neon, "Bulb"))
		P.bloco(pasta, v3(1.7, 0.25, 1.7), p * cf(0, 8, 0), C.preto, M.Metal, "GatePillar")
		P.luz(vidro, 16, 1)
	end
	P.bloco(pasta, v3(RUA, 0.4, 3), g * cf(0, 0.13, -h + 1), C.calcada, M.Pavement, "Threshold", true)
	-- placa do lote
	local s = g * cf(Mapa.PLACA.X, 0, Mapa.PLACA.Z)
	for _, x in { -2.8, 2.8 } do
		P.bloco(pasta, v3(0.5, 6, 0.5), s * cf(x, 3, 0), C.madeiraEscura, M.Wood, "SignPost")
	end
	Predios.letreiro(pasta, s * cf(0, 4.9, -0.1), 7, 2.6, texto("lot.number", { n = n }), "lot.number", if n == 1 then C.verdeEscuro else C.marrom)
	for _, d in pasta:GetDescendants() do
		if d.Name == "lot.number" then
			d:SetAttribute("n", n)
		end
	end
	Predios.frigorifico(pasta, g * cf(0, 0, Mapa.FRIGORIFICO.Z - 12))
	return pasta, g
end

-- lote vazio: gramado limpo com a placa FREE LOT na entrada e estacas nos cantos do lote inteiro
local function vazio(lote, g)
	local pasta = P.modelo(lote, "FreeSign")
	local e = METADE - 3
	for _, sx in { -1, 1 } do
		for z = -e, e, e do
			P.bloco(pasta, v3(0.6, 3.4, 0.6), g * cf(sx * e, 1.7, z), C.madeira, M.Wood, "Stake")
			P.bloco(pasta, v3(0.65, 0.7, 0.65), g * cf(sx * e, 3.1, z), C.telha, M.Fabric, "Stake")
		end
	end
	local s = g * cf(0, 0, -METADE + 8)
	for _, x in { -5, 5 } do
		P.bloco(pasta, v3(0.8, 9, 0.8), s * cf(x, 4.5, 0.3), C.madeiraEscura, M.Wood, "SignPost", true)
	end
	local tabua = Predios.letreiro(pasta, s * cf(0, 7, -0.2), 12, 4, texto("lot.free"), "lot.free", C.verdeEscuro)
	local botao = Instance.new("ProximityPrompt")
	botao.Name = "Claim"
	botao.ActionText, botao.ObjectText = texto("lot.claim"), ""
	botao.HoldDuration, botao.MaxActivationDistance, botao.RequiresLineOfSight = 0.4, 16, false
	botao:SetAttribute("Texto", "lot.claim")
	botao.Parent = tabua
end

for n = 1, Mapa.LOTES do
	estrada(n)
	estacionamento(n)
	local pasta, g = lote(n)
	vazio(pasta, g)
end

------------------------------------------------------------------ terreno: gramado, caminhos de terra e montanhas

local lotes = {}
for n = 1, Mapa.LOTES do
	lotes[n] = Mapa.lote(n)
end
local CAMINHOS = { -- no fundo de todo lote, entre os campos do começo: {x1, x2, z1, z2}
	{ -4, 4, -28, 60 }, { -56, 56, 22, 26 }, { -56, 0, 38, 42 }, { 0, 57, 31, 35 },
}

local function noEixo(x, z)
	-- ângulo até a estrada mais perto, e o ponto no eixo daquele lote
	local a = math.deg(math.atan2(z, x)) % 360
	local n = math.floor(a / PASSO + 0.5) % Mapa.LOTES + 1
	local l = lotes[n]:PointToObjectSpace(v3(x, 0, z))
	return n, l.X, l.Z
end

local function relevo(x, z)
	local r = math.sqrt(x * x + z * z)
	if r < Mapa.MONTANHAS then
		return 0
	end
	local t = math.clamp((r - Mapa.MONTANHAS) / 140, 0, 1)
	local onda = math.noise(x / 95, z / 95, 1.7) * 0.75 + math.noise(x / 38, z / 38, 5.1) * 0.28
	return math.max(0, t ^ 1.3 * 104 * (0.72 + onda))
end

local function chao(x, z)
	local r = math.sqrt(x * x + z * z)
	local h = relevo(x, z)
	if h > 0 then
		local inclina = math.abs(relevo(x + 6, z) - h) + math.abs(relevo(x, z + 6) - h)
		if inclina > 15 + math.noise(x / 15, z / 15) * 4 then
			return h, "Slate"
		end
		if h > 118 then
			return h, "Rock"
		end
		return h, if math.noise(x / 40, z / 40, 9) > 0.12 then "LeafyGrass" else "Grass"
	end
	if r < PRACA + 1 then
		return 0, "Ground"
	end
	local grau = math.deg(math.atan2(z, x))
	if r < 80 and math.abs((grau - PASSO / 2 + 90) % 180 - 90) < 17 then
		return 0, "Ground" -- em volta da loja e da central
	end
	local _, lx, lz = noEixo(x, z)
	local borda = math.noise(x / 8, z / 8) * 2.4
	if lz < -LADO / 2 + 2 and math.abs(lx) < RUA / 2 + 5 then
		return 0, "Ground"
	end
	if lx > -PATIO.X / 2 - 2 and lx < PATIO.X / 2 + Mapa.PATIO_DELIVERY + 2 and lz > -METADE - PATIO.Z - 2 and lz < -METADE + 1 then
		return 0, "Ground"
	end
	-- passagem do lote para o frigorífico: sem capim alto, para ver o boi e as caixas de carne
	if math.abs(lx) < 28 and lz > LADO / 2 - 4 and lz < LADO / 2 + (if math.abs(lx) < 21 then 2.01 else 14) then
		return 0, if math.abs(lx) < 8 + borda then "Ground" else "LeafyGrass"
	end
	if math.abs(lx) < 21 and lz > LADO / 2 + 2 and lz < METADE + 36 then
		return 0, if lz < METADE + 11 then "Pavement" else "Ground"
	end
	if math.abs(lx) < LADO / 2 and math.abs(lz) < LADO / 2 then
		for _, c in CAMINHOS do
			if lx > c[1] + borda and lx < c[2] + borda and lz > c[3] + borda * 0.6 and lz < c[4] + borda * 0.6 then
				return 0, "Ground"
			end
		end
		return 0, "LeafyGrass" -- gramado aparado: não nasce capim alto onde se constrói
	end
	return 0, if math.noise(x / 34, z / 34, 7) > 0.32 then "LeafyGrass" else "Grass"
end

-- mata entre os lotes e pinheiros nas montanhas
local mata = P.pasta(mundo, "Forest")
local function livre(x, z, folga)
	local r = math.sqrt(x * x + z * z)
	if r < 92 then
		return false
	end
	if math.abs(r - Mapa.CERCA_FIM) < 5 then
		return false
	end
	local _, lx, lz = noEixo(x, z)
	-- longe das cercas: a do vizinho e a da linha da frente
	local ateCerca = r * math.sin(rad(PASSO / 2) - math.abs(math.atan2(lx, lz + FRENTE + METADE)))
	if r < Mapa.CERCA_FIM and (ateCerca < 5 or math.abs(lz + METADE) < 5) then
		return false
	end
	if lz < -METADE and lz > -METADE - 4 - folga and math.abs(lx) < LADO / 2 + 7 + folga then
		return false
	end
	if lz < -METADE then
		return math.abs(lx) > (if lz > -METADE - PATIO.Z - 8 then PATIO.X / 2 + 8 else 34) + folga
	end
	return math.abs(lx) > LADO / 2 + 7 + folga or lz > METADE + 44 + folga
end
local postas = {}
-- `folga`: distância extra até o lote (na árvore, a largura da copa)
local function espalhar(quantos, r1, r2, distancia, folga, faz)
	local tentativas = 0
	while quantos > 0 and tentativas < 6000 do
		tentativas += 1
		local a, r = sorte(0, 2 * math.pi), math.sqrt(sorte(r1 * r1, r2 * r2))
		local x, z = math.cos(a) * r, math.sin(a) * r
		if livre(x, z, folga) then
			local ok = true
			for _, p in postas do
				if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < distancia * distancia then
					ok = false
					break
				end
			end
			if ok then
				table.insert(postas, { x, z })
				quantos -= 1
				faz(cf(x, relevo(x, z) - 0.4, z) * CFrame.Angles(0, sorte(0, 6), 0))
			end
		end
	end
end
espalhar(66, 100, Mapa.MONTANHAS - 14, 13, 14, function(g)
	Campo.arvore(mata, g, sorte(0.95, 1.4), if sorte() < 0.4 then "pinheiro" else nil, true)
end)
espalhar(160, Mapa.MONTANHAS - 8, 470, 14, 14, function(g)
	Campo.arvore(mata, g, sorte(1.2, 2), if sorte() < 0.85 then "pinheiro" else nil)
end)
espalhar(34, 95, Mapa.MONTANHAS + 15, 7, 3, function(g)
	Campo.pedra(mata, g, sorte(2, 6))
end)
espalhar(40, 95, 290, 7, 3, function(g)
	kit(({ "flores_1", "flores_2", "arbusto_1", "arbustoflor_2" })[math.floor(sorte(1, 4.99))], mata, g * cf(0, 0.3, 0), sorte(0.8, 1.2))
end)
-- regra do dono: nenhuma árvore na área de construir, nem a ponta da copa
local folgaMenor = math.huge
for _, m in mundo:GetDescendants() do
	if m.Name == "Tree" then
		for _, p in P.partes(m) do
			for n, l in lotes do
				local q = l:ToObjectSpace(p.CFrame)
				local s = p.Size / 2
				local dx = math.abs(q.X) - math.abs(q.RightVector.X) * s.X - math.abs(q.UpVector.X) * s.Y - math.abs(q.LookVector.X) * s.Z
				local dz = math.abs(q.Z) - math.abs(q.RightVector.Z) * s.X - math.abs(q.UpVector.Z) * s.Y - math.abs(q.LookVector.Z) * s.Z
				folgaMenor = math.min(folgaMenor, math.max(dx, dz) - METADE)
				assert(math.max(dx, dz) > METADE, `árvore em cima do lote {n}: {p.Name} em {math.floor(q.X)}, {math.floor(q.Z)}`)
			end
		end
	end
end
print(`árvore mais perto de um lote: {math.floor(folgaMenor * 10) / 10} studs`)

------------------------------------------------------------------ novidades: cada uma põe as suas peças e os seus moldes

local RS = jogo:GetService("ReplicatedStorage")
local moldes, itens = P.pasta(RS, "Moldes"), P.pasta(RS, "Itens")
Moldes.montar(moldes, Catalogo, Numeros, texto)
Itens(itens)
do
	local ctx = {
		jogo = jogo, mundo = mundo, praca = praca, moldes = moldes, itens = itens, -- pastas onde pôr
		Mapa = Mapa, Numeros = Numeros, Catalogo = Catalogo, texto = texto, modulo = modulo, -- regras do jogo
		kit = kit, vila = vila, VEICULOS = VEICULOS, emVolta = emVolta, sorte = sorte, -- peças prontas do Vila Feliz
		guardar = Moldes.guardar, -- faz um molde do Catalogo: guardar(id, desenhar(modelo), largura, fundo)
		loja = loja, central = central, -- CFrame da frente da loja de veículos e da Central de Entregas
		conferir = {}, -- funções chamadas no fim, com o mapa pronto
	}
	for _, novo in { require("./mapa/novo/entregas"), require("./mapa/novo/veiculos"), require("./mapa/novo/ranking"), require("./mapa/novo/objetos"), require("./mapa/novo/eventos"), require("./mapa/novo/robos") } do
		(novo :: any)(ctx)
	end
	for _, item in Catalogo.ITENS do
		assert(moldes:FindFirstChild(item.id), "falta o desenho de " .. item.id)
	end
	for _, confere in ctx.conferir :: { any } do
		confere()
	end
end

------------------------------------------------------------------ entrada, luz e código

local nasce = Instance.new("SpawnLocation")
nasce.Name, nasce.Anchored, nasce.Neutral, nasce.Duration = "Spawn", true, true, 0
nasce.Size, nasce.CFrame, nasce.Transparency, nasce.CanCollide = v3(14, 0.4, 8), cf(0, 0.6, 31), 1, false
nasce.Parent = W

local ter = Instance.new("Terrain")
ter.Decoration = true
for nome, cor in { Grass = rgb(92, 146, 60), LeafyGrass = rgb(86, 134, 58), Ground = rgb(140, 106, 72), Slate = rgb(158, 144, 126), Rock = rgb(164, 150, 132), Pavement = rgb(150, 144, 134) } do
	ter:SetMaterialColor(M[nome], cor)
end
ter.Parent = W
W.GlobalWind = v3(7, 0, 3)
W.StreamingEnabled = true

local L = jogo:GetService("Lighting")
L.Technology = Enum.Technology.ShadowMap
L.TimeOfDay = if process.args[3] == "noite" then "19:10:00" else "16:20:00"
L.GeographicLatitude = 28
L.Brightness, L.ExposureCompensation = 2.8, 0.1
L.Ambient, L.OutdoorAmbient = rgb(96, 88, 84), rgb(132, 126, 124)
L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.GlobalShadows = 0.8, 0.6, true
local function efeito(classe, props)
	local e = Instance.new(classe)
	for k, v in props do
		e[k] = v
	end
	e.Parent = L
end
efeito("Atmosphere", { Density = 0.28, Offset = 0.1, Color = rgb(214, 208, 196), Decay = rgb(150, 128, 104), Glare = 0.2, Haze = 1.2 })
efeito("BloomEffect", { Intensity = 0.35, Size = 20, Threshold = 1.6 })
efeito("SunRaysEffect", { Intensity = 0.06, Spread = 0.7 })
efeito("ColorCorrectionEffect", { Saturation = 0.08, Contrast = 0.06, TintColor = rgb(255, 250, 240) })

-- os códigos de src/ entram no arquivo
local function codigo(pai, caminho, nome, classe, onde)
	local s = Instance.new(classe)
	s.Name = nome
	s.Source = fs.readFile(`{RAIZ}/src/{caminho}`)
	if classe == "Script" then
		s.RunContext = Enum.RunContext[onde]
	end
	s.Parent = pai
end
local comp, cliente = P.pasta(RS, "Compartilhado"), P.pasta(RS, "Cliente")
local servidor = P.pasta(jogo:GetService("ServerScriptService"), "Servidor")
-- todo arquivo destas pastas entra: Nome.luau, Nome.client.luau e Nome.server.luau
for pai, pasta in { [comp] = "ReplicatedStorage/Compartilhado", [cliente] = "ReplicatedStorage/Cliente", [servidor] = "ServerScriptService/Servidor" } do
	local arquivos = fs.readDir(`{RAIZ}/src/{pasta}`)
	table.sort(arquivos)
	for _, arquivo in arquivos do
		local nome, tipo = arquivo:match("^(%w+)%.?(%a*)%.luau$")
		assert(nome, "nome estranho: " .. arquivo)
		codigo(pai, `{pasta}/{arquivo}`, nome, if tipo == "" then "ModuleScript" else "Script", if tipo == "client" then "Client" else "Server")
	end
end

------------------------------------------------------------------ câmeras das fotos e gravação

local l1 = Mapa.lote(1)
local function olhar(de, para, g)
	g = g or CFrame.identity
	return CFrame.lookAt((g * cf(de)).Position, (g * cf(para)).Position)
end
local CAMERAS = {
	praca = olhar(v3(4, 9, 58), v3(0, 9, 0)),
	cima = olhar(v3(-165, 255, 370), v3(20, 0, -10)),
	loja = olhar(v3(16, 8, 2), v3(63, 9, 36)),
	rua = olhar(v3(-3, 7, -METADE - 104), v3(2, 8, -METADE + 12), l1),
	lote = olhar(v3(-48, 38, -METADE - 46), v3(4, 0, 2), l1),
	frente = olhar(v3(9, 6, -METADE - 20), v3(-1, 7, -METADE + 12), l1),
	fazenda = olhar(v3(-58, 32, METADE + 12), v3(6, 0, 4), l1),
	vagas = olhar(v3(-46, 30, -METADE - 72), v3(2, 0, -METADE - 12), l1),
	cerca = olhar(v3(-84, 26, -METADE - 40), v3(-70, 2, 30), l1),
	vazio = olhar(v3(-42, 34, -METADE - 46), v3(0, 2, 4), Mapa.lote(2)),
}
CAMERAS.noite = CAMERAS.praca

local n, nomes = 0, {}
for _, d in W:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
		local topo = d
		while topo.Parent ~= mundo and topo.Parent ~= W do
			topo = topo.Parent
		end
		nomes[topo.Name] = (nomes[topo.Name] or 0) + 1
	end
end
local lista = {}
for nome, q in nomes do
	table.insert(lista, nome .. " " .. q)
end
table.sort(lista)
print(n .. " peças: " .. table.concat(lista, ", "))

local grade = Terreno.gerar(512, -16, 200, chao)
local cam = Instance.new("Camera")
cam.FieldOfView = 60
cam.Parent = W
W.CurrentCamera = cam
local pedido = process.args[2]
local fotos = if pedido == "todas" then CAMERAS else { [pedido or "praca"] = CAMERAS[pedido or "praca"] }
for nome, onde in fotos do
	assert(onde, "câmera desconhecida")
	cam.CFrame = onde
	cam.Focus = onde * cf(0, 0, -20)
	local saida = process.args[1] or `{RAIZ}/MyFastFood.rbxlx`
	if pedido == "todas" then
		saida = saida:gsub("%.rbxlx$", `-{nome}.rbxlx`)
	end
	Arquivo.gravar(jogo, saida, grade)
	print("gravado: " .. saida)
end
