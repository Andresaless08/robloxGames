-- Testa os primeiros 10 minutos, o aviso do que trava e o amigo ajudando:  lune run ferramentas/testar-amigos.luau
-- Usa o servidor de verdade (Lotes) com relógio de mentira. Uma parte só: ... testar-amigos.luau 3  (1 a 5)
local process = require("@lune/process")
local serde = require("@lune/serde")
local B = require("./teste-base")
local Servidor = require("./teste-servidor")
local Numeros, Planta, Progresso, Regras, Salvo, Tarefas, Textos = B.carregar("Numeros"), B.carregar("Planta"), B.carregar("Progresso"), B.carregar("RegrasAmigos"), B.carregar("Salvo"), B.carregar("Tarefas"), B.carregar("Textos")
local confere = B.confere

local function salvo(S, id)
	return serde.decode("json", S.nuvem[id])
end
local function por(S, id, dados)
	S.nuvem[id] = serde.encode("json", dados)
end
local function tem(j, codigo)
	return table.find(j.recados, codigo) ~= nil
end
local function uidDe(j, id)
	for uid, o in j.estado.planta.objetos do
		if o.id == id then
			return uid, o
		end
	end
	return nil
end
-- vai até o objeto do lote e aperta o botão
local function usar(S, j, dono, id)
	local uid, o = uidDe(dono, id)
	local x1, _, z1, z2 = Planta.areaObjeto(o)
	S.ir(j, dono.estado.lote, x1 - 2, (z1 + z2) / 2)
	S.passar(0.3)
	return S.pedir(j, "usar", uid)
end
local function mao(j)
	return j:GetAttribute("Item") or "", j:GetAttribute("Quantidade") or 0
end

local PARTES = {}

PARTES[1] = function() -- o que se guarda, e quem já sabe jogar
	local novo = Regras.ler(nil)
	confere("novo: começa no primeiro passo", Regras.passo(novo.feitos) == "servir" and novo.aberto and novo.ajudas == 0 and not novo.comecou, "")
	for _, lixo in { 7, "x", { feitos = 3, dia = 0 / 0, ajudas = -4 }, { feitos = { mesa = "sim", outro = true }, dia = 1e300, ajudas = 1e300 } } :: { any } do
		local a = Regras.ler(lixo)
		confere("salvo estragado", Regras.passo(a.feitos) == "servir" and a.dia >= 0 and a.dia <= 1e6 and a.ajudas >= 0 and a.ajudas <= Numeros.ajudaTarefas, "")
	end
	local d = Salvo.ler(nil)
	d.extra.amigos = { comecou = true, feitos = { servir = true, mesa = true }, aberto = false, dia = 20000, ajudas = 12 }
	local a = Salvo.ler(serde.decode("json", serde.encode("json", Salvo.copiar(d)))).extra.amigos
	local passo, n = Regras.passo(a.feitos)
	confere("salva e volta", passo == "pao" and n == 3 and a.aberto == false and a.dia == 20000 and a.ajudas == 12 and a.comecou, `{passo} {n}`)
	for _, p in Regras.PASSOS do
		confere("textos do passo", Textos.tem("goal." .. p) and Textos.tem("done." .. p), p)
	end

	for nome, q in {
		["com fama"] = { { passo = 1 }, nil }, ["com funcionário"] = { { v = 2, equipe = { oven = 1 } }, nil },
		["já serviu"] = { { ganho = 28 }, "pao" }, ["novo"] = { {}, "servir" },
	} :: { [string]: any } do
		local S = Servidor.novo()
		por(S, 1, q[1])
		local j = S.entrar("Ana", 1)
		S.pegar(j, 1)
		confere(`salvo antigo, {nome}`, S.cozinhas[1].amigos.ensino == q[2], tostring(S.cozinhas[1].amigos.ensino))
		confere("não ganha prêmio por entrar", j.estado.dinheiro == 60, `{j.estado.dinheiro}`)
	end
end

-- joga o ensino como uma criança que demora `pensa` segundos antes de cada coisa. Devolve o minuto de cada passo.
local function aprender(S, j, lote, pensa)
	local inicio, minutos = S.agora, {}
	S.jogar(j, pensa, inicio + 1500, function(codigo)
		for _, r in j.recados do
			if r:sub(1, 5) == "done." then
				minutos[r:sub(6)] = minutos[r:sub(6)] or (S.agora - inicio) / 60
			end
		end
		if codigo == "teach.table" then
			S.passar(12 + 2 * pensa) -- Construir, Mesas, a mesa, o lugar
			local q = S.cozinhas[lote].amigos.lugar
			confere("sugere onde pôr a mesa", q ~= nil, "nada")
			confere("a mesa cabe no lugar sugerido", (S.pedir(j, "objeto", "table", q[1], q[2], 0)), "não deixou")
			S.passar(1)
			confere("a mesa não fecha nada", #j.estado.presos == 0 and not j.estado.dica, "fechou")
		elseif codigo == "teach.hire" then
			S.passar(3 + 2 * pensa)
			S.pedir(j, "contratar", "field")
			S.passar(0.5)
		end
		return minutos.contratar ~= nil
	end)
	return minutos
end

PARTES[2] = function() -- os primeiros 10 minutos, seguindo só a seta
	for _, q in { { "rápida", 1 }, { "comum", 4 }, { "devagar", 8 }, { "bem devagar", 15 } } do
		local pior = {}
		for semente = 1, 4 do
			local S = Servidor.novo(semente * 977)
			local j = S.entrar("Ana", 1)
			local lote = semente
			S.pegar(j, lote)
			S.ir(j, lote, 0, -64)
			local m = aprender(S, j, lote, q[2])
			for _, passo in Regras.PASSOS do
				pior[passo] = math.max(pior[passo] or 0, m[passo] or math.huge)
			end
			confere("acabou o ensino", S.cozinhas[lote].amigos.ensino == nil, tostring(S.cozinhas[lote].amigos.ensino))
		end
		confere(`{q[1]}: primeiro cliente em 1 min`, pior.servir <= 1, `{pior.servir}`)
		confere(`{q[1]}: segunda mesa em 5 min`, pior.mesa <= 5, `{pior.mesa}`)
		-- a mais lenta passa da meta de 10 min para contratar: fica medido aqui, sem mudar a economia por ela
		confere(`{q[1]}: primeiro funcionário`, pior.contratar <= (if q[2] > 8 then 15 else 10), `{pior.contratar}`)
		print(string.format("criança %s (pensa %d s), no pior de 4: serviu %.1f min, pão %.1f, mesa %.1f, carne %.1f, contratou %.1f", q[1], q[2], pior.servir, pior.pao, pior.mesa, pior.carne, pior.contratar))
	end
end

PARTES[3] = function() -- fora de ordem, sem dinheiro, saindo no meio
	local S = Servidor.novo()
	por(S, 1, { dinheiro = 1000 })
	local j = S.entrar("Ana", 1)
	S.pegar(j, 1)
	S.pedir(j, "contratar", "oven") -- contrata antes de tudo
	S.passar(0.5)
	confere("fez fora de ordem: conta", tem(j, "done.contratar") and S.cozinhas[1].amigos.ensino == "servir" and S.cozinhas[1].amigos.n == 2, "")
	confere("prêmio certo", j.estado.dinheiro == 1000 - 150 + Numeros.ensinoPremio[5], `{j.estado.dinheiro}`)
	S.passar(3)
	S.sair(j)
	local d = salvo(S, 1)
	confere("guarda onde parou", d.extra.amigos.feitos.contratar == true and not d.extra.amigos.feitos.servir, "")
	j = S.entrar("Ana", 1)
	S.pegar(j, 4)
	S.passar(1)
	confere("volta de onde parou, sem outro prêmio", S.cozinhas[4].amigos.ensino == "servir" and #j.recados == 0 and j.estado.dinheiro == d.dinheiro, `{j.estado.dinheiro}`)

	-- na mesa sem dinheiro: a seta mostra como ganhar; com dinheiro e sem vontade, a seta volta depois de um tempo
	S = Servidor.novo()
	por(S, 2, { dinheiro = 5, extra = { amigos = { comecou = true, feitos = { servir = true, pao = true } } } })
	j = S.entrar("Bia", 2)
	S.pegar(j, 1)
	S.passar(5)
	local function guia(dinheiro)
		return Tarefas.guia(S.cozinhas[1], { n = 0 }, dinheiro, false)
	end
	local codigo, id = guia(5)
	confere("sem dinheiro para a mesa: mostra como ganhar", codigo and codigo:sub(1, 6) == "guide." and id, tostring(codigo))
	confere("com o dinheiro: manda para a tela", guia(100) == "teach.table", tostring(guia(100)))
	S = Servidor.novo()
	por(S, 2, { dinheiro = 500, extra = { amigos = { comecou = true, feitos = { servir = true, pao = true } } } })
	j = S.entrar("Bia", 2)
	S.pegar(j, 1)
	S.passar(50)
	confere("espera um pouco", guia(500) == "teach.table", tostring(guia(500)))
	S.passar(20)
	codigo = guia(500)
	confere("não insiste para sempre", codigo and codigo ~= "teach.table", tostring(codigo))
	-- a mesa já comprada e guardada é grátis
	S = Servidor.novo()
	por(S, 2, { dinheiro = 0, estoque = { table = 1 }, extra = { amigos = { comecou = true, feitos = { servir = true, pao = true } } } })
	j = S.entrar("Bia", 2)
	S.pegar(j, 1)
	S.passar(1)
	confere("mesa no inventário não custa", S.cozinhas[1].amigos.custo == 0 and guia(0) == "teach.table", "")
end

PARTES[4] = function() -- o amigo
	local S = Servidor.novo()
	por(S, 1, { passo = 1, dinheiro = 0 })
	por(S, 2, { passo = 12, dinheiro = 0, forca = 5000 })
	local ana, leo, bia = S.entrar("Ana", 1, { 2 }), S.entrar("Leo", 2, { 1 }), S.entrar("Bia", 3)
	S.pegar(ana, 1)
	S.pegar(leo, 3)
	local e = S.cozinhas[1]
	local campo = uidDe(ana, "field_wheat")

	-- quem pode
	S.ir(bia, 1, -50, 25)
	S.passar(1)
	confere("estranho não vê nem trabalha", not bia.estado.visita and not S.pedir(bia, "usar", campo), "trabalhou")
	confere("a dona vê os dois na lista", #ana.estado.ajudantes == 2 and ana.estado.ajudantes[2].pode and not ana.estado.ajudantes[1].pode, "")
	S.pedir(ana, "amigos_pode", 3, true)
	S.passar(1)
	confere("convidada", tem(bia, "friend.invited") and bia.estado.visita and bia.estado.visita.lote == 1, "")
	confere("não convida quem não existe", select(2, S.pedir(ana, "amigos_pode", 99, true)) == "friend.gone" and select(2, S.pedir(ana, "amigos_pode", "x", true)) == "friend.gone", "")
	S.pedir(ana, "amigos_pode", 3, false)
	S.passar(1)
	confere("parou a ajuda", bia.estado.visita == false and not S.pedir(bia, "usar", campo), "")
	S.ir(leo, 1, -50, 25)
	S.passar(1)
	confere("amigo da Roblox entra direto", leo.estado.visita and leo.estado.visita.lote == 1 and leo.estado.visita.nome == "Ana", "")
	S.pedir(ana, "amigos_aberto", false)
	S.passar(1)
	confere("botão desliga os amigos", leo.estado.visita == false, "")
	S.pedir(ana, "amigos_aberto", true)
	S.passar(1)

	-- a obra chega ao aparelho dele, mas ele não constrói, não compra nem contrata no lote dela
	local antes = Planta.contar(ana.estado.planta, "table")
	local dinheiroAna = ana.estado.dinheiro
	local x = usar(S, leo, ana, "pen")
	confere("amigo não compra bezerro", x ~= true and ana.estado.dinheiro == dinheiroAna, "comprou")
	S.pedir(leo, "objeto", "table", 30, -10, 0)
	S.pedir(leo, "contratar", "oven")
	S.passar(1)
	confere("amigo não constrói nem contrata", Planta.contar(ana.estado.planta, "table") == antes and next(ana.estado.equipe) == nil, "")

	-- colhe com a força dele, e o que leva não sai do restaurante
	local function prontos()
		return Tarefas.prontos(e["f" .. campo])
	end
	S.passar(1)
	confere("colhe", (usar(S, leo, ana, "field_wheat")), "não colheu")
	campo = uidDe(ana, "field_wheat")
	local item, n = mao(leo)
	confere("leva trigo", item == "trigo" and n == 5, `{n} {item}`)
	usar(S, leo, ana, "field_wheat")
	item, n = mao(leo)
	confere("com a força dele cabe mais", n > 5 and n == math.min(10, Progresso.carrega(5000)), `{n}`)
	S.ir(leo, 3, 0, 0)
	S.passar(1)
	item, n = mao(leo)
	local soma = 0
	for chave, v in e do
		soma += if type(v) == "table" and v.t == "trigo" then Tarefas.prontos(v) else 0
	end
	confere("saiu do lote: o trigo voltou para o pé", n == 0 and soma == 36 and e.k.trigo == 0 and tem(leo, "friend.returned"), `{n}, {soma}`)
	confere("e não entrou no restaurante dele", S.cozinhas[3].k.trigo + S.cozinhas[3].k.moe + S.cozinhas[3].k.farinha == 0, "")
	-- ao contrário: o trigo dele não entra no moinho dela
	usar(S, leo, leo, "field_wheat")
	confere("o dele", select(2, mao(leo)) == 5, "")
	local _, moinho = uidDe(ana, "mill")
	S.ir(leo, 1, moinho.x - 8, moinho.z)
	S.pedir(leo, "usar", (uidDe(ana, "mill"))) -- antes mesmo da próxima olhada do servidor
	S.passar(1)
	confere("trigo dele não abastece a amiga", e.k.trigo + e.k.moe + e.k.farinha == 0 and select(2, mao(leo)) == 0, "")
	-- largar não joga fora o que é dela
	usar(S, leo, ana, "field_wheat")
	S.pedir(leo, "largar")
	confere("largar devolve", prontos() == 12 and select(2, mao(leo)) == 0, `{prontos()}`)
	usar(S, leo, ana, "field_corn")
	S.pedir(leo, "largar")
	confere("milho também", Tarefas.prontos(e["f" .. uidDe(ana, "field_corn")]) == 12, "")

	-- trabalha um tempo com a dona parada; ela sai no meio, com ele de mão cheia: a conta fecha
	S.sair(ana)
	S.passar(1)
	por(S, 1, { passo = 1, dinheiro = 0 })
	ana = S.entrar("Ana", 1, { 2 })
	S.pegar(ana, 1)
	S.ir(leo, 1, 0, -64)
	S.passar(1)
	S.jogar(leo, 0.5, S.agora + 200) -- menos que os 4 min de uma planta: dá para contar o que foi colhido
	S.passar(0.5)
	for _ = 1, 3 do -- garante a mão cheia
		if select(2, mao(leo)) == 0 then
			usar(S, leo, ana, "field_wheat")
		end
	end
	local levava = select(2, mao(leo))
	confere("o bônus não sai da dona", ana.estado.dinheiro % 14 == 0 and ana.estado.dinheiro > 0, `{ana.estado.dinheiro}`)
	confere("ele ganhou bônus e skills", leo.estado.dinheiro > 0 and leo.estado.forca > 5000 and leo.estado.agilidade > 0, `{leo.estado.dinheiro}`)
	S.sair(ana)
	S.passar(1)
	confere("dona saiu: mão vazia e fim da visita", levava > 0 and select(2, mao(leo)) == 0 and leo.estado.visita == false, `{levava}`)
	confere("sem a dona não trabalha", not S.pedir(leo, "usar", "1"), "")
	local d = salvo(S, 1)
	local k = d.cozinha.k
	local colhido = 0
	for _, v in d.cozinha.lugares do
		if v.t == "trigo" then
			for _, quando in v.u do
				colhido += if quando ~= 0 then 1 else 0
			end
		end
	end
	local pao = k.trigo + k.farinha + k.massa + k.pronta + k.assado + k.pao + k.lanches + d.ganho / 14
	confere("pão bate", pao == 7 + colhido, `{pao}, esperava {7 + colhido}`)
	local carne = k.frig * 5 + k.doca + k.cru + k.moida + k.fritas + k.lanches + d.ganho / 14
	confere("carne bate", (carne - 9) % 5 == 0, `{carne}`)
	print(`amigo ajudando 3 min: a dona vendeu {d.ganho / 14}, ele ganhou ${leo.estado.dinheiro}`)

	-- os dois salvam no meio, com ele levando o que é dela: cada salvamento só com o seu
	ana = S.entrar("Ana", 1, { 2 })
	S.pegar(ana, 1)
	usar(S, leo, ana, "field_wheat")
	levava = select(2, mao(leo))
	local meuTrigo = S.cozinhas[3].k.trigo + S.cozinhas[3].k.moe
	S.passar(61)
	confere("ainda com ele", select(2, mao(leo)) == levava and levava > 0, `{levava}`)
	confere("o salvamento dele não leva o que é dela", salvo(S, 2).cozinha.k.trigo == meuTrigo, `{salvo(S, 2).cozinha.k.trigo}`)
	S.sair(leo) -- agora é ele que sai
	S.passar(1)
	S.sair(ana)
	confere("ele saiu: voltou para ela", salvo(S, 2).cozinha.k.trigo == meuTrigo, "")

	-- teto do dia
	S = Servidor.novo()
	por(S, 1, { passo = 1, dinheiro = 0 })
	por(S, 2, { extra = { amigos = { dia = S.agora // 86400, ajudas = Numeros.ajudaTarefas - 2 } } })
	ana, leo = S.entrar("Ana", 1, { 2 }), S.entrar("Leo", 2, { 1 })
	S.pegar(ana, 1)
	S.ir(leo, 1, 0, -64)
	S.passar(1)
	S.jogar(leo, 0.5, S.agora + 120)
	confere("para no teto do dia", leo.estado.dinheiro == 60 + 2 * Regras.bonus(0.1) and tem(leo, "friend.max"), `{leo.estado.dinheiro}`)
	S.passar(86400 - 200)
	local antesDoDia = leo.estado.dinheiro
	S.jogar(leo, 0.5, S.agora + 300)
	confere("no outro dia vale de novo", leo.estado.dinheiro > antesDoDia, "")
	-- parados, pegando e largando: nada
	antesDoDia = leo.estado.dinheiro
	for _ = 1, 30 do
		if select(2, mao(leo)) > 0 then
			S.pedir(leo, "largar")
		end
		usar(S, leo, ana, "field_corn")
	end
	confere("pegar e largar não dá bônus", leo.estado.dinheiro == antesDoDia, `{leo.estado.dinheiro - antesDoDia}`)
	for fase = 1, 5 do
		local cada = Regras.bonus(fase - 0.9)
		print(`bônus na fama {fase - 1}.x: ${cada} por trabalho, até ${cada * Numeros.ajudaTarefas} por dia`)
	end
end

PARTES[5] = function() -- o que está travando: acha o motivo certo e não fica piscando
	local function equipe(menos, nivel)
		local lista = {}
		for _, a in Progresso.AREAS do
			lista[a.area] = if a.area ~= menos then nivel else nil
		end
		return lista
	end
	local ESTOQUE = { pao = 400, fritas = 400, moida = 400, lanches = 30 }
	for _, q in {
		{ nome = "1 mesa e equipe boa", passo = 14, equipe = equipe(nil, 4), k = ESTOQUE, tipo = "lugar", verbo = "mesa" },
		{ nome = "sem caixa", passo = 14, equipe = equipe("salon", 3), k = ESTOQUE, tipo = "caixa", verbo = "contratar", quem = "salon" },
		{ nome = "sem montador", passo = 14, equipe = equipe("assembly", 3), k = { pao = 400, fritas = 400 }, tipo = "montagem", verbo = "contratar", quem = "assembly" },
		{ nome = "sem padeiro", passo = 14, equipe = equipe("oven", 3), k = { fritas = 400, trigo = 50 }, tipo = "pao", verbo = "contratar", quem = "oven" },
		{ nome = "sem fritador", passo = 14, equipe = equipe("fryer", 3), k = { pao = 400, moida = 100 }, tipo = "carne", verbo = "contratar", quem = "fryer" },
	} do
		local S = Servidor.novo()
		-- 7 contratados pedem fama 2.0: aqui a fama é menor e a equipe cheia, então o 9º só libera na 2.2
		por(S, 1, { v = 2, passo = 21, dinheiro = 10, equipe = q.equipe, cozinha = { k = q.k } })
		local j = S.entrar("Ana", 1)
		S.pegar(j, 1)
		local trocas, visto, ultimo, vezes = 0, {}, nil, 0
		for _ = 1, 1200 do
			S.passar(1)
			local t = S.cozinhas[1].amigos.trava
			local tipo = t and t.tipo
			if tipo ~= ultimo then
				trocas, ultimo = trocas + 1, tipo
			end
			if t then
				vezes += 1
				local chave = `{t.tipo} {t.verbo} {t.quem}`
				visto[chave] = (visto[chave] or 0) + 1
				confere("textos do aviso", Textos.tem("jam." .. t.tipo) and (not t.verbo or Textos.tem("fix." .. t.verbo)) and (not t.quem or t.verbo == "melhorar" or Textos.tem("team." .. t.quem)), chave)
			end
		end
		local mais, qual = 0, "nada"
		for chave, n in visto do
			if n > mais then
				mais, qual = n, chave
			end
		end
		confere(`{q.nome}: acha o motivo`, qual == `{q.tipo} {q.verbo} {q.quem}`, `{qual}, {mais} s`)
		confere(`{q.nome}: não pisca`, trocas <= 12, `{trocas} trocas em 20 min`)
		print(`{q.nome}: "{qual}" por {mais} s de 1200, {trocas} trocas`)
	end
	-- um jogador sozinho, sem ninguém contratado: o aviso muda pouco, mesmo com tudo variando
	for semente = 1, 4 do
		local S = Servidor.novo(semente * 977)
		por(S, 1, { passo = 3, dinheiro = 0 })
		local j = S.entrar("Ana", 1)
		S.pegar(j, 1)
		S.ir(j, 1, 0, -64)
		local trocas, ultimo, desde, menor = 0, nil, S.agora, math.huge
		S.jogar(j, 2, S.agora + 1800, function()
			local t = S.cozinhas[1].amigos.trava
			local agora = t and `{t.tipo} {t.verbo} {t.quem}`
			if agora ~= ultimo then
				menor = if ultimo then math.min(menor, S.agora - desde) else menor
				trocas, ultimo, desde = trocas + 1, agora, S.agora
			end
			return false
		end)
		confere("sozinho: não pisca", trocas <= 30, `{trocas} trocas em 30 min`)
		print(`sozinho por 30 min: {trocas} trocas de aviso, o mais curto ficou {math.floor(menor)} s`)
	end
	-- com o ensino em andamento: sem aviso
	local S = Servidor.novo()
	local j = S.entrar("Ana", 1)
	S.pegar(j, 1)
	S.passar(600)
	confere("durante o ensino não aparece", S.cozinhas[1].amigos.trava == nil, "")
end

local parte = tonumber(process.args[1])
for k, faz in PARTES do
	if not parte or parte == k then
		faz()
	end
end
B.fim()
