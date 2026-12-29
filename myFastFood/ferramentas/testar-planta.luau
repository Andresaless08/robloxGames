-- Confere as regras da construção sem abrir o Studio:  lune run ferramentas/testar-planta.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."
local prontos = {}
local pasta = {}
local function carregar(nome)
	if not prontos[nome] then
		local fonte = fs.readFile(`{RAIZ}/src/ReplicatedStorage/Compartilhado/{nome}.luau`)
		prontos[nome] = luau.load(fonte, { debugName = nome, environment = {
			Vector3 = roblox.Vector3, CFrame = roblox.CFrame, warn = warn,
			script = { Parent = pasta }, require = carregar,
		} })()
	end
	return prontos[nome]
end
function pasta:WaitForChild(nome)
	return nome
end
local Planta, Catalogo, Mapa, Textos = carregar("Planta"), carregar("Catalogo"), carregar("Mapa"), carregar("Textos")

local feitos, erros = 0, 0
local function confere(nome, veio, esperado)
	feitos += 1
	if veio ~= esperado then
		erros += 1
		print(`ERRO {nome}: veio {veio}, esperava {esperado}`)
	end
end
local function tamanho(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function sala(p, i1, i2, j1, j2, porta)
	for i = i1, i2 do
		p.paredes[`h:{i}:{j1}`] = if i == porta then "door_brick" else "wall_brick"
		p.paredes[`h:{i}:{j2 + 1}`] = "wall_brick"
	end
	for j = j1, j2 do
		p.paredes[`v:{i1}:{j}`], p.paredes[`v:{i2 + 1}:{j}`] = "wall_brick", "wall_brick"
	end
end

-- a planta do começo obedece às próprias regras
local ini = Planta.inicial()
for uid, o in ini.objetos do
	confere(`inicial {o.id} {uid}`, Planta.problemaObjeto(ini, o, uid), nil)
end
confere("inicial: tudo alcançável", table.concat(Planta.semCaminho(ini), ","), "")
confere("inicial: dentro", tamanho(Planta.dentro(ini)), 48)
for _, item in Catalogo.ITENS do
	local tem, limite = Planta.contar(ini, item.id), Catalogo.limite(item.id, 0.1)
	confere(`inicial: limite de {item.id}`, limite == nil or tem <= limite, true)
	if item.limite and (item.preco == 0 or item.segunda) and not item.premio then -- prêmio não vem no começo
		confere(`inicial: já vem com todos: {item.id}`, tem, item.limite)
	end
	confere(`texto de {item.id}`, Textos.t("item." .. item.id, "pt") ~= "item." .. item.id, true)
end

-- 5 plantas diferentes
local vazia = Planta.nova()
confere("1 vazia", tamanho(Planta.dentro(vazia)), 0)
local aberta = Planta.nova()
sala(aberta, 5, 9, 5, 9, 7)
aberta.paredes["v:5:6"] = nil
confere("2 sala aberta não tem telhado", tamanho(Planta.dentro(aberta)), 0)
local duas = Planta.nova()
sala(duas, 10, 14, 4, 8, 12)
sala(duas, 15, 18, 4, 8, nil) -- sem porta para fora
local u1, u2 = Planta.por(duas, "oven", -10, -30, 0), Planta.por(duas, "table", 10, -34, 0)
confere("3 duas salas", tamanho(Planta.dentro(duas)), 45)
confere("3 mesa presa", table.concat(Planta.semCaminho(duas), ","), u2)
duas.paredes["v:15:6"] = "door_cream"
confere("3 porta entre as salas resolve", table.concat(Planta.semCaminho(duas), ","), "")
local borda = Planta.nova()
sala(borda, 0, 29, 0, 29, 14)
confere("4 lote inteiro fechado", tamanho(Planta.dentro(borda)), 900)
local corredor = Planta.nova()
for x = -60, 52, 8 do
	Planta.por(corredor, "grinder", x + 2, -30, 0)
end
local longe = Planta.por(corredor, "oven", 2, 22, 0)
confere("5 fila com vãos de 1 quadrado deixa passar", table.find(Planta.semCaminho(corredor), longe), nil)
for i = 0, 29 do
	corredor.paredes[`h:{i}:8`] = "wall_brick"
end
confere("5 muro de lado a lado bloqueia", table.find(Planta.semCaminho(corredor), longe) ~= nil, true)

-- onde pode e onde não pode
confere("fora do lote", Planta.problemaObjeto(vazia, { id = "table", x = 58, z = 2, giro = 0 }), "build.outside")
confere("na borda", Planta.problemaObjeto(vazia, { id = "oven", x = 58, z = 2, giro = 0 }), nil)
confere("mesa na parede", Planta.problemaObjeto(ini, { id = "table", x = -14, z = -42, giro = 0 }), "build.object_in_way")
confere("forno na parede", Planta.problemaObjeto(ini, { id = "oven", x = 0, z = -50, giro = 0 }), nil)
confere("forno em cima da parede", Planta.problemaObjeto(ini, { id = "oven", x = 2, z = -52, giro = 0 }), "build.wall_in_way")
confere("parede em cima da mesa", Planta.problemaParede(ini, "v:12:3", "wall_brick"), "build.object_in_way")
confere("trocar parede por janela", Planta.problemaParede(ini, "h:13:8", "window_cream"), nil)
confere("igual ao que já está", Planta.problemaParede(ini, "h:13:8", "wall_brick"), "build.already")
for _, ruim in { "h:30:0", "v:0:30", "h:0:31", "x:1:1", "h:01:2", "h:1", 5, {} } do
	confere("chave ruim " .. tostring(ruim), Planta.problemaParede(vazia, ruim, "wall_brick"), "build.bad_place")
end
confere("número ruim", Planta.problemaObjeto(vazia, { id = "oven", x = 0 / 0, z = 0, giro = 0 }), "build.bad_place")
confere("id ruim", Planta.problemaObjeto(vazia, { id = "castle", x = 0, z = 0, giro = 0 }), "build.bad_place")
confere("piso no lugar de parede", Planta.problemaParede(vazia, "h:1:1", "floor_wood"), "build.bad_place")
confere("linha mais perto", Planta.linhaPerto(-58, -59.8), "h:0:0")
confere("linha mais perto, do lado", Planta.linhaPerto(59.9, 58), "v:30:29")
confere("canto do lote", Planta.quadradoEm(60, 60), "29:29")
for _, chave in { "h:3:7", "v:12:0", "h:29:30", "v:30:29" } do
	local x, z = Planta.ondeParede(chave)
	confere("ida e volta " .. chave, Planta.linhaPerto(math.clamp(x, -59.99, 59.99), math.clamp(z, -59.99, 59.99)), chave)
end

-- grade: tudo ocupa quadrados inteiros, com as beiradas nas linhas
confere("o quadrado é um personagem", Planta.PASSO, 4)
local function naGrade(o)
	for _, v in { Planta.areaObjeto(o) } do
		if v % Planta.PASSO ~= 0 then
			return false
		end
	end
	return true
end
for _, item in Catalogo.ITENS do
	if item.tipo == "objeto" and not item.fixo then
		for giro = 0, 270, 90 do
			for _, q in { { 0.2, 0.9 }, { -17.3, 5.6 }, { 33.4, -8.01 } } do
				local x, z, g = Planta.encaixar(item.id, q[1], q[2], giro)
				confere(`{item.id} cai na grade`, naGrade({ id = item.id, x = x, z = z, giro = g }), true)
				confere(`{item.id} cai perto`, math.abs(x - q[1]) <= 2 and math.abs(z - q[2]) <= 2, true)
				local a, b = Planta.encaixar(item.id, x, z, g)
				confere(`{item.id} não anda sozinho`, a == x and b == z, true)
			end
		end
	end
end
for uid, o in ini.objetos do
	confere(`inicial: {o.id} na grade`, naGrade(o), true)
	confere(`inicial: {o.id} em lugar bom`, Planta.problemaObjeto(ini, o, uid), nil)
end
confere("móvel encostado na parede", Planta.problemaObjeto(ini, { id = "oven", x = 14, z = -38, giro = 90 }), nil)

-- mesa: 5 quadrados em cruz; os cantos ficam livres para outra coisa
do
	local p = Planta.nova()
	Planta.por(p, "table", 2, 2, 0)
	confere("canto da mesa é livre", Planta.problemaObjeto(p, { id = "trash_can", x = 6, z = 6, giro = 0 }), nil)
	confere("a cadeira ocupa", Planta.problemaObjeto(p, { id = "trash_can", x = 6, z = 2, giro = 0 }), "build.object_in_way")
	confere("mesas se encaixam", Planta.problemaObjeto(p, { id = "table", x = 10, z = 6, giro = 0 }), nil)
	confere("mesas não se cruzam", Planta.problemaObjeto(p, { id = "table", x = 10, z = 2, giro = 0 }), "build.object_in_way")
	confere("parede passa no canto", Planta.problemaParede(p, "h:16:15", "wall_brick"), nil)
	confere("parede não corta a mesa", Planta.problemaParede(p, "h:15:15", "wall_brick"), "build.object_in_way")
	confere("parede dupla não corta a mesa", Planta.problemaParede(p, "h:14:15", "wall2_brick"), "build.object_in_way")
	local x, z = Planta.maisPerto(p.objetos["1"], 8, 8)
	confere("ponto mais perto da cruz", math.abs(x) + math.abs(z), 12)
end

-- paredes de 1 e de 2 quadrados
do
	local p = Planta.nova()
	confere("dupla não passa do lote", Planta.problemaParede(p, "h:29:3", "wall2_brick"), "build.outside")
	confere("metade não se coloca", Planta.problemaParede(p, "h:2:3", "wall2_brick_"), "build.bad_place")
	Planta.porParede(p, "h:4:3", "door2_brick")
	confere("dupla ocupa duas linhas", `{p.paredes["h:4:3"]} {p.paredes["h:5:3"]}`, "door2_brick door2_brick_")
	confere("conta uma só", Planta.contar(p, "door2_brick"), 1)
	confere("dupla igual já está", Planta.problemaParede(p, "h:4:3", "door2_brick"), "build.already")
	local saiu = Planta.porParede(p, "h:5:3", "wall_brick")
	confere("trocar metade tira a dupla inteira", #saiu == 1 and saiu[1][1] == "h:4:3" and saiu[1][2] == "door2_brick" and p.paredes["h:4:3"] == nil and p.paredes["h:5:3"] == "wall_brick", true)
	saiu = Planta.porParede(p, "h:4:3", "window2_cream")
	confere("dupla em cima de uma simples", #saiu == 1 and saiu[1][2] == "wall_brick" and p.paredes["h:5:3"] == "window2_cream_", true)
	saiu = Planta.porParede(p, "h:3:3", "wall2_brick")
	confere("dupla em cima de meia dupla", #saiu == 1 and saiu[1][2] == "window2_cream" and p.paredes["h:5:3"] == nil and tamanho(p.paredes) == 2, true)
	local primeira, id = Planta.tirarParede(p, "h:4:3")
	confere("guardar pela metade", `{primeira} {id} {tamanho(p.paredes)}`, "h:3:3 wall2_brick 0")
	Planta.porParede(p, "v:8:28", "wall2_cream")
	local x, z, g = Planta.ondeParede("v:8:28", "wall2_cream")
	confere("centro da dupla", `{x} {z} {g}`, "-28 56 90")
	confere("mira no meio da dupla", Planta.linhaPara("wall2_brick", 0.4, -51.8), "h:14:2")
	confere("mira na borda", Planta.linhaPara("wall2_brick", 59.9, -52), if Planta.linhaPerto(59.9, -52):sub(1, 1) == "h" then "h:28:2" else Planta.linhaPara("wall2_brick", 59.9, -52))
	confere("arrastar vai de 2 em 2", `{Planta.linhaPara("wall2_brick", 3, -52, "h:12:2")} {Planta.linhaPara("wall2_brick", 7, -52, "h:12:2")} {Planta.linhaPara("wall2_brick", -13, -52, "h:12:2")}`, "h:14:2 h:16:2 h:10:2")
	confere("arrastar para no fim do lote", Planta.linhaPara("wall2_brick", 59, -52, "h:13:2"), "h:27:2")
end

-- mesas: preço fixo por fase e limite pela fama
confere("2ª mesa", Catalogo.preco("table", 0), 100)
confere("4ª mesa", Catalogo.preco("table", 2), 300)
confere("10ª mesa", Catalogo.preco("table", 8), 2000)
confere("limite na fama 0.1", Catalogo.limite("table", 0.1), 3)
confere("limite na fama 2.0", Catalogo.limite("table", 2), 10)
confere("limite na fama 5.0", Catalogo.limite("table", 5), 10)

-- caixa justa: não vale alcançar através da parede; com uma porta, vale
do
	local caixa = Planta.inicial()
	for _, c in { "h:20:20", "h:21:20", "v:20:20", "v:22:20", "h:20:21", "h:21:21" } do
		caixa.paredes[c] = "wall_brick"
	end
	local uid = Planta.por(caixa, "fridge", 22, 22, 0)
	confere("caixa fechada prende", table.concat(Planta.semCaminho(caixa), ","), uid)
	caixa.paredes["h:20:20"] = "door_brick"
	confere("caixa com porta solta", table.concat(Planta.semCaminho(caixa), ","), "")
end

local t = os.clock()
Planta.semCaminho(ini)
Planta.dentro(ini)
print(`{feitos} conferências, {erros} erros; caminho e telhado em {math.floor((os.clock() - t) * 1000)} ms`)
if erros > 0 then
	error("há regras erradas")
end
