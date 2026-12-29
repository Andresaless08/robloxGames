-- Testa a produção sem abrir o Studio:  lune run ferramentas/testar-cozinha.luau
-- Um "jogador robô" segue só as dicas do jogo (Tarefas.guia) e faz o hambúrguer do campo ao balcão.
-- Confere que nada se perde nem aparece do nada, que nunca trava, e que dois restaurantes não se misturam.
-- Uma parte só: ... testar-cozinha.luau 2  (1 a 7; dá para rodar todas ao mesmo tempo)
local process = require("@lune/process")
local B = require("./teste-base")
local Planta, Tarefas, Numeros, Progresso = B.carregar("Planta"), B.carregar("Tarefas"), B.carregar("Numeros"), B.carregar("Progresso")
local confere, contar, negativo, robo = B.confere, B.contar, B.negativo, B.robo
-- com garçom, como antes de contratar os outros
local function restaurante(p, agora, dinheiro, semente)
	return B.restaurante(p, agora, { dinheiro = dinheiro, semente = semente, equipe = { salon = 1 } })
end

local function contas(nome, r, paoNoComeco, carneNoComeco, antes)
	local pao, carne = contar(r)
	confere(`{nome}: pão bate`, pao == paoNoComeco + r.colhido, `{pao}, esperava {paoNoComeco + r.colhido}`)
	confere(`{nome}: carne só vem de boi`, (carne - carneNoComeco) % Numeros.carnesValores[1] == 0, `{carne - carneNoComeco}`)
	confere(`{nome}: dinheiro bate`, r.dinheiro == antes + r.s.servidos * r.s:valor() - r.gastou, `{r.dinheiro}`)
end

local PARTES = {}

PARTES[1] = function() -- dois restaurantes ao mesmo tempo: um trabalha, o outro fica parado
	local t = 1000
	local a, b = restaurante(Planta.inicial(), t, 60, 7), restaurante(Planta.inicial(), t, 60, 11)
	local pa, ca = contar(a)
	local pb, cb = contar(b)
	local pior = 0
	for k = 1, 40 * 600 do
		t += 0.1
		local c = os.clock()
		a.passo(t)
		b.passo(t)
		pior = math.max(pior, os.clock() - c)
		robo(a, t)
		if k % 50 == 0 then
			confere("nada negativo", not negativo(a) and not negativo(b), `{negativo(a)} {negativo(b)}`)
		end
	end
	contas("restaurante que trabalha", a, pa, ca, 60)
	contas("restaurante parado", b, pb, cb, 60)
	confere("quem trabalha vende bem mais que o começo", a.s.servidos > 60, `{a.s.servidos}`)
	confere("parado só vende o que já tinha", b.s.servidos <= 1 and b.gastou == 0 and b.mao.n == 0, `{b.s.servidos}`)
	confere("parado: ninguém vai embora com fome", b.s.semServir == 0, `{b.s.semServir}`)
	local lista = {}
	for nome, n in a.vezes do
		table.insert(lista, `{nome} {n}`)
	end
	table.sort(lista)
	print(`40 min: {a.s.servidos} hambúrgueres, ${a.dinheiro}, {a.gastou // 20} bezerros; pior passo {math.floor(pior * 10000) / 10} ms`)
	print("  " .. table.concat(lista, ", "))
end

PARTES[2] = function() -- começa sem dinheiro e joga tudo fora: ainda dá para voltar
	local t = 1000
	local r = restaurante(Planta.inicial(), t, 0, 21)
	local k = r.c.e.k
	k.pao, k.fritas, k.moida, k.lanches = 0, 0, 0, 0
	for _, v in r.c.e do
		if v.bois then
			table.clear(v.bois)
			v.milho = 0
		end
	end
	for _ = 1, 25 * 600 do
		t += 0.1
		r.passo(t)
		robo(r, t)
	end
	confere("sem nada: ganhou bezerro de graça e vendeu", r.s.servidos > 5, `{r.s.servidos} vendidos, ${r.dinheiro}`)
	confere("gratis só quando precisa", not r.c.e.k.gratis, "continua de graça")
	print(`do zero: {r.s.servidos} hambúrgueres em 25 min, ${r.dinheiro}`)
end

PARTES[3] = function() -- guardar e recolocar campo e curral não faz crescer nem apaga
	local t = 1000
	local p = Planta.inicial()
	local r = restaurante(p, t, 500, 5)
	local campo, curral
	for uid, o in p.objetos do
		campo = if o.id == "field_wheat" then uid else campo
		curral = if o.id == "pen" and #r.c.e["p" .. uid].bois > 0 then uid else curral
	end
	r.usar("field_wheat", campo, t)
	confere("colheu 5", r.mao.n == 5 and Tarefas.prontos(r.c.e["f" .. campo]) == 7, `{r.mao.n}`)
	confere("mão cheia não colhe", r.usar("field_wheat", campo, t) == nil, "colheu")
	local o1, o2 = p.objetos[campo], p.objetos[curral]
	local bois, milho = #r.c.e["p" .. curral].bois, r.c.e["p" .. curral].milho
	p.objetos[campo], p.objetos[curral] = nil, nil
	r.mudou(t)
	r.c:enviar()
	confere("sumiu do aparelho", r.partes["f" .. campo] == nil and r.partes["p" .. curral] == nil, "ficou")
	campo, curral = Planta.por(p, "field_wheat", o1.x, o1.z, 0), Planta.por(p, "pen", o2.x, o2.z, 0)
	r.mudou(t + 1)
	confere("campo volta como estava", Tarefas.prontos(r.c.e["f" .. campo]) == 7, `{Tarefas.prontos(r.c.e["f" .. campo])}`)
	confere("curral volta como estava", #r.c.e["p" .. curral].bois == bois and r.c.e["p" .. curral].milho == milho, "mudou")
	r.passo(t + 239)
	confere("ainda crescendo", Tarefas.prontos(r.c.e["f" .. campo]) == 7, "cresceu antes da hora")
	r.passo(t + 241)
	confere("cresceu de novo", Tarefas.prontos(r.c.e["f" .. campo]) == 12, `{Tarefas.prontos(r.c.e["f" .. campo])}`)

	-- máquina guardada: a tarefa para, e volta sozinha
	local moinho
	for uid, o in p.objetos do
		moinho = if o.id == "mill" then uid else moinho
	end
	local o3 = p.objetos[moinho]
	p.objetos[moinho] = nil
	r.mudou(t + 242)
	r.c.e.k.trigo = 5
	r.passo(t + 300)
	confere("sem moinho não mói", r.c.e.k.trigo == 5, "moeu")
	Planta.por(p, "mill", o3.x, o3.z, 0)
	r.mudou(t + 301)
	r.passo(t + 302)
	r.passo(t + 307)
	confere("com moinho mói", r.c.e.k.farinha == 5, `{r.c.e.k.farinha}`)

	-- sem dinheiro não compra; sem pão não monta; dois tipos não cabem na mão
	r.dinheiro, r.mao = 10, { n = 0 }
	local vazio
	for uid, o in p.objetos do
		vazio = if o.id == "pen" and #r.c.e["p" .. uid].bois == 0 then uid else vazio
	end
	local _, problema = r.usar("pen", vazio, t + 310)
	confere("sem dinheiro avisa", problema == "build.no_money" and #r.c.e["p" .. vazio].bois == 0, tostring(problema))
	r.c.e.k.pao = 0
	confere("sem pão não monta", r.usar("assembly", "1", t + 310) == nil, "montou")
	r.mao = { item = "carne", n = 2 }
	confere("com carne na mão não colhe", r.usar("field_wheat", campo, t + 310) == nil, "colheu")
	confere("com carne na mão não pega farinha", r.usar("mill", "1", t + 310) == nil, "pegou")
end

PARTES[4] = function() -- o boi acha o caminho; cercado, chega ao frigorífico do mesmo jeito
	for caso = 1, 3 do
		local t = 1000
		local p = Planta.inicial()
		if caso == 2 then -- muro em volta de toda a fazenda
			for i = 0, 29 do
				p.paredes[`h:{i}:29`] = "wall_brick"
			end
		elseif caso == 3 then -- currais virados para os quatro lados, um de cada vez
			for uid, o in table.clone(p.objetos) do
				if o.id == "pen" then
					p.objetos[uid] = nil
				end
			end
			Planta.por(p, "pen", 25, 40, 90)
		end
		local r = restaurante(p, t, 500, 5)
		local andou = 0
		for k = 1, 5 * 600 do
			t += 0.1
			r.passo(t)
			for chave, v in r.partes do
				if v.vel then
					andou += 1
					local u = v.p[#v.p]
					confere("boi entra pelo portão", u[1] == -11 and u[2] == 74, `{u[1]}, {u[2]}`)
				end
			end
			if caso == 1 and k == 960 then -- fecham o fundo com o boi andando
				for i = 0, 29 do
					p.paredes[`h:{i}:29`] = "wall_brick"
				end
				r.mudou(t)
			end
		end
		local k = r.c.e.k
		confere(`caso {caso}: virou carne`, k.doca == 10 and k.frig == 0, `{k.doca} carnes, {k.frig} lá dentro`)
		confere(`caso {caso}: andou`, (andou > 0) == (caso ~= 2), `{andou}`)
		confere(`caso {caso}: ninguém ficou para trás`, next(r.c.boisAndando) == nil, "sobrou boi")
	end
end

PARTES[5] = function() -- um funcionário por vez: ele assume a máquina, e o jogador faz só o resto
	local OPERAR = { mill = "pegar_farinha", dough = "sovar", oven = "tirar_pao", fryer = "fritar", assembly = "montar", salon = "servir" }
	for _, a in Progresso.AREAS do
		local t = 1000
		local r = B.restaurante(Planta.inicial(), t, { dinheiro = 60, equipe = { [a.area] = 1 } })
		local pao, carne = contar(r)
		for k = 1, 20 * 600 do
			t += 0.1
			r.passo(t)
			robo(r, t)
			if k % 50 == 0 then
				confere("nada negativo", not negativo(r), `{a.area}: {negativo(r)}`)
			end
		end
		contas("só " .. a.area, r, pao, carne, 60)
		local proibida = OPERAR[a.area]
		confere(`com {a.area}, o jogador não usa a máquina`, not proibida or not r.vezes[proibida], `{proibida} {proibida and r.vezes[proibida]}`)
		confere(`com {a.area}, a loja vende`, r.s.servidos >= 50, `{r.s.servidos}`)
		print(`só {a.area}: {r.s.servidos} servidos em 20 min`)
	end
	-- cada máquina rende o que o cartão promete, em todos os níveis
	for area in Progresso.POSTOS do
		for _, nivel in { 1, 4, 7, 10 } do
			local t = 1000
			local base = Progresso.base(area)
			local p = Planta.inicial()
			if area ~= base then -- a segunda, com as duas trabalhando: rende o dobro
				B.segunda(p, base)
			end
			local r = B.restaurante(p, t, { equipe = { [area] = nivel, [base] = nivel } })
			local k = r.c.e.k
			local de = ({ mill = { "trigo", "massa" }, dough = { "massa", "pronta" }, oven = { "pronta", "pao" }, grinder = { "cru", "moida" }, fryer = { "moida", "fritas" }, assembly = { "pao", "lanches" } })[base]
			local fez = 0
			for _ = 1, 1200 do
				k[de[1]] = 50
				if base == "assembly" then
					k.fritas = 50
				end
				k[de[2]] = 0
				t += 0.1
				r.c:passo(t)
				fez += k[de[2]]
			end
			local certo = 120 / Progresso.posto(area, nivel) * (if area ~= base then 2 else 1)
			confere(`{area} nível {nivel} no tempo do cartão`, math.abs(fez - certo) <= math.max(if area ~= base then 32 else 16, certo * 0.05), `{fez}, esperava {certo}`)
		end
	end
end

PARTES[6] = function() -- sem o armário de pães no lote, o pão ainda sai do forno
	for _, equipe in { {}, { oven = 1 } } do
		local p, forno = B.carregar("Planta").inicial(), nil
		for uid, o in table.clone(p.objetos) do
			if o.id == "oven" then
				forno = uid
			elseif o.id == "rack" then
				p.objetos[uid] = nil
			end
		end
		local t = 1000
		local r = B.restaurante(p, t, { equipe = equipe })
		local k = r.c.e.k
		k.pronta = 2
		local antes = k.pao
		for _ = 1, 200 do
			t += 0.1
			r.passo(t)
		end
		if not equipe.oven then
			B.confere("botão de tirar o pão", r.usar("oven", forno, t) == "tirar_pao", "não aparece")
		end
		B.confere("o pão saiu", k.pao == antes + 2 and k.assado == 0, `{antes} virou {k.pao}, no forno {k.assado}`)
	end
end

PARTES[7] = function() -- a segunda ferramenta de cada tipo, com o seu funcionário
	local DUAS = { "mill", "dough", "oven", "grinder", "fryer", "assembly" }
	local function duas()
		local p, uids = Planta.inicial(), {}
		for _, id in DUAS do
			uids[id] = B.segunda(p, id)
		end
		return p, uids
	end
	-- o jogador robô com as duas de cada: sem ninguém, só com os da segunda e com todos
	local segundos, todos = {}, { field = 1, cattle = 1, salon = 1 }
	for _, id in DUAS do
		segundos[id .. "2"], todos[id], todos[id .. "2"] = 1, 1, 1
	end
	for nome, equipe in { ninguem = {}, segundos = segundos, todos = todos } do
		local t, p = 1000, duas()
		local r = B.restaurante(p, t, { dinheiro = 60, equipe = equipe })
		local pao, carne = contar(r)
		for k = 1, 20 * 600 do
			t += 0.1
			r.passo(t)
			robo(r, t)
			if k % 50 == 0 then
				confere("nada negativo", not negativo(r), `{nome}: {negativo(r)}`)
				local e = r.c.e.k
				confere("a segunda nunca tem mais que o total", (e.assa2 or 0) <= e.assa and (e.moe2 or 0) <= e.moe and (e.frita2 or 0) <= e.frita and (e.moi2 or 0) <= e.moi and (e.sova2 or 0) <= e.sova and (e.monta2 or 0) <= e.monta, nome)
			end
		end
		contas("duas de cada, " .. nome, r, pao, carne, 60)
		confere("a loja vende: " .. nome, r.s.servidos >= 50, `{r.s.servidos}`)
		for area in equipe do
			local base = Progresso.base(area)
			if Progresso.POSTOS[area] then
				local cena = r.cenas["w" .. area]
				local o = cena and p.objetos[r.c.e.k.tem[area]]
				confere("cada um na sua máquina", cena and cena.posto == area and cena.v == base and o.id == base and cena.olhar[1] == o.x and cena.olhar[2] == o.z, area)
			end
		end
		print(`duas de cada, {nome}: {r.s.servidos} servidos em 20 min`)
	end
	-- a primeira com funcionário não tranca a segunda, e cada fritadeira frita a sua parte
	local t, p, uids = 1000, duas()
	local r = B.restaurante(p, t, { equipe = { oven = 1 } })
	local k = r.c.e.k
	confere("a segunda é a comprada depois", k.tem.fryer2 == uids.fryer and Progresso.lugar(p.objetos, uids.fryer) == "fryer2" and Progresso.lugar(p.objetos, k.tem.fryer) == "fryer", "")
	k.moida, k.fritas = 4 * Numeros.fritaLote, 0
	confere("frita na segunda", r.usar("fryer", k.tem.fryer2, t) == "fritar" and k.frita2 == Numeros.fritaLote, "")
	confere("a segunda ocupada", r.usar("fryer", k.tem.fryer2, t) == nil, "")
	r.passo(t + 1)
	confere("frita na primeira ao mesmo tempo", r.usar("fryer", k.tem.fryer, t + 1) == "fritar" and k.frita == 2 * Numeros.fritaLote, `{k.frita}`)
	r.passo(t + Numeros.segundosFritar + 0.1)
	confere("a segunda acabou antes", k.fritas == Numeros.fritaLote and k.frita == Numeros.fritaLote and k.frita2 == 0, `{k.fritas} {k.frita}`)
	r.passo(t + Numeros.segundosFritar + 1.1)
	confere("e a primeira depois", k.fritas == 2 * Numeros.fritaLote and k.frita == 0, `{k.fritas}`)
	confere("sem o funcionário, o jogador monta na segunda", (function()
		k.pao = 5
		return r.usar("assembly", k.tem.assembly2, t + 10) == "montar"
	end)(), "")
	-- guardar uma ferramenta no meio do trabalho, salvar e voltar: nada se perde
	for _, qual in { "primeira", "segunda" } do
		local t, p = 1000, duas()
		local r = B.restaurante(p, t, { dinheiro = 1e5, equipe = table.clone(todos), bezerros = false })
		for _ = 1, 3000 do
			t += 0.1
			r.passo(t)
			robo(r, t)
		end
		local pao, carne = contar(r)
		local colhido, gastou = r.colhido, r.gastou
		for _, id in DUAS do
			p.objetos[r.c.e.k.tem[if qual == "primeira" then id else id .. "2"]] = nil
		end
		r.mudou(t)
		confere("agora há uma só", r.c.e.k.tem.oven and not r.c.e.k.tem.oven2, qual)
		local pao1, carne1 = contar(r)
		confere("guardar não perde nada: " .. qual, pao1 == pao and carne1 == carne, `{pao} {pao1}, {carne} {carne1}`)
		for _ = 1, 300 do
			t += 0.1
			r.c:passo(t)
		end
		pao1, carne1 = contar(r)
		confere("e o que estava dentro sai: " .. qual, pao1 == pao and carne1 == carne and (r.c.e.k.assa2 or 0) == 0 and (r.c.e.k.monta2 or 0) == 0, `{pao} {pao1}, {carne} {carne1}`)
		confere("mais nada nasceu", r.colhido == colhido and r.gastou == gastou, "")
	end
end

local parte = tonumber(process.args[1])
for k, faz in PARTES do
	if not parte or parte == k then
		faz()
	end
end
B.fim()
