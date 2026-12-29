-- Testa o cardápio, a Hora do Movimento, o crítico, a festa e o desafio da semana, sem abrir o Studio:
--   lune run ferramentas/testar-eventos.luau      Uma parte só: ... testar-eventos.luau 3  (1 a 6)
-- A parte 3 compara a fama ganha com e sem eventos; o 2º número é quantos sorteios fazer (... 3 12 = demorado).
-- Um sorteio só varia muito (até uns 16% para quem está começando): para ajustar números, use 5 ou mais.
local process = require("@lune/process")
local B = require("./teste-base")
local Planta, Progresso, Numeros = B.carregar("Planta"), B.carregar("Progresso"), B.carregar("Numeros")
local Regras, Modulo, Tarefas = B.carregar("RegrasEventos"), B.carregar("ModuloEventos"), B.carregar("Tarefas")
local Salvo, Textos = B.carregar("Salvo"), B.carregar("Textos")
local confere = B.confere
local COMECO = 1.8e9 -- uma hora qualquer do servidor

local function todos(n)
	local equipe = {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = n
	end
	return equipe
end
local function comMesas(n)
	local p = Planta.inicial()
	for _, q in { { -42, -10 }, { -26, -10 }, { -42, 6 }, { -26, 6 }, { -42, -26 }, { 30, -10 }, { 46, -10 }, { 30, -26 }, { 46, -26 } } do
		n -= 1
		if n < 1 then
			break
		end
		Planta.por(p, "table", q[1], q[2], 0)
	end
	return p
end
-- os níveis mais altos que a fama deixa comprar
local function maximo(fama)
	local niveis = {}
	for _, m in Progresso.MELHORIAS do
		local q = Progresso.melhoria(niveis, m.chave)
		while q and Progresso.liberou(fama, q.fama) do
			niveis[m.chave] = Progresso.nivel(niveis, m.chave) + 1
			q = Progresso.melhoria(niveis, m.chave)
		end
	end
	return niveis
end

-- Um restaurante com os eventos ligados, como em Lotes.server. `caso`: fama, mesas, equipe, robo, semente, eventos
local function ligar(caso)
	local r = B.restaurante(comMesas(caso.mesas or 1), COMECO, { fama = caso.fama, equipe = table.clone(caso.equipe or {}), niveis = maximo(caso.fama), dinheiro = 2000, semente = caso.semente, bezerros = caso.fama >= 1 })
	local f = { d = { ganho = 0, forca = 0, extra = { eventos = Regras.ler(caso.salvo) } }, x = {}, salao = r.s, cozinha = r.c }
	local q = { r = r, f = f, t = COMECO, extra = 0, xpExtra = 0, recados = {}, caso = caso }
	local api = {
		fama = function()
			return caso.fama
		end,
		publicar = function(_, nome, valor)
			r.c.e[nome] = valor
		end,
		mandar = function() end,
		receber = function(_, valor, xp)
			valor = math.floor(valor + 0.5)
			q.extra += valor
			q.xpExtra += xp or 0
			f.d.ganho += valor
			return valor
		end,
		recado = function(_, codigo, valores)
			confere("texto do recado", Textos.tem(codigo), codigo)
			for nome in string.gmatch(Textos.t(codigo, "pt"), "{(%w+)}") do
				confere(`recado {codigo} completo`, valores and valores[nome] ~= nil, nome)
			end
			q.recados[codigo] = (q.recados[codigo] or 0) + 1
			q.ultimo = valores
		end,
	}
	Modulo.iniciar(api)
	if caso.eventos ~= false then
		Modulo.abrir(f, q.t)
	end
	-- `cada` roda a cada passo
	function q.andar(segundos, cada)
		for _ = 1, segundos * 10 do
			q.t += 0.1
			r.passo(q.t)
			if f.x.eventos then
				Modulo.iniciar(api) -- dois restaurantes no mesmo teste não se misturam
				Modulo.passo(f, q.t)
			end
			if cada then
				cada()
			end
			if caso.robo then
				local festa = f.x.eventos and f.x.eventos.festa
				if caso.aceita and festa and not festa.aceita then
					Modulo.PEDIDOS.festa(f, true)
				end
				if caso.aceita and q.t >= (r.livre or 0) and Regras.guiaAntes(r.c.e, { n = 0 }) then
					Modulo.FAZER.entregar_festa(f, f, "evento_festa", q.t)
					r.livre = q.t + 5
				end
				local ev = r.c.e.eventos -- o robô base só conhece a planta: a festa é feita aqui em cima
				r.c.e.eventos = nil
				B.robo(r, q.t)
				r.c.e.eventos = ev
			end
		end
	end
	return q
end

local PARTES = {}

PARTES[1] = function() -- regras: semana, metas, cardápio, salvo estragado
	-- 28/12/2026 é uma segunda-feira
	local segunda = 1798416000
	local n, fim = Regras.semana(segunda)
	confere("a semana começa segunda 00:00", Regras.semana(segunda - 1) == n - 1 and Regras.semana(segunda + 7 * 86400 - 1) == n, `{n}`)
	confere("a semana acaba na outra segunda", fim == segunda + 7 * 86400, `{fim}`)
	local vistas = {}
	for semana = n, n + 60 do
		for fase = 1, 5 do
			local metas, usados = Regras.metas(semana, fase), {}
			confere("3 metas", #metas == 3, `{#metas}`)
			for k, m in metas do
				confere("metas diferentes, e as mesmas para todos", not usados[m.tipo] and m.tipo == Regras.metas(semana, 1)[k].tipo, m.tipo)
				confere("meta tem texto e número", Textos.tem("weekgoal." .. m.tipo) and m.alvo >= 1 and m.alvo % 1 == 0, `{m.tipo} {m.alvo}`)
				usados[m.tipo], vistas[m.tipo] = true, true
			end
		end
	end
	for _, tipo in { "servir", "felizes", "ganhar", "movimentos", "festas" } do
		confere("toda meta aparece em alguma semana", vistas[tipo], tipo)
	end
	for _, lixo in { 0 / 0, -5, "oi", 1e300, math.huge, {}, false } do
		local d = Regras.ler({ critico = lixo, selos = lixo, trofeus = lixo, recorde = lixo, semana = lixo, fase = lixo, feito = { servir = lixo, ganhar = lixo }, pago = lixo })
		confere("salvo estragado: fase vale", d.fase >= 1 and d.fase <= 5 and d.fase % 1 == 0, `{d.fase}`)
		confere("salvo estragado: nunca negativo", d.selos >= 0 and d.trofeus >= 0 and d.recorde >= 0 and d.critico >= 0 and d.feito.servir >= 0 and d.feito.ganhar >= 0 and d.feito.festas == 0 and d.pago == false, tostring(lixo))
		confere("salvo estragado: tudo lido", type(Regras.ler(lixo)) == "table" and Regras.ler({ feito = lixo }).feito.servir == 0, tostring(lixo))
	end
	-- vai e volta pelo salvamento de verdade; quem salvou antes desta novidade também entra
	local d = Salvo.ler({ dinheiro = 10, extra = { eventos = { selos = 3, trofeus = 2, recorde = 9, semana = n, fase = 2, feito = { servir = 7 }, pago = true, critico = 99 } } })
	local volta = Salvo.ler(Salvo.copiar(d)).extra.eventos
	confere("salvar e voltar", volta.selos == 3 and volta.trofeus == 2 and volta.recorde == 9 and volta.semana == n and volta.fase == 2 and volta.feito.servir == 7 and volta.pago and volta.critico == 99, "mudou")
	confere("salvo antigo", Salvo.ler({ dinheiro = 10 }).extra.eventos.semana == -1, "não leu")
	-- cardápio
	for k, q in Regras.CARDAPIO do
		confere("um item por fama inteira", q.fama == k - 1 and Textos.tem("menu." .. q.item), q.item)
	end
	for fama = 0, 5 do
		local viu, novo = {}, Regras.CARDAPIO[fama + 1].item
		for uid = 1, 40 do
			local lanche, lado = Regras.escolha(fama, "c" .. uid, 0)
			viu[lanche] = true
			viu[lado or "nada"] = true
			local amigo, ladoDoAmigo = Regras.escolha(fama, "c" .. uid - 1, 1)
			confere("o da bandeja é o que ele come", amigo == lanche and ladoDoAmigo == lado, `c{uid}`)
		end
		confere(`fama {fama}: a novidade aparece`, viu[novo], novo)
		for k = fama + 2, 6 do
			confere(`fama {fama}: nada antes da hora`, not viu[Regras.CARDAPIO[k].item], Regras.CARDAPIO[k].item)
		end
	end
	confere("a festa sem número no nome", Regras.escolha(2, "festa", 3) == "classic", "")
end

PARTES[2] = function() -- cada acontecimento, passo a passo
	-- antes da fama 0.5 e com o salão sem funcionar, nada começa
	local q = ligar({ fama = 0.4, robo = true, semente = 7 })
	q.andar(700)
	confere("fama 0.4: nenhum evento", next(q.recados) == nil and q.r.c.e.eventos.proximo == nil and q.f.d.extra.eventos.semana == -1, "teve")

	-- a festa: aceita, entregue em partes, paga uma vez
	q = ligar({ fama = 1.2, mesas = 3, equipe = todos(1), semente = 7 })
	local x, k = q.f.x.eventos, q.r.c.e.k
	q.andar(400)
	confere("fama 1.2: primeiro movimento", (q.recados["rush.over"] or 0) + (q.recados["rush.over_none"] or 0) == 1, "não teve")
	confere("movimento conta para o desafio", q.f.d.extra.eventos.feito.movimentos <= 1, "")
	local function ofertar()
		x.mov, x.critico, x.festa, x.proximo, x.festaEm = nil, nil, nil, q.t + 400, q.t
		q.andar(0.2)
		confere("a oferta aparece", x.festa and not x.festa.aceita, "não apareceu")
		return x.festa
	end
	local festa = ofertar()
	confere("ainda não há o que entregar", Tarefas.qual(q.r.c.e, "evento_festa", "evento_festa", { n = 0 }, 5) == nil and Tarefas.fixo(q.r.c.e, "evento_festa") == nil, "")
	confere("entregar antes de aceitar não faz nada", Modulo.FAZER.entregar_festa(q.f, q.f, "", q.t) == "party.gone", "")
	confere("aceitou", Modulo.PEDIDOS.festa(q.f, true) == nil and festa.aceita, "")
	confere("não aceita duas vezes", Modulo.PEDIDOS.festa(q.f, true) == "party.gone", "")
	q.andar(30)
	confere("a pessoa chegou na calçada", festa.aqui and Tarefas.fixo(q.r.c.e, "evento_festa") == Regras.FESTA.x, "")
	local boneco = q.r.cenas.festa
	confere("mostra o pedido", boneco and boneco.balao == "pedido" and boneco.n == festa.n and boneco.v == "party", "")
	-- entrega em duas vezes; no meio, salva: o que ela já tem volta para o balcão
	k.lanches = 3
	local extra = q.extra
	confere("o botão aparece", Tarefas.qual(q.r.c.e, "evento_festa", "evento_festa", { n = 0 }, 5) == "entregar_festa", "")
	Modulo.FAZER.entregar_festa(q.f, q.f, "", q.t)
	confere("entregou o que havia", festa.falta == festa.n - 3 and k.lanches == 0 and q.extra == extra, `{festa.falta}`)
	local maos = {}
	Modulo.guardar(q.f, maos)
	confere("salvar no meio não perde hambúrguer", #maos == 1 and maos[1].item == "lanche" and maos[1].n == 3, "")
	k.lanches = 20
	Modulo.FAZER.entregar_festa(q.f, q.f, "", q.t)
	confere("leva só o que carrega", festa.falta == festa.n - 8 and k.lanches == 20 - 5, `{festa.falta} {k.lanches}`)
	confere("festa completa paga o combinado, uma vez", q.recados["party.done"] == 1 and q.extra == extra + festa.valor and x.festa == nil, `{q.extra - extra}`)
	confere("vale mais que vender no caixa", festa.valor > festa.n * q.r.s:valor(), "")
	Modulo.FAZER.entregar_festa(q.f, q.f, "", q.t)
	confere("depois de pronta, nada", q.extra == extra + festa.valor and k.lanches == 15, "")
	q.andar(25)
	confere("foi embora", q.r.cenas.festa == nil, "ficou")

	-- recusada, esquecida e pela metade: ninguém perde nada
	local feitas = q.f.d.extra.eventos.feito.festas
	extra = q.extra
	ofertar()
	Modulo.PEDIDOS.festa(q.f, false)
	confere("recusou: sumiu, sem perder nada", x.festa == nil and q.extra == extra and not q.recados["party.none"], "")
	ofertar()
	q.andar(41)
	confere("não respondeu: a oferta some", x.festa == nil and q.extra == extra, "")
	festa = ofertar()
	Modulo.PEDIDOS.festa(q.f, true)
	q.andar(30)
	k.lanches = 2
	Modulo.FAZER.entregar_festa(q.f, q.f, "", q.t)
	local entregues = festa.n - festa.falta
	q.andar(Numeros.festaTempo)
	confere("pela metade: paga o preço de sempre", q.recados["party.some"] == 1 and q.extra - extra >= entregues * q.r.s:valor(), `{entregues} por {q.extra - extra}`)
	confere("pela metade não conta como festa", q.f.d.extra.eventos.feito.festas == feitas, "")
	festa = ofertar()
	Modulo.PEDIDOS.festa(q.f, true)
	Modulo.fechar(q.f)
	confere("fechou o lote no meio: o boneco sai", q.r.cenas.festa == nil and q.f.x.eventos == nil, "")
	confere("pedido sem lote não quebra", Modulo.PEDIDOS.festa(q.f, true) == "party.gone", "")

	-- o crítico: feliz dá fama e selo; furioso não tira nada
	for _, caso in { { "feliz", 10 }, { "furioso", -1000 } } do
		q = ligar({ fama = 1.2, mesas = 3, equipe = todos(1), semente = 7, salvo = { critico = 1 } })
		x = q.f.x.eventos
		local veio = false
		q.andar(280, function()
			q.r.c.e.k.lanches = 10
			local grupo = x.critico and x.critico.grupo
			if grupo then
				veio = grupo.pessoas[1].v == "critic" and #grupo.pessoas == 1
				if grupo.espera and caso[1] == "furioso" then
					grupo.espera = { q.t - 1000, 1, 2 }
				end
			end
		end)
		local d = q.f.d.extra.eventos
		confere(`crítico {caso[1]}: veio, sozinho`, veio and x.critico == nil, "não veio")
		confere(`crítico {caso[1]}: outro só daqui a uns 45 min ou mais`, d.critico > (Numeros.criticoMinutos[1] - 5) * 60, `{d.critico}`)
		if caso[1] == "feliz" then
			confere("crítico feliz: selo e fama", d.selos == 1 and q.xpExtra == Numeros.criticoClientes[2] * Numeros.famaXp[2] and q.recados["critic.happy"] == 1, `{d.selos} {q.xpExtra}`)
		else
			confere("crítico furioso: nada de ruim", d.selos == 0 and q.xpExtra == 0 and q.extra == 0 and q.recados["critic.sad"] == 1, `{q.xpExtra}`)
		end
	end

	-- no meio do ensino, nada começa
	for _, c in { { 0.6, { servir = true }, false }, { 0.6, { servir = true, pao = true, mesa = true, carne = true, contratar = true }, true }, { 1.2, { servir = true }, true } } do
		q = ligar({ fama = c[1], mesas = 2, semente = 7 })
		q.f.d.extra.amigos = { feitos = c[2] }
		q.andar(600)
		confere(`ensino na fama {c[1]}: movimento {c[3]}`, (q.recados["rush.over"] or q.recados["rush.over_none"]) ~= nil == c[3], "")
	end
	-- a cozinha faz mais para a festa aceita; a seta deixa passar o urgente e o que está na mão
	local e = { k = { lanches = 6 }, m = { pede = 1 }, eventos = { festa = { aceita = true, aqui = true, falta = 5 } } } :: any
	confere("seta para a festa", select(2, Regras.guiaAntes(e, { n = 0 })) == "evento_festa" and Regras.procura(e) == 5, "")
	confere("com algo na mão, não", Regras.guiaAntes(e, { item = "trigo", n = 1 }) == nil, "")
	e.veiculos = { urgente = { etapa = "pegar" } }
	confere("com urgente, não", Regras.guiaAntes(e, { n = 0 }) == nil, "")
	e.eventos.festa.aceita = nil
	confere("oferta não muda a cozinha", Regras.procura(e) == 0, "")

	-- desafio: o prêmio sai uma vez; semana nova zera; relógio atrasado não paga de novo; número estragado se conserta
	q = ligar({ fama = 1.2, mesas = 3, semente = 7 })
	q.andar(1)
	local d = q.f.d.extra.eventos
	local semana = Regras.semana(q.t)
	confere("desafio começou na fase de agora", d.semana == semana and d.fase == 2 and not d.pago, `{d.semana} {d.fase}`)
	local function completar()
		for _, meta in Regras.metas(d.semana, d.fase) do
			d.feito[meta.tipo] = meta.alvo
		end
		q.f.x.eventos.mudouDesafio = true
		q.andar(1)
	end
	completar()
	local premio = Regras.premio(2)
	confere("prêmio e troféu", d.pago and d.trofeus == 1 and q.extra == premio, `{q.extra}, esperava {premio}`)
	completar()
	q.f.d.extra.eventos = Regras.ler(d) -- saiu e voltou
	d = q.f.d.extra.eventos
	completar()
	confere("só sai uma vez", d.trofeus == 1 and q.extra == premio, `{d.trofeus}`)
	q.t -= 7 * 86400
	completar()
	confere("servidor com o relógio atrasado não paga de novo", d.trofeus == 1 and d.pago, `{d.trofeus}`)
	q.t += 14 * 86400
	q.andar(1)
	confere("semana nova zera", d.semana == semana + 1 and not d.pago and d.feito.ganhar == 0 and d.trofeus == 1, `{d.feito.ganhar}`)
	d.semana = 1e6
	q.andar(1)
	confere("semana estragada se conserta", d.semana == semana + 1, `{d.semana}`)
end

-- fama ganha com os eventos e sem eles. As médias por hora também servem à parte 4.
local CASOS = {
	{ nome = "0.5, sozinho", fama = 0.5, mesas = 2, robo = true },
	{ nome = "0.5, campo e gado", fama = 0.5, mesas = 3, equipe = { cattle = 1, field = 1 }, robo = true },
	{ nome = "0.7, mais o caixa", fama = 0.7, mesas = 3, equipe = { cattle = 1, field = 1, salon = 1 }, robo = true },
	{ nome = "1.2, cinco de nível 1", fama = 1.2, mesas = 5, equipe = { cattle = 1, field = 1, salon = 1, oven = 1, fryer = 1 }, robo = true },
	{ nome = "1.5, só equipe nível 1", fama = 1.5, mesas = 5, equipe = todos(1) },
	{ nome = "2.5, só equipe nível 3", fama = 2.5, mesas = 10, equipe = todos(3) },
	{ nome = "3.5, só equipe nível 6", fama = 3.5, mesas = 10, equipe = todos(6) },
	{ nome = "4.5, só equipe nível 9", fama = 4.5, mesas = 10, equipe = todos(9) },
}
PARTES[3] = function()
	local vezes = tonumber(process.args[2]) or 1
	local so = tonumber(process.args[3])
	local soma, casos = 0, 0
	for i, c in CASOS do
		if so and so ~= i then
			continue
		end
		local xp, felizes, servidos, zerados, total = { 0, 0 }, { 0, 0 }, { 0, 0 }, 0, 0
		for s = 1, vezes do
			for lado = 1, 2 do
				local caso = table.clone(c)
				caso.semente, caso.eventos = s * 7, lado == 2
				caso.salvo = { critico = 4500 } -- aqui se mede o movimento; o extra do crítico está na parte 4
				local q = ligar(caso)
				q.andar(45 * 60)
				xp[lado] += q.r.xp + q.xpExtra
				felizes[lado] += q.r.s.felizes
				servidos[lado] += q.r.s.servidos
				zerados += q.recados["rush.over_none"] or 0
				total += (q.recados["rush.over_none"] or 0) + (q.recados["rush.over"] or 0)
			end
		end
		local muda = xp[2] / xp[1] - 1
		soma += muda
		casos += 1
		print(string.format("%-24s servidos %4d -> %4d   felizes %2.0f%% -> %2.0f%%   fama %+.1f%%   %d de %d movimentos sem vender", c.nome, servidos[1] / vezes, servidos[2] / vezes, felizes[1] / servidos[1] * 100, felizes[2] / servidos[2] * 100, muda * 100, zerados, total))
		confere(`{c.nome}: o movimento não derruba a fama`, muda > (if vezes >= 5 then -0.04 else -0.2), `{muda * 100}%`)
		confere(`{c.nome}: nem as vendas`, servidos[2] > servidos[1] * (if vezes >= 5 then 0.96 else 0.9), `{servidos[2]} de {servidos[1]}`)
		confere(`{c.nome}: teve movimento`, total >= 4 * vezes, `{total}`)
	end
	if not so then
		print(string.format("média: fama %+.1f%% com o movimento", soma / casos * 100))
		confere("em média, a fama não cai nem dispara", soma / casos > -0.02 and soma / casos < 0.1, `{soma / casos * 100}%`)
	end
end

PARTES[4] = function() -- economia: o que os eventos dão por hora em cada fama, no máximo
	-- por fase da fama, de `node ferramentas/simulador-nucleo.js`: hambúrgueres e $ por minuto (na fase 0, já na fama 0.5)
	local SIMULADOR = { { 6.1, 63 }, { 10, 182 }, { 19.4, 672 }, { 37.3, 2895 }, { 60, 10300 } }
	local porHora = 3600 / Numeros.movimentoACada
	print("por hora        gorjeta   festas  desafio  =  renda     | movimento crítico festas  =  fama")
	for fase, q in SIMULADOR do
		local valor, noSalao = Numeros.valorPedido[fase], math.min(q[1], 25)
		local renda, fama = q[2] * 60, q[1] * 60 * Numeros.famaXp[fase]
		local lanches = Numeros.festaLanches[fase]
		-- o salão cheio no movimento atende uns 20% a mais, todos felizes; a festa usa hambúrgueres que iriam para o
		-- caixa, então só conta o que paga a mais
		local gorjeta = porHora * noSalao * 1.2 * Numeros.movimentoDura / 60 * valor * Numeros.movimentoGorjeta / 100
		local festas = porHora / 2 * lanches * valor * Numeros.festaBonus / 100
		local desafio = Regras.premio(fase) / (Numeros.desafioMinutos / 60) -- como se houvesse um desafio novo sem parar
		local critico = if fase >= 2 then Numeros.criticoClientes[fase] * Numeros.famaXp[fase] else 0
		local festasFama = porHora / 2 * lanches * (Numeros.festaFama / 100 - 1) * Numeros.famaXp[fase]
		local movFama = porHora * noSalao * 1.2 * Numeros.movimentoDura / 60 * Numeros.famaXp[fase] * Numeros.movimentoFama / 100
		local a, b = (gorjeta + festas + desafio) / renda, (movFama + critico + festasFama) / fama
		print(string.format("fama %d.x  $%7d $%7d $%7d = %4.1f%%      | %6d  %6d  %6d  = %4.1f%%", fase - 1, gorjeta, festas, desafio, a * 100, movFama, critico, festasFama, b * 100))
		confere(`fama {fase - 1}.x: no máximo 8% da renda`, a <= 0.08, `{a * 100}%`)
		confere(`fama {fase - 1}.x: no máximo 8% da fama`, b <= 0.08, `{b * 100}%`)
	end
end

PARTES[5] = function() -- quem aceita todas as festas: nada nasce nem some, e compensa
	for _, i in { 1, 3 } do
		local c = CASOS[i]
		local fama, dinheiro, completas = { 0, 0 }, { 0, 0 }, 0
		for s = 1, tonumber(process.args[2]) or 2 do
			for lado = 1, 2 do
				local caso = table.clone(c)
				caso.semente, caso.eventos, caso.aceita, caso.salvo = s * 7, lado == 2, true, { critico = 4500 }
				local q = ligar(caso)
				local pao, carne = B.contar(q.r)
				local entregues = 0
				local pegar = q.f.cozinha.pegarLanches
				local doCaixa = q.r.s.mundo.pegar
				q.r.s.mundo.pegar = function(n) -- o que sai pelo caixa já é contado por B.contar
					local antes = entregues
					n = doCaixa(n)
					entregues = antes
					return n
				end
				q.f.cozinha.pegarLanches = function(...)
					local n = pegar(...)
					entregues += n
					return n
				end
				q.andar(45 * 60)
				local pao2, carne2 = B.contar(q.r)
				confere(`{c.nome}: pão bate`, pao2 + entregues == pao + q.r.colhido, `{pao2} + {entregues}, esperava {pao + q.r.colhido}`)
				confere(`{c.nome}: carne só vem de boi`, (carne2 + entregues - carne) % 5 == 0, `{carne2 + entregues - carne}`)
				confere(`{c.nome}: nada negativo`, not B.negativo(q.r), tostring(B.negativo(q.r)))
				fama[lado] += q.r.xp + q.xpExtra
				dinheiro[lado] += q.r.s.servidos * q.r.s:valor() + q.extra
				if lado == 2 then
					print(`{c.nome}: {q.recados["party.done"] or 0} festas completas, {q.recados["party.some"] or 0} pela metade, {q.recados["party.none"] or 0} sem nada, {entregues} hambúrgueres`)
					completas += q.recados["party.done"] or 0
				end
			end
		end
		print(string.format("   com eventos e festas: fama %+.1f%%, dinheiro %+.1f%%", (fama[2] / fama[1] - 1) * 100, (dinheiro[2] / dinheiro[1] - 1) * 100))
		confere(`{c.nome}: teve festa`, completas >= 1, "nenhuma completa")
		confere(`{c.nome}: aceitar não custa caro`, dinheiro[2] > dinheiro[1] * 0.97 and fama[2] > fama[1] * 0.88, `{fama[2] / fama[1]}`)
	end
end

-- No servidor de verdade (Lotes): o robô só segue a seta e aperta o botão do lugar, como no celular. Fica por último:
-- liga o Modulo a esse servidor.
PARTES[6] = function()
	local serde = require("@lune/serde")
	local Servidor = require("./teste-servidor")
	local passo = 0
	while Progresso.fama(passo) < 0.6 do
		passo += 1
	end
	local function ateFesta(semente)
		local S = Servidor.novo(semente)
		S.nuvem[1] = serde.encode("json", { passo = passo, dinheiro = 500, equipe = { cattle = 1, field = 1 }, bezerros = true })
		local j = S.entrar("Ana", 1)
		S.pegar(j, 1)
		S.ir(j, 1, 0, -64)
		local e, viu = S.cozinhas[1], false
		S.jogar(j, 1, S.agora + 2400, function()
			viu = viu or e.eventos.mov ~= nil
			return e.eventos.festa ~= nil
		end)
		confere("servidor: teve movimento e oferta de festa", viu and e.eventos.festa, "não teve")
		confere("servidor: aceitou", (S.pedir(j, "festa", true)), "")
		return S, j, e
	end
	local S, j, e = ateFesta(977)
	local dinheiro = j.estado.dinheiro
	S.jogar(j, 1, S.agora + Numeros.festaTempo + 60, function()
		return e.eventos.festa == nil
	end)
	confere("servidor: a festa foi feita só com a seta e o botão", table.find(j.recados, "party.done") and j.estado.dinheiro > dinheiro, table.concat(j.recados, " "))

	-- tirou os balcões e a mesa de montagem no meio: o que já está pronto ainda sai, e nada some ao salvar
	S, j, e = ateFesta(1954)
	S.jogar(j, 1, S.agora + 200, function()
		return e.eventos.festa.aqui and e.k.lanches > 0
	end)
	local tirar = {}
	for uid, o in j.estado.planta.objetos do
		if o.id == "counter" or o.id == "assembly" then
			table.insert(tirar, uid)
		end
	end
	for _, uid in tirar do
		confere("servidor: tirou o móvel", (S.pedir(j, "tirar", "objeto", uid)), uid)
	end
	S.passar(0.5)
	local tinha, falta = e.k.lanches, e.eventos.festa.falta
	S.ir(j, 1, Regras.FESTA.x - 2, Regras.FESTA.z)
	S.passar(0.3)
	confere("servidor: entrega sem balcão nem mesa de montagem", tinha > 0 and (S.pedir(j, "usar", "evento_festa")), `{tinha}`)
	S.passar(0.2)
	local deu = falta - (if e.eventos.festa then e.eventos.festa.falta else 0)
	confere("servidor: saiu do balcão para a festa", deu > 0 and tinha - e.k.lanches == deu, `{tinha} -> {e.k.lanches}, {deu}`)
	if e.eventos.festa then
		S.sair(j)
		S.passar(1)
		local dados = serde.decode("json", S.nuvem[1])
		confere("servidor: saiu no meio, os da festa voltam", dados.cozinha.k.lanches >= tinha, `{dados.cozinha.k.lanches} de {tinha}`)
	end
end

local parte = tonumber(process.args[1])
for k, faz in PARTES do
	if not parte or parte == k then
		faz()
	end
end
B.fim()
