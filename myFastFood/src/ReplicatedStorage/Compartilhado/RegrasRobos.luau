-- Burger Factory, a grande compra do fim do jogo: o segundo caminhão e quatro robôs, um de cada vez, em ordem.
-- Só contas e textos. Quem decide é Servidor/ModuloRobos; quem mostra é Cliente/TelaRobos.
--
-- Publicado na cozinha do lote (só para quem já tem alguma parte):
--   e.robos      = { partes, dourado, pedidos, bateria, carregador, r = { { estado, tipo, x, z, olhar } } }
--     partes     quantas já comprou (1 = o segundo caminhão; o robô k é a parte k + 1)
--     dourado    completou as 5: robôs e caminhões dourados
--     pedidos    pedidos de delivery a mais por minuto, dos robôs que estão trabalhando
--     carregador uid do carregador no lote, se dá para chegar nele
--     estado     "ok", "fraco" (bateria no último minuto) ou "parado"; tipo = "bateria" ou "defeito"
--   e.robosCampo, e.robosGado = { cena }: por onde anda o robô do campo e o do gado, como as cenas de Gente
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local RegrasRobos = { nome = "robos" }

local PARTES = Numeros.projeto
RegrasRobos.PARTES = PARTES
RegrasRobos.APARECE = 4 -- fama em que o botão e as partes aparecem, ainda apagadas
RegrasRobos.AVISO = 60 -- segundos de bateria fraca antes de parar
RegrasRobos.ENTRE = 60 -- entre a parada de um robô e a de outro
RegrasRobos.LENTO = 0.5 -- ritmo com a bateria fraca
RegrasRobos.PARAFUSOS, RegrasRobos.VOLTAS = 3, 4 -- o conserto: parafusos, e toques para apertar cada um
RegrasRobos.CONSERTO = 2 -- segundos: mais rápido que isto ninguém aperta todos
RegrasRobos.MESAS, RegrasRobos.BALCOES = 10, 6 -- os móveis de luxo do prêmio
RegrasRobos.LETREIRO = { 0, 14.3, 89 } -- o hambúrguer de ouro: x, altura (o telhado do frigorífico) e z, no lote

-- Os robôs, na ordem das partes. `areas` = onde cada um vale por um funcionário de nível 10;
-- `anda` = trabalha andando nesta área (Equipe); `perto` = as máquinas ao lado de quem ele fica, da melhor para a pior.
RegrasRobos.ROBOS = {
	{ nome = "field", areas = { "field", "mill" }, anda = "field", cena = "robosCampo", icone = "trigo" },
	{ nome = "cattle", areas = { "cattle", "grinder" }, anda = "cattle", cena = "robosGado", icone = "vaca" },
	{ nome = "kitchen", areas = { "dough", "oven", "fryer", "assembly" }, perto = { "assembly", "fryer", "oven", "dough" }, icone = "chefe" },
	{ nome = "salon", areas = { "salon" }, perto = { "checkout", "counter", "counter_gold" }, icone = "bandeja" },
}
local ROBOS = RegrasRobos.ROBOS

------------------------------------------------------------------ salvamento

local function inteiro(v: any, maior: number): number
	return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, maior) else 0
end

-- partes, bateria (0 = a comum), premio (já ganhou), saco = quantas paradas de cada tipo ainda faltam sortear, e
-- r[k] = { resta = segundos até parar, tipo, parado }. Robô sem `resta` é sorteado de novo ao abrir o lote.
function RegrasRobos.ler(v: any): any
	v = if type(v) == "table" then v else {}
	local saco = if type(v.saco) == "table" then v.saco else {}
	local d = {
		partes = inteiro(v.partes, #PARTES),
		bateria = inteiro(v.bateria, #Numeros.bateriaPreco),
		premio = v.premio == true,
		saco = { bateria = inteiro(saco.bateria, 3), defeito = inteiro(saco.defeito, 1) },
		r = {},
	}
	for k = 1, d.partes - 1 do
		local q = if type(v.r) == "table" and type(v.r[k]) == "table" then v.r[k] else {}
		local tipo = if q.tipo == "bateria" or q.tipo == "defeito" then q.tipo else nil
		local _, maximo = RegrasRobos.dura(d.bateria)
		local resta = if type(q.resta) == "number" and q.resta >= 0 and q.resta <= maximo then q.resta else nil
		d.r[k] = if q.parado == true and tipo then { parado = true, tipo = tipo } else { resta = resta, tipo = if resta then tipo else nil }
	end
	return d
end

------------------------------------------------------------------ quando cada robô para

-- Segundos de trabalho entre uma parada e outra: o menor e o maior.
function RegrasRobos.dura(bateria: number): (number, number)
	if bateria == 0 then
		return Numeros.roboParaMin * 60, Numeros.roboParaMax * 60
	end
	return Numeros.bateriaMin[bateria] * 60, Numeros.bateriaMax[bateria] * 60
end

-- Sorteia a hora em que o robô `k` para. `para` = [robô] = hora marcada dos que estão trabalhando.
-- Nunca a menos de ENTRE da parada de outro.
function RegrasRobos.marcar(para: { [number]: number }, k: number, bateria: number, agora: number, sorteio: () -> number)
	local minimo, maximo = RegrasRobos.dura(bateria)
	local de, ate = agora + minimo, agora + maximo
	local outros = {}
	for j in para do
		if j ~= k then
			table.insert(outros, j)
		end
	end
	table.sort(outros, function(a, b)
		return para[a] < para[b]
	end)
	-- os pedaços livres entre `de` e `ate`
	local livres, soma, x = {}, 0, de
	local function livre(fim: number)
		if fim > x then
			table.insert(livres, { x, fim })
			soma += fim - x
		end
	end
	for _, j in outros do
		livre(math.min(para[j] - RegrasRobos.ENTRE, ate))
		x = math.max(x, para[j] + RegrasRobos.ENTRE)
	end
	livre(ate)
	if soma > 0 then
		local r = sorteio() * soma
		for _, q in livres do
			if r <= q[2] - q[1] then
				para[k] = q[1] + r
				return
			end
			r -= q[2] - q[1]
		end
	end
	-- os outros três ocupam tudo: este fica por último e eles se apertam um pouco para antes. Continuam dentro do
	-- tempo deles: os três já estavam entre `de` e `ate`
	para[k] = ate
	for i = #outros, 1, -1 do
		ate -= RegrasRobos.ENTRE
		para[outros[i]] = math.min(para[outros[i]], ate)
	end
end

-- De cada 4 paradas, 3 são de bateria e 1 é defeito.
function RegrasRobos.sortearTipo(saco: { [string]: number }, sorteio: () -> number): string
	if saco.bateria + saco.defeito == 0 then
		saco.bateria, saco.defeito = 3, 1
	end
	local tipo = if sorteio() * (saco.bateria + saco.defeito) < saco.defeito then "defeito" else "bateria"
	saco[tipo] -= 1
	return tipo
end

------------------------------------------------------------------ o que falta comprar

function RegrasRobos.proximaParte(partes: number): { preco: number, fama: number }?
	local q = PARTES[partes + 1]
	return if q then { preco = q.preco, fama = q.fama } else nil
end
-- A bateria melhor só faz sentido com um robô.
function RegrasRobos.proximaBateria(bateria: number): { preco: number, fama: number }?
	local n = bateria + 1
	return if Numeros.bateriaPreco[n] then { preco = Numeros.bateriaPreco[n], fama = Numeros.bateriaFama[n] } else nil
end

------------------------------------------------------------------ o botão e a seta

-- segundos: quem sai antes não faz. O conserto abre o joguinho dos parafusos na tela.
RegrasRobos.LISTA = {
	pegar_bateria = { gesto = "caminhao", figura = "melhoria" },
	devolver_bateria = { gesto = "doca", figura = "melhoria" },
	trocar_bateria = { segundos = 2, gesto = "forno", figura = "melhoria" },
	dar_corda = { segundos = 6, gesto = "sovar", figura = "melhoria" },
	consertar_robo = { gesto = "forno", figura = "martelo" },
}
RegrasRobos.ITENS = { bateria = { icone = "melhoria" } }
RegrasRobos.IDS = { "robot_charger" }
RegrasRobos.LUGARES = {}
local numero = {} -- [id do lugar] = robô
for k, robo in ROBOS do
	local id = "robot_" .. robo.nome
	numero[id] = k
	RegrasRobos.LUGARES[id] = function(e): any
		local r = e.robos and e.robos.r[k]
		return if r and r.estado ~= "ok" and r.x then { x = r.x, z = r.z, alto = 7.2 } else nil
	end
end

local function querBateria(r): boolean
	return r.estado ~= "ok" and r.tipo == "bateria"
end

function RegrasRobos.qual(e, id: string, _uid: string, mao, _cabe: number): string?
	local robos = e.robos
	if not robos then
		return nil
	elseif id == "robot_charger" then
		if mao.item == "bateria" then
			return "devolver_bateria"
		end
		for _, r in robos.r do
			if mao.item == nil and querBateria(r) then
				return "pegar_bateria"
			end
		end
		return nil
	end
	local r = robos.r[numero[id]]
	if not r or r.estado == "ok" then
		return nil
	elseif r.tipo == "defeito" then
		return "consertar_robo"
	elseif mao.item == "bateria" then
		return "trocar_bateria"
	end
	-- sem carregador no lote ninguém fica preso: dá corda à mão, mais devagar
	return if r.estado == "parado" and mao.item == nil and not robos.carregador then "dar_corda" else nil
end

-- Robô parado vem antes de tudo; depois, o que está com a bateria acabando.
function RegrasRobos.guiaAntes(e, mao, _dinheiro: number): (string?, string?, string?)
	local robos = e.robos
	if not robos then
		return nil
	end
	local comBateria = mao.item == "bateria"
	for _, estado in { "parado", "fraco" } do
		for k, r in robos.r do
			if r.estado ~= estado then
				continue
			end
			local id = "robot_" .. ROBOS[k].nome
			if comBateria and r.tipo == "bateria" then
				return "guide.robot_swap", id
			elseif mao.item == nil and r.tipo == "defeito" then
				return "guide.robot_fix", id
			elseif mao.item == nil and robos.carregador then
				return "guide.robot_battery", "robot_charger", robos.carregador
			elseif mao.item == nil and estado == "parado" then
				return "guide.robot_crank", id
			end
		end
	end
	if comBateria and robos.carregador then
		return "guide.robot_back", "robot_charger", robos.carregador
	end
	return nil
end

------------------------------------------------------------------ textos

RegrasRobos.TEXTOS = {
	["hud.robots"] = { en = "Factory", pt = "Fábrica" },
	["robots.title"] = { en = "Burger Factory", pt = "Burger Factory" },
	["robots.part1"] = { en = "Second truck", pt = "Segundo caminhão" },
	["robots.part2"] = { en = "Field robot", pt = "Robô do campo" },
	["robots.part3"] = { en = "Cattle robot", pt = "Robô do gado" },
	["robots.part4"] = { en = "Kitchen robot", pt = "Robô da cozinha" },
	["robots.part5"] = { en = "Checkout robot", pt = "Robô do caixa" },
	["robots.does1"] = { en = "Carries many more orders", pt = "Leva muito mais pedidos" },
	["robots.does2"] = { en = "Harvests. All 10% faster", pt = "Colhe. Tudo 10% mais rápido" },
	["robots.does3"] = { en = "Beef. All 10% faster", pt = "Carne. Tudo 10% mais rápido" },
	["robots.does4"] = { en = "Cooks. All 10% faster", pt = "Cozinha. Tudo 10% mais rápido" },
	["robots.does5"] = { en = "Serves. All 10% faster", pt = "Atende. Tudo 10% mais rápido" },
	["robots.before"] = { en = "Buy the one before first", pt = "Compre antes a anterior" },
	["robots.owned"] = { en = "Yours!", pt = "É seu!" },
	["robots.ok"] = { en = "Working", pt = "Trabalhando" },
	["robots.fraco"] = { en = "Low battery", pt = "Bateria fraca" },
	["robots.bateria"] = { en = "Out of battery", pt = "Sem bateria" },
	["robots.defeito"] = { en = "Needs repair", pt = "Precisa de conserto" },
	["robots.battery"] = { en = "Better battery", pt = "Bateria melhor" },
	["robots.lasts"] = { en = "Lasts {a} to {b} min", pt = "Dura de {a} a {b} min" },
	["robots.upgrade"] = { en = "{a}-{b} min → {c}-{d} min", pt = "{a}-{b} min → {c}-{d} min" },
	["robots.need_robot"] = { en = "Get your first robot first", pt = "Compre antes o primeiro robô" },
	["robots.low"] = { en = "{name}: low battery!", pt = "{name}: bateria fraca!" },
	["robots.stop_battery"] = { en = "{name} ran out of battery!", pt = "{name} ficou sem bateria!" },
	["robots.stop_broken"] = { en = "{name} broke! Go fix it", pt = "{name} quebrou! Conserte" },
	["robots.back"] = { en = "{name} is back to work!", pt = "{name} voltou a trabalhar!" },
	["robots.bought"] = { en = "{name} is here!", pt = "{name} chegou!" },
	["robots.charger"] = { en = "Place your robot charger! Build > Kitchen", pt = "Coloque o carregador! Construir > Cozinha" },
	["robots.no_charger"] = { en = "No charger on your lot!", pt = "Falta pôr o carregador!" },
	["robots.prize"] = { en = "Burger Factory complete! Golden tables in Build", pt = "Burger Factory completa! Mesas douradas em Construir" },
	["robots.better"] = { en = "New batteries installed!", pt = "Baterias novas instaladas!" },
	["robots.fixing"] = { en = "Tighten the 3 screws!", pt = "Aperte os 3 parafusos!" },
	["robots.tap"] = { en = "Tap the screws", pt = "Toque nos parafusos" },
	["robots.badge"] = { en = "Burger Factory owner", pt = "Dono da Burger Factory" },
	["build.prize"] = { en = "Burger Factory prize", pt = "Prêmio da Burger Factory" },
	["item.robot_charger"] = { en = "Robot charger", pt = "Carregador de robôs" },
	["item.table_gold"] = { en = "Golden table", pt = "Mesa dourada" },
	["item.counter_gold"] = { en = "Golden counter", pt = "Balcão dourado" },
	["item.robot_field"] = { en = "Field robot", pt = "Robô do campo" },
	["item.robot_cattle"] = { en = "Cattle robot", pt = "Robô do gado" },
	["item.robot_kitchen"] = { en = "Kitchen robot", pt = "Robô da cozinha" },
	["item.robot_salon"] = { en = "Checkout robot", pt = "Robô do caixa" },
	["job.pegar_bateria"] = { en = "Take a battery", pt = "Pegar bateria" },
	["job.devolver_bateria"] = { en = "Put battery back", pt = "Devolver bateria" },
	["job.trocar_bateria"] = { en = "Swap battery", pt = "Trocar bateria" },
	["job.dar_corda"] = { en = "Wind it up", pt = "Dar corda" },
	["job.consertar_robo"] = { en = "Fix robot", pt = "Consertar robô" },
	["guide.robot_battery"] = { en = "A robot needs a battery! Go to the charger", pt = "Um robô quer bateria! Vá ao carregador" },
	["guide.robot_swap"] = { en = "Take the battery to the robot", pt = "Leve a bateria ao robô" },
	["guide.robot_fix"] = { en = "A robot broke! Tighten its screws", pt = "Um robô quebrou! Aperte os parafusos" },
	["guide.robot_crank"] = { en = "No charger! Wind up the robot", pt = "Sem carregador! Dê corda no robô" },
	["guide.robot_back"] = { en = "Put the battery back in the charger", pt = "Devolva a bateria ao carregador" },
}

return RegrasRobos
