-- Testa o delivery sem abrir o Studio:  lune run ferramentas/testar-entregas.luau
-- Regras e salvamento, os caminhos dos veículos nos 6 lotes, quantos pedidos por minuto saem com cada um, e um
-- restaurante inteiro com e sem delivery: nada se perde nem nasce do nada, e o salão não fica sem comida.
-- Uma parte só: ... testar-entregas.luau 2  (1 a 6)
local process = require("@lune/process")
local B = require("./teste-base")
local Planta, Tarefas, Numeros, Progresso = B.carregar("Planta"), B.carregar("Tarefas"), B.carregar("Numeros"), B.carregar("Progresso")
local Mapa, Salvo, Textos, Extras = B.carregar("Mapa"), B.carregar("Salvo"), B.carregar("Textos"), B.carregar("Extras")
local Regras, Modulo = B.carregar("RegrasEntregas"), B.carregar("ModuloEntregas")
local confere = B.confere
local v3 = require("@lune/roblox").Vector3.new

------------------------------------------------------------------ um lote com delivery, como em Lotes.server

local api = {}
function api.fama(f)
	return f.fama
end
function api.receber(f, valor, xp)
	f.r.dinheiro += valor
	f.recebeu += valor
	f.r.xp += xp
	return valor
end
function api.recado(f, codigo)
	confere("texto do recado", Textos.tem(codigo), codigo)
	f.recados[codigo] = (f.recados[codigo] or 0) + 1
end
function api.publicar(f, nome, valor)
	f.r.c.e[nome] = valor
	f.r.c.sujos[nome] = true
end
function api.pagar(f, o)
	if not Progresso.liberou(f.fama, o.fama) then
		return "build.need_fame", { n = o.fama }
	elseif f.r.dinheiro < o.preco then
		return "build.no_money", { n = o.preco }
	end
	f.r.dinheiro -= o.preco
	return nil
end
Modulo.iniciar(api)

-- `q`: fama, dinheiro, equipe, niveis, cozinha (salva), extra (salvo), partes (da Burger Factory), forca
local function lote(q, t)
	local r = B.restaurante(q.planta or Planta.inicial(), t, { fama = q.fama, dinheiro = q.dinheiro or 1e6, equipe = q.equipe or {}, niveis = q.niveis or {}, salvo = q.cozinha, bezerros = q.bezerros, semente = q.semente })
	local f = { r = r, fama = q.fama, x = {}, lote = 1, cozinha = r.c, salao = r.s, mao = r.mao, recebeu = 0, recados = {}, d = { forca = q.forca or 0, extra = { robos = { partes = q.partes or 0 } } } }
	f.d.extra.entregas = Regras.ler(q.extra)
	Modulo.abrir(f, t)
	return f
end
local function passo(f, t)
	f.r.passo(t)
	Modulo.passo(f, t)
end
local function comprar(f, ...)
	for _, chave in { ... } do
		local problema = Modulo.PEDIDOS.entregas_comprar(f, chave)
		confere("comprou " .. chave, problema == nil, problema)
	end
end
-- aperta o botão neste lugar, conferindo a tarefa como o servidor
local function usar(f, id, uid, t)
	local cabe = Progresso.carrega(f.d.forca)
	local tarefa = Tarefas.qual(f.cozinha.e, id, uid or id, f.mao, cabe)
	if not tarefa or not Modulo.FAZER[tarefa] then
		return nil
	end
	confere("texto da tarefa", Textos.tem("job." .. tarefa), tarefa)
	confere("tarefa dá certo", Modulo.FAZER[tarefa](f, f, uid or id, t) == nil, tarefa)
	confere("mão certa", f.mao.n >= 0 and f.mao.n <= cabe and (f.mao.n == 0) == (f.mao.item == nil), `{f.mao.n} {f.mao.item}`)
	return tarefa
end
-- embalados que ainda não foram entregues: prateleira, veículos e mão
local function embalados(f)
	local n = f.x.entregas.s.pac + (Regras.UNIDADES[f.mao.item or ""] or 0) * f.mao.n
	for _, v in f.x.entregas.s.v do
		n += v.n
	end
	return n
end
local function balcao(f)
	for uid, o in f.r.p.objetos do
		if o.id == "counter" then
			return uid
		end
	end
	return nil
end

local PARTES = {}

------------------------------------------------------------------

PARTES[1] = function() -- regras e salvamento
	local t = 1000
	-- quem nunca teve delivery: nada muda
	local f = lote({ fama = 0.1, dinheiro = 60 }, t)
	passo(f, t)
	confere("sem delivery, nada publicado", f.cozinha.e.entregas == nil and Tarefas.procura(f.cozinha.e) == 0, "")
	confere("sem delivery, o balcão não tem botão", Tarefas.qual(f.cozinha.e, "counter", "1", { n = 0 }, 5) == nil, "")
	confere("sem delivery, sem lugares", Tarefas.fixo(f.cozinha.e, "delivery_board") == nil, "")
	confere("bicicleta pede fama", Modulo.PEDIDOS.entregas_comprar(f, "bike") == "build.need_fame", "")
	-- fama 2.0: aparece o quadro, vazio
	f.fama = 2
	passo(f, t)
	confere("quadro na fama 2", f.cozinha.e.entregas ~= nil and f.recados["delivery.open"] == 1 and Tarefas.fixo(f.cozinha.e, "delivery_board") ~= nil, "")
	confere("bicicleta pede dinheiro", Modulo.PEDIDOS.entregas_comprar(f, "bike") == "build.no_money", "")
	f.r.dinheiro = 3600
	comprar(f, "bike")
	confere("preço da bicicleta", f.r.dinheiro == 100, `{f.r.dinheiro}`)
	confere("não compra duas vezes", Modulo.PEDIDOS.entregas_comprar(f, "bike") == "build.max" and f.r.dinheiro == 100, "")
	for _, ruim in { "van", "truck2", "nada", 7, {}, 0 / 0 } do
		confere("compra errada não passa", Modulo.PEDIDOS.entregas_comprar(f, ruim) ~= nil and f.r.dinheiro == 100, tostring(ruim))
		confere("mandar errado não passa", Modulo.PEDIDOS.entregas_mandar(f, ruim) ~= nil, tostring(ruim))
	end
	confere("vazia não sai", Modulo.PEDIDOS.entregas_mandar(f, "bike") == "delivery.empty", "")
	-- o salão tem preferência sobre os últimos
	local e = f.cozinha.e
	e.k.lanches = 6
	confere("os últimos são do salão", Regras.sobra(e) == 0 and f.x.entregas:embalarSozinho(10, t) == 0 and e.k.lanches == 6, "")
	e.k.lanches = 24
	e.m.total = 9
	confere("a fila vem antes", Regras.sobra(e) == 5, `{Regras.sobra(e)}`)
	e.m.total = 0
	-- caixa de 10 na bicicleta com 3 dentro: a caixa abre, e o resto vai para a prateleira
	e.k.lanches = 30
	f.x.entregas.s.ped = 13
	f.d.forca = 0
	confere("caixa de 10 quando dá", usar(f, "counter", balcao(f), t) == "encaixotar" and f.mao.item == "caixa_lanches" and f.mao.n == 1, `{f.mao.item}`)
	f.x.entregas.s.v.bike.n = 3
	confere("a dica leva ao veículo", select(2, Tarefas.guia(e, f.mao, 0)) == "delivery_bike", "")
	confere("carrega", usar(f, "delivery_bike", nil, t) == "carregar" and f.x.entregas.s.v.bike.n == 10 and f.x.entregas.s.pac == 3 and f.mao.n == 0, "")
	confere("depois, pacotes de 1", usar(f, "counter", balcao(f), t) == "embalar" and f.mao.n == 3 and f.mao.item == "pacote" and f.x.entregas.s.ped == 0, `{f.mao.n}`)
	passo(f, t + 0.1)
	confere("cheia, sai sozinha", f.x.entregas.s.v.bike.s ~= nil, "")
	confere("na rua, não está na vaga", Tarefas.fixo(e, "delivery_bike") == nil and Modulo.PEDIDOS.entregas_mandar(f, "bike") == "delivery.not_here", "")
	confere("sem veículo, prateleira", select(2, Tarefas.guia(e, f.mao, 0)) == "delivery_shelf" and usar(f, "delivery_shelf", nil, t) == "por_prateleira" and f.x.entregas.s.pac == 6, "")
	-- segundo caminhão: vem da Burger Factory, e a falta dela não atrapalha
	confere("sem segundo caminhão", f.x.entregas.caminhoes == 0, "")
	for _, ruim in { {}, { partes = "2" }, { partes = 0 / 0 } } do
		f.d.extra.robos = ruim
		passo(f, t + 0.2)
		confere("partes estragadas", f.x.entregas.caminhoes == 0, "")
	end
	f.d.extra.robos = nil
	passo(f, t + 0.3)
	f.d.extra.robos = { partes = 1 }
	passo(f, t + 0.4)
	confere("segundo caminhão", f.x.entregas.caminhoes == 1 and f.x.entregas.s.v.truck2 ~= nil, "")

	-- salvo estragado
	for _, ruim in { false, 7, "x", {}, { tem = 3, v = "x", ped = "a", pac = {} }, { tem = { bike = 1, van = "true", foguete = true, truck2 = true }, ped = 0 / 0, pac = -5, v = { bike = 3, van = { n = -1 }, truck = { n = 1 / 0, fora = 1 }, foguete = { n = 9 } } }, { ped = 1 / 0, pac = -1 / 0 } } do
		local d = Regras.ler(ruim)
		confere("estragado: nenhum veículo", next(d.tem) == nil, "")
		confere("estragado: números bons", d.ped >= 0 and d.ped <= 1000 and d.pac == 0 and d.ped % 1 == 0, `{d.ped} {d.pac}`)
		for chave, v in d.v do
			confere("estragado: carga boa", Regras.porChave[chave] and v.n >= 0 and v.n <= Regras.porChave[chave].leva and type(v.fora) == "boolean", chave)
		end
	end
	confere("jogador novo", next(Salvo.ler(nil).extra.entregas.tem) == nil, "")
	for codigo, texto in Regras.TEXTOS do
		confere("tem português", texto.en and texto.pt, codigo)
	end
end

------------------------------------------------------------------

PARTES[2] = function() -- caminhos: 6 lotes, 4 veículos
	local maior = 0
	for n = 1, Mapa.LOTES do
		for _, q in Regras.VEICULOS do
			local nome = `{q.chave} do lote {n}`
			local r = Regras.rota(q.chave, n)
			maior = math.max(maior, r.tIda + r.tVolta)
			confere(`{nome}: dá tempo`, r.tIda + r.tVolta < q.viagem * 0.8, `{r.tIda} + {r.tVolta} de {q.viagem}`)
			local s, f = 5000, 5000 + q.viagem
			local ax, az, adx, adz = Regras.vaga(q.chave, n)
			local x, z, dx, dz = Regras.onde(q.chave, n, s, f, s)
			confere(`{nome}: sai da vaga`, math.abs(x - ax) + math.abs(z - az) < 0.1 and dx * adx + dz * adz > 0.999, `{x} {z}`)
			x, z, dx, dz = Regras.onde(q.chave, n, s, f, f)
			confere(`{nome}: volta à vaga`, math.abs(x - ax) + math.abs(z - az) < 0.1 and dx * adx + dz * adz > 0.999, `{x} {z}`)
			local antes, sumiu = nil, 0
			for k = 0, q.viagem * 20 do
				local t = s + k / 20
				x, z, dx, dz = Regras.onde(q.chave, n, s, f, t)
				if not x then
					sumiu += 0.05
					antes = nil
					continue
				end
				local raio = math.sqrt(x * x + z * z)
				confere(`{nome}: longe do pódio`, raio > 19 + q.larg / 2 + 3, `{raio}`)
				if raio > 122 then
					local p = Mapa.noLote(n, v3(x, 0, z))
					confere(`{nome}: só no pátio dele`, math.abs(p.X) < 52 and p.Z < -Mapa.LOTE / 2 - Mapa.CALCADA - 1, `{p.X}, {p.Z}`)
				end
				if raio > 52 and raio < 122 then -- na estrada: sempre à direita de quem vai
					for m = 1, Mapa.LOTES do
						local p = Mapa.noLote(m, v3(x, 0, z))
						if math.abs(p.X) < 9 and p.Z < 0 and p.Z > -180 then
							local rumo = Mapa.lote(m):VectorToObjectSpace(v3(dx, 0, dz)).Z
							if math.abs(rumo) > 0.98 then
								confere(`{nome}: pela direita`, p.X * rumo < 0 and math.abs(p.X) > q.larg / 2, `x {p.X} rumo {rumo}`)
							end
						end
					end
				end
				if antes then
					local passo_ = math.sqrt((x - antes[1]) ^ 2 + (z - antes[2]) ^ 2)
					confere(`{nome}: sem pulo`, passo_ < (q.vel + 1.5) / 20, `{passo_ * 20} studs/s em {x}, {z}`)
					confere(`{nome}: sem giro brusco`, dx * antes[3] + dz * antes[4] > math.cos(math.rad(12)), `em {x}, {z}: {math.deg(math.acos(dx * antes[3] + dz * antes[4]))}`)
				end
				antes = { x, z, dx, dz }
			end
			confere(`{nome}: para na Central`, sumiu > 10, `{sumiu}`)
		end
	end
	print(`caminho mais demorado, ida e volta: {math.ceil(maior)} s`)
end

------------------------------------------------------------------

-- uma pessoa que só embala e leva: 2 s por caixa, e a caminhada do balcão até a vaga (45 studs, a 16 por segundo)
local ANDA = 45 / 16
local function entregador(f, t, uid)
	if t < (f.livre or 0) then
		return
	end
	local s = f.x.entregas.s
	if f.perto then -- está no pátio, com a mão cheia
		f.perto = nil
		local onde = "delivery_shelf"
		for _, q in Regras.VEICULOS do
			if Regras.aceita(f.cozinha.e, q.chave) then
				onde = q.id
				break
			end
		end
		confere("larga o que levou", usar(f, onde, nil, t) ~= nil, `{onde}: {f.mao.n} {f.mao.item}`)
		f.livre = t + 0.6
		f.trabalhou += 0.6
		f.perto = f.mao.n > 0 or nil
		if not f.perto then
			f.livre += ANDA
			f.trabalhou += ANDA
		end
		return
	end
	if Tarefas.qual(f.cozinha.e, "counter", uid, f.mao, Progresso.carrega(f.d.forca)) == "encaixotar" then
		usar(f, "counter", uid, t)
		f.livre = t + 2
		f.trabalhou += 2
		f.parte = t + 15 -- espera mais um pouco para levar várias de uma vez
	elseif f.mao.n >= 4 or (f.mao.n > 0 and t > f.parte) then
		f.perto = true
		f.livre = t + ANDA
		f.trabalhou += ANDA
	else
		f.livre = t + 0.5
	end
	confere("pedidos nunca negativos", s.ped >= 0 and s.ped <= s.lim and s.pac >= 0, `{s.ped} {s.pac}`)
end

PARTES[3] = function() -- quantos pedidos por minuto saem, com hambúrguer suficiente
	local CASOS = {
		{ "bicicleta", 2, { "bike" }, 0, 5 },
		{ "bicicleta e van", 3, { "bike", "van" }, 0, 15 },
		{ "bicicleta, van e caminhão", 4, { "bike", "van", "truck" }, 0, 40 },
		{ "os três e o segundo caminhão", 4.5, { "bike", "van", "truck" }, 1, 65 },
	}
	for _, robo in { false, true } do
		for _, q in CASOS do
			local t = 1000
			local f = lote({ fama = q[2], partes = q[4], forca = 60000 }, t)
			f.trabalhou = 0
			comprar(f, table.unpack(q[3]))
			local uid, dado, comeco = balcao(f), 0, f.r.dinheiro
			local entregues, aos10, desde = 0, 0, 0
			for k = 1, 70 * 600 do
				t += 0.1
				local falta = 80 - f.cozinha.e.k.lanches
				if falta > 0 then
					f.cozinha:devolverLanches(falta)
					dado += falta
				end
				Modulo.passo(f, t)
				if robo then
					f.x.entregas:embalarSozinho(1, t)
				else
					entregador(f, t, uid)
				end
				entregues = f.recebeu / Numeros.valorPedido[Progresso.fase(q[2])]
				if k == 10 * 600 then
					aos10, desde = entregues, f.trabalhou
				end
			end
			local porMinuto = (entregues - aos10) / 60
			local esforco = (f.trabalhou - desde) / 60
			print(`{q[1]}{if robo then " (robô)" else ""}: {math.floor(porMinuto * 10) / 10} pedidos por minuto (meta {q[5]})` .. (if robo then "" else `; a pessoa trabalha {math.floor(esforco)} s por minuto`))
			confere(`{q[1]}: chega à meta`, porMinuto > q[5] * 0.93 and porMinuto <= q[5] * 1.03, `{porMinuto}`)
			confere(`{q[1]}: não enlouquece`, esforco < if q[5] > 40 then 45 else 30, `{esforco}`)
			confere(`{q[1]}: hambúrgueres fecham`, dado + 1 == f.cozinha.e.k.lanches + embalados(f) + entregues, `{dado + 1} e {f.cozinha.e.k.lanches + embalados(f) + entregues}`)
			confere(`{q[1]}: dinheiro fecha`, f.r.dinheiro == comeco + entregues * Numeros.valorPedido[Progresso.fase(q[2])], "")
			confere(`{q[1]}: fama fecha`, f.r.xp == entregues * Numeros.famaXp[Progresso.fase(q[2])], `{f.r.xp}`)
		end
	end
end

------------------------------------------------------------------

local function comMesas()
	local p = Planta.inicial()
	for _, q in { { -42, -10 }, { -26, -10 }, { -42, 6 }, { -26, 6 }, { -42, -26 }, { 30, -10 }, { 46, -10 }, { 30, -26 }, { 46, -26 } } do
		Planta.por(p, "table", q[1], q[2], 0)
	end
	return p
end

PARTES[4] = function() -- o restaurante inteiro trabalhando, com e sem delivery
	local equipe = { field = 8, cattle = 8, mill = 8, dough = 8, oven = 8, grinder = 8, fryer = 8, assembly = 8, salon = 8 }
	local niveis = { trigo = 5, milho = 4, bois = 3, carnes = 4 }
	local servidos, saldo = { 0, 0 }, { 0, 0 } -- a soma de quatro dias diferentes: um só varia 8% para cada lado
	for quem = 0, 7 do
		local semente, com, vez = 7 + quem // 2, quem % 2 == 1, quem % 2 + 1
		local t = 1000
		local f = lote({ planta = comMesas(), fama = 4, equipe = table.clone(equipe), niveis = niveis, bezerros = true, forca = 60000, semente = semente }, t)
		local r = f.r
		f.trabalhou = 0
		if com then
			comprar(f, "bike", "van", "truck")
		end
		local pao, carne = B.contar(r)
		local comeco = r.dinheiro
		local uid = balcao(f)
		for k = 1, 20 * 600 do
			t += 0.1
			passo(f, t)
			if com then
				entregador(f, t, uid)
			end
			if k % 100 == 0 then
				confere("nada negativo", not B.negativo({ c = r.c, niveis = r.niveis, mao = { n = 0 } }), B.negativo({ c = r.c, niveis = r.niveis, mao = { n = 0 } }))
			end
		end
		local entregues = f.recebeu / Numeros.valorPedido[5]
		r.mao = { n = 0 } -- o que ela leva já está em `embalados`
		local pao2, carne2 = B.contar(r)
		local fora = entregues + embalados(f)
		confere("pão fecha", pao2 + fora == pao + r.colhido, `{pao2} + {fora}, esperava {pao + r.colhido}`)
		confere("carne fecha", (carne2 + fora - carne) % Progresso.valor(niveis, "carnes") == 0, `{carne2 + fora - carne}`)
		confere("dinheiro fecha", r.dinheiro == comeco - r.gastou + (r.s.servidos + entregues) * Numeros.valorPedido[5], `{r.dinheiro}`)
		servidos[vez] += r.s.servidos
		saldo[vez] += r.s.servidos + entregues
		print(`fama 4, funcionários no nível 8, {if com then "com" else "sem"} delivery: {math.floor(r.s.servidos / 2) / 10} clientes e {math.floor(entregues / 2) / 10} entregas por minuto`)
	end
	print(`com delivery, o salão atende {math.floor(1000 * servidos[2] / servidos[1]) / 10}% do que atendia`)
	confere("o salão perde menos de 10% para o delivery", servidos[2] >= servidos[1] * 0.9, `{servidos[2]} contra {servidos[1]}`)
	confere("o delivery soma", saldo[2] > saldo[1] * 1.15, `{saldo[2]} contra {saldo[1]}`)
end

------------------------------------------------------------------

PARTES[5] = function() -- sair e voltar no meio de tudo, muitas vezes
	local t = 1000
	local sorte = 99
	local function sorteio(n)
		sorte = (sorte * 16807) % 2147483647
		return sorte % n + 1
	end
	local f = lote({ fama = 4, forca = 60000 }, t)
	f.trabalhou = 0
	comprar(f, "bike", "van", "truck")
	local dado, recebeu, xp = 1, 0, 0
	for _ = 1, 60 do
		local uid = balcao(f)
		for _ = 1, 300 + sorteio(1500) do
			t += 0.1
			local falta = 60 - f.cozinha.e.k.lanches
			if falta > 0 then
				f.cozinha:devolverLanches(falta)
				dado += falta
			end
			Modulo.passo(f, t)
			entregador(f, t, uid)
			if sorteio(900) == 1 then
				Modulo.PEDIDOS.entregas_mandar(f, ({ "bike", "van", "truck" })[sorteio(3)])
			end
		end
		-- sai: grava duas vezes (o minuto e a saída); a mão e o que está na rua não se perdem
		local antes = embalados(f) + f.cozinha.e.k.lanches
		local naRua = 0
		for _, v in f.x.entregas.s.v do
			naRua += if v.s then v.n else 0
		end
		for _ = 1, 2 do
			Modulo.guardar(f, { f.mao })
		end
		local cozinha = f.cozinha:guardar({ f.mao })
		local extra = f.d.extra.entregas
		recebeu += f.recebeu
		xp += f.r.xp
		-- a volta, conferida como a nuvem devolve
		t += sorteio(400) / 10
		f = lote({ fama = 4, cozinha = cozinha, extra = Salvo.ler({ extra = { entregas = extra } }).extra.entregas, forca = 60000 }, t)
		f.trabalhou = 0
		confere("voltou com os veículos", f.x.entregas.caminhoes == 1 and f.x.entregas.s.v.bike and f.x.entregas.s.v.van, "")
		Modulo.passo(f, t)
		confere("o que estava na rua foi pago uma vez", f.recebeu == naRua * Numeros.valorPedido[5], `{f.recebeu} por {naRua}`)
		confere("nada se perdeu", embalados(f) + f.cozinha.e.k.lanches + naRua == antes, `{embalados(f) + f.cozinha.e.k.lanches + naRua}, tinha {antes}`)
		-- gravar e voltar de novo, sem jogar: não paga outra vez
		Modulo.guardar(f, {})
		local outra = lote({ fama = 4, extra = f.d.extra.entregas }, t)
		Modulo.passo(outra, t)
		local saiuAgora = 0 -- quem encheu com a prateleira já tinha saído de novo: essa viagem é outra
		for _, v in f.d.extra.entregas.v do
			saiuAgora += if v.fora then v.n else 0
		end
		confere("não paga duas vezes", outra.recebeu == saiuAgora * Numeros.valorPedido[5] and embalados(outra) == embalados(f) - saiuAgora, `{outra.recebeu}`)
	end
	recebeu += f.recebeu
	local entregues = recebeu / Numeros.valorPedido[5]
	confere("total fecha", dado == entregues + embalados(f) + f.cozinha.e.k.lanches, `{dado} e {entregues + embalados(f) + f.cozinha.e.k.lanches}`)
	confere("fama fecha", xp + f.r.xp == entregues * Numeros.famaXp[5], "")
	print(`60 saídas e voltas: {entregues} entregas, nenhuma perdida nem paga duas vezes`)
end

------------------------------------------------------------------

PARTES[6] = function() -- o servidor de verdade (Lotes): comprar, embalar, mandar, receber, e o amigo com um pacote na mão
	local serde = require("@lune/serde")
	local S = require("./teste-servidor").novo()
	local feitos = {}
	for _, p in B.carregar("RegrasAmigos").PASSOS do
		feitos[p] = true
	end
	local function por(id, quanto)
		local d = Salvo.ler(nil)
		d.dinheiro, d.passo, d.forca = quanto, 0, 60000
		while Progresso.fama(d.passo) < 2 do
			d.passo += 1
		end
		d.extra.amigos = { comecou = true, feitos = feitos }
		d.cozinha = { lanches = 60 }
		S.nuvem[id] = serde.encode("json", Salvo.copiar(d))
	end
	por(1, 5000)
	por(2, 0)
	local ana, bia = S.entrar("Ana", 1, { 2 }), S.entrar("Bia", 2, { 1 })
	S.pegar(ana, 1)
	S.pegar(bia, 2)
	S.passar(1)
	local e = S.cozinhas[1]
	confere("o quadro aparece na fama 2", e.entregas and e.entregas.lim == 0, "")
	confere("sem dinheiro não compra", not S.pedir(bia, "entregas_comprar", "bike"), "")
	confere("compra a bicicleta", (S.pedir(ana, "entregas_comprar", "bike")), "")
	confere("não compra duas", not S.pedir(ana, "entregas_comprar", "bike"), "")
	S.passar(1)
	confere("pagou, e já vêm pedidos", ana.estado.dinheiro >= 1500 and e.entregas.ped >= 10, `{ana.estado.dinheiro} {e.entregas.ped}`)
	e.k.lanches = 60 -- a mesma tabela que o servidor usa
	local uid
	for outro, o in ana.estado.planta.objetos do
		uid = if o.id == "counter" then outro else uid
	end
	local function ate(j, onde, chave)
		local x, z
		if chave then
			x, z = Planta.maisPerto(ana.estado.planta.objetos[chave], 0, 0)
		else
			x, z = Tarefas.fixo(e, onde)
		end
		S.ir(j, 1, x, z)
		S.passar(0.5)
		return S.pedir(j, "usar", chave or onde)
	end
	-- a amiga embala uma caixa e sai do lote com ela
	confere("a amiga embala", ate(bia, "counter", uid) and bia:GetAttribute("Item") == "caixa_lanches", tostring(bia:GetAttribute("Item")))
	S.ir(bia, 2, 0, 0)
	S.passar(3)
	confere("a caixa volta para o delivery", (bia:GetAttribute("Quantidade") or 0) == 0 and e.entregas.pac + e.entregas.v.bike.n == 10, `{bia:GetAttribute("Quantidade")} {e.entregas.pac} {e.entregas.v.bike.n}`)
	-- cheia, a bicicleta sai sozinha, volta e paga
	local antes = ana.estado.dinheiro
	S.passar(125)
	confere("a viagem pagou", table.find(ana.recados, "delivery.back") ~= nil and ana.estado.dinheiro >= antes + 10 * Numeros.valorPedido[3], `{ana.estado.dinheiro - antes}`)
	-- a dona embala, leva e manda antes de encher
	e.k.lanches = 60
	confere("embala", ate(ana, "counter", uid) and ana:GetAttribute("Quantidade") > 0, "")
	confere("vazia não sai", not S.pedir(ana, "entregas_mandar", "bike"), "")
	confere("põe na bicicleta", (ate(ana, "delivery_bike")), "")
	local dentro = e.entregas.v.bike.n
	S.pedir(ana, "entregas_mandar", "bike")
	S.passar(0.5)
	confere("saiu", e.entregas.v.bike.s ~= nil and dentro > 0, "")
	-- sai do jogo com ela na rua
	S.sair(ana)
	S.passar(3)
	local d = Salvo.ler(serde.decode("json", S.nuvem[1]))
	confere("guardou a viagem", d.extra.entregas.tem.bike and d.extra.entregas.v.bike.fora and d.extra.entregas.v.bike.n == dentro, "")
	local outra = S.entrar("Ana", 1, { 2 })
	S.pegar(outra, 1)
	S.passar(1)
	confere("ao voltar, já chegou e pagou", outra.estado.dinheiro == d.dinheiro + dentro * Numeros.valorPedido[3], `{outra.estado.dinheiro - d.dinheiro}`)
	print("no servidor de verdade: bicicleta comprada, enchida pela amiga, paga na volta e ao entrar de novo")
end

for n = 1, #PARTES do
	if not process.args[1] or tonumber(process.args[1]) == n then
		PARTES[n]()
	end
end
B.fim()
