-- Testa os objetos entre as famas e a decoração sem abrir o Studio:  lune run ferramentas/testar-objetos.luau
-- Põe todos eles num restaurante de verdade, com salão, cozinha, fazenda e 10 mesas: cabe, os clientes continuam
-- chegando, o bônus soma certo, e comprar, sair e voltar mantém tudo.
local process = require("@lune/process")
local serde = require("@lune/serde")
local B = require("./teste-base")
local Servidor = require("./teste-servidor")
local Catalogo, Planta, Numeros, Progresso = B.carregar("Catalogo"), B.carregar("Planta"), B.carregar("Numeros"), B.carregar("Progresso")
local Regras, Modulo, Salvo, Textos = B.carregar("RegrasObjetos"), B.carregar("ModuloObjetos"), B.carregar("Salvo"), B.carregar("Textos")
local confere = B.confere

-- Os ids vão para o salvamento: esta lista só pode crescer.
local IDS = {
	extras = "trash_can sidewalk_sign cash_register soda_machine string_lights radio patio_umbrella potted_plants ceiling_fan ice_cream_machine uniform neon_sign sidewalk_benches aquarium playground picture_wall fountain red_carpet milkshake_machine order_screen garden arcade big_screen parking_roof giant_burger fireworks owner_statue",
	decor = "decor_plant decor_rug_striped decor_flower_box decor_bush decor_flower_pot decor_floor_lamp decor_easel decor_rug_modern decor_side_table decor_divider decor_palm decor_bookshelf decor_sofa decor_rug_round decor_mirror decor_flower_arch",
}
local TODOS = {}
for _, aba in { "extras", "decor" } do
	for _, id in IDS[aba]:split(" ") do
		table.insert(TODOS, id)
	end
end
local function so(...): any
	local lista = {}
	for k, id in { ... } do
		lista[tostring(k)] = { id = id }
	end
	return lista
end
local function quantos(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

------------------------------------------------------------------ um restaurante cheio

local function sala(p, i1, i2, j1, j2, porta)
	for i = i1, i2 do
		p.paredes[`h:{i}:{j1}`] = if i == porta then "door_brick" else "wall_brick"
		p.paredes[`h:{i}:{j2 + 1}`] = if i == porta then "door_brick" else "wall_brick"
	end
	for j = j1, j2 do
		p.paredes[`v:{i1}:{j}`], p.paredes[`v:{i2 + 1}:{j}`] = "wall_brick", "wall_brick"
	end
end
local function por(p, id, x, z, giro)
	local o = { id = id, x = x, z = z, giro = giro or 0 }
	local a, b = Planta.encaixar(id, x, z, giro or 0)
	assert(a == x and b == z and not Planta.problemaObjeto(p, o), `{id} em {x}, {z}: {Planta.problemaObjeto(p, o)}`)
	return Planta.por(p, id, x, z, giro or 0)
end
local function restaurante()
	local p = Planta.nova()
	sala(p, 5, 24, 2, 14, 14)
	for a = 0, 4 do
		por(p, "table", -34 + a * 16, -42)
		por(p, "table", -34 + a * 16, -26)
	end
	por(p, "checkout", -10, -10)
	por(p, "assembly", 12, -10)
	for i, id in { "dough", "oven", "rack", "fridge", "fryer", "grinder" } do
		por(p, id, 14 + i * 4, -2)
	end
	for i = 0, 2 do
		por(p, "field_wheat", -50 + 16 * i, 34)
	end
	for i = 0, 1 do
		por(p, "field_corn", -50 + 16 * i, 50)
	end
	por(p, "mill", 50, 14)
	por(p, "pen", 22, 46)
	por(p, "pen", 46, 46)
	return p
end

-- Cada objeto no primeiro lugar que serve, sem fechar o caminho de nada, como o dono faria.
-- Os de dentro procuram a partir do salão; os outros, a partir da calçada.
local function espalhar(p, ids)
	local onde = {}
	for _, id in ids do
		local item = Catalogo.porId[id]
		local achou = nil
		local giros = if item.camada == "chao" then { 0 } else { 0, 90 }
		local z1 = if item.camada then -50 else -58
		for z = z1, 28, 4 do
			for x = -58, 58, 4 do
				for _, giro in giros do
					local a, b, g = Planta.encaixar(id, x, z, giro)
					local o = { id = id, x = a, z = b, giro = g }
					if (math.abs(a) < 12 and b < -40 and not item.camada) or Planta.problemaObjeto(p, o) then
						continue -- a entrada fica livre
					end
					local uid = Planta.por(p, id, a, b, g)
					if #Planta.semCaminho(p) == 0 then
						achou = uid
						break
					end
					p.objetos[uid] = nil
				end
				if achou then
					break
				end
			end
			if achou then
				break
			end
		end
		confere(`{id} cabe no restaurante cheio`, achou ~= nil, "não achou lugar")
		onde[id] = achou
	end
	return onde
end
local cheio = restaurante()
local onde = espalhar(cheio, TODOS)

local PARTES = {}

PARTES[1] = function() -- catálogo e regras de lugar
	local vistos = { extras = {}, decor = {} }
	for _, item in Catalogo.ITENS do
		if vistos[item.aba] then
			table.insert(vistos[item.aba], item.id)
			confere("texto em português diferente do código", Textos.t("item." .. item.id, "pt") ~= "item." .. item.id, item.id)
			confere("texto curto", #Textos.t("item." .. item.id, "en") <= 20, item.id)
			confere("quadrados inteiros", item.largura % 4 == 0 and item.fundo % 4 == 0, item.id)
			confere("preço, fama e limite", item.preco > 0 and item.fama > 0 and item.fama < 5 and item.limite >= 1, item.id)
		end
	end
	for aba, lista in IDS do
		confere(`ids da aba {aba}, em ordem de fama`, table.concat(vistos[aba], " ") == lista, table.concat(vistos[aba], " "))
		confere("um item por linha do simulador", #vistos[aba] == #Numeros[if aba == "extras" then "extras" else "decoracao"], aba)
	end
	local soma = 0
	for _, q in Numeros.extras do
		soma += q.bonus
	end
	confere("bônus de todos os objetos", Catalogo.bonus(cheio.objetos) == soma, `{Catalogo.bonus(cheio.objetos)} e {soma}`)

	-- tapete: divide o lugar com a mesa, não com outro tapete; e ninguém tropeça nele
	local p = Planta.nova()
	Planta.por(p, "table", 2, 2, 0)
	confere("tapete embaixo da mesa", Planta.problemaObjeto(p, { id = "decor_rug_modern", x = 0, z = 0, giro = 0 }) == nil, "")
	local livres = table.concat(B.carregar("Planta").semCaminho(p), ",")
	local antes = Planta.grade(p)
	Planta.por(p, "decor_rug_modern", 0, 0, 0)
	Planta.por(p, "ceiling_fan", 0, 0, 0)
	confere("tapete com tapete", Planta.problemaObjeto(p, { id = "red_carpet", x = 4, z = 2, giro = 0 }) == "build.object_in_way", "")
	confere("a mesa volta para cima do tapete", Planta.problemaObjeto(p, { id = "table", x = 2, z = 2, giro = 0 }, "1") == nil, "")
	local mudou = false
	for c, preso in Planta.grade(p) do
		mudou = mudou or preso ~= antes[c]
	end
	confere("tapete e ventilador não fecham caminho", not mudou and livres == table.concat(Planta.semCaminho(p), ","), "")
	-- varal: só os postes ocupam
	for _, q in { { 0, 0, 4 }, { 90, 4, 0 } } do
		local v = Planta.nova()
		Planta.por(v, "string_lights", 2, 2, 0)
		v.objetos["1"].giro = q[1]
		if q[1] == 90 then
			v.objetos["1"].x, v.objetos["1"].z = Planta.encaixar("string_lights", 2, 2, 90)
		end
		local o = v.objetos["1"]
		confere("passa pelo meio do varal", Planta.problemaObjeto(v, { id = "trash_can", x = o.x, z = o.z, giro = 0 }) == nil, `{q[1]}`)
		confere("o poste ocupa", Planta.problemaObjeto(v, { id = "trash_can", x = o.x + q[3], z = o.z + q[2], giro = 0 }) == "build.object_in_way", `{q[1]}`)
	end
	-- os de lugar fixo: em qualquer planta, sem ocupar nada
	for _, id in { "parking_roof", "giant_burger" } do
		confere(`{id} não ocupa a planta`, #Planta.areas({ id = id, x = 0, z = 0, giro = 0 }) == 0 and Planta.problemaObjeto(cheio, { id = id, x = 0, z = 0, giro = 0 }) == nil, "")
	end
	local x, y, z, _, solto = Planta.lugar(cheio, { id = "giant_burger", x = 0, z = 0, giro = 0 })
	confere("hambúrguer em cima do telhado", y == Planta.ALTURA + 0.6 and not solto and Planta.dentro(cheio)[Planta.quadradoEm(x, z)], `{x}, {y}, {z}`)
	local _, _, _, _, semTelhado = Planta.lugar(Planta.nova(), { id = "giant_burger", x = 0, z = 0, giro = 0 })
	confere("sem telhado, tem poste", semTelhado, "")
	local _, _, _, _, solto2 = Planta.lugar(Planta.nova(), { id = "ceiling_fan", x = 0, z = 0, giro = 0 })
	confere("ventilador ao ar livre tem poste", solto2, "")
	local x2, _, z2 = Planta.lugar(cheio, { id = "parking_roof", x = 0, z = 0, giro = 0 })
	confere("cobertura na frente do lote", x2 == 0 and z2 == -60, "")
end

PARTES[2] = function() -- decoração: cada tipo uma vez, com teto
	confere("vazio", Regras.decoracao({}) == 0, "")
	confere("um vaso", Regras.decoracao(so("decor_plant")) == 1, "")
	confere("vaso repetido não soma", Regras.decoracao(so("decor_plant", "decor_plant", "decor_plant")) == 1, "")
	confere("dois tipos", Regras.decoracao(so("decor_plant", "decor_sofa", "table")) == 2, "")
	confere("teto", Regras.decoracao(cheio.objetos) == Numeros.decoracaoTeto, "")
	confere("o módulo soma o mesmo", Modulo.renda({ planta = cheio }) == Numeros.decoracaoTeto, "")
	confere("sobra tipo para escolher", #Numeros.decoracao >= Numeros.decoracaoTeto + 4, "")
	for _, estragado in { 0 / 0, "x", -5, { 1, { 2 } }, false } do
		confere("salvo estragado", type(Regras.ler(estragado)) == "table", tostring(estragado))
	end
	confere("jogador novo", type(Regras.ler(nil)) == "table", "")
end

-- os clientes de um restaurante com a equipe inteira, por alguns minutos
local function servir(p, minutos)
	local equipe, niveis = {}, {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = 6
	end
	for _, m in Progresso.MELHORIAS do
		niveis[m.chave] = 2
	end
	local r = B.restaurante(p, 1000, { fama = 3, dinheiro = 1e6, equipe = equipe, niveis = niveis, bezerros = true })
	r.c.e.k.lanches = 60
	local t = 1000
	for _ = 1, minutos * 600 do
		t += 0.1
		r.passo(t)
	end
	return r
end
PARTES[3] = function() -- os clientes continuam chegando a todas as mesas
	confere("nada ficou preso", #Planta.semCaminho(cheio) == 0, table.concat(Planta.semCaminho(cheio), ","))
	local antes, depois = servir(restaurante(), 10), servir(cheio, 10)
	print(`  servidos em 10 minutos: {antes.s.servidos} sem os objetos, {depois.s.servidos} com todos`)
	confere("sem dica de problema no salão", depois.s:dica() == nil, `{depois.s:dica()}`)
	confere("vende o mesmo com tudo no lugar", antes.s.servidos > 60 and depois.s.servidos >= antes.s.servidos * 0.9, `{antes.s.servidos} e {depois.s.servidos}`)
end

local function salvoCom(planta, dinheiro, passo)
	local d = Salvo.ler(nil)
	d.dinheiro, d.passo, d.planta = dinheiro, passo, planta
	return serde.encode("json", Salvo.copiar(d))
end
PARTES[4] = function() -- no servidor de verdade: comprar, sair e voltar
	local S = Servidor.novo()
	S.nuvem[1] = salvoCom(restaurante(), 1e6, 49)
	S.nuvem[2] = salvoCom(restaurante(), 1e6, 3) -- fama 0.4
	S.nuvem[3] = salvoCom(restaurante(), 100, 49)
	local ana, bia, caio = S.entrar("Ana", 1), S.entrar("Bia", 2), S.entrar("Caio", 3)
	S.pegar(ana, 1)
	S.pegar(bia, 2)
	S.pegar(caio, 3)
	local gasto = 0
	for _, id in TODOS do
		local o, tinha = cheio.objetos[onde[id]], ana.estado.dinheiro
		local ok, codigo = S.pedir(ana, "objeto", id, o.x, o.z, o.giro, 6, 99)
		confere(`comprou {id}`, ok == true, codigo)
		S.passar(0.3)
		confere(`{id} custou o preço`, tinha - ana.estado.dinheiro <= Catalogo.porId[id].preco, `{tinha} virou {ana.estado.dinheiro}`)
		gasto += Catalogo.porId[id].preco
		-- outro só passa se o limite deixa
		local longe = Catalogo.porId[id].fixo and 0 or -58
		local de_novo, porque = S.pedir(ana, "objeto", id, longe, 26, 0)
		if Catalogo.porId[id].limite == 1 then
			confere(`só um {id}`, not de_novo and porque ~= "build.no_money", tostring(porque))
		elseif de_novo then
			S.passar(0.3)
			for uid, q in ana.estado.planta.objetos do
				if q.id == id and q.x < -50 and q.z > 20 then
					S.pedir(ana, "tirar", "objeto", uid)
				end
			end
			S.passar(0.3)
		end
	end
	confere("fama baixa não compra", select(2, S.pedir(bia, "objeto", "owner_statue", -56, 20, 0)) == "build.need_fame", "")
	confere("fama 0.4 compra a planta verde", S.pedir(bia, "objeto", "decor_plant", -50, 22, 0) == true, "")
	confere("sem dinheiro não compra", select(2, S.pedir(caio, "objeto", "parking_roof", 0, 0, 0)) == "build.no_money", "")
	S.passar(0.5)
	local p = ana.estado.planta
	confere("tudo no lugar", quantos(p.objetos) == quantos(cheio.objetos), `{quantos(p.objetos)} e {quantos(cheio.objetos)}`)
	for _, q in { { "guardar e voltar", "parking_roof" }, { "guardar e voltar", "red_carpet" }, { "guardar e voltar", "giant_burger" } } do
		local uid
		for k, o in ana.estado.planta.objetos do
			uid = if o.id == q[2] then k else uid
		end
		local o, tinha = ana.estado.planta.objetos[uid], ana.estado.comprados[q[2]]
		confere("mover para o mesmo lugar", S.pedir(ana, "mover", uid, o.x, o.z, o.giro) == true, q[2])
		confere("guarda", S.pedir(ana, "tirar", "objeto", uid) == true, q[2])
		S.passar(0.3)
		confere("está no inventário", ana.estado.estoque[q[2]] == 1, q[2])
		confere("volta do inventário", S.pedir(ana, "objeto", q[2], o.x, o.z, o.giro) == true, q[2])
		S.passar(0.3)
		confere("sem pagar de novo", ana.estado.estoque[q[2]] == 0 and ana.estado.comprados[q[2]] == tinha, q[2])
	end
	local function resumo(planta)
		local lista = {}
		for uid, o in planta.objetos do
			table.insert(lista, `{uid} {o.id} {o.x} {o.z} {o.giro} {o.cor} {o.detalhe}`)
		end
		table.sort(lista)
		return table.concat(lista, "\n")
	end
	local antes, comprados = resumo(ana.estado.planta), quantos(ana.estado.comprados)
	S.sair(ana)
	S.passar(5)
	local volta = S.entrar("Ana", 1)
	S.pegar(volta, 4)
	S.passar(0.5)
	confere("volta igual", resumo(volta.estado.planta) == antes, "a planta mudou")
	confere("as compras continuam", quantos(volta.estado.comprados) == comprados and comprados >= #TODOS, `{comprados}`)
	confere("cor que não existe não entra", not antes:find(" 99"), "")
	print(`  tudo custa ${gasto}`)

	-- salvo mexido: posição ruim vai para o inventário, nunca some
	local v = serde.decode("json", salvoCom(restaurante(), 100, 49))
	v.planta.objetos["900"] = { id = "fountain", x = 0, z = -42, giro = 0 } -- em cima das mesas
	v.planta.objetos["901"] = { id = "giant_burger", x = 9999, z = -5, giro = 45 }
	v.planta.objetos["902"] = { id = "decor_sofa", x = "a", z = 0, giro = 0 }
	v.planta.objetos["903"] = { id = "decor_que_nao_existe", x = 0, z = 0, giro = 0 }
	local d = Salvo.ler(v)
	confere("o que não cabe fica guardado", d.estoque.decor_sofa == 1 and d.estoque.decor_que_nao_existe == 1, "")
	local total = quantos(d.planta.objetos) -- quem chega primeiro fica; o outro vai para o inventário
	for _, n in d.estoque do
		total += n
	end
	confere("nada some", total == quantos(v.planta.objetos), `{total}`)
	confere("lugar fixo se acerta sozinho", d.planta.objetos["901"] ~= nil and d.planta.objetos["901"].x == 0, "")
end

PARTES[5] = function() -- o bônus chega ao que o cliente paga: o mesmo dia, com e sem os objetos
	local ganhos = {}
	for k, planta in { restaurante(), restaurante() } do
		if k == 2 then
			for _, id in { "parking_roof", "giant_burger" } do -- não mudam nenhum caminho: a comparação é exata
				Planta.por(planta, id, 0, 0, 0)
			end
			for i, id in { "decor_rug_striped", "decor_rug_modern", "decor_rug_round" } do
				por(planta, id, -40 + i * 16, 4)
			end
		end
		local S = Servidor.novo()
		local d = serde.decode("json", salvoCom(planta, 1000, 0))
		d.passo, d.cozinha = 5, { k = { lanches = 60 } }
		d.equipe = { salon = 5 }
		S.nuvem[1] = serde.encode("json", d)
		local j = S.entrar("Ana", 1)
		S.pegar(j, 1)
		S.passar(240)
		ganhos[k] = j.estado.dinheiro - 1000
	end
	-- 2 + 5 dos objetos e 3 dos três tapetes = 10%; cada pagamento arredonda
	local vezes = ganhos[2] / ganhos[1]
	print(`  em 4 minutos: ${ganhos[1]} sem nada, ${ganhos[2]} com +10%`)
	confere("+10% no caixa", ganhos[1] > 0 and math.abs(vezes - 1.1) < 0.04, `{vezes}`)
end

local parte = tonumber(process.args[1])
for k, faz in PARTES do
	if not parte or parte == k then
		local t = os.clock()
		faz()
		print(string.format("parte %d: %.1f s", k, os.clock() - t))
	end
end
B.fim()
