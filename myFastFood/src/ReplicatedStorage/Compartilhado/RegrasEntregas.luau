-- Delivery: pedidos, pacotes, caixas de 10, bicicleta, van e caminhões. Só contas: servidor e aparelho usam as mesmas.
-- O que se publica em e.entregas (quem muda é Servidor/ModuloEntregas):
--   ped    pedidos no quadro, ainda por embalar; lim = quantos cabem nele
--   pac    hambúrgueres já embalados, na prateleira, esperando um veículo
--   v      [chave do veículo] = { n = hambúrgueres dentro dele; na rua, também s = quando saiu e f = quando volta }
-- O caminho de cada veículo sai daqui (`onde`), igual em todos os aparelhos: o servidor só conta as horas.
local Mapa = require(script.Parent:WaitForChild("Mapa"))
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local RegrasEntregas = {
	nome = "entregas", -- a chave no salvamento (d.extra.entregas): nunca mude
	-- gesto e figura já existem; o que se põe no veículo conta para Strength
	LISTA = {
		embalar = { segundos = 1.2, gesto = "balcao", figura = "hamburguer" },
		encaixotar = { segundos = 2, gesto = "balcao", figura = "caixa" },
		carregar = { gesto = "doca", figura = "caixa", entrega = true },
		por_prateleira = { gesto = "doca", figura = "caixa", entrega = true },
	},
	IDS = { "counter" }, -- embala-se no balcão, onde ficam os hambúrgueres prontos
	ITENS = { pacote = { icone = "hamburguer" }, caixa_lanches = { icone = "caixa" } }, -- o nome é o do molde em Itens
	TEXTOS = {
		["hud.delivery"] = { en = "Delivery", pt = "Delivery" },
		["job.embalar"] = { en = "Pack burgers", pt = "Embalar" },
		["job.encaixotar"] = { en = "Pack a box of 10", pt = "Encher caixa de 10" },
		["job.carregar"] = { en = "Load it", pt = "Pôr no veículo" },
		["job.por_prateleira"] = { en = "Put on the shelf", pt = "Pôr na prateleira" },
		["guide.pack"] = { en = "Delivery orders! Pack burgers at the counter", pt = "Pedidos do delivery! Embale no balcão" },
		["guide.load"] = { en = "Load the delivery vehicle", pt = "Leve ao veículo do delivery" },
		["guide.shelf"] = { en = "Leave it on the delivery shelf", pt = "Deixe na prateleira do delivery" },
		["item.delivery_board"] = { en = "Order board", pt = "Quadro de pedidos" },
		["item.delivery_shelf"] = { en = "Delivery shelf", pt = "Prateleira do delivery" },
		["item.delivery_bike"] = { en = "Delivery bike", pt = "Bicicleta" },
		["item.delivery_van"] = { en = "Delivery van", pt = "Van" },
		["item.delivery_truck"] = { en = "Delivery truck", pt = "Caminhão" },
		["item.delivery_truck2"] = { en = "Second truck", pt = "Segundo caminhão" },
		["delivery.title"] = { en = "Delivery", pt = "Delivery" },
		["delivery.board"] = { en = "DELIVERY ORDERS", pt = "PEDIDOS" },
		["delivery.orders"] = { en = "Orders on the board: {n}", pt = "Pedidos no quadro: {n}" },
		["delivery.shelf"] = { en = "Packed, on the shelf: {n}", pt = "Embalados, na prateleira: {n}" },
		["delivery.rate"] = { en = "{n} new orders a minute", pt = "{n} pedidos novos por minuto" },
		["delivery.first"] = { en = "Buy a vehicle to get orders", pt = "Compre um veículo para ter pedidos" },
		["delivery.stats"] = { en = "{n} burgers, {m} min trip", pt = "Leva {n}, viagem de {m} min" },
		["delivery.more"] = { en = "+{n} orders a minute", pt = "+{n} pedidos por minuto" },
		["delivery.factory"] = { en = "Part of the Burger Factory", pt = "Parte da Burger Factory" },
		["delivery.parked"] = { en = "Parked  ·  {n}/{m}", pt = "Na vaga  ·  {n}/{m}" },
		["delivery.left"] = { en = "{n} more to fill it", pt = "Faltam {n} para encher" },
		["delivery.leaving"] = { en = "Leaving now!", pt = "Já vai sair!" },
		["delivery.away"] = { en = "On the road with {n}", pt = "Na rua com {n}" },
		["delivery.back_in"] = { en = "Back in {t}", pt = "Volta em {t}" },
		["delivery.send"] = { en = "Send now", pt = "Mandar já" },
		["delivery.buy"] = { en = "Buy", pt = "Comprar" },
		["delivery.empty"] = { en = "Load some burgers first", pt = "Primeiro ponha hambúrgueres nele" },
		["delivery.not_here"] = { en = "It's still on the road", pt = "Ele ainda está na rua" },
		["delivery.open"] = { en = "New! Get a delivery vehicle", pt = "Novo! Compre um veículo de delivery" },
		["delivery.back"] = { en = "{n} deliveries done: +{v}", pt = "{n} entregas feitas: +{v}" },
	},
}

------------------------------------------------------------------ os veículos

-- `chave` vai para o salvamento: nunca mude. `x`, `z` = onde fica parado, no lote; o quadro e a prateleira ficam na
-- calçada em frente. meio = metade da distância entre os eixos; raio = o da curva; pista = distância do meio da rua.
-- larg, comp e alto são os do molde (ferramentas/mapa/novo/entregas.luau).
RegrasEntregas.VEICULOS = {
	{ chave = "bike", numero = 1, molde = "delivery_bike", x = 28.9, z = -72.4, larg = 2.5, comp = 7.2, alto = 7, meio = 1.98, raio = 5, pista = 6.6, roda = 39, vel = 15 },
	{ chave = "van", numero = 2, molde = "delivery_van", x = 33.3, z = -73.9, larg = 5.4, comp = 12.6, alto = 7.2, meio = 3.9, raio = 9, pista = 4, roda = 37, vel = 19 },
	{ chave = "truck", numero = 3, molde = "delivery_truck", x = 40, z = -75.9, larg = 6.4, comp = 17.2, alto = 8, meio = 5.5, raio = 9, pista = 4, roda = 37, vel = 19 },
	{ chave = "truck2", numero = 3, molde = "delivery_truck", x = 47.2, z = -75.9, larg = 6.4, comp = 17.2, alto = 8, meio = 5.5, raio = 9, pista = 4, roda = 37, vel = 19 },
}
RegrasEntregas.FAMA = Numeros.veiculoFama[1] -- a partir daqui o quadro aparece, mesmo sem veículo
RegrasEntregas.CAIXA = 10
RegrasEntregas.porChave = {} :: { [string]: any }
RegrasEntregas.LUGARES = {} :: { [string]: any }

-- do lado da calçada: parado ali, dá para alcançar a traseira
local function parado(chave: string)
	return function(e)
		local v = e.entregas and e.entregas.v[chave]
		if not v or v.s then
			return nil
		end
		local q = RegrasEntregas.porChave[chave]
		return { x = q.x, z = q.z + q.comp / 2 + 0.6, alto = q.alto + 1 }
	end
end
for _, q in RegrasEntregas.VEICULOS :: { any } do
	q.viagem = 60 * Numeros.veiculoViagem[q.numero] -- segundos, ida e volta
	q.porMinuto = Numeros.veiculoPedidos[q.numero]
	q.leva = q.porMinuto * q.viagem / 60
	q.id = "delivery_" .. q.chave
	if q.chave ~= "truck2" then -- o segundo caminhão é da Burger Factory (d.extra.robos.partes)
		q.preco, q.fama = Numeros.veiculoPreco[q.numero], Numeros.veiculoFama[q.numero]
	end
	RegrasEntregas.porChave[q.chave] = q
	RegrasEntregas.LUGARES[q.id] = parado(q.chave)
end
for id, x in { delivery_board = 29, delivery_shelf = 36.6 } do
	RegrasEntregas.LUGARES[id] = function(e)
		return if e.entregas then { x = x, z = -61.2, alto = 6.6 } else nil
	end
end

-- Pedidos novos por minuto, e quantos cabem no quadro: uma viagem de cada veículo que se tem.
-- `robos` = e.robos: o da cozinha e o do caixa trazem mais pedidos enquanto trabalham (Burger Factory).
function RegrasEntregas.ritmo(v: { [string]: any }, robos: any?): (number, number)
	local porMinuto, cabem = 0, 0
	for chave in v do
		local q = RegrasEntregas.porChave[chave]
		porMinuto += q.porMinuto
		cabem += q.leva
	end
	return porMinuto + (if porMinuto > 0 and robos then robos.pedidos else 0), cabem
end

-- Segundos de uma viagem. Os pedidos a mais dos robôs cabem porque os veículos voltam mais cedo.
function RegrasEntregas.viagem(chave: string, v: { [string]: any }, robos: any?): number
	return RegrasEntregas.porChave[chave].viagem * math.max(0.8, (RegrasEntregas.ritmo(v)) / (RegrasEntregas.ritmo(v, robos)))
end

------------------------------------------------------------------ hambúrgueres: o balcão tem preferência

local RESERVA = 10 -- ficam no balcão, além dos que a fila já pediu: um grupo inteiro e um pouco mais
local PROCURA = 40 -- quanto, no máximo, a cozinha adianta para o delivery

-- Quantos dá para embalar agora.
function RegrasEntregas.sobra(e): number
	local s = e.entregas
	return if s then math.max(0, math.min(s.ped, e.k.lanches - (e.m.total or 0) - RESERVA)) else 0
end

-- Quantos a cozinha deixa prontos a mais, além da fila (Tarefas.procura). Sem delivery, nenhum.
function RegrasEntregas.procura(e): number
	local s = e.entregas
	return if s and s.ped > 0 then RESERVA + math.min(PROCURA, s.ped) else 0
end

local UNIDADES = { pacote = 1, caixa_lanches = RegrasEntregas.CAIXA } :: { [string]: number }
RegrasEntregas.UNIDADES = UNIDADES

-- Cabe mais neste veículo, e ele está na vaga?
function RegrasEntregas.aceita(e, chave: string): boolean
	local v = e.entregas and e.entregas.v[chave]
	return v ~= nil and not v.s and v.n < RegrasEntregas.porChave[chave].leva
end
local function algumAceita(e): string?
	for _, q in RegrasEntregas.VEICULOS do
		if RegrasEntregas.aceita(e, q.chave) then
			return q.chave
		end
	end
	return nil
end

-- A tarefa do botão neste lugar. Quem tirou todos os balcões embala no próprio quadro.
function RegrasEntregas.qual(e, id: string, _uid: string, mao, cabe: number): string?
	local s, item = e.entregas, mao.item
	if not s then
		return nil
	elseif id == "counter" or (id == "delivery_board" and #e.k.balcoes == 0) then
		local sobra = RegrasEntregas.sobra(e)
		if sobra >= RegrasEntregas.CAIXA and (item == nil or (item == "caixa_lanches" and mao.n < cabe)) then
			return "encaixotar"
		end
		return if sobra > 0 and (item == nil or (item == "pacote" and mao.n < cabe)) then "embalar" else nil
	elseif not UNIDADES[item or ""] then
		return nil
	elseif id == "delivery_shelf" then
		return if algumAceita(e) then nil else "por_prateleira"
	end
	return if id ~= "delivery_board" and RegrasEntregas.aceita(e, string.sub(id, 10)) then "carregar" else nil
end

------------------------------------------------------------------ o próximo passo

local function noBalcao(e): (string, string, string?)
	local uid = e.k.balcoes[1]
	return "guide.pack", if uid then "counter" else "delivery_board", uid
end

-- Primeiro o que está na mão; depois, encher uma caixa quando já dá. Com gente esperando o jogador no caixa, nada disso.
function RegrasEntregas.guiaAntes(e, mao): (string?, string?, string?)
	if not e.entregas or (not e.k.equipe.salon and (e.m.pede or 0) > 0 and e.k.lanches > 0) then
		return nil
	elseif UNIDADES[mao.item or ""] then
		local chave = algumAceita(e)
		if chave then
			return "guide.load", "delivery_" .. chave
		end
		return "guide.shelf", "delivery_shelf"
	elseif mao.item == nil and RegrasEntregas.sobra(e) >= RegrasEntregas.CAIXA then
		return noBalcao(e)
	end
	return nil
end

-- Sem mais nada a fazer: vale embalar os que houver.
function RegrasEntregas.guiaDepois(e, mao): (string?, string?, string?)
	if mao.item == nil and RegrasEntregas.sobra(e) > 0 then
		return noBalcao(e)
	end
	return nil
end

------------------------------------------------------------------ salvamento

local function inteiro(v: any, maior: number): number
	return if type(v) == "number" and v == v then math.floor(math.clamp(v, 0, maior)) else 0
end

-- Do que veio da nuvem (ou nil) para o que o jogo usa: tem = comprados, ped e pac como em e.entregas,
-- v = o que está em cada veículo (fora = estava na rua: quando o lote abre, já voltou, com o dinheiro).
function RegrasEntregas.ler(v: any): any
	v = if type(v) == "table" then v else {}
	local tem = if type(v.tem) == "table" then v.tem else {}
	local cheios = if type(v.v) == "table" then v.v else {}
	local d = { tem = {}, ped = inteiro(v.ped, 1000), pac = inteiro(v.pac, 5000), v = {} }
	for _, q in RegrasEntregas.VEICULOS :: { any } do
		if q.preco and tem[q.chave] == true then
			d.tem[q.chave] = true
		end
		local dentro = cheios[q.chave]
		if type(dentro) == "table" then
			d.v[q.chave] = { n = inteiro(dentro.n, q.leva), fora = dentro.fora == true }
		end
	end
	return d
end

------------------------------------------------------------------ caminhos, no mundo (x, z)

-- A Central de Entregas: o meio do prédio. Entra-se por um lado e sai-se pelo outro, sem cruzar a rua.
local GRAUS = 210
-- porta = do meio até a parede do lado; o asfalto que liga a porta à estrada passa por cima das calçadas em dois
-- pedaços: o acesso (até onde vai, para o lado, e a largura) e a boca, ao longo da estrada (x e raio, no eixo dela)
RegrasEntregas.CENTRAL = { graus = GRAUS, raio = Mapa.PRACA + 20.5, porta = 14, acesso = 26, larg = 9, boca = { 9.4, 16.4, 61, 82 }, alto = 0.64 }
local PASSO = 360 / Mapa.LOTES
local ENTRA, SAI = (GRAUS - PASSO / 2) / PASSO + 1, (GRAUS + PASSO / 2) / PASSO + 1 -- os lotes das duas estradas ao lado
RegrasEntregas.ESTRADAS = { [ENTRA] = -1, [SAI] = 1 } -- e de que lado delas fica a Central
local CORREDOR = -97 -- z, no lote: por onde van e caminhão manobram, atrás das vagas de carro
local ACELERA = 9 -- studs por segundo, a cada segundo
local DE_RE = 7 -- velocidade

type Trecho = { p: { { number } }, d: { number }, re: boolean?, vel: number, comp: number, tempo: number }

-- do lote (ou da estrada dele) para o mundo; na estrada, z = raio - METADE_DO_CAMINHO
local LONGE = Mapa.FRENTE + Mapa.LOTE / 2
local function noMundo(n: number, x: number, z: number): (number, number)
	local a = math.rad((n - 1) * PASSO)
	local c, s = math.cos(a), math.sin(a)
	return c * (LONGE + z) + s * x, s * (LONGE + z) - c * x
end

-- Arco de (x1, z1) até a direção de (x2, z2), em volta de (cx, cz), pelo lado mais curto.
local function curva(p, cx: number, cz: number, x1: number, z1: number, x2: number, z2: number)
	local a = math.atan2(z1 - cz, x1 - cx)
	local gira = (math.atan2(z2 - cz, x2 - cx) - a + math.pi) % (2 * math.pi) - math.pi
	local r = math.sqrt((x1 - cx) ^ 2 + (z1 - cz) ^ 2)
	local partes = math.max(2, math.ceil(math.abs(gira) * r / 1.2))
	for i = 0, partes do
		local b = a + gira * i / partes
		table.insert(p, { cx + math.cos(b) * r, cz + math.sin(b) * r })
	end
end

-- Vira na quina (x, z) com raio r, vindo do último ponto e indo para (nx, nz).
local function quina(p, x: number, z: number, r: number, nx: number, nz: number)
	local u = p[#p]
	local ax, az, bx, bz = x - u[1], z - u[2], nx - x, nz - z
	local a, b = math.sqrt(ax * ax + az * az), math.sqrt(bx * bx + bz * bz)
	ax, az, bx, bz = ax / a, az / a, bx / b, bz / b
	local t = r * math.tan(math.acos(math.clamp(ax * bx + az * bz, -1, 1)) / 2)
	local x1, z1, x2, z2 = x - ax * t, z - az * t, x + bx * t, z + bz * t
	-- o centro fica na soma das duas pernas
	local mx, mz = bx - ax, bz - az
	local m = math.sqrt(mx * mx + mz * mz)
	local h = math.sqrt(r * r + t * t)
	curva(p, x + mx / m * h, z + mz / m * h, x1, z1, x2, z2)
end

-- Da estrada do lote `de` até a do lote `para`, em volta da praça, sempre pela direita.
local function praca(p, q, de: number, para: number)
	local r, raio = 12, q.roda :: number
	local lado = q.pista + r
	local y = math.sqrt((raio + r) ^ 2 - lado ^ 2)
	local abre = math.atan2(lado, y)
	local function encosto(n: number, s: number) -- centro da curva e onde ela encosta na roda
		local cx, cz = noMundo(n, s * lado, y - LONGE)
		return cx, cz, cx * raio / (raio + r), cz * raio / (raio + r)
	end
	local cx, cz, ex, ez = encosto(de, 1)
	local x, z = noMundo(de, q.pista, y - LONGE)
	curva(p, cx, cz, x, z, ex, ez)
	local a = math.rad((de - 1) * PASSO) - abre
	local volta = (a - math.rad((para - 1) * PASSO) - abre) % (2 * math.pi)
	local partes = math.ceil(volta * raio / 1.5)
	for i = 1, partes - 1 do
		local b = a - volta * i / partes
		table.insert(p, { math.cos(b) * raio, math.sin(b) * raio })
	end
	cx, cz, ex, ez = encosto(para, -1)
	x, z = noMundo(para, -q.pista, y - LONGE)
	curva(p, cx, cz, ex, ez, x, z)
end

local function trecho(p, vel: number, re: boolean?): Trecho
	local d, comp = { 0 }, 0
	for k = 2, #p do
		comp += math.sqrt((p[k][1] - p[k - 1][1]) ^ 2 + (p[k][2] - p[k - 1][2]) ^ 2)
		d[k] = comp
	end
	assert(comp > vel * vel / ACELERA, "trecho curto demais para acelerar e parar")
	return { p = p, d = d, re = re, vel = vel, comp = comp, tempo = comp / vel + vel / ACELERA }
end

local rotas = {}
-- { ida = trechos, volta = trechos, tIda, tVolta } de um veículo do lote `n`.
function RegrasEntregas.rota(chave: string, n: number): any
	local nome = chave .. n
	if rotas[nome] then
		return rotas[nome]
	end
	local q = RegrasEntregas.porChave[chave]
	local a = math.rad(GRAUS)
	local mx, mz = math.cos(a) * RegrasEntregas.CENTRAL.raio, math.sin(a) * RegrasEntregas.CENTRAL.raio
	-- onde a pista da estrada cruza a linha que atravessa o prédio
	local function cruza(estrada: number, x: number): (number, number)
		local b = math.rad((estrada - 1) * PASSO)
		local ex, ez = math.sin(b), -math.cos(b) -- o eixo x daquela estrada
		local ux, uz = math.sin(a), -math.cos(a) -- e o do prédio
		local t = (x - mx * ex - mz * ez) / (ux * ex + uz * ez)
		return mx + ux * t, mz + uz * t
	end
	local function ponto(x: number, z: number)
		return { noMundo(n, x, z) }
	end
	local function dobrar(p, x: number, z: number, nx: number, nz: number)
		local cx, cz = noMundo(n, x, z)
		quina(p, cx, cz, q.raio, noMundo(n, nx, nz))
	end

	local ida, volta, frente, re = {}, {}, nil, nil
	if chave == "bike" then
		-- fica de frente para a calçada: sai de ré, empurrada, e volta de frente
		re = { ponto(q.x, q.z) }
		dobrar(re, q.x, -89, q.x + 20, -89)
		table.insert(re, ponto(q.x + q.raio + 3, -89))
		table.insert(ida, trecho(re, 5, true))
		frente = { ponto(q.x + q.raio + 3, -89) }
		dobrar(frente, q.pista, -89, q.pista, -120)
	else
		-- fica de frente para a rua: sai direto; na volta, passa da vaga e entra de ré
		frente = { ponto(q.x, q.z) }
		dobrar(frente, q.x, CORREDOR, 0, CORREDOR)
		dobrar(frente, q.pista, CORREDOR, q.pista, -120)
	end
	praca(frente, q, n, ENTRA)
	local x, z = cruza(ENTRA, -q.pista)
	quina(frente, x, z, 8, mx, mz)
	table.insert(frente, { mx, mz })
	table.insert(ida, trecho(frente, q.vel))

	frente = { { mx, mz } }
	x, z = cruza(SAI, q.pista)
	quina(frente, x, z, 8, noMundo(SAI, q.pista, -LONGE))
	praca(frente, q, SAI, n)
	if chave == "bike" then
		dobrar(frente, -q.pista, -94, q.x, -94)
		dobrar(frente, q.x, -94, q.x, q.z)
		table.insert(frente, ponto(q.x, q.z))
		table.insert(volta, trecho(frente, q.vel))
	else
		local para = -q.pista - q.raio - q.meio - 1
		dobrar(frente, -q.pista, CORREDOR, para, CORREDOR)
		table.insert(frente, ponto(para, CORREDOR))
		table.insert(volta, trecho(frente, q.vel))
		re = { ponto(para, CORREDOR) }
		dobrar(re, q.x, CORREDOR, q.x, q.z)
		table.insert(re, ponto(q.x, q.z))
		table.insert(volta, trecho(re, DE_RE, true))
	end
	local function soma(lista): number
		local t = 0
		for _, k in lista do
			t += k.tempo
		end
		return t
	end
	rotas[nome] = { ida = ida, volta = volta, tIda = soma(ida), tVolta = soma(volta) }
	return rotas[nome]
end

-- O ponto a `d` studs do começo; antes do começo e depois do fim, segue reto.
local function em(k: Trecho, d: number): (number, number)
	local a, b = 1, #k.p
	while b - a > 1 do
		local meio = (a + b) // 2
		if k.d[meio] <= d then
			a = meio
		else
			b = meio
		end
	end
	local p, r = k.p[a], k.p[b]
	local t = (d - k.d[a]) / (k.d[b] - k.d[a])
	return p[1] + (r[1] - p[1]) * t, p[2] + (r[2] - p[2]) * t
end

-- Quanto já andou depois de `t` segundos: acelera, segue e freia.
local function andou(k: Trecho, t: number): number
	t = math.clamp(t, 0, k.tempo)
	local rampa = k.vel / ACELERA
	if t < rampa then
		return ACELERA * t * t / 2
	elseif t > k.tempo - rampa then
		return k.comp - ACELERA * (k.tempo - t) ^ 2 / 2
	end
	return k.vel * (t - rampa / 2)
end

-- Onde está o veículo que saiu em `s` e volta em `f`: x, z do meio dele, para onde aponta (dx, dz) e quanto andou.
-- nil = dentro da Central. Os dois eixos seguem o caminho; por isso ele entra na curva como um carro de verdade.
function RegrasEntregas.onde(chave: string, n: number, s: number, f: number, agora: number): (number?, number, number, number, number)
	local r = RegrasEntregas.rota(chave, n)
	local lista, t = r.ida, agora - s
	if t >= r.tIda then
		lista, t = r.volta, agora - (f - r.tVolta)
		if t < 0 then
			return nil, 0, 0, 0, 0
		end
	end
	local k
	for i, outro in lista do
		k = outro
		if t < k.tempo or i == #lista then
			break
		end
		t -= k.tempo
	end
	local meio, d = RegrasEntregas.porChave[chave].meio, andou(k, t)
	local x1, z1 = em(k, d + meio)
	local x2, z2 = em(k, d - meio)
	local c = 1 / math.sqrt((x1 - x2) ^ 2 + (z1 - z2) ^ 2) * (if k.re then -1 else 1)
	return (x1 + x2) / 2, (z1 + z2) / 2, (x1 - x2) * c, (z1 - z2) * c, if k.re then -d else d
end

-- Altura do chão por onde eles passam: praça de pedra, asfalto da Central (por cima da calçada) ou da estrada.
function RegrasEntregas.chao(x: number, z: number): number
	local c, a = RegrasEntregas.CENTRAL, math.rad(GRAUS)
	local fora, lado = x * math.cos(a) + z * math.sin(a), math.abs(x * math.sin(a) - z * math.cos(a))
	if lado < c.acesso and math.abs(fora - c.raio) < c.larg / 2 then
		return c.alto
	end
	for n, s in RegrasEntregas.ESTRADAS do
		local b = math.rad((n - 1) * PASSO)
		local r, q = x * math.cos(b) + z * math.sin(b), (x * math.sin(b) - z * math.cos(b)) * s
		if q > c.boca[1] and q < c.boca[2] and r > c.boca[3] and r < c.boca[4] then
			return c.alto
		end
	end
	return if x * x + z * z < (Mapa.PRACA + 1) ^ 2 then 0.5 else 0.33
end

-- Onde ele fica parado, do mesmo jeito.
function RegrasEntregas.vaga(chave: string, n: number): (number, number, number, number)
	local q = RegrasEntregas.porChave[chave]
	local x, z = noMundo(n, q.x, q.z)
	local a = math.rad((n - 1) * PASSO)
	local s = if chave == "bike" then 1 else -1
	return x, z, math.cos(a) * s, math.sin(a) * s
end

return RegrasEntregas
