-- Cardápio que cresce, Hora do Movimento, crítico, desafio da semana e pedido especial. Só contas: servidor e aparelho usam as mesmas.
-- O que o servidor publica em e.eventos (tabela nova a cada mudança; as horas são as do servidor):
--   proximo  quando começa o próximo movimento (nil: ainda não há)
--   mov      { de, ate, felizes }: avisado, ou acontecendo a partir de `de`
--   critico  { de, aqui }: avisado, ou já no restaurante
--   festa    { n, falta, valor, ate, aceita, aqui, pressa }: o pedido especial; antes de `aceita`, é só a oferta
local Numeros = require(script.Parent:WaitForChild("Numeros"))
local Progresso = require(script.Parent:WaitForChild("Progresso"))

local RegrasEventos = {
	nome = "eventos", -- a chave no salvamento (d.extra.eventos): nunca mude
	TEXTOS = { -- [código] = { en = , pt = }
		["hud.events"] = { en = "Events", pt = "Eventos" },
		["events.title"] = { en = "Events and Menu", pt = "Eventos e Cardápio" },
		["events.fame"] = { en = "Starts at fame {n}", pt = "Começa na fama {n}" },

		["rush.name"] = { en = "Rush Hour", pt = "Hora do Movimento" },
		["rush.soon"] = { en = "Rush Hour in {n} s!", pt = "Movimento em {n} s!" },
		["rush.now"] = { en = "RUSH HOUR  {t}  ·  {n} happy", pt = "MOVIMENTO  {t}  ·  {n} felizes" },
		["rush.next"] = { en = "Next one in {t}", pt = "O próximo é em {t}" },
		["rush.best"] = { en = "Your best: {n} happy customers", pt = "Seu recorde: {n} clientes felizes" },
		["rush.over"] = { en = "Rush Hour: {s} served, {n} happy! +${m}", pt = "Movimento: {s} servidos, {n} felizes! +${m}" },
		["rush.over_none"] = { en = "Rush Hour is over. Get ready for the next!", pt = "Fim do movimento. Prepare-se para o próximo!" },

		["critic.name"] = { en = "Food critic", pt = "Crítico de comida" },
		["critic.soon"] = { en = "A food critic is coming!", pt = "Um crítico está chegando!" },
		["critic.here"] = { en = "The critic is here! Serve fast", pt = "O crítico chegou! Atenda rápido" },
		["critic.happy"] = { en = "The critic loved it! +{n} fame points", pt = "O crítico adorou! +{n} pontos de fama" },
		["critic.sad"] = { en = "The critic will try again another day", pt = "O crítico volta outro dia" },
		["critic.stamps"] = { en = "Critic stamps: {n}", pt = "Selos do crítico: {n}" },
		["critic.how"] = { en = "Serve him while he is happy", pt = "Atenda enquanto ele está feliz" },

		["party.name"] = { en = "Birthday party", pt = "Festa de aniversário" },
		["party.offer"] = { en = "{n} burgers for a party? You get ${m}", pt = "{n} hambúrgueres para a festa? Você ganha ${m}" },
		["party.yes"] = { en = "Yes!", pt = "Sim!" },
		["party.no"] = { en = "No", pt = "Não" },
		["party.pill"] = { en = "Party: {n} burgers left  ·  {t}", pt = "Festa: faltam {n}  ·  {t}" },
		["party.done"] = { en = "Happy birthday! +${m}", pt = "Feliz aniversário! +${m}" },
		["party.some"] = { en = "The party paid for {n} burgers: +${m}", pt = "A festa pagou {n} hambúrgueres: +${m}" },
		["party.none"] = { en = "The party left. No problem!", pt = "A festa foi embora. Sem problema!" },
		["party.gone"] = { en = "This order is gone", pt = "Este pedido já passou" },
		["job.entregar_festa"] = { en = "Give to the party", pt = "Entregar à festa" },
		["guide.party"] = { en = "Take burgers to the party on the sidewalk", pt = "Entregue os hambúrgueres da festa, na calçada" },

		["week.name"] = { en = "Weekly challenge", pt = "Desafio da semana" },
		["week.prize"] = { en = "Prize: ${m} and a trophy", pt = "Prêmio: ${m} e um troféu" },
		["week.done"] = { en = "Done! New one in {t}", pt = "Feito! Outro em {t}" },
		["week.left"] = { en = "Ends in {t}", pt = "Acaba em {t}" },
		["week.won"] = { en = "Weekly challenge done! +${m} and a trophy", pt = "Desafio da semana feito! +${m} e um troféu" },
		["week.trophies"] = { en = "Trophies: {n}", pt = "Troféus: {n}" },
		["weekgoal.servir"] = { en = "Serve {n} burgers", pt = "Sirva {n} hambúrgueres" },
		["weekgoal.felizes"] = { en = "Make {n} customers happy", pt = "Deixe {n} clientes felizes" },
		["weekgoal.ganhar"] = { en = "Earn ${n}", pt = "Ganhe ${n}" },
		["weekgoal.movimentos"] = { en = "Finish {n} Rush Hours", pt = "Complete {n} Movimentos" },
		["weekgoal.festas"] = { en = "Serve {n} parties", pt = "Atenda {n} festas" },
		["time.days"] = { en = "{d} d {h} h", pt = "{d} d {h} h" },

		["menu.new"] = { en = "NEW ON THE MENU!", pt = "NOVO NO CARDÁPIO!" },
		["menu.pays"] = { en = "Each customer now pays ${n}", pt = "Cada cliente agora paga ${n}" },
		["menu.pays_same"] = { en = "The best burger in town!", pt = "O melhor hambúrguer da cidade!" },
		["menu.have"] = { en = "On your menu", pt = "No seu cardápio" },
		["menu.fame"] = { en = "Unlocks at fame {n}", pt = "Libera na fama {n}" },
		["menu.then"] = { en = "Customers will pay ${n}", pt = "O cliente vai pagar ${n}" },
		["menu.classic"] = { en = "Burger", pt = "Hambúrguer" },
		["menu.soda"] = { en = "Soda", pt = "Refrigerante" },
		["menu.fries"] = { en = "French fries", pt = "Batata frita" },
		["menu.cheese"] = { en = "Cheeseburger", pt = "Cheeseburger" },
		["menu.shake"] = { en = "Milkshake", pt = "Milk-shake" },
		["menu.golden"] = { en = "Golden double burger", pt = "Hambúrguer duplo dourado" },
	},
	LISTA = { -- tarefas do botão, como em Tarefas.LISTA; `figura` = ícone
		entregar_festa = { segundos = 0.8, gesto = "balcao", figura = "hamburguer", entrega = true },
	},
	LUGARES = {}, -- lugares fixos fora da planta, em medidas do lote
	IDS = {}, -- itens do Catalogo onde quem decide o botão é `qual`, daqui
	ITENS = {}, -- o que mais se leva na mão
}

-- Quem veio buscar o pedido especial espera na calçada, ao lado do portão: nenhuma parede tapa.
RegrasEventos.FESTA = { x = 13.8, z = -63.8 }
function RegrasEventos.LUGARES.evento_festa(e: any): any
	local festa = e.eventos and e.eventos.festa
	return if festa and festa.aqui then { x = RegrasEventos.FESTA.x, z = RegrasEventos.FESTA.z, alto = 6 } else nil
end

function RegrasEventos.qual(e: any, _id: string, _uid: string, _mao: any, _cabe: number): string?
	local festa = e.eventos and e.eventos.festa
	return if festa and festa.aqui and festa.falta > 0 and e.k.lanches > 0 then "entregar_festa" else nil
end

-- A seta manda entregar à festa quando sobra hambúrguer além do que o caixa pede, ou quando falta pouco tempo.
-- Com algo na mão, primeiro isso; o pedido urgente tem menos tempo que a festa.
function RegrasEventos.guiaAntes(e: any, mao: any): (string?, string?)
	local festa = e.eventos and e.eventos.festa
	local urgente = e.veiculos and e.veiculos.urgente
	if festa and festa.aqui and festa.falta > 0 and not mao.item and not (urgente and urgente.etapa == "pegar") then
		local sobra = e.k.lanches - (if festa.pressa then 0 else e.m.pede or 0)
		if sobra >= (if festa.pressa then 1 else math.min(festa.falta, 3)) then
			return "guide.party", "evento_festa"
		end
	end
	return nil
end

-- Quantos a cozinha deixa prontos a mais (Tarefas.procura): os que a festa aceita ainda espera.
function RegrasEventos.procura(e: any): number
	local festa = e.eventos and e.eventos.festa
	return if festa and festa.aceita then festa.falta else 0
end

------------------------------------------------------------------ cardápio

-- Uma novidade por fama inteira. É o motivo de o preço do pedido subir (Numeros.valorPedido): não cobra nada a mais.
-- O desenho é o molde "menu_<item>".
RegrasEventos.CARDAPIO = {
	{ item = "classic", fama = 0 },
	{ item = "soda", fama = 1, acompanha = true },
	{ item = "fries", fama = 2, acompanha = true },
	{ item = "cheese", fama = 3 },
	{ item = "shake", fama = 4, acompanha = true },
	{ item = "golden", fama = 5 },
}

-- O que a pessoa `k` do grupo de `uid` escolheu: o hambúrguer e o acompanhamento (nil antes da fama 1.0).
-- Sai do nome do boneco: todos os aparelhos veem o mesmo, sem o servidor mandar nada.
function RegrasEventos.escolha(fama: number, uid: string, k: number): (string, string?)
	local n = (tonumber(string.match(uid, "%d+")) or 0) + k
	local lanche, lados = "classic", {}
	for i, q in RegrasEventos.CARDAPIO do
		if Progresso.liberou(fama, q.fama) then
			if q.acompanha then
				table.insert(lados, q.item)
			elseif i > 1 and n % 3 == i % 3 then
				lanche = q.item
			end
		end
	end
	-- o mais novo aparece mais
	return lanche, lados[n % (#lados + 1)] or lados[#lados]
end

------------------------------------------------------------------ desafio da semana

local DIA = 86400
local SEMANA = 7 * DIA
local SEGUNDA = 4 * DIA -- a primeira segunda-feira depois da hora zero dos computadores (01/01/1970, quinta)

-- Que semana é (UTC, começa segunda 00:00), e quando ela acaba. `agora` = hora do servidor.
function RegrasEventos.semana(agora: number): (number, number)
	local n = (agora - SEGUNDA) // SEMANA
	return n, SEGUNDA + (n + 1) * SEMANA
end

-- 1234 vira 1200: número fácil de ler
local function redondo(n: number): number
	local casa = 10 ^ math.max(0, math.floor(math.log10(math.max(n, 1))) - 1)
	return math.max(1, math.floor(n / casa + 0.5) * casa)
end

local TIPOS = { "servir", "felizes", "ganhar", "movimentos", "festas" }
local function alvo(tipo: string, fase: number): number
	local servir = Numeros.desafioPorMinuto[fase] * Numeros.desafioMinutos
	if tipo == "servir" then
		return redondo(servir)
	elseif tipo == "felizes" then
		return redondo(servir * 0.6)
	elseif tipo == "ganhar" then
		return redondo(servir * Numeros.valorPedido[fase])
	elseif tipo == "movimentos" then
		return 6
	end
	return 2
end

-- As 3 metas da semana: as mesmas para todos; quanto, depende da fase da fama de quando a pessoa começou.
function RegrasEventos.metas(semana: number, fase: number): { { tipo: string, alvo: number } }
	local tipos, sorte = table.clone(TIPOS), (semana * 48271 + 11) % 2147483647
	local metas = {}
	for k = 1, 3 do
		sorte = (sorte * 16807) % 2147483647
		local tipo = table.remove(tipos, sorte % #tipos + 1) :: string
		metas[k] = { tipo = tipo, alvo = alvo(tipo, fase) }
	end
	return metas
end

function RegrasEventos.premio(fase: number): number
	return redondo(Numeros.desafioPorMinuto[fase] * Numeros.valorPedido[fase] * Numeros.desafioPremio)
end

------------------------------------------------------------------ salvamento

local function numero(v: any, padrao: number, menor: number, maior: number): number
	return if type(v) == "number" and v == v then math.clamp(v, menor, maior) else padrao
end

-- Do que veio da nuvem (ou nil) para o que o jogo usa. Confere tudo.
function RegrasEventos.ler(v: any): any
	v = if type(v) == "table" then v else {}
	local feito = {}
	for _, tipo in TIPOS do
		feito[tipo] = numero(type(v.feito) == "table" and v.feito[tipo], 0, 0, 1e12)
	end
	return {
		critico = numero(v.critico, Numeros.criticoMinutos[1] * 60, 0, Numeros.criticoMinutos[2] * 60), -- segundos de jogo até o próximo
		selos = math.floor(numero(v.selos, 0, 0, 1e6)), -- do crítico
		trofeus = math.floor(numero(v.trofeus, 0, 0, 1e6)), -- de desafios da semana
		recorde = math.floor(numero(v.recorde, 0, 0, 1e6)), -- mais felizes num movimento
		semana = math.floor(numero(v.semana, -1, -1, 1e6)), -- a do desafio guardado; -1 = nenhum ainda
		fase = math.floor(numero(v.fase, 1, 1, 5)),
		feito = feito, -- [tipo de meta] = quanto já fez nesta semana
		pago = v.pago == true, -- o prêmio desta semana já saiu
	}
end

return RegrasEventos
