-- Testa o carro e a bicicleta, a loja e os pedidos urgentes, fora do Studio:
--   lune run ferramentas/testar-veiculos.luau
-- Confere compra e salvamento, onde o veículo aparece, os tempos do pedido (a pé, de bicicleta e de carro, com o motor de
-- verdade de Cliente/Dirigir), quanto ele rende perto do salão, e que nenhum hambúrguer some nem nasce do nada.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local B = require("./teste-base")
local confere, carregar = B.confere, B.carregar
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local Mapa, Numeros, Planta, Progresso = carregar("Mapa"), carregar("Numeros"), carregar("Planta"), carregar("Progresso")
local Regras, Salvo, Tarefas, Textos = carregar("RegrasVeiculos"), carregar("Salvo"), carregar("Tarefas"), carregar("Textos")
local Servidor = require("./teste-servidor")
local Entregas = carregar("RegrasEntregas")
local RAIZ = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', ""):match("^(.*)/ferramentas/[^/]*$") or "."

local relogio = 1700000000
local function ler(caminho, ambiente)
	ambiente.Vector3, ambiente.CFrame, ambiente.warn = Vector3, CFrame, warn
	ambiente.workspace = { GetServerTimeNow = function()
		return relogio
	end }
	return luau.load(fs.readFile(`{RAIZ}/src/{caminho}.luau`), { debugName = caminho, environment = ambiente })()
end

-- a Garagem de mentira só anota; a de verdade precisa do Roblox, menos a conta de quem se perdeu
local chamados = {}
local GaragemFalsa = {
	iniciar = function() end, pintar = function() end, sair = function() end,
	guardar = function(j) chamados[j] = nil end,
	chamar = function(j, id) chamados[j] = id return nil end,
}
local Modulo = ler("ServerScriptService/Servidor/ModuloVeiculos", {
	game = B.jogo, script = { Parent = B.pasta },
	require = function(nome) return if nome == "Garagem" then GaragemFalsa else carregar(nome) end,
	os = setmetatable({ clock = function() return relogio end }, { __index = os }),
})
local Garagem = ler("ServerScriptService/Servidor/Garagem", { game = B.jogo, script = { Parent = B.pasta }, require = carregar })
local Dirigir = ler("ReplicatedStorage/Cliente/Dirigir", { game = { GetService = function() return {} end }, script = {} })

------------------------------------------------------------------ um jogador com restaurante, como em Lotes.server

local fichas, recados = {}, {}
local onde = {} -- [jogador] = Vector3
Modulo.onde = function(j) return onde[j] end
Modulo.iniciar({
	fichas = fichas,
	fama = function(f) return Progresso.fama(f.d.passo) end,
	pagar = function(f, o)
		if not Progresso.liberou(Progresso.fama(f.d.passo), o.fama) then
			return "build.need_fame"
		elseif f.d.dinheiro < o.preco then
			return "build.no_money"
		end
		f.d.dinheiro -= o.preco
		return nil
	end,
	recado = function(f, codigo) table.insert(recados, codigo) confere("texto do recado", Textos.tem(codigo), codigo) end,
	mostrarMao = function() end,
	receber = function(f, valor, xp)
		f.d.dinheiro += valor
		f.d.ganho += valor
		f.xp = (f.xp or 0) + xp
		return valor
	end,
	publicar = function(f, nome, valor) f.cozinha.e[nome] = valor f.cozinha.sujos[nome] = true end,
})
local function abrir(lote, passo, equipe)
	local f = { jogador = { UserId = lote }, x = {}, lote = lote, d = Salvo.ler(nil), mao = { n = 0 } }
	f.d.passo = passo
	f.r = B.restaurante(Planta.inicial(), relogio, { fama = Progresso.fama(passo), equipe = equipe, bezerros = true, dinheiro = 1e6 })
	f.planta, f.cozinha, f.salao = f.r.p, f.r.c, f.r.s
	fichas[f.jogador] = f
	return f
end
local function recado() return recados[#recados] end

------------------------------------------------------------------ compra e salvamento

do
	local P = Modulo.PEDIDOS
	local f = abrir(1, 3) -- fama 0.4
	f.d.dinheiro = 100000
	onde[f.jogador] = Vector3.new(0, 3, 30)
	confere("longe da loja não compra", P.veiculo_comprar(f, "bicicleta", 1) == "vehicles.go_shop", "")
	onde[f.jogador] = Regras.LOJA + Vector3.new(3, 3, 3)
	confere("sem fama não compra", P.veiculo_comprar(f, "bicicleta", 1) == "build.need_fame", "")
	f.d.passo = 4
	confere("compra a bicicleta", P.veiculo_comprar(f, "bicicleta", 3) == nil and f.d.dinheiro == 100000 - Regras.TIPOS[1].preco, `{f.d.dinheiro}`)
	confere("não compra duas vezes", P.veiculo_comprar(f, "bicicleta", 3) ~= nil and f.d.dinheiro == 100000 - Regras.TIPOS[1].preco, "")
	confere("carro ainda não", P.veiculo_comprar(f, "carro", 1) == "build.need_fame", "")
	f.d.passo, f.d.dinheiro = 14, 100
	confere("sem dinheiro não compra", P.veiculo_comprar(f, "carro", 1) == "build.no_money" and f.d.dinheiro == 100, "")
	for _, lixo in { 0 / 0, "moto", -1, {}, true } do
		confere("id estranho", P.veiculo_comprar(f, lixo, 1) ~= nil and P.veiculo_chamar(f, lixo) ~= nil and P.veiculo_pintar(f, lixo, 1) ~= nil, "")
		confere("cor estranha vira a primeira", P.veiculo_pintar(f, "bicicleta", lixo) == nil and f.d.extra.veiculos.tem.bicicleta == 1, "")
	end
	P.veiculo_pintar(f, "bicicleta", 4)
	confere("chama o que tem", P.veiculo_chamar(f, "bicicleta") == nil and chamados[f.jogador] == "bicicleta", "")
	relogio += 5
	confere("não chama o que não tem", P.veiculo_chamar(f, "carro") ~= nil and chamados[f.jogador] == "bicicleta", "")
	Modulo.saiu(f)
	confere("saiu do jogo: o veículo some", chamados[f.jogador] == nil, "")
	local v = Salvo.ler(serde.decode("json", serde.encode("json", Salvo.copiar(f.d))))
	confere("veículo e cor voltam", v.extra.veiculos.tem.bicicleta == 4 and v.extra.veiculos.tem.carro == nil, "")
	for _, lixo in { false, 0 / 0, "x", { tem = 3 }, { tem = { moto = 1 } }, { 1, 2 } } do
		confere("salvo estragado", next(Regras.ler(lixo).tem) == nil, "")
	end
	confere("quem já jogava antes", next(Salvo.ler({ dinheiro = 5 }).extra.veiculos.tem) == nil, "")
	for _, cor in { 99, -1, 1.5, 0 / 0, "azul", {} } do
		confere("cor estragada não tira o veículo", Regras.ler({ tem = { carro = cor } }).tem.carro == 1, tostring(cor))
	end
	fichas[f.jogador] = nil
end

------------------------------------------------------------------ onde aparece

for lote = 1, Mapa.LOTES do
	for _, id in { "carro", "bicicleta" } do
		local vagas = Regras.vagas(lote, id)
		for i, v in vagas do
			local n, zona = Regras.zona(v.Position)
			confere("a vaga é no estacionamento do lote", n == lote and zona == "vagas", `{lote} {id}: {n} {zona}`)
			confere("de lado certo", v.UpVector.Y > 0.999, "")
			local meia = if id == "carro" then Vector3.new(3.4, 0, 6.7) else Vector3.new(1.3, 0, 2.9)
			for _, x in { -meia.X, meia.X } do
				for _, z in { -meia.Z, meia.Z } do
					local p = Mapa.noLote(lote, (v * CFrame.new(x, 0, z)).Position)
					confere("cabe antes da barreira", p.Z < -Mapa.LOTE / 2 - Mapa.CALCADA and p.Z > -Mapa.LOTE / 2 - Mapa.ESTACIONAMENTO.Z, `{p}`)
					confere("fora da vaga do delivery", p.X < Entregas.porChave.bike.x - Entregas.porChave.bike.larg / 2 - 0.5 and p.X > -Mapa.ESTACIONAMENTO.X / 2 - 1, `{p}`)
				end
			end
			for j, w in vagas do
				confere("vagas separadas", i == j or (v.Position - w.Position).Magnitude > (if id == "carro" then 6.9 else 2.5), `{i} {j}`)
			end
			confere("parado na vaga não some", not Garagem.perdido(v.Position + Vector3.new(0, 3, 0), 1), "")
		end
	end
	local g = Mapa.lote(lote)
	for _, q in { { 0, 2, 0 }, { 40, 2, -58 }, { -55, 2, 50 } } do
		confere("dentro do lote some", Garagem.perdido(g * Vector3.new(q[1], q[2], q[3]), 1), "")
	end
end
confere("caiu, virou ou fugiu: some", Garagem.perdido(Vector3.new(0, -20, 40), 1) and Garagem.perdido(Vector3.new(0, 3, 40), 0.1) and Garagem.perdido(Vector3.new(900, 3, 0), 1), "")
confere("na praça fica", not Garagem.perdido(Vector3.new(0, 3, 40), 1), "")
for i, d in Regras.DESTINOS do
	local n, zona = Regras.zona(d.onde)
	confere("veículo chega ao destino", zona ~= "dentro" and (not d.lote or n == d.lote), `{i}`)
	confere("destino fora do pódio", d.onde.Magnitude > 19 + 4 + Regras.MARCA, `{i}`)
end

------------------------------------------------------------------ tempos: a pé dá, e o veículo compensa

-- os números do modelo do Vila Feliz (ModelosVeiculos), os mesmos que vão para Moldes
local JEITO = {
	bicicleta = { VelMax = 32, Arranque = 15, Embalo = 0.35, CurvaFreia = 0.28, Freio = 30, Solta = 6, Re = 6 },
	carro = { VelMax = 50, Arranque = 17, Embalo = 0.5, CurvaFreia = 0.34, Freio = 42, Solta = 8, Re = 14 },
}
local function dirigir(id, studs)
	local d = { cfg = JEITO[id], v = 0, a = 0, giro = 0, segura = 0 }
	local t, x = 0, 0
	while x < studs do
		d.v = Dirigir.motor(d, 1, 1 / 60)
		x += d.v / 60
		t += 1 / 60
	end
	return t
end
local maior = { aPe = 0, bicicleta = 0, carro = 0 }
local soma, casos = { aPe = 0, bicicleta = 0, carro = 0 }, 0
for lote = 1, Mapa.LOTES do
	for i, d in Regras.DESTINOS do
		for _, b in if d.lote == lote then {} else { { 5, -37 }, { 0, -50 }, { -50, 50 }, { 50, 50 } } do
			local caminho = Regras.caminho(lote, b[1], b[2], i)
			local reta = (Mapa.noLote(lote, d.onde) - Vector3.new(b[1], 0, b[2])).Magnitude
			confere("a conta do caminho não é menor que a linha reta", caminho >= reta, `{lote} {i}: {caminho} < {reta}`)
			local cheio, zero, limite = Regras.tempos(caminho)
			local ateVaga = (math.abs(b[1]) + b[2] + 60 + 14 + 6) / 16 + 1.5 -- anda até o veículo e senta
			local resto = caminho - (math.abs(b[1]) + b[2] + 60) - 14 - Regras.CHEGOU
			local tempos = { aPe = 1.5 + (caminho - Regras.CHEGOU) / 16, bicicleta = 1.5 + ateVaga + dirigir("bicicleta", resto) * 1.1, carro = 1.5 + ateVaga + dirigir("carro", resto) * 1.1 }
			confere("bônus antes do fim", cheio < zero and zero < limite, "")
			confere("a pé dá, com folga de criança", tempos.aPe + 15 < limite, `{tempos.aPe} de {limite}`)
			confere("nem o carro chega antes do mínimo", tempos.carro > caminho / 60, `{tempos.carro}`)
			for modo, t in tempos do
				maior[modo] = math.max(maior[modo], t)
				if b[2] == -37 then
					soma[modo] += Regras.paga(1000, 1, caminho, t) / (1000 * Numeros.valorPedido[1] * Numeros.urgentePaga) - 1
				end
			end
			casos += if b[2] == -37 then 1 else 0
		end
	end
end
for modo, s in soma do
	print(string.format("%s: bônus médio de +%.0f%%, viagem mais longa %.0f s", modo, s / casos * 100, maior[modo]))
end
confere("quem vai mais rápido ganha mais", soma.carro > soma.bicicleta and soma.bicicleta > soma.aPe, "")

-- rende menos por minuto que o salão: a renda do simulador quando cada fase começa (na 1ª, com a bicicleta liberada)
for fase, renda in { 51, 143, 406, 1020, 3400 } do
	local porMinuto = Regras.paga(Numeros.urgenteLanches[fase], fase, 300, 0) * 60 / (Numeros.urgenteCada * 0.85 + 12)
	print(string.format("fama %d.x: pedido de até $%d, no máximo $%.0f por minuto; o salão rende $%d", fase - 1, Regras.paga(Numeros.urgenteLanches[fase], fase, 300, 0), porMinuto, renda))
	confere("rende bem menos que o salão", porMinuto < renda / 2, `{porMinuto} de {renda}`)
	confere("vale mais que vender no balcão", Regras.paga(Numeros.urgenteLanches[fase], fase, 300, 999) > Numeros.urgenteLanches[fase] * Numeros.valorPedido[fase], "")
end

------------------------------------------------------------------ jogando: pega, leva, atrasa, larga, sai

local function todos(nivel)
	local equipe = {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = nivel
	end
	return equipe
end
local sorte = 5
local function sorteio(n)
	sorte = (sorte * 16807) % 2147483647
	return sorte % n + 1
end

for lote, passo in { 5, 12, 22, 32, 45 } do
	local f = abrir(lote, passo, todos(2 * (lote // 2) + 1))
	local amigo = { jogador = { UserId = 100 + lote }, x = {}, d = Salvo.ler(nil), mao = { n = 0 } }
	fichas[amigo.jogador] = amigo
	local e = f.cozinha.e
	local fez = { entregue = 0, atrasou = 0, largou = 0, ignorou = 0, amigo = 0 }
	local plano, quem, saiu, nada = nil, nil, 0, 0
	local primeiro, ultimo = nil, nil
	for i = 1, 60 * 600 do -- 60 minutos
		relogio += 0.1
		f.r.passo(relogio)
		local pao = B.contar(f.r)
		local levando = f.x.urgente and f.x.urgente.etapa == "levar" and f.x.urgente.n or 0
		local ganho = f.d.ganho
		Modulo.passo(f, relogio)
		local u = f.x.urgente
		local depois = B.contar(f.r) + (u and u.etapa == "levar" and u.n or 0)
		confere("hambúrguer não some nem nasce", depois == pao + levando or (f.d.ganho > ganho and depois == pao), `{pao}+{levando} virou {depois}`)
		if i == 600 then
			confere("sem veículo não há pedido", u == nil, "")
			f.d.extra.veiculos.tem.bicicleta = 1
		end
		if i % 600 == 0 then -- salva no meio de tudo: o que está na mão conta no balcão
			local maos = f.r.t:maos()
			table.insert(maos, f.mao)
			local antes = #maos
			Modulo.guardar(f, maos)
			local k = f.cozinha:guardar(maos).k
			confere("salva o que está na mão", k.lanches == e.k.lanches + e.k.monta + (u and u.etapa == "levar" and u.n or 0) and #maos - antes <= 1, `{k.lanches}`)
		end
		if not u then
			plano = nil
			nada += 1
			continue
		end
		if not plano then
			primeiro, ultimo = primeiro or relogio, relogio
			plano = ({ "entregue", "entregue", "atrasou", "largou", "ignorou", "amigo" })[sorteio(6)]
			quem = if plano == "amigo" then amigo else f
			confere("destino não é o próprio lote", Regras.DESTINOS[u.destino].lote ~= lote, "")
			confere("o que se publica não parece campo nem curral", e.veiculos.u == nil and e.veiculos.bois == nil, "")
			serde.encode("json", e.veiculos) -- tem de poder ir para o aparelho
		end
		if u.etapa == "oferta" and plano ~= "ignorou" then
			Modulo.PEDIDOS.urgente_aceitar(f)
		elseif u.etapa == "pegar" then
			local tarefa = Tarefas.qual(e, "urgent_pickup", "urgent_pickup", quem.mao, 5)
			if tarefa then
				local codigo, id = Tarefas.guia(e, quem.mao, 0)
				confere("a seta manda pegar", codigo == "guide.urgent_take" and id == "urgent_pickup" and Tarefas.fixo(e, id) == u.x, tostring(codigo))
				confere("mão cheia não pega", Tarefas.qual(e, "urgent_pickup", "urgent_pickup", { item = "trigo", n = 1 }, 5) == nil and Modulo.FAZER.pegar_urgente(f, { mao = { item = "trigo", n = 1 }, d = f.d }, "", relogio) ~= nil, "")
				confere("pega", tarefa == "pegar_urgente" and Modulo.FAZER.pegar_urgente(f, quem, "urgent_pickup", relogio) == nil and quem.mao.n == u.n, "")
				confere("não pega duas vezes", Modulo.FAZER.pegar_urgente(f, { mao = { n = 0 }, d = f.d }, "", relogio) ~= nil, "")
				codigo, id = Tarefas.guia(e, quem.mao, 0)
				confere("a dica manda levar", codigo == "guide.urgent_go" and id == nil, tostring(codigo))
				saiu = relogio
				onde[quem.jogador] = Regras.DESTINOS[u.destino].onde + Vector3.new(4, 3, 4) -- teletransporte: não vale na hora
			end
		elseif u.etapa == "levar" then
			local passou = relogio - saiu
			if passou < 1 then
				confere("chegou rápido demais: ainda não paga", f.x.urgente ~= nil, "")
				if plano == "atrasou" or plano == "largou" then
					onde[quem.jogador] = Vector3.new(0, 3, 0)
				end
			elseif plano == "largou" and passou > 5 then
				quem.mao = { n = 0 }
			end
			if (plano == "entregue" or plano == "amigo") and passou > u.caminho / 60 + 0.3 then
				confere("já devia ter pago", false, `{passou}`)
			end
			continue
		end
	end
	-- cada pedido terminou de um jeito: conta pelos recados
	for _, codigo in recados do
		fez.entregue += if codigo == "urgent.done" then 1 else 0
		fez.atrasou += if codigo == "urgent.late" then 1 else 0
		fez.largou += if codigo == "urgent.back" then 1 else 0
	end
	table.clear(recados)
	print(`fama {Progresso.fama(passo)}: em 1 hora, {fez.entregue} avisos de entrega, {fez.atrasou} atrasos, {fez.largou} largados; ganhou ${f.d.ganho}, {f.xp or 0} XP`)
	confere("aconteceu de tudo", fez.entregue >= 3 and fez.atrasou + fez.largou >= 1 and f.d.ganho > 0 and f.xp > 0, "")
	confere("um pedido a cada uns 4 minutos", primeiro - 1700000000 > 0 and ultimo > primeiro, "")
	confere("mão limpa no fim de cada pedido", f.x.urgente ~= nil or (f.mao.item == nil and amigo.mao.item == nil), "")

	-- o amigo leva e o dono vai embora: a mão do amigo fica vazia
	f.x.urgente, f.x.proximoUrgente = nil, relogio
	e.k.lanches += 5
	Modulo.passo(f, relogio)
	Modulo.PEDIDOS.urgente_aceitar(f)
	amigo.mao = { n = 0 }
	confere("o amigo pega", Modulo.FAZER.pegar_urgente(f, amigo, "", relogio) == nil and amigo.mao.item == "urgente", "")
	Modulo.fechar(f)
	confere("dono saiu: o amigo larga", amigo.mao.item == nil and f.x.urgente == nil, "")
	fichas[f.jogador], fichas[amigo.jogador] = nil, nil
end

------------------------------------------------------------------ no servidor inteiro: o hambúrguer sai do lote, até na mão do amigo

for _, caso in { "entrega", "larga", "sai", "atrasa", "dono sai" } do
	local S = Servidor.novo(11)
	local equipe = {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = 1
	end
	S.nuvem[1] = serde.encode("json", { v = 2, passo = 12, dinheiro = 100, equipe = equipe, cozinha = { k = { lanches = 60 } }, extra = { veiculos = { tem = { bicicleta = 2 } } } })
	S.nuvem[2] = serde.encode("json", { v = 2, passo = 12, dinheiro = 0, forca = 60000 })
	S.nuvem[3] = S.nuvem[2]
	local ana, bia, caio = S.entrar("Ana", 1, { 2 }), S.entrar("Bia", 2, { 1, 3 }), S.entrar("Caio", 3, { 2 })
	S.passar(1)
	S.pegar(ana, 1)
	S.pegar(caio, 4)
	S.ir(ana, 1, 0, 0)
	S.ir(caio, 4, 0, 0)
	local function urgente()
		return S.cozinhas[1].veiculos and S.cozinhas[1].veiculos.urgente
	end
	local function ate(etapa)
		for _ = 1, 4000 do
			local u = urgente()
			if u and u.etapa == etapa then
				return u
			end
			S.passar(0.1)
		end
		error("não chegou o pedido urgente: " .. etapa)
	end
	ate("oferta")
	confere("aceita", S.pedir(ana, "urgente_aceitar") == true, caso)
	local u = ate("pegar")
	S.ir(bia, 1, u.x, u.z + 2)
	S.passar(1)
	confere("a amiga pega no balcão", S.pedir(bia, "usar", "urgent_pickup") == true and bia:GetAttribute("Item") == "urgente", caso)
	u = ate("levar")
	S.ir(bia, 1, 0, -130) -- na estrada: já não está no lote
	S.passar(1.5)
	confere("sai do lote com ele na mão", bia:GetAttribute("Item") == "urgente" and bia:GetAttribute("Quantidade") == u.n, caso)
	S.ir(bia, 4, 0, -40) -- atravessa o restaurante de outro amigo
	S.passar(1.5)
	S.pedir(bia, "usar", "dock")
	confere("e não perde no lote dos outros", bia:GetAttribute("Item") == "urgente" and not table.find(bia.recados, "friend.returned"), caso)
	local antes = #ana.recados
	local dinheiro = ana.estado.dinheiro
	if caso == "entrega" then
		bia.raiz.Position = Regras.DESTINOS[u.destino].onde + Vector3.new(5, 3, 5)
		S.passar(10)
		confere("a dona recebe", table.find(ana.recados, "urgent.done", antes) ~= nil and ana.estado.dinheiro > dinheiro and table.find(bia.recados, "urgent.done") ~= nil, caso)
	elseif caso == "larga" then
		S.pedir(bia, "largar")
		S.passar(0.5)
		confere("largou: volta ao balcão", table.find(ana.recados, "urgent.back", antes) ~= nil, caso)
	elseif caso == "sai" then
		S.sair(bia)
		S.passar(0.5)
		confere("a amiga saiu do jogo: volta ao balcão", table.find(ana.recados, "urgent.back", antes) ~= nil, caso)
	elseif caso == "atrasa" then
		S.passar(90)
		confere("atrasou: volta ao balcão", table.find(ana.recados, "urgent.late", antes) ~= nil, caso)
	else
		local lanches = S.cozinhas[1].k.lanches + S.cozinhas[1].k.monta
		S.sair(ana)
		S.passar(1)
		local k = serde.decode("json", S.nuvem[1]).cozinha.k
		confere("a dona saiu: os hambúrgueres vão no salvamento dela", k.lanches >= lanches + u.n, `{k.lanches} de {lanches}+{u.n}`)
	end
	confere("mão vazia no fim", caso == "sai" or bia:GetAttribute("Item") == "", caso)
	confere("o pedido acabou", caso == "dono sai" or urgente() == nil, caso)
end

B.fim()
