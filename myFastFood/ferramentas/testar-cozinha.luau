-- Testa a produção sem abrir o Studio:  lune run ferramentas/testar-cozinha.luau
-- Um "jogador robô" segue só as dicas do jogo (Tarefas.guia) e faz o hambúrguer do campo ao balcão.
-- Confere que nada se perde nem aparece do nada, que nunca trava, e que dois restaurantes não se misturam.
-- Uma parte só: ... testar-cozinha.luau 2
local process = require("@lune/process")
local B = require("./teste-base")
local Planta, Tarefas, Numeros = B.carregar("Planta"), B.carregar("Tarefas"), B.carregar("Numeros")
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

local parte = tonumber(process.args[1])
for k, faz in PARTES do
	if not parte or parte == k then
		faz()
	end
end
B.fim()
