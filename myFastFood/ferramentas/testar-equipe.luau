-- Testa fama, funcionários, níveis e salvamento sem abrir o Studio:  lune run ferramentas/testar-equipe.luau
-- Uma parte só: ... testar-equipe.luau 3  (1 a 7; dá para rodar todas ao mesmo tempo)
local process = require("@lune/process")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local B = require("./teste-base")
local Planta, Tarefas, Numeros, Progresso = B.carregar("Planta"), B.carregar("Tarefas"), B.carregar("Numeros"), B.carregar("Progresso")
local Caminho, Catalogo, Textos = B.carregar("Caminho"), B.carregar("Catalogo"), B.carregar("Textos")
local Salvo, Cores = B.carregar("Salvo"), B.carregar("Cores")
local confere, contar, negativo = B.confere, B.contar, B.negativo

local function todos(n)
	local equipe = {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = n
	end
	return equipe
end
local function maximo(fama)
	local niveis = {}
	for _, m in Progresso.MELHORIAS do
		local n = 1
		while true do
			local q = Progresso.melhoria({ [m.chave] = n }, m.chave)
			if not q or not Progresso.liberou(fama, q.fama) then
				break
			end
			n += 1
		end
		niveis[m.chave] = n
	end
	return niveis
end
local function comMesas(n)
	local p = Planta.inicial()
	for _, q in { { -42, -10 }, { -26, -10 }, { -42, 6 }, { -26, 6 }, { -42, -26 }, { 30, -10 }, { 46, -10 }, { 30, -26 }, { 46, -26 } } do
		if n <= 1 then
			break
		end
		n -= 1
		local o = { id = "table", x = q[1], z = q[2], giro = 0 }
		assert(Planta.problemaObjeto(p, o) == nil, `mesa do teste: {q[1]}, {q[2]}`)
		Planta.por(p, "table", o.x, o.z, 0)
	end
	return p
end

-- funcionário dentro de parede ou de móvel
local function batendo(p, x, z): string?
	for chave, id in p.paredes do
		if Catalogo.porId[id].vao ~= "porta" then
			local a, b, giro = Planta.ondeParede(chave)
			local l, f = 2, 0.4
			if giro == 90 then
				l, f = f, l
			end
			if math.abs(x - a) < l + 0.3 and math.abs(z - b) < f + 0.3 then
				return "parede " .. chave
			end
		end
	end
	for uid, o in p.objetos do
		for _, q in Planta.areas(o) do
			if x > q[1] - 0.3 and x < q[2] + 0.3 and z > q[3] - 0.3 and z < q[4] + 0.3 then
				return `{o.id} {uid}`
			end
		end
	end
	return nil
end
local function olhar(nome, r, t)
	local postos = {}
	for _, a in Progresso.AREAS do
		local area = a.area
		local c = r.cenas["w" .. area]
		if a.item and area ~= "salon" and r.equipe[area] then
			-- parado perto da máquina dele, um em cada lugar; sem máquina, não aparece
			local uid = r.c.e.k.tem[a.item]
			confere(`{nome}: {area} aparece com a máquina`, (c ~= nil) == (uid ~= nil), tostring(uid))
			if c and uid then
				local x, z = c.p[1][1], c.p[1][2]
				local perto = false
				for _, q in Planta.areas(r.p.objetos[uid]) do
					perto = perto or (math.max(q[1] - x, x - q[2], 0) < 2.6 and math.max(q[3] - z, z - q[4], 0) < 2.6)
				end
				confere(`{nome}: {area} na máquina`, perto and #c.p == 1, `{x}, {z}`)
				confere(`{nome}: {area} tem o seu lugar`, not postos[`{x},{z}`], `{x}, {z}`)
				postos[`{x},{z}`] = true
			end
		end
		if c then
			local x, z = Caminho.em(c.p, (t - c.t) * c.vel)
			local bate = batendo(r.p, x, z)
			confere(`{nome}: {area} não atravessa`, not bate, `{x}, {z} dentro de {bate}`)
			confere(`{nome}: {area} com carga certa`, not c.carga or (c.carga[2] <= Progresso.carga(r.equipe[area]) and c.carga[1] ~= nil), "")
		end
	end
end

local PARTES = {}

PARTES[1] = function() -- equipe completa, sem jogador: a comida sai sozinha, e a conta fecha
	for _, q in {
		{ nome = "nível 1, fama 0.5", fama = 0.5, nivel = 1, mesas = 3, minimo = 3 },
		{ nome = "nível 4, fama 1.5", fama = 1.5, nivel = 4, mesas = 5, minimo = 8 },
	} do
		local p = comMesas(q.mesas)
		local t = 1000
		local r = B.restaurante(p, t, { dinheiro = 500, fama = q.fama, equipe = todos(q.nivel), niveis = maximo(q.fama), bezerros = true })
		local pao, carne = contar(r)
		local depois
		for k = 1, 40 * 600 do
			t += 0.1
			r.passo(t)
			if k == 10 * 600 then
				depois = r.s.servidos -- os 10 primeiros minutos gastam o estoque do começo
			end
			if k % 7 == 0 then
				olhar(q.nome, r, t)
			end
			if k % 50 == 0 then
				confere("nada negativo", not negativo(r), tostring(negativo(r)))
			end
		end
		local pao2, carne2 = contar(r)
		confere(`{q.nome}: pão bate`, pao2 == pao + r.colhido, `{pao2}, esperava {pao + r.colhido}`)
		confere(`{q.nome}: carne só vem de boi`, (carne2 - carne) % Progresso.valor(r.niveis, "carnes") == 0, `{carne2 - carne}`)
		confere(`{q.nome}: dinheiro bate`, r.dinheiro == 500 + r.s.servidos * r.s:valor() - r.gastou, `{r.dinheiro}`)
		local porMinuto = (r.s.servidos - depois) / 30
		confere(`{q.nome}: atende sozinha`, porMinuto >= q.minimo, `{porMinuto} por minuto`)
		local k = r.c.e.k
		print(string.format("%s: %.1f por minuto; estoque trigo %d farinha %d massa %d pao %d | doca %d crua %d moida %d fritas %d | prontos %d", q.nome, porMinuto, k.trigo, k.farinha, k.massa, k.pao, k.doca, k.cru, k.moida, k.fritas, k.lanches))
	end
end

PARTES[2] = function() -- do meio para o fim do jogo, tudo no máximo que a fama deixa
	-- com 10 mesas, o salão atende até 25 por minuto; o resto da procura é do delivery (etapa 5)
	for _, q in { { 2.5, 6, 10, 15 }, { 4.9, 10, 10, 20 } } do
		local t = 1000
		local r = B.restaurante(comMesas(q[3]), t, { dinheiro = 5000, fama = q[1], equipe = todos(q[2]), niveis = maximo(q[1]), bezerros = true })
		local depois
		for k = 1, 30 * 600 do
			t += 0.1
			r.passo(t)
			if k == 10 * 600 then
				depois = r.s.servidos
			end
			if k % 23 == 0 then
				olhar("fama " .. q[1], r, t)
			end
		end
		confere("nada negativo", not negativo(r), tostring(negativo(r)))
		local porMinuto = (r.s.servidos - depois) / 20
		confere(`fama {q[1]}: atende sozinha`, porMinuto >= q[4], `{porMinuto} por minuto`)
		local k = r.c.e.k
		print(string.format("fama %.1f nível %d: %.1f por minuto (chegam até %d); trigo %d farinha %d massa %d pao %d | doca %d crua %d moida %d fritas %d | prontos %d", q[1], q[2], porMinuto, Numeros.chegamComeco + 50 * (q[1] - 0.1) / 4.9, k.trigo, k.farinha, k.massa, k.pao, k.doca, k.cru, k.moida, k.fritas, k.lanches))
	end
end

PARTES[3] = function() -- começo de verdade: $60, sem ninguém contratado, seguindo as dicas
	local t = 1000
	local r = B.restaurante(Planta.inicial(), t, { dinheiro = 60, semente = 7 })
	local contratou
	for k = 1, 30 * 600 do
		t += 0.1
		r.passo(t)
		B.robo(r, t)
		contratou = contratou or (r.dinheiro >= Numeros.contratarPreco[1] and k / 600)
	end
	confere("sem caixa o jogador entrega", r.s.servidos >= 20, `{r.s.servidos}`)
	confere("entrega no caixa", (r.vezes.servir or 0) >= 5, `{r.vezes.servir}`)
	confere("junta para o primeiro funcionário", contratou, "não juntou $150")
	print(`sozinho: {r.s.servidos} servidos em 30 min, ${r.dinheiro}, $150 aos {contratou and math.floor(contratou * 10) / 10} min, fama {Progresso.fama((Progresso.somarFama(0, 0, r.xp)))}`)

	-- sem nenhum balcão, os prontos ficam na montagem e dá para servir mesmo assim
	local p = Planta.inicial()
	for uid, o in table.clone(p.objetos) do
		if o.id == "counter" then
			p.objetos[uid] = nil
		end
	end
	t = 1000
	r = B.restaurante(p, t, { semente = 3 })
	for _ = 1, 15 * 600 do
		t += 0.1
		r.passo(t)
		B.robo(r, t)
	end
	confere("sem balcão também serve", r.s.servidos >= 8, `{r.s.servidos}`)
	-- e com quem monte
	t = 1000
	r = B.restaurante(p, t, { semente = 3, equipe = { oven = 1, fryer = 1, assembly = 1, salon = 1 } })
	for _ = 1, 5 * 600 do
		t += 0.1
		r.passo(t)
	end
	confere("sem balcão, com equipe", r.s.servidos >= 4, `{r.s.servidos}`)
end

PARTES[4] = function() -- o dono constrói com a equipe andando
	local p = comMesas(3)
	local t = 1000
	local r = B.restaurante(p, t, { dinheiro = 500, fama = 1, equipe = todos(3), bezerros = true })
	local pao, carne = contar(r)
	local function uidDe(id)
		for uid, o in p.objetos do
			if o.id == id then
				return uid
			end
		end
		return nil
	end
	local guardado
	for k = 1, 25 * 600 do
		t += 0.1
		r.passo(t)
		if k % 9 == 0 then
			olhar("obra", r, t)
		end
		if k % 130 == 0 then
			local volta = k // 130 % 8
			if volta == 0 or volta == 4 then -- some e volta o lugar para onde alguém vai
				local id = ({ "mill", "grinder", "dough", "field_wheat", "assembly", "pen", "oven" })[(k // 130) % 7 + 1]
				local uid = uidDe(id)
				guardado = p.objetos[uid]
				p.objetos[uid] = nil
			elseif volta == 1 or volta == 5 then
				if guardado then
					Planta.por(p, guardado.id, guardado.x, guardado.z, guardado.giro)
				end
			elseif volta == 2 then -- fecha a cozinha com gente dentro
				Planta.porParede(p, "h:14:8", "wall2_brick")
			elseif volta == 3 then
				Planta.porParede(p, "h:14:8", "door2_brick")
			elseif volta == 6 then -- fecha o fundo: ninguém vai à doca
				for i = 12, 17 do
					p.paredes[`h:{i}:29`] = "wall_brick"
				end
			else
				for i = 12, 17 do
					p.paredes[`h:{i}:29`] = nil
				end
			end
			r.mudou(t)
		end
	end
	local pao2, carne2 = contar(r)
	confere("obra: pão bate", pao2 == pao + r.colhido, `{pao2}, esperava {pao + r.colhido}`)
	confere("obra: carne bate", (carne2 - carne) % 5 == 0, `{carne2 - carne}`)
	confere("obra: continua atendendo", r.s.servidos > 40, `{r.s.servidos}`)
	r.t:limpar()
	r.s:limpar()
	confere("limpou todos", next(r.cenas) == nil, "sobrou alguém")
	print(`obra: {r.s.servidos} servidos em 25 min`)
end

PARTES[5] = function() -- salva, vira texto (como na nuvem), volta em outro dia: nada muda
	local t = 1700000000.37
	local p = comMesas(3)
	p.paredes["h:2:2"], p.pisos["3:3"] = "wall_cream", "floor_wood"
	local niveis = { trigo = 2, carnes = 3 }
	local r = B.restaurante(p, t, { dinheiro = 900, fama = 1.2, equipe = todos(2), niveis = niveis, bezerros = true })
	local d = Salvo.ler(nil)
	confere("começo: $60 e fama 0.1", d.dinheiro == 60 and Progresso.fama(d.passo) == 0.1 and not d.planta and next(d.equipe) == nil, "")
	for volta = 1, 6 do
		for _ = 1, 4 * 600 + volta * 37 do
			t += 0.1
			r.passo(t)
		end
		local pao, carne = contar(r)
		local comidos = r.s.servidos
		local maos = r.t:maos()
		table.insert(maos, { item = "lanche", n = r.s:nasBandejas() })
		d.dinheiro, d.ganho, d.passo, d.xpFama = r.dinheiro, 12345, 11, 77
		d.niveis, d.equipe, d.planta = niveis, todos(2), p
		d.forca, d.agilidade, d.bezerros = 1234.9, 99.2, false
		d.estoque, d.comprados = { counter = 2 }, { table = 2 }
		d.cozinha = r.c:guardar(maos)
		for uid, o in p.objetos do -- cada móvel de uma cor, alguns sem pintar
			local k = (tonumber(uid) + volta) % 20
			o.cor = Cores.valida(k)
			o.detalhe = Cores.valida(19 - k)
		end
		local texto = serde.encode("json", Salvo.copiar(d))
		if volta == 6 then
			print(`salvamento: {#texto} letras (a nuvem aceita 4 milhões)`)
		end
		local v = Salvo.ler(serde.decode("json", texto))
		confere("fama, dinheiro e skills voltam", v.dinheiro == d.dinheiro and v.passo == 11 and v.xpFama == 77 and v.forca == 1234 and v.agilidade == 99 and v.bezerros == false and v.ganho == 12345, texto:sub(1, 200))
		confere("níveis e equipe voltam", v.niveis.trigo == 2 and v.niveis.carnes == 3 and v.equipe.cattle == 2 and v.equipe.mill == 2 and v.equipe.assembly == 2, "")
		confere("inventário volta", v.estoque.counter == 2 and v.comprados.table == 2, "")
		local iguais = v.planta.proximo == p.proximo
		for _, lista in { "paredes", "pisos", "objetos" } do
			for chave, a in p[lista] do
				local b = v.planta[lista][chave]
				iguais = iguais and b ~= nil and (a == b or (a.id == b.id and a.x == b.x and a.z == b.z and a.giro == b.giro and a.cor == b.cor and a.detalhe == b.detalhe))
			end
			for chave in v.planta[lista] do
				iguais = iguais and p[lista][chave] ~= nil
			end
		end
		confere("construção volta igual", iguais, "mudou")
		local e1, d1 = r.c.e, r.dinheiro
		-- volta horas depois
		t += if volta % 2 == 0 then 36000 else 5
		p, niveis = v.planta, v.niveis
		r = B.restaurante(p, t, { dinheiro = d1, fama = 1.2, equipe = v.equipe, niveis = niveis, bezerros = true, salvo = v.cozinha })
		local pao2, carne2 = contar(r)
		confere("pão volta", pao2 == pao - comidos, `{pao2}, esperava {pao - comidos}`)
		confere("carne volta", carne2 == carne - comidos, `{carne2}, esperava {carne - comidos}`)
		for chave, a in e1 do
			if a.u then
				confere("campo volta", #r.c.e[chave].u == #a.u, `{chave}`)
			elseif a.bois then
				confere("curral volta", #r.c.e[chave].bois == #a.bois and r.c.e[chave].milho >= a.milho, `{chave}`)
			end
		end
		confere("nada negativo", not negativo(r), tostring(negativo(r)))
	end
end

PARTES[6] = function() -- salvamento estragado, item que não existe mais, e a trava entre servidores
	local lixo = {
		dinheiro = 0 / 0, passo = 9999, xpFama = -5, niveis = { trigo = 99, carnes = "x", forno = "x", nada = 3 }, equipe = { field = 50, robo = 2 },
		estoque = { table = 1, antigo = 3, [4] = 2 }, comprados = "nada",
		planta = {
			paredes = { ["h:1:1"] = "wall_brick", ["h:99:1"] = "wall_brick", ["h:2:1"] = "wall_futuro" }, pisos = 7,
			objetos = { ["1"] = { id = "table", x = 0, z = 0, giro = 0, cor = 99, detalhe = "azul" }, ["2"] = { id = "table", x = 1, z = 1, giro = 0 }, ["x"] = { id = "oven" }, ["3"] = { id = "robot", x = 30, z = 30, giro = 0 }, ["4"] = { id = "pen", x = 20, z = 40, giro = 0, cor = 2.5, detalhe = 0 / 0 }, ["5"] = "a" },
		},
		cozinha = { k = { pao = -3, lanches = 1e99, frig = 2 }, lugares = { p4 = { milho = 500, bois = { { k = 99 }, { k = 2, comeu = 1 }, { k = 2 }, 5 } }, zz = 3, f9 = { u = "a" } }, guardados = 3 },
	}
	local d = Salvo.ler(lixo)
	confere("dinheiro estragado", d.dinheiro == 60, `{d.dinheiro}`)
	confere("fama no máximo", Progresso.fama(d.passo) == 5, `{Progresso.fama(d.passo)}`)
	confere("níveis no máximo", d.niveis.trigo == 5 and d.niveis.carnes == nil and d.niveis.forno == nil and d.equipe.oven == nil and d.niveis.nada == nil and d.equipe.field == 10 and d.equipe.robo == nil, "")
	confere("paredes boas ficam", d.planta.paredes["h:1:1"] == "wall_brick" and d.planta.paredes["h:99:1"] == nil, "")
	confere("o que não cabe vai para o inventário", d.estoque.wall_brick == 1 and d.estoque.wall_futuro == 1 and d.estoque.robot == 1 and d.estoque.table == 2 and d.estoque.antigo == 3, serde.encode("json", d.estoque))
	confere("uma das mesas fica", Planta.contar(d.planta, "table") == 1 and d.planta.proximo >= 5, "")
	for uid, o in d.planta.objetos do
		confere("cor que não existe vira a original", o.cor == nil and o.detalhe == nil, `{uid}`)
	end
	local r = B.restaurante(d.planta, 1000, { niveis = d.niveis, equipe = d.equipe, salvo = d.cozinha })
	for k = 1, 600 do
		r.passo(1000 + k / 10)
	end
	confere("cozinha estragada funciona", not negativo(r), tostring(negativo(r)))

	-- salvo antes de haver um funcionário por máquina: nada do que foi comprado se perde
	local v = Salvo.ler({ v = 1, equipe = { kitchen = 3, field = 2, salon = 4 }, niveis = { forno = 3, moedor = 2, frita = 1, trigo = 2 } })
	confere("o cozinheiro vira os da cozinha", v.equipe.dough == 3 and v.equipe.assembly == 3 and v.equipe.fryer == 3 and v.equipe.kitchen == nil, serde.encode("json", v.equipe))
	confere("quem levava a farinha ganha o moinho", v.equipe.mill == 2 and v.equipe.field == 2 and v.equipe.salon == 4 and v.equipe.cattle == nil, serde.encode("json", v.equipe))
	confere("nível da máquina vira funcionário", v.equipe.oven == 7 and v.equipe.grinder == 4 and v.niveis.forno == nil and v.niveis.trigo == 2, serde.encode("json", v.equipe))
	for chave, valores in { oven = { Numeros.segundosForno, 2, 4, 8, 12, 16 }, fryer = { Numeros.segundosFritar, 2, 4, 8, 12, 16 } } do
		for n = 2, 5 do -- os lotes que as máquinas faziam antes
			local novo = Salvo.ler({ v = 1, niveis = { [if chave == "oven" then "forno" else "frita"] = n } }).equipe[chave]
			confere("rende o mesmo que antes", Progresso.posto(chave, novo) <= valores[1] / valores[n + 1] * 1.13, `{chave} {n}: {Progresso.posto(chave, novo)}`)
		end
	end
	local outra = Salvo.ler(serde.decode("json", serde.encode("json", Salvo.copiar(v))))
	confere("converte uma vez só", serde.encode("json", outra.equipe, false) ~= "" and outra.equipe.mill == 2 and outra.equipe.oven == 7 and outra.equipe.cattle == nil, "")
	outra.equipe.mill = nil
	confere("salvo novo não ganha moleiro", Salvo.ler(Salvo.copiar(outra)).equipe.mill == nil, "")

	-- restaurante salvo antes da grade: volta inteiro, encaixado nela
	local antigo = Planta.inicial()
	antigo.objetos = {}
	for i, q in {
		{ "table", -10, -45, 0 }, { "counter", 5, -45, 90 }, { "counter", 5, -41, 90 }, { "counter", 5, -37, 90 }, { "dough", 13, -46, 90 }, { "oven", 13, -41, 90 }, { "rack", 14, -36, 90 },
		{ "fridge", 13, -31, 90 }, { "assembly", -12, -30, 0 }, { "fryer", -13, -35, 270 }, { "grinder", 6, -31, 0 }, { "field_wheat", -50, 32, 0 }, { "field_wheat", -37, 32, 0 }, { "field_wheat", -24, 32, 0 },
		{ "field_corn", -50, 48, 0 }, { "field_corn", -37, 48, 0 }, { "mill", 48, 12, 0 }, { "pen", 25, 45, 0 }, { "pen", 47, 45, 0 },
	} do
		antigo.objetos[tostring(i)] = { id = q[1], x = q[2], z = q[3], giro = q[4] }
	end
	antigo.proximo = 20
	local volta = Salvo.ler({ planta = antigo })
	local ficou, guardados = 0, 0
	for uid, o in volta.planta.objetos do
		ficou += 1
		local x, z = Planta.encaixar(o.id, o.x, o.z, o.giro)
		confere("volta na grade", x == o.x and z == o.z and Planta.problemaObjeto(volta.planta, o, uid) == nil, o.id)
	end
	for _, n in volta.estoque do
		guardados += n
	end
	-- o caixa entra no lugar de um balcão, que vai para o inventário
	confere("nada se perde", ficou + guardados == 20 and volta.estoque.counter == 1 and Planta.contar(volta.planta, "checkout") == 1, `{ficou} + {guardados}`)
	print(`salvo antes da grade: {ficou} no lugar, {guardados} no inventário ({serde.encode("json", volta.estoque)})`)

	-- dois servidores e uma nuvem de mentira
	local nuvem, relogio, falha = {}, 1000, false
	local avisos = 0
	local function servidor(id)
		local servicos = {
			DataStoreService = { GetDataStore = function()
				return { UpdateAsync = function(_, chave, muda)
					if falha then
						error("nuvem fora do ar")
					end
					local novo = muda(nuvem[chave] and serde.decode("json", nuvem[chave]))
					if novo ~= nil then
						nuvem[chave] = serde.encode("json", novo)
					end
				end }
			end },
			HttpService = { GenerateGUID = function() return "guid" end },
			RunService = { IsStudio = function() return false end },
		}
		local jogo = { JobId = id }
		function jogo:GetService(nome)
			return servicos[nome]
		end
		local raiz = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', ""):match("^(.*)/ferramentas/[^/]*$") or "."
		return luau.load(fs.readFile(raiz .. "/src/ServerScriptService/Servidor/Perfil.luau"), { debugName = "Perfil", environment = {
			game = jogo, os = { time = function() return relogio end }, warn = function() avisos += 1 end,
		} })()
	end
	local A, C = servidor("A"), servidor("C")
	local como, dados = A.ler(7)
	confere("primeira vez", como == "ok" and Salvo.ler(dados).dinheiro == 60, como)
	confere("grava", A.gravar(7, { dinheiro = 100 }, false) == "ok", "")
	confere("outro servidor espera", C.ler(7) == "ocupado", "")
	confere("outro servidor não grava", C.gravar(7, { dinheiro = 5 }, false) == "perdeu", "")
	falha = true
	confere("nuvem fora do ar: erro, sem dados", select("#", A.ler(8)) >= 1 and A.ler(8) == "erro" and select(2, A.ler(8)) == nil and A.gravar(7, { dinheiro = 0 }, true) == "erro", "")
	falha = false
	confere("a falha não mudou nada", serde.decode("json", nuvem["7"]).dinheiro == 100, "")
	confere("sai", A.gravar(7, { dinheiro = 130 }, true) == "ok", "")
	como, dados = C.ler(7)
	confere("o outro lê o último", como == "ok" and dados.dinheiro == 130, como)
	confere("o antigo não grava mais", A.gravar(7, { dinheiro = 1 }, false) == "perdeu" and serde.decode("json", nuvem["7"]).dinheiro == 130, "")
	relogio += 100
	confere("ainda dele", A.ler(7) == "ocupado", "")
	relogio += 100 -- C caiu sem gravar
	confere("servidor caído libera depois de 3 minutos", A.ler(7) == "ok", "")
end

PARTES[7] = function() -- contas da fama, dos preços e das skills
	confere("fama começa em 0.1", Progresso.fama(0) == 0.1 and Progresso.fama(9) == 1 and Progresso.fama(49) == 5, "")
	local passo, xp = Progresso.somarFama(0, 0, 199)
	confere("199 XP ainda é 0.1", passo == 0 and xp == 199, `{passo} {xp}`)
	passo, xp = Progresso.somarFama(passo, xp, 1)
	confere("200 XP sobe para 0.2", passo == 1 and xp == 0, `{passo} {xp}`)
	passo, xp = Progresso.somarFama(0, 0, 1e12)
	confere("para em 5.0", Progresso.fama(passo) == 5 and xp == 0 and Progresso.pedeFama(passo) == nil, `{passo} {xp}`)
	confere("nunca diminui", (Progresso.somarFama(5, 10, -999)) == 5, "")
	for k = 0, 48 do
		confere("cada 0.1 pede mais", (Progresso.pedeFama(k + 1) or math.huge) > Progresso.pedeFama(k), `{k}`)
	end
	for _, q in { { 0.1, 3 }, { 0.9, 3 }, { 1, 5 }, { 1.9, 5 }, { 2, 10 }, { 5, 10 } } do
		confere(`mesas na fama {q[1]}`, Catalogo.limite("table", q[1]) == q[2], `{Catalogo.limite("table", q[1])}`)
	end
	for _, m in Progresso.MELHORIAS do
		confere("textos da melhoria", Textos.tem("up." .. m.item) and Textos.tem("item." .. m.item) and (Catalogo.porId[m.item] or m.item == "dock"), m.item)
		confere("preços da melhoria", #Numeros[m.chave .. "Precos"] == #Numeros[m.chave .. "Valores"] - 1 and #Numeros[m.chave .. "Fama"] == #Numeros[m.chave .. "Precos"], m.chave)
	end
	for _, a in Progresso.AREAS do
		confere("textos da equipe", Textos.tem("team." .. a.area) and Textos.tem("team.does_" .. a.area), a.area)
	end
	for _, item in Catalogo.ITENS do
		confere("texto do item", Textos.tem("item." .. item.id) and Textos.tem("tab." .. item.aba), item.id)
	end
	local extras = 0
	for _, item in Catalogo.ITENS do
		extras += if item.bonus then 1 else 0
	end
	confere("um item para cada objeto do simulador", extras == #Numeros.extras and Catalogo.porId.trash_can.fama == 0.3 and Catalogo.porId.cash_register.preco == 100, `{extras}`)
	confere("bônus soma", Catalogo.bonus({ a = { id = "trash_can" }, b = { id = "cash_register" }, c = { id = "table" } }) == 4, "")
	local equipe = {}
	confere("1º por $150", Progresso.contratar(equipe).preco == 150, "")
	equipe.salon = 1
	confere("2º também por $150", Progresso.contratar(equipe).preco == 150, "")
	confere("um preço para cada um", #Numeros.contratarPreco == #Progresso.AREAS and #Numeros.contratarFama == #Progresso.AREAS, "")
	for i, a in Progresso.AREAS do
		equipe[a.area] = 1
		confere("lugar de cada um", a.item == nil or (Catalogo.porId[a.item] and Textos.tem("each." .. a.item) and Progresso.daMaquina[a.item] == a.area), a.area)
		if Progresso.POSTOS[a.area] then
			confere("máquina com conta", a.area == a.item and Tarefas.DENTRO[a.item] and Numeros.postoFator[Progresso.POSTOS[a.area]], a.area)
			for n = 1, #Numeros.funcCarrega - 1 do
				confere("cada nível é mais rápido", Progresso.porUnidade(a.area, n + 1) < Progresso.porUnidade(a.area, n), `{a.area} {n}`)
			end
			confere("contratar já acelera", not Progresso.SEM_NINGUEM[a.item] or Progresso.porUnidade(a.area, 1) < Progresso.SEM_NINGUEM[a.item], a.area)
		end
	end
	confere("todos contratados", Progresso.contratar(equipe) == nil, "")
	confere("o 2º da mesma ferramenta por $1.500", Progresso.contratar(equipe, "oven2").preco == 1500 and Progresso.contratar({ oven2 = 1 }, "oven").preco == 1500, "")
	confere("começar pelo segundo forno não muda o preço", Progresso.contratar({}, "oven2").preco == 150, "")
	confere("duas ferramentas só a partir da fama 1.0", Catalogo.limite("oven", 0.9) == 1 and Catalogo.limite("oven", 1) == 2 and Catalogo.limite("checkout", 5) == 1 and Catalogo.limite("fridge", 5) == 1, "")
	confere("a segunda é paga", Catalogo.preco("oven", 0) == Numeros.maquinaPreco and Catalogo.preco("checkout", 0) == 0, "")
	local famas = {}
	for n = 1, 10 do
		equipe.salon = n
		local q = Progresso.treinar(equipe, "salon")
		famas[n] = if q then q.fama else -1
	end
	confere("nível do funcionário pela fama", table.concat(famas, " ") == "0 1 1 2 2 3 3 4 4 -1", table.concat(famas, " "))
	confere("skills no começo", Progresso.carrega(0) == 5 and Progresso.andar(0) == 16 and Progresso.skill(299) == 1 and Progresso.skill(300) == 2, "")
	confere("skills no fim", Progresso.skill(1e12) == 50 and Progresso.carrega(1e12) == 17 and math.abs(Progresso.andar(1e12) - 23.84) < 0.01, `{Progresso.carrega(1e12)} {Progresso.andar(1e12)}`)
end

local parte = tonumber(process.args[1])
for k, faz in PARTES do
	if not parte or parte == k then
		faz()
	end
end
B.fim()
