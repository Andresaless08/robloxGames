-- Testa a Burger Factory sem abrir o Studio:  lune run ferramentas/testar-robos.luau
-- Uma parte só: ... testar-robos.luau 3  (1 a 7; dá para rodar todas ao mesmo tempo)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local B = require("./teste-base")
local Planta, Tarefas, Numeros, Progresso = B.carregar("Planta"), B.carregar("Tarefas"), B.carregar("Numeros"), B.carregar("Progresso")
local Caminho, Catalogo, Mapa, Textos, Salvo = B.carregar("Caminho"), B.carregar("Catalogo"), B.carregar("Mapa"), B.carregar("Textos"), B.carregar("Salvo")
local R, M = B.carregar("RegrasRobos"), B.carregar("ModuloRobos")
local confere, contar, negativo = B.confere, B.contar, B.negativo

local semente = 11
local function sorteio()
	semente = (semente * 16807) % 2147483647
	return semente / 2147483647
end
M.sorteio = sorteio

------------------------------------------------------------------ um lote com robôs, como em Lotes.server

local api = { fichas = {} }
function api.fama()
	return 4.9
end
function api.pagar(f, oferta)
	if not oferta then
		return "build.max"
	elseif not Progresso.liberou(f.fama, oferta.fama) then
		return "build.need_fame"
	elseif f.r.dinheiro < oferta.preco then
		return "build.no_money"
	end
	f.r.dinheiro -= oferta.preco
	return nil
end
function api.guardar(f, id)
	assert(Catalogo.porId[id], id)
	f.d.estoque[id] = (f.d.estoque[id] or 0) + 1
end
function api.publicar(f, nome, valor)
	f.cozinha.e[nome] = valor
	f.cozinha.sujos[nome] = true
end
function api.mandar(f, partes)
	f.mandado = partes
end
function api.onde(q)
	return q.trabalha
end
M.iniciar(api)

local function pessoa(dono)
	local q = { x = {}, mao = { n = 0 }, trabalha = dono, d = { estoque = {}, extra = { robos = R.ler(nil) } } }
	q.jogador = { atributos = {}, raiz = {} }
	q.jogador.Character = { FindFirstChild = function()
		return q.jogador.raiz
	end }
	function q.jogador:SetAttribute(nome, valor)
		self.atributos[nome] = valor
	end
	api.fichas[q.jogador] = q
	return q
end
local function irPara(q, dono, x, z)
	q.jogador.raiz.Position = Mapa.lote(dono.lote) * roblox.Vector3.new(x, 3, z)
end

-- `q`: como em B.restaurante, e robos (o salvo em extra), estoque
local function lote(p, t, q)
	q.fama = q.fama or 4.9
	local f = pessoa(nil)
	f.trabalha, f.lote, f.planta, f.fama = f, 1, p, q.fama
	f.d.extra.robos, f.d.estoque = R.ler(q.robos), q.estoque or {}
	f.presos = Planta.semCaminho(p)
	f.r = B.restaurante(p, t, q)
	f.salao, f.cozinha, f.turma = f.r.s, f.r.c, f.r.t
	M.entrou(f)
	M.abrir(f, t)
	function f.passo(agora)
		f.r.passo(agora)
		M.passo(f, agora)
		f.r.c:enviar()
	end
	function f.mudou(agora)
		f.presos = Planta.semCaminho(p)
		f.r.mudou(agora)
		M.mudou(f, agora)
	end
	-- aperta o botão, já no lugar e já esperado
	function f.fazer(quem, uid, agora)
		local o = p.objetos[uid]
		local tarefa = Tarefas.qual(f.cozinha.e, if o then o.id else uid, uid, quem.mao, 5)
		if not tarefa then
			return nil
		end
		confere("texto da tarefa", Textos.tem("job." .. tarefa), tarefa)
		local problema = M.FAZER[tarefa](f, quem, uid, agora)
		confere("texto do problema", not problema or Textos.tem(problema), tostring(problema))
		return tarefa, problema
	end
	return f
end

local function todos(n)
	local equipe = {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = n
	end
	return equipe
end
local function maximo()
	local niveis = {}
	for _, m in Progresso.MELHORIAS do
		niveis[m.chave] = #Numeros[m.chave .. "Valores"]
	end
	return niveis
end
local function cheia(comCarregador)
	local p = Planta.inicial()
	for _, q in { { -42, -10 }, { -26, -10 }, { -42, 6 }, { -26, 6 }, { -42, -26 }, { 30, -10 }, { 46, -10 }, { 30, -26 }, { 46, -26 } } do
		Planta.por(p, "table", q[1], q[2], 0)
	end
	if comCarregador then
		local o = { id = "robot_charger", x = 32, z = 10, giro = 0 }
		assert(Planta.problemaObjeto(p, o) == nil, "carregador do teste")
		Planta.por(p, "robot_charger", o.x, o.z, 0)
	end
	return p
end
local function uidDe(p, id)
	for uid, o in p.objetos do
		if o.id == id then
			return uid
		end
	end
	return nil
end
local function salvoCom(partes, bateria)
	return { partes = partes, bateria = bateria or 0, premio = partes == 5 }
end

-- a van e os caminhões levam até 75 por minuto do balcão; o salão come o resto
local function entregas(f, porMinuto)
	local credito, levou = 0, 0
	return function()
		credito = math.min(credito + porMinuto / 600, 5)
		local n = f.cozinha:pegarLanches(math.floor(credito))
		credito -= n
		levou += n
		return levou
	end
end

local PARTES = {}
local function comprar(f)
	return M.PEDIDOS.robos_comprar(f, f.d.extra.robos.partes + 1)
end

------------------------------------------------------------------ 1. quanto cada robô faz render

local function render(nome, partes, parados, equipe, minutos)
	local t = 1000
	M.sorteio = function() -- com a bateria melhor e a sorte alta, ninguém para durante a medida
		return 1
	end
	local f = lote(cheia(true), t, { dinheiro = 1e6, equipe = equipe, niveis = maximo(), bezerros = true, robos = salvoCom(partes, 2) })
	if parados then
		for _, q in f.x.robos.r do
			q.parado, q.tipo, q.para = true, "bateria", nil
		end
		M.mudou(f, t)
	end
	local levar, antes = entregas(f, 200), 0
	local pao, carne = contar(f.r)
	local levou = 0
	for k = 1, minutos * 600 do
		t += 0.1
		f.passo(t)
		levou = levar()
		if k == 5 * 600 then
			antes = f.cozinha.e.k.feitos
		end
		if k % 300 == 0 then
			confere(`{nome}: nada negativo`, not negativo(f.r), tostring(negativo(f.r)))
		end
	end
	M.sorteio = sorteio
	local pao2, carne2 = contar(f.r)
	confere(`{nome}: pão bate`, pao2 + levou == pao + f.r.colhido, `{pao2 + levou}, esperava {pao + f.r.colhido}`)
	confere(`{nome}: carne só vem de boi`, (carne2 + levou - carne) % Progresso.valor(maximo(), "carnes") == 0, `{carne2 + levou - carne}`)
	local n = (f.cozinha.e.k.feitos - antes) / (minutos - 5)
	print(string.format("%s: %.1f hambúrgueres por minuto", nome, n))
	return n
end

PARTES[1] = function()
	local antes = render("equipe toda no nível 10, sem robô", 1, false, todos(10), 12)
	local sem = antes
	for k, nome in { "+ robô do campo", "+ robô do gado", "+ robô da cozinha", "+ robô do caixa" } do
		local n = render(nome, k + 1, false, todos(10), 12)
		confere(`{nome} rende mais`, n > antes * 1.01, `{antes} virou {n}`)
		antes = n
	end
	local parados = render("os 4 parados", 5, true, todos(10), 12)
	print(string.format("todos ligados = 100; todos parados = %.0f", parados / antes * 100))
	confere("parado é como não ter", math.abs(parados - sem) < sem * 0.03, `{parados}, sem robô {sem}`)
	confere("a queda é a do projeto", parados / antes > 0.35 and parados / antes < 0.8, `{parados / antes}`)
end

PARTES[2] = function() -- quem nunca contratou ninguém: os quatro robôs tocam o restaurante sozinhos
	local n = render("só os 4 robôs, sem humanos", 5, false, {}, 12)
	confere("só com robôs funciona", n > 10, `{n}`)
	local t = 1000
	local f = lote(cheia(true), t, { dinheiro = 1e6, equipe = {}, niveis = maximo(), bezerros = true, robos = salvoCom(5) })
	for _ = 1, 10 * 600 do
		t += 0.1
		f.passo(t)
	end
	confere("o robô do caixa atende", f.salao.servidos > 50, `{f.salao.servidos}`)
	confere("nenhum humano apareceu", not f.salao.atendente and not f.r.cenas.wfield, "")
	-- parados e sem humanos, o jogador volta a poder fazer tudo
	for _, q in f.x.robos.r do
		q.parado, q.tipo, q.para = true, "bateria", nil
	end
	M.mudou(f, t)
	confere("sem robô, o jogador entrega", next(f.cozinha.e.k.equipe) == nil, "")
	-- o robô não compra bezerro com o botão desligado
	local g = lote(cheia(true), t, { dinheiro = 1e6, equipe = {}, niveis = maximo(), bezerros = false, robos = salvoCom(5) })
	for _ = 1, 5 * 600 do
		t += 0.1
		g.passo(t)
	end
	confere("bezerro só com o botão ligado", g.r.gastou == 0, `{g.r.gastou}`)
end

------------------------------------------------------------------ 3. as paradas

PARTES[3] = function()
	-- só a conta: milhares de sorteios, consertando cada um em pouco tempo ou deixando parado
	for bateria = 0, 2 do
		local minimo, maximo_ = R.dura(bateria)
		local para, inicio, agora = {}, {}, 0
		local lista, defeitos, apertos = {}, 0, 0
		local saco = { bateria = 0, defeito = 0 }
		for k = 1, 4 do
			R.marcar(para, k, bateria, agora, sorteio)
			inicio[k] = agora
		end
		local ultima = -math.huge
		for vez = 1, 6000 do
			local k = 1
			for j in para do
				k = if para[j] < para[k] then j else k
			end
			agora = para[k]
			confere("uma parada por minuto", agora - ultima >= R.ENTRE - 0.01, `{agora - ultima} s`)
			local durou = agora - inicio[k]
			confere("dentro do tempo sorteado", durou >= minimo - 0.01 and durou <= maximo_ + 0.01, `{durou / 60} min`)
			ultima = agora
			defeitos += if R.sortearTipo(saco, sorteio) == "defeito" then 1 else 0
			if vez % 4 == 0 then
				confere("1 defeito a cada 4", defeitos == vez / 4, `{defeitos} em {vez}`)
			end
			table.insert(lista, durou / 60)
			agora += 12 + sorteio() * (if vez % 3 == 0 then 0 else 45) -- resolve antes de o próximo parar
			local antes = table.clone(para)
			R.marcar(para, k, bateria, agora, sorteio)
			inicio[k] = agora
			for j, quando in para do
				apertos += if j ~= k and quando ~= antes[j] then 1 else 0
			end
		end
		local soma = 0
		for _, m in lista do
			soma += m
		end
		table.sort(lista)
		print(string.format("bateria %d: de %.1f a %.1f min, média %.1f; %d horas adiantadas em 6000", bateria, lista[1], lista[#lista], soma / #lista, apertos))
	end

	-- no lote, em passos de verdade: avisa 1 min antes, para, conserta e volta
	local t = 5000
	local p = cheia(true)
	local f = lote(p, t, { dinheiro = 1e6, equipe = todos(10), niveis = maximo(), bezerros = true, robos = salvoCom(5) })
	local quem = pessoa(f) -- um amigo
	local fraco, ultima, paradas, tipos, desde = {}, -math.huge, 0, { bateria = 0, defeito = 0 }, { t, t, t, t }
	local carregador = uidDe(p, "robot_charger")
	for passo = 1, 45 * 600 do
		t += 0.1
		f.passo(t)
		for k, r in f.cozinha.e.robos.r do
			local id = "robot_" .. R.ROBOS[k].nome
			if r.estado == "fraco" and not fraco[k] then
				fraco[k] = t
			elseif r.estado == "parado" then
				paradas += 1
				tipos[r.tipo] += 1
				confere("nunca duas juntas", t - ultima >= 58.9, `{t - ultima} s`)
				confere("8 a 13 min", t - desde[k] > 479 and t - desde[k] < 781, `{(t - desde[k]) / 60} min`)
				if r.tipo == "bateria" then
					confere("avisa 1 min antes", fraco[k] and math.abs(t - fraco[k] - 60) < 0.5, tostring(fraco[k] and t - fraco[k]))
				else
					confere("defeito não avisa", not fraco[k], "")
				end
				ultima = t
				confere("tem o lugar", Tarefas.fixo(f.cozinha.e, id) ~= nil, id)
				-- a seta leva por todos os passos
				local ajudante = if paradas % 2 == 0 then quem else f
				local codigo, onde, uid = Tarefas.guia(f.cozinha.e, ajudante.mao, 0)
				confere("texto da dica", codigo and Textos.tem(codigo), tostring(codigo))
				if r.tipo == "bateria" then
					confere("primeiro o carregador", onde == "robot_charger" and uid == carregador, tostring(onde))
					confere("sem bateria não troca", Tarefas.qual(f.cozinha.e, id, id, ajudante.mao, 5) == nil, "")
					confere("pega a bateria", f.fazer(ajudante, carregador, t) == "pegar_bateria" and ajudante.mao.item == "bateria", "")
					codigo, onde = Tarefas.guia(f.cozinha.e, ajudante.mao, 0)
					confere("depois o robô", onde == id, tostring(onde))
					confere("troca", f.fazer(ajudante, id, t) == "trocar_bateria" and ajudante.mao.item == nil, "")
				else
					confere("vai direto ao robô", onde == id, tostring(onde))
					irPara(ajudante, f, r.x, r.z)
					local tarefa, problema = f.fazer(ajudante, id, t)
					confere("abre o conserto", tarefa == "consertar_robo" and not problema and ajudante.mandado.conserto.k == k, tostring(problema))
					confere("rápido demais não vale", M.PEDIDOS.robos_conserto(ajudante) == "robots.fixing", "")
					confere("continua parado", f.x.robos.r[k].parado, "")
					local _, denovo = f.fazer(ajudante, id, t)
					confere("abrir de novo não conta outra vez", denovo == "robots.fixing", tostring(denovo))
					for _ = 1, 25 do
						t += 0.1
						f.passo(t)
					end
					irPara(ajudante, f, r.x + 30, r.z)
					confere("de longe não vale", M.PEDIDOS.robos_conserto(ajudante) == "job.moved", "")
					irPara(ajudante, f, r.x, r.z)
					confere("conserta", M.PEDIDOS.robos_conserto(ajudante) == nil, "")
					confere("uma vez só", M.PEDIDOS.robos_conserto(ajudante) == "job.moved", "")
				end
				confere("voltou", f.cozinha.e.robos.r[k].estado == "ok" and not f.x.robos.r[k].parado, "")
				fraco[k], desde[k] = nil, t
			end
		end
	end
	print(`em 45 min no lote: {paradas} paradas, {tipos.bateria} de bateria e {tipos.defeito} defeitos`)
	confere("parou bastante", paradas >= 12, `{paradas}`)

	-- ninguém conserta: param todos, um de cada vez, e nada se perde
	local pao = contar(f.r)
	local colhido = f.r.colhido
	ultima = -math.huge
	local parou = 0
	for _ = 1, 15 * 600 do
		t += 0.1
		f.passo(t)
		local n = 0
		for _, q in f.x.robos.r do
			n += if q.parado then 1 else 0
		end
		if n > parou then
			confere("um de cada vez", n == parou + 1 and t - ultima >= 58.9, `{n} depois de {t - ultima} s`)
			parou, ultima = n, t
		end
	end
	confere("os quatro pararam", parou == 4, `{parou}`)
	confere("nada se perde", contar(f.r) == pao + f.r.colhido - colhido, "")
	confere("pedidos a mais só dos ligados", f.cozinha.e.robos.pedidos == 0, `{f.cozinha.e.robos.pedidos}`)
end

------------------------------------------------------------------ 4. comprar, prêmio e carregador

PARTES[4] = function()
	local t = 1000
	local f = lote(cheia(false), t, { dinheiro = 0, equipe = {}, niveis = maximo(), fama = 4.4 })
	confere("sem robô, nada publicado", f.cozinha.e.robos == nil and f.cozinha.rapido == 1, "")
	confere("fama 4.4 não compra", comprar(f) == "build.need_fame", "")
	f.fama = 4.5
	confere("sem dinheiro não compra", comprar(f) == "build.no_money", "")
	f.r.dinheiro = 1e7
	confere("bateria só depois do robô", M.PEDIDOS.robos_bateria(f) == "robots.need_robot", "")
	local gasto = 0
	for k, q in Numeros.projeto do
		if k > 1 then
			confere("a fama libera uma de cada vez", comprar(f) == "build.need_fame", `{k}`)
		end
		f.fama = q.fama
		local antes = f.r.dinheiro
		local problema = comprar(f)
		confere("compra", problema == nil and antes - f.r.dinheiro == q.preco, tostring(problema))
		gasto += q.preco
		confere("publica", f.cozinha.e.robos.partes == k and #f.cozinha.e.robos.r == k - 1, `{k}`)
		confere("carregador com o primeiro robô", (f.d.estoque.robot_charger or 0) == (if k > 1 then 1 else 0), "")
		confere("prêmio só no fim", (f.d.estoque.table_gold or 0) == (if k == 5 then R.MESAS else 0), `{k}`)
		confere("dourado só no fim", f.cozinha.e.robos.dourado == (k == 5), `{k}`)
		confere("cada robô, 10%", math.abs(f.cozinha.rapido - (1 + 0.1 * (k - 1))) < 1e-9, `{f.cozinha.rapido}`)
		t += 0.1
		f.passo(t)
	end
	confere("custa 2 milhões e 50 mil", gasto == 2050000, `{gasto}`)
	confere("5 pedidos da cozinha e 5 do caixa", f.cozinha.e.robos.pedidos == 10, `{f.cozinha.e.robos.pedidos}`)
	confere("não tem sexta parte", comprar(f) == "build.max", "")
	confere("título", f.jogador.atributos.BurgerFactory == true, "")
	-- salva e volta: o prêmio não vem de novo
	M.guardar(f, {})
	local g = lote(f.planta, t, { dinheiro = 0, equipe = {}, niveis = maximo(), robos = serde.decode("json", serde.encode("json", f.d.extra.robos)), estoque = table.clone(f.d.estoque) })
	confere("prêmio uma vez só", g.d.estoque.table_gold == R.MESAS and g.d.estoque.counter_gold == R.BALCOES and g.d.estoque.robot_charger == 1, "")
	confere("título volta", g.jogador.atributos.BurgerFactory == true, "")

	-- baterias
	g.r.dinheiro = 1e6
	g.fama = 4.8
	for n = 1, 2 do
		confere("bateria melhor", M.PEDIDOS.robos_bateria(g) == nil and g.d.extra.robos.bateria == n, "")
		local minimo, maximo_ = R.dura(n)
		for _, q in g.x.robos.r do
			confere("bateria nova já vale", q.para - g.x.robos.agora >= minimo - 0.01 and q.para - g.x.robos.agora <= maximo_ + 0.01, `{(q.para - g.x.robos.agora) / 60}`)
		end
	end
	confere("baterias custam o preço", g.r.dinheiro == 1e6 - 450000, `{g.r.dinheiro}`)
	confere("não tem terceira", M.PEDIDOS.robos_bateria(g) == "build.max", "")

	-- sem carregador no lote, dá para dar corda; ninguém fica preso
	local q = g.x.robos.r[3]
	q.parado, q.tipo, q.para = true, "bateria", nil
	M.mudou(g, t)
	local codigo, onde = Tarefas.guia(g.cozinha.e, g.mao, 0)
	confere("sem carregador, a dica avisa", codigo == "guide.robot_crank" and onde == "robot_kitchen", tostring(codigo))
	confere("dá corda", g.fazer(g, "robot_kitchen", t) == "dar_corda" and not q.parado, "")
	-- com o carregador, volta a precisar da bateria; guardado de novo com a bateria na mão, ninguém trava
	q.parado, q.tipo, q.para = true, "bateria", nil
	local o = { id = "robot_charger", x = 32, z = 10, giro = 0 }
	Planta.por(g.planta, o.id, o.x, o.z, 0)
	g.mudou(t)
	local uid = uidDe(g.planta, "robot_charger")
	confere("carregador no lote", g.cozinha.e.robos.carregador == uid, "")
	confere("nada de corda", g.fazer(g, "robot_kitchen", t) == nil, "")
	g.fazer(g, uid, t)
	g.planta.objetos[uid] = nil
	g.mudou(t)
	confere("troca mesmo sem carregador", g.fazer(g, "robot_kitchen", t) == "trocar_bateria", "")
	-- bateria na mão e ninguém precisa: devolve
	Planta.por(g.planta, o.id, o.x, o.z, 0)
	g.mudou(t)
	uid = uidDe(g.planta, "robot_charger")
	confere("sem robô parado, não pega bateria", g.fazer(g, uid, t) == nil, "")
	g.mao.item, g.mao.n = "bateria", 1
	codigo, onde = Tarefas.guia(g.cozinha.e, g.mao, 0)
	confere("dica de devolver", codigo == "guide.robot_back" and onde == "robot_charger", tostring(codigo))
	confere("devolve", g.fazer(g, uid, t) == "devolver_bateria" and g.mao.item == nil, "")
	-- mãos cheias de outra coisa: a dica é entregar primeiro
	q.parado, q.tipo, q.para = true, "bateria", nil
	M.mudou(g, t)
	codigo = Tarefas.guia(g.cozinha.e, { item = "trigo", n = 3 }, 0)
	confere("primeiro esvazia as mãos", codigo == "guide.mill", tostring(codigo))
	-- atributos dos textos de cada robô
	for k, robo in R.ROBOS do
		confere("textos", Textos.tem("item.robot_" .. robo.nome) and Textos.tem(`robots.part{k + 1}`) and Textos.tem(`robots.does{k + 1}`), robo.nome)
	end
end

------------------------------------------------------------------ 5. salvar e voltar no meio de tudo

PARTES[5] = function()
	local t = 1000
	local p = cheia(true)
	local salvo, cozinha
	local dinheiro, ultima, colhido, levados = 1e6, -math.huge, 0, 0
	local pao0
	for sessao = 1, 14 do
		local f = lote(p, t, { dinheiro = dinheiro, equipe = todos(10), niveis = maximo(), bezerros = true, semente = sessao, robos = salvo or salvoCom(5), salvo = cozinha })
		if salvo then
			for k, q in f.x.robos.r do
				local antes = salvo.r[k]
				confere("parado continua parado", (antes.parado == true) == (q.parado == true) and antes.tipo == q.tipo, `{k}`)
				confere("offline não gasta bateria", q.parado or math.abs(q.para - t - antes.resta) < 0.01, `{k}: {q.para and q.para - t} era {antes.resta}`)
			end
		end
		local pao = contar(f.r)
		if pao0 then
			confere("nada some ao sair e voltar", pao == pao0, `{pao} era {pao0}`)
		end
		for passo = 1, 137 * 10 + sessao * 170 do
			t += 0.1
			f.passo(t)
			if passo % 400 == 0 and sessao % 3 ~= 0 then -- em algumas visitas ninguém conserta nada
				for k, q in f.x.robos.r do
					if q.parado and q.tipo == "bateria" then
						f.mao.item, f.mao.n = "bateria", 1
						f.fazer(f, "robot_" .. R.ROBOS[k].nome, t)
					end
				end
			end
		end
		if sessao == 7 then
			f.mao.item, f.mao.n = "bateria", 1 -- sai com a bateria na mão
		end
		local maos = f.turma:maos()
		table.insert(maos, f.mao)
		table.insert(maos, { item = "lanche", n = f.salao:nasBandejas() })
		M.guardar(f, maos)
		cozinha = f.cozinha:guardar(maos)
		salvo = serde.decode("json", serde.encode("json", f.d.extra.robos))
		pao0 = contar(f.r) - f.salao.servidos
		dinheiro = f.r.dinheiro
		t += 5000 -- fora do jogo
	end

	-- salvamentos estragados
	local nan = 0 / 0
	for i, v in {
		nil, 5, "x", {}, { partes = nan, bateria = nan }, { partes = -3 }, { partes = 1e300, bateria = 1e300, premio = "sim", saco = 7, r = "x" },
		{ partes = 5, premio = true, r = { { resta = nan }, { resta = -5, tipo = "x" }, { resta = 1e9 }, { parado = true } } },
		{ partes = 5, premio = true, r = { { resta = 100 }, { resta = 100 }, { resta = 101 }, { resta = 102 } } },
		{ partes = 3, premio = true, saco = { bateria = 99, defeito = nan }, r = { { resta = "9" }, 7 } },
	} do
		local d = R.ler(v)
		confere("lê estragado", d.partes >= 0 and d.partes <= 5 and d.partes % 1 == 0 and d.bateria >= 0 and d.bateria <= 2, `{i}`)
		confere("volta igual do JSON", pcall(serde.encode, "json", d), `{i}`)
		local f = lote(p, t, { dinheiro = 0, equipe = {}, niveis = maximo(), robos = v })
		local horas = {}
		for _, q in f.x.robos.r do
			confere("todos com hora", q.para ~= nil and q.para == q.para, `{i}`)
			for _, outra in horas do
				confere("horas separadas", math.abs(outra - q.para) >= R.ENTRE - 1, `{i}`)
			end
			table.insert(horas, q.para)
		end
		for _ = 1, 50 do
			t += 0.1
			f.passo(t)
		end
	end
	confere("salvamento inteiro aceita a novidade", Salvo.ler(nil).extra.robos.partes == 0, "")
end

------------------------------------------------------------------ 6. por onde andam e onde ficam

-- a menor distância entre o ponto e os móveis e paredes
local function dentro(p, x, z): string?
	for uid, o in p.objetos do
		for _, q in Planta.areas(o) do
			if x > q[1] - 0.3 and x < q[2] + 0.3 and z > q[3] - 0.3 and z < q[4] + 0.3 then
				return `{o.id} {uid}`
			end
		end
	end
	return nil
end

PARTES[6] = function()
	for _, equipe in { todos(10), {} } do
		local t = 1000
		local p = cheia(true)
		local f = lote(p, t, { dinheiro = 1e6, equipe = equipe, niveis = maximo(), bezerros = true, robos = salvoCom(5) })
		local juntos, vezes = 0, 0
		for passo = 1, 8 * 600 do
			t += 0.1
			f.passo(t)
			if passo % 1500 == 0 then -- o dono muda uma mesa e guarda o caixa por um instante
				local uid = uidDe(p, "checkout")
				local o = p.objetos[uid]
				p.objetos[uid] = nil
				f.mudou(t)
				f.passo(t)
				p.objetos[uid] = o
				f.mudou(t)
			end
			local e = f.cozinha.e
			local onde = {}
			for _, nome in { "robosCampo", "robosGado" } do
				local c = e[nome].cena
				local x, z = Caminho.em(c.p, (t - c.t) * c.vel)
				table.insert(onde, { x, z, not c.faz })
				local bate = dentro(p, x, z)
				confere(`{nome} não atravessa`, not bate, `{x}, {z} dentro de {bate}`)
			end
			for k = 3, 4 do
				local r = e.robos.r[k]
				local bate = dentro(p, r.x, r.z)
				confere("robô parado em chão livre", not bate, `{k}: {r.x}, {r.z} em {bate}`)
				confere("dá para chegar nele", f.salao.arvore.ordem[Caminho.celula(r.x, r.z)] ~= nil, `{k}`)
				local outros = {}
				for _, cena in f.turma.postos do
					table.insert(outros, cena and cena.p[1])
				end
				table.insert(outros, f.salao.atendente and f.salao.atendente.cena.p[1])
				table.insert(outros, { e.robos.r[7 - k].x, e.robos.r[7 - k].z })
				for _, q in outros do
					confere("cada um no seu lugar", (q[1] - r.x) ^ 2 + (q[2] - r.z) ^ 2 > 6, `{k}: {r.x}, {r.z} e {q[1]}, {q[2]}`)
				end
			end
			-- parados no mesmo lugar, trabalhando
			for i, w in { f.r.cenas.wfield, f.r.cenas.wcattle } do
				local x, z = Caminho.em(w.p, (t - w.t) * w.vel)
				for _, q in onde do
					vezes += 1
					juntos += if w.faz and not q[3] and (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < 1.5 then 1 else 0
				end
			end
		end
		confere("não trabalham um dentro do outro", juntos <= vezes * 0.01, `{juntos} de {vezes}`)
	end

	-- os móveis de luxo fazem o mesmo que os comuns, e contam no mesmo limite
	local t = 1000
	local p = Planta.inicial()
	for uid, o in p.objetos do
		o.id = if o.id == "table" then "table_gold" elseif o.id == "counter" then "counter_gold" else o.id
	end
	local f = lote(p, t, { dinheiro = 1e6, equipe = todos(10), niveis = maximo(), bezerros = true, robos = salvoCom(5) })
	confere("mesa e balcão de luxo servem", f.salao:dica() == nil and #f.salao.mesas == 1 and #f.salao.balcoes == 2, `{#f.salao.mesas} {#f.salao.balcoes}`)
	confere("contam no limite", Planta.contar(p, "table") == 1 and Catalogo.limite("table_gold", 4.9) == Catalogo.limite("table", 4.9), "")
	confere("não estão à venda", Catalogo.porId.table_gold.premio and Catalogo.porId.counter_gold.premio and Catalogo.porId.robot_charger.premio, "")
	for _ = 1, 5 * 600 do
		t += 0.1
		f.passo(t)
	end
	confere("clientes comem na mesa de luxo", f.salao.servidos > 5, `{f.salao.servidos}`)
end

------------------------------------------------------------------ 7. no servidor de verdade, com um amigo

PARTES[7] = function()
	local Servidor, Entregas = require("./teste-servidor"), B.carregar("RegrasEntregas")
	-- restaurante no fim do jogo; `q`: planta, robos, entregas, dinheiro, equipe, cozinha
	local function por(S, id, q)
		local d = Salvo.ler(nil)
		d.passo, d.dinheiro, d.equipe, d.niveis = q.passo or 49, q.dinheiro or 0, q.equipe or {}, maximo()
		d.planta, d.cozinha = q.planta or cheia(true), q.cozinha
		local salvo = Salvo.copiar(d)
		salvo.extra.robos, salvo.extra.entregas = q.robos, q.entregas
		salvo.extra.amigos = { comecou = true, feitos = { servir = true, pao = true, mesa = true } }
		S.nuvem[id] = serde.encode("json", salvo)
	end
	local function parados(...)
		local r = {}
		for k, tipo in { ... } do
			r[k] = { parado = true, tipo = tipo }
		end
		return { partes = 5, premio = true, r = r }
	end
	local function mao(j)
		local item = j:GetAttribute("Item")
		return { item = if item ~= "" then item else nil, n = j:GetAttribute("Quantidade") or 0 }
	end
	-- vai a um lugar que não é objeto, ou a um objeto da planta, e toca no botão dele: o mesmo pedido da tecla E e do toque
	local function tocar(S, j, lote, planta, uid)
		local x, z = Tarefas.fixo(S.cozinhas[lote], uid)
		if not x then
			local o = planta.objetos[uid]
			local x1, _, z1, z2 = Planta.areaObjeto(o)
			x, z = x1 - 2, (z1 + z2) / 2
		end
		S.ir(j, lote, x, z)
		S.passar(0.3)
		return S.pedir(j, "usar", uid)
	end
	-- faz só o que a seta manda, até todos os robôs voltarem
	local function consertarTudo(S, j, lote, planta)
		local e = S.cozinhas[lote]
		for _ = 1, 30 do
			local falta = 0
			for _, r in e.robos.r do
				falta += if r.estado == "parado" then 1 else 0
			end
			if falta == 0 and mao(j).item ~= "bateria" then
				return true
			end
			local _, id, uid = Tarefas.guia(e, mao(j), 0, false)
			if not id then
				return false, "sem seta"
			end
			uid = uid or if Tarefas.fixo(e, id) then id else uidDe(planta, id)
			local ok, codigo = tocar(S, j, lote, planta, uid)
			local robo = e.robos.r[({ robot_field = 1, robot_cattle = 2, robot_kitchen = 3, robot_salon = 4 })[id] or 0]
			if not ok then
				return false, `{id}: {codigo}`
			elseif robo and robo.estado == "parado" and robo.tipo == "defeito" then
				S.passar(R.CONSERTO + 0.1)
				S.pedir(j, "robos_conserto")
			end
			S.passar(0.3)
		end
		return false, "não acabou"
	end

	-- compra tudo pela tela, sai, volta: nada vem duas vezes
	M.sorteio = sorteio
	local S = Servidor.novo()
	por(S, 1, { planta = cheia(false), dinheiro = 3e6 })
	local ana = S.entrar("Ana", 1)
	S.pegar(ana, 1)
	local e = S.cozinhas[1]
	for i = 1, 5 do
		confere("não pula parte", not S.pedir(ana, "robos_comprar", i + 1), `{i}`)
		confere("compra pela tela", (S.pedir(ana, "robos_comprar", i)), `{i}`)
		confere("o segundo toque não compra outra", not S.pedir(ana, "robos_comprar", i), `{i}`)
		S.passar(0.5)
	end
	S.passar(1)
	confere("5 partes e 10 pedidos a mais", e.robos.partes == 5 and e.robos.dourado and e.robos.pedidos == 10, "")
	confere("segundo caminhão na vaga", e.entregas.v.truck2 ~= nil, "")
	confere("prêmio no inventário", ana.estado.estoque.table_gold == R.MESAS and ana.estado.estoque.counter_gold == R.BALCOES and ana.estado.estoque.robot_charger == 1, "")
	S.sair(ana)
	S.passar(3)
	ana = S.entrar("Ana", 1)
	S.pegar(ana, 1)
	S.passar(1)
	confere("volta igual", S.cozinhas[1].robos.partes == 5 and ana.estado.estoque.table_gold == R.MESAS and ana.estado.estoque.robot_charger == 1 and ana.estado.dinheiro >= 3e6 - 2050000, "")
	S.sair(ana)

	-- os quatro parados e um móvel faltando: a seta sempre leva até o fim, sem a tecla E
	for _, falta in { "nada", "robot_charger", "checkout", "counter", "oven", "dough", "fryer", "assembly", "mill", "grinder", "rack", "fridge", "pen", "table", "todos" } do
		S = Servidor.novo()
		local p = cheia(true)
		for uid, o in p.objetos do
			if o.id == falta or falta == "todos" then
				p.objetos[uid] = nil
			end
		end
		por(S, 1, { planta = p, robos = parados("bateria", "defeito", "bateria", "defeito") })
		ana = S.entrar("Ana", 1)
		S.pegar(ana, 1)
		S.passar(1)
		local ok, porque = consertarTudo(S, ana, 1, ana.estado.planta)
		confere(`sem {falta}: conserta os quatro`, ok, tostring(porque))
	end

	-- o amigo: leva a bateria embora sem querer, volta, troca e conserta
	S = Servidor.novo()
	por(S, 1, { robos = parados("bateria", "defeito", "bateria", "bateria") })
	por(S, 2, { planta = Planta.inicial(), passo = 3 })
	ana = S.entrar("Ana", 1, { 2 })
	local leo = S.entrar("Leo", 2, { 1 })
	S.pegar(ana, 1)
	S.pegar(leo, 3)
	local p = ana.estado.planta
	S.ir(leo, 1, 0, -64)
	S.passar(1)
	local ok, codigo = tocar(S, leo, 1, p, uidDe(p, "robot_charger"))
	confere("amigo pega a bateria", ok and mao(leo).item == "bateria", tostring(codigo))
	S.ir(leo, 3, 0, 0)
	S.passar(1)
	confere("saiu do lote: a bateria volta para o carregador", mao(leo).item == nil, tostring(mao(leo).item))
	S.ir(leo, 1, 0, -64)
	S.passar(1)
	local porque
	ok, porque = consertarTudo(S, leo, 1, p)
	confere("amigo conserta os quatro", ok, tostring(porque))
	-- a dona sai com o joguinho do amigo aberto: não vale, e nada quebra
	S.sair(ana)
	S.passar(1)
	confere("dona saiu", not S.pedir(leo, "robos_conserto"), "")

	-- balcão de luxo: embala para o delivery como o comum
	S = Servidor.novo()
	p = cheia(true)
	for _, o in p.objetos do
		o.id = if o.id == "counter" then "counter_gold" else o.id
	end
	por(S, 1, { planta = p, robos = parados("bateria", "bateria", "bateria", "bateria"), entregas = { tem = { van = true }, ped = 30 } })
	ana = S.entrar("Ana", 1)
	S.pegar(ana, 1)
	S.passar(0.5)
	e = S.cozinhas[1]
	e.k.lanches = 40
	ok, codigo = tocar(S, ana, 1, ana.estado.planta, uidDe(ana.estado.planta, "counter_gold"))
	confere("embala no balcão de luxo", ok and (mao(ana).item == "caixa_lanches" or mao(ana).item == "pacote"), tostring(codigo))

	-- pedidos por minuto que saem de verdade, com o balcão sempre cheio e o robô do caixa embalando
	local todosV = { bike = true, van = true, truck = true }
	local function porMinuto(cozinhaParada)
		S = Servidor.novo()
		M.sorteio = function()
			return 1
		end
		local robos = salvoCom(5, 2)
		robos.r = { {}, {}, if cozinhaParada then { parado = true, tipo = "bateria" } else {}, {} }
		por(S, 1, { robos = robos, equipe = todos(10), entregas = { tem = todosV } })
		ana = S.entrar("Ana", 1)
		S.pegar(ana, 1)
		S.passar(0.5)
		e = S.cozinhas[1]
		-- conta também o que já está embalado: uma viagem de caminhão a mais ou a menos mudaria a medida
		local fora, saiu, comeco = {}, 0, 0
		for s = 1, 20 * 60 do
			e.k.lanches = math.max(e.k.lanches, 90)
			S.passar(1)
			local embalado = e.entregas.pac
			for chave, v in e.entregas.v do
				if v.s and v.s ~= fora[chave] then
					saiu, fora[chave] = saiu + v.n, v.s
				elseif not v.s then
					embalado += v.n
				end
			end
			if s == 300 then
				comeco = saiu + embalado
			elseif s == 20 * 60 then
				saiu += embalado - comeco
			end
		end
		M.sorteio = sorteio
		return saiu / 15
	end
	local com, sem = porMinuto(false), porMinuto(true)
	local base = Entregas.ritmo({ bike = {}, van = {}, truck = {}, truck2 = {} })
	print(string.format("delivery: %.1f pedidos por minuto com os dois robôs, %.1f com o da cozinha parado; sem robô, %d", com, sem, base))
	confere("cada robô traz 5 pedidos por minuto", math.abs(com - base - 10) < 2 and math.abs(sem - base - 5) < 2, `{com} e {sem}, sem robô {base}`)
	confere("sem veículo não há pedido a mais", Entregas.ritmo({}, { pedidos = 10 }) == 0, "")
end

local qual = tonumber(process.args[1])
for k, parte in PARTES do
	if not qual or qual == k then
		parte()
	end
end
B.fim()
