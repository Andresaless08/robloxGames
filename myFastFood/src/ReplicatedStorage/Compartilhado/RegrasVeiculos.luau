-- Carro e bicicleta do jogador, a loja da praça e os pedidos urgentes. Só contas: servidor e aparelho usam as mesmas.
local Mapa = require(script.Parent:WaitForChild("Mapa"))
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local RegrasVeiculos = {
	nome = "veiculos", -- a chave no salvamento (d.extra.veiculos): nunca mude
	IDS = {},
	LISTA = { pegar_urgente = { gesto = "balcao", figura = "hamburguer" } },
	ITENS = { urgente = { icone = "hamburguer" } }, -- as caixinhas do pedido urgente
	TEXTOS = {
		["hud.vehicles"] = { en = "Ride", pt = "Veículos" },
		["vehicles.title"] = { en = "Bikes & Cars", pt = "Bicicletas e carros" },
		["vehicles.open"] = { en = "Bikes & cars", pt = "Bicicletas e carros" },
		["vehicles.bicicleta"] = { en = "Bike", pt = "Bicicleta" },
		["vehicles.carro"] = { en = "Car", pt = "Carro" },
		["vehicles.about_bicicleta"] = { en = "2x faster than walking", pt = "2x mais rápida que andar" },
		["vehicles.about_carro"] = { en = "3x faster. Takes 3 friends!", pt = "3x mais rápido. Leva 3 amigos!" },
		["vehicles.buy"] = { en = "Buy", pt = "Comprar" },
		["vehicles.call"] = { en = "Call", pt = "Chamar" },
		["vehicles.put_away"] = { en = "Put away", pt = "Guardar" },
		["vehicles.at_shop"] = { en = "At the shop", pt = "Na loja" },
		["vehicles.drive"] = { en = "Drive", pt = "Dirigir" },
		["vehicles.ride"] = { en = "Get in", pt = "Entrar" },
		["vehicles.leave"] = { en = "Get off", pt = "Descer" },
		["vehicles.go_shop"] = { en = "Go to the Vehicle Shop in the plaza!", pt = "Vá à Loja de Veículos, na praça!" },
		["vehicles.unlocked"] = { en = "New at the Vehicle Shop: {item}!", pt = "Novidade na Loja de Veículos: {item}!" },
		["vehicles.bought"] = { en = "It's yours! Call it anytime.", pt = "É seu! Chame quando quiser." },
		["vehicles.here"] = { en = "Your ride is here!", pt = "Seu veículo chegou!" },
		["vehicles.no_space"] = { en = "No space here. Try the road!", pt = "Aqui não cabe. Tente na estrada!" },
		["vehicles.stand_up"] = { en = "Get off first!", pt = "Desça primeiro!" },
		["vehicles.back"] = { en = "Your ride went back home", pt = "Seu veículo voltou para casa" },
		["vehicles.wait_stop"] = { en = "Wait for it to stop!", pt = "Espere parar!" },
		["vehicles.full"] = { en = "No seats left!", pt = "Não tem mais lugar!" },

		["job.pegar_urgente"] = { en = "Take order", pt = "Pegar pedido" },
		["guide.urgent_take"] = { en = "Take the urgent order from the counter", pt = "Pegue o pedido urgente no balcão" },
		["guide.urgent_go"] = { en = "Hurry! Take the burgers to the arrow", pt = "Corra! Leve os hambúrgueres até a seta" },
		["urgent.title"] = { en = "URGENT ORDER", pt = "PEDIDO URGENTE" },
		["urgent.to_plaza"] = { en = "{n} burgers to the plaza", pt = "{n} hambúrgueres para a praça" },
		["urgent.to_lot"] = { en = "{n} burgers to Lot {m}", pt = "{n} hambúrgueres para o Lote {m}" },
		["urgent.go"] = { en = "GO!", pt = "VAMOS!" },
		["urgent.done"] = { en = "Delivered! +${n}", pt = "Entregue! +${n}" },
		["urgent.late"] = { en = "Too late! The burgers are back on the counter", pt = "Acabou o tempo! Os hambúrgueres voltaram ao balcão" },
		["urgent.back"] = { en = "The burgers are back on the counter", pt = "Os hambúrgueres voltaram ao balcão" },
	},
}

------------------------------------------------------------------ o que se compra

-- `id` vai para o salvamento: nunca mude. O modelo é Moldes["veiculo_" .. id]; a velocidade está nos atributos dele.
RegrasVeiculos.TIPOS = {
	{ id = "bicicleta", preco = Numeros.meuVeiculoPreco[1], fama = Numeros.meuVeiculoFama[1] },
	{ id = "carro", preco = Numeros.meuVeiculoPreco[2], fama = Numeros.meuVeiculoFama[2] },
}
-- O número da cor vai para o salvamento: só acrescente no fim. p = pintura, s = banco.
RegrasVeiculos.CORES = {
	{ p = "#C8452F", s = "#FFF0D8" },
	{ p = "#1F8A84", s = "#FFF0D8" },
	{ p = "#F4A63A", s = "#7A543C" },
	{ p = "#3E7FC4", s = "#F8F8FA" },
	{ p = "#3B4048", s = "#C9A25A" },
}

function RegrasVeiculos.tipo(id: any): any
	for _, t in RegrasVeiculos.TIPOS do
		if t.id == id then
			return t
		end
	end
	return nil
end

function RegrasVeiculos.cor(v: any): number
	return if type(v) == "number" and RegrasVeiculos.CORES[v] then v else 1
end

-- Do que veio da nuvem (ou nil) para o que o jogo usa: tem[id] = número da cor. Cor estragada não tira o veículo.
function RegrasVeiculos.ler(v: any): any
	local salvo = if type(v) == "table" and type(v.tem) == "table" then v.tem else {}
	local tem = {}
	for _, t in RegrasVeiculos.TIPOS do
		if salvo[t.id] then
			tem[t.id] = RegrasVeiculos.cor(salvo[t.id])
		end
	end
	return { tem = tem }
end

------------------------------------------------------------------ lugares

local METADE = Mapa.LOTE / 2
local BARREIRA = -METADE - Mapa.CALCADA -- no eixo do lote; daqui para dentro, nenhum veículo

local function naPraca(graus: number, raio: number): Vector3
	return Vector3.new(math.cos(math.rad(graus)) * raio, 0, math.sin(math.rad(graus)) * raio)
end

RegrasVeiculos.LOJA = naPraca(180 / Mapa.LOTES, 56) -- em frente à porta
RegrasVeiculos.PERTO_DA_LOJA = 40

-- Em que lote ou caminho está um ponto: número do lote do lado, e se já é o terreno dele ou o estacionamento.
-- "dentro" = depois da barreira; "vagas" = estacionamento; "rua" = o resto.
function RegrasVeiculos.zona(p: Vector3): (number, string)
	local volta = 360 / Mapa.LOTES
	local n = math.floor(math.deg(math.atan2(p.Z, p.X)) / volta + 0.5) % Mapa.LOTES + 1
	local z = Mapa.noLote(n, p).Z
	return n, if z > BARREIRA then "dentro" elseif z > -METADE - Mapa.ESTACIONAMENTO.Z then "vagas" else "rua"
end

-- As vagas de cada tipo no estacionamento do lote, no mundo, já de frente para a estrada: é só acelerar.
function RegrasVeiculos.vagas(lote: number, id: string): { CFrame }
	local g, lista = Mapa.lote(lote), {}
	if id == "carro" then
		for _, v in Mapa.VAGAS do
			table.insert(lista, g * CFrame.new(v))
		end
	else -- entre os ganchos de bicicleta (montar-mapa, "BikeRack")
		for k = 0, 3 do
			table.insert(lista, g * CFrame.new(-40.4, 0, BARREIRA - 4.6 - k * 3.2) * CFrame.Angles(0, -math.pi / 2, 0))
		end
	end
	return lista
end

------------------------------------------------------------------ pedido urgente

-- Quem leva chega a pé ou no veículo. `lote` = no estacionamento dele; sem lote = na praça. As marcas ficam fora do
-- caminho do delivery (a roda da praça e a faixa atrás das vagas): montar-mapa confere.
RegrasVeiculos.DESTINOS = {} :: { { onde: Vector3, lote: number? } }
for _, q in { { 0, 27.5 }, { 30, 48 }, { 90, 27.5 }, { 180, 27.5 }, { 210, 48 }, { 270, 27.5 } } do
	table.insert(RegrasVeiculos.DESTINOS, { onde = naPraca(q[1], q[2]) })
end
for n = 1, Mapa.LOTES do
	table.insert(RegrasVeiculos.DESTINOS, { onde = Mapa.lote(n) * Vector3.new(0, 0, -METADE - 25), lote = n })
end
RegrasVeiculos.MARCA = 4 -- raio do círculo no chão
RegrasVeiculos.CHEGOU = 10 -- basta chegar a isto do meio dela: de carro, não precisa subir em cima

-- Studs do balcão (x, z no lote) até o destino: sai pela frente, segue a estrada e contorna o meio da praça.
function RegrasVeiculos.caminho(lote: number, x: number, z: number, destino: number): number
	local d = RegrasVeiculos.DESTINOS[destino]
	local frente = Mapa.lote(lote) * Vector3.new(0, 0, -METADE)
	local fora = if d.lote then Mapa.FRENTE + d.onde.Magnitude else (d.onde - frente).Magnitude
	return math.abs(x) + z + METADE + fora + 15
end

-- Segundos: até quando paga tudo, quando o bônus acaba e quando o pedido termina.
-- A pé dá sempre, e quem corre ainda pega parte do bônus; de carro ele sai quase inteiro (testar-veiculos confere).
function RegrasVeiculos.tempos(caminho: number): (number, number, number)
	local aPe = caminho / 16
	return 8 + caminho / 45, 4 + aPe, math.ceil(30 + aPe * 1.5)
end

-- `fase` = 1 a 5 (Progresso.fase). `gasto` = segundos desde que pegou.
function RegrasVeiculos.paga(n: number, fase: number, caminho: number, gasto: number): number
	local cheio, zero = RegrasVeiculos.tempos(caminho)
	local bonus = Numeros.urgenteRapidez / 100 * math.clamp((zero - gasto) / (zero - cheio), 0, 1)
	return math.floor(n * Numeros.valorPedido[fase] * Numeros.urgentePaga * (1 + bonus) + 0.5)
end

------------------------------------------------------------------ o botão e a seta

-- e.veiculos.urgente (o servidor publica): etapa = "oferta", "pegar" ou "levar"; n, destino, x, z (onde pegar), quem...
local function urgente(e: any): any
	return e.veiculos and e.veiculos.urgente
end

RegrasVeiculos.LUGARES = {
	urgent_pickup = function(e)
		local u = urgente(e)
		return if u and u.etapa == "pegar" then { x = u.x, z = u.z, alto = 6 } else nil
	end,
}

function RegrasVeiculos.qual(e: any, id: string, _uid: string, mao: any, cabe: number): string?
	local u = urgente(e)
	if id == "urgent_pickup" and u and u.etapa == "pegar" and mao.item == nil and cabe >= u.n and e.k.lanches >= u.n then
		return "pegar_urgente"
	end
	return nil
end

function RegrasVeiculos.guiaAntes(e: any, mao: any): (string?, string?)
	if mao.item == "urgente" then
		return "guide.urgent_go" -- a seta é de TelaVeiculos: vale também na rua e no lote dos outros
	elseif RegrasVeiculos.qual(e, "urgent_pickup", "", mao, math.huge) then
		return "guide.urgent_take", "urgent_pickup"
	end
	return nil
end

return RegrasVeiculos
