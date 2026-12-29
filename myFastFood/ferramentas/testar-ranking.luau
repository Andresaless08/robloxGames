-- Testa o ranking da praça fora do Studio, com uma nuvem de mentira:
--   lune run ferramentas/testar-ranking.luau
-- Confere a semana (segunda, 00:00 UTC), as faixas de fama, o que se grava e quando, os quadros com e sem nuvem, e salvar e voltar.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local task = require("@lune/task")
local B = require("./teste-base")
local confere, carregar = B.confere, B.carregar
local Progresso, Salvo, Regras = carregar("Progresso"), carregar("Salvo"), carregar("RegrasRanking")
local RAIZ = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', ""):match("^(.*)/ferramentas/[^/]*$") or "."

local SEGUNDA = 1798416000 -- 28/12/2026, 00:00 UTC
local relogio = SEGUNDA + 3600
local nuvem, falha, pedidos = {}, false, { gravar = 0, ler = 0, tirar = 0, nomes = 0 }
local function servidor(estudio)
	local servicos = {
		RunService = { IsStudio = function() return estudio == true end },
		HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end },
		UserService = { GetUserInfosByUserIdsAsync = function(_, ids)
			pedidos.nomes += 1
			local lista = {}
			for _, id in ids do
				table.insert(lista, { Id = id, DisplayName = "Nuvem" .. id })
			end
			return lista
		end },
		DataStoreService = { GetOrderedDataStore = function(_, nome)
			nuvem[nome] = nuvem[nome] or {}
			local d = nuvem[nome]
			local function pedir(tipo)
				pedidos[tipo] += 1
				if falha then
					error("nuvem fora do ar")
				end
			end
			return {
				SetAsync = function(_, chave, valor)
					pedir("gravar")
					confere("a nuvem só aceita inteiro positivo", type(chave) == "string" and valor > 0 and valor % 1 == 0, tostring(valor))
					d[chave] = valor
				end,
				RemoveAsync = function(_, chave)
					pedir("tirar")
					d[chave] = nil
				end,
				GetSortedAsync = function(_, sobe, quantos)
					pedir("ler")
					confere("do maior para o menor, até 100", sobe == false and quantos <= 100, "")
					local lista = {}
					for chave, valor in d do
						table.insert(lista, { key = chave, value = valor })
					end
					table.sort(lista, function(a, b) return a.value > b.value end)
					return { GetCurrentPage = function() return table.move(lista, 1, math.min(quantos, #lista), 1, {}) end }
				end,
			}
		end },
	}
	local quadro = {}
	local mudo = {}
	local M = luau.load(fs.readFile(`{RAIZ}/src/ServerScriptService/Servidor/ModuloRanking.luau`), { debugName = "ModuloRanking", environment = {
		game = { GetService = function(_, nome) return servicos[nome] or B.pasta end }, script = { Parent = B.pasta }, require = carregar,
		workspace = { GetServerTimeNow = function() return relogio end }, warn = function() end,
		Instance = { new = function() return { SetAttribute = function(_, chave, texto) quadro[chave] = serde.decode("json", texto) end } end },
		task = { spawn = function(faz) if mudo.iniciou then task.spawn(faz) end end }, -- o laço de iniciar não roda aqui
	} })()
	local fichas = {}
	M.iniciar({ fichas = fichas, remotos = {}, fama = function(f) return Progresso.fama(f.d.passo) end })
	mudo.iniciou = true
	return M, fichas, quadro
end
local function pessoa(fichas, id, ganho, passo)
	local f = { jogador = { UserId = id, DisplayName = "Aqui" .. id }, x = {}, d = Salvo.ler(nil), pronto = true }
	f.d.ganho, f.d.passo = ganho, passo
	fichas[f.jogador] = f
	return f
end

------------------------------------------------------------------ regras

confere("a semana vira na segunda, 00:00 UTC", Regras.semana(SEGUNDA) == Regras.semana(SEGUNDA - 1) + 1 and Regras.semana(SEGUNDA) == Regras.semana(SEGUNDA + 7 * 86400 - 1), "")
confere("28/12/2026 é segunda", os.date("!%w %H:%M", SEGUNDA) == "1 00:00", tostring(os.date("!%w %H:%M", SEGUNDA)))
for _, q in { { 0.1, 0 }, { 0.9, 0 }, { 1, 1 }, { 2.9, 2 }, { 3, 3 }, { 4, 4 }, { 5, 4 } } do
	confere("faixa", Regras.faixa(q[1]) == q[2], `{q[1]}`)
end
for passo = 0, 49 do -- a faixa é a mesma fase do resto do jogo
	confere("faixa = fase", Regras.faixa(Progresso.fama(passo)) == Progresso.fase(Progresso.fama(passo)) - 1, `{passo}`)
end
for v, texto in { [0] = "$0", [950] = "$950", [12340.9] = "$12,340", [999999] = "$999,999", [1254000] = "$1.25M", [3.2e9] = "$3.20B" } do
	confere("dinheiro escrito", Regras.dinheiro(v) == texto, Regras.dinheiro(v))
end
for _, lixo in { false, 3, "x", { semana = 0 / 0, base = "a", faixa = -3 }, { base = -9, faixa = 99, semana = {} } } do
	local r = Regras.ler(lixo)
	confere("salvo estragado", r.semana == 0 and r.base == 0 and r.faixa >= 0 and r.faixa < Regras.FAIXAS, serde.encode("json", r))
end

------------------------------------------------------------------ gravar e mostrar

local M, fichas, quadro = servidor()
do
	local a = pessoa(fichas, 11, 5000, 3) -- já jogava antes desta novidade: a semana começa agora
	M.entrou(a)
	local b = pessoa(fichas, 22, 0, 0)
	M.entrou(b)
	confere("quem já tinha dinheiro começa a semana do zero", Regras.daSemana(a.d.extra.ranking, a.d.ganho) == 0, "")
	a.d.ganho += 700.6
	M.guardar(a)
	M.guardar(b)
	local s = Regras.semana(relogio)
	local vida, semana0 = nuvem.Ranking_Vida_v1, nuvem[`Ranking_Semana_v1_{s}_0`]
	confere("grava a vida e a semana", vida["11"] == 5700 and semana0["11"] == 700 and vida["22"] == nil, serde.encode("json", nuvem))
	local antes = pedidos.gravar
	a.d.ganho += 100
	relogio += 20
	M.guardar(a)
	confere("no máximo uma vez por minuto", pedidos.gravar == antes, "")
	relogio += 60
	M.guardar(a)
	confere("depois de um minuto, grava", vida["11"] == 5800 and pedidos.gravar == antes + 2, "")
	relogio += 60
	M.guardar(a)
	confere("nada mudou: não grava", pedidos.gravar == antes + 2, "")

	-- a fama sobe para 1.0: sai do quadro de baixo
	a.d.passo, a.d.ganho = 9, a.d.ganho + 50
	M.guardar(a)
	confere("muda de faixa", semana0["11"] == nil and nuvem[`Ranking_Semana_v1_{s}_1`]["11"] == 850 and a.d.extra.ranking.faixa == 1, serde.encode("json", nuvem))

	-- quadros: outras 120 pessoas só na nuvem
	for id = 1001, 1120 do
		vida[tostring(id)] = (id - 1000) * 100
		semana0[tostring(id)] = id
	end
	semana0["11"] = 999999 -- ainda na nuvem, na faixa antiga
	M.ler(relogio)
	b.d.ganho = 40
	M.mostrar(relogio)
	confere("dez linhas, do maior para o menor", #quadro.vida.linhas == 10 and quadro.vida.linhas[1].id == 1120 and quadro.vida.linhas[1].valor == 12000 and quadro.vida.linhas[1].nome == "Nuvem1120", serde.encode("json", quadro.vida))
	confere("cada um vê o seu lugar", quadro.vida.voce["11"].lugar == 63 and quadro.vida.voce["11"].valor == 5850 and quadro.vida.voce["22"].lugar == 101, serde.encode("json", quadro.vida.voce))
	confere("semana na faixa certa", quadro.semana1.linhas[1].id == 11 and quadro.semana1.linhas[1].nome == "Aqui11" and quadro.semana0.linhas[1].id == 1120, serde.encode("json", quadro.semana1))
	local nomes = pedidos.nomes
	M.mostrar(relogio)
	confere("nome já sabido não se pede de novo", pedidos.nomes == nomes, "")

	-- vira a semana
	relogio = SEGUNDA + 7 * 86400 + 5
	M.passo(a, relogio)
	confere("semana nova: do zero, sem mexer na vida", Regras.daSemana(a.d.extra.ranking, a.d.ganho) == 0 and a.d.ganho > 5000, "")
	a.d.ganho += 30
	M.guardar(a)
	confere("grava na semana nova", nuvem[`Ranking_Semana_v1_{s + 1}_1`]["11"] == 30 and nuvem[`Ranking_Semana_v1_{s}_1`]["11"] == 850, "")
	M.ler(relogio)
	M.mostrar(relogio)
	confere("o quadro da semana recomeça", #quadro.semana1.linhas == 1 and quadro.semana1.linhas[1].valor == 30 and #quadro.vida.linhas == 10, serde.encode("json", quadro.semana1))

	-- salva, sai e volta na mesma semana: continua de onde parou
	local v = Salvo.ler(serde.decode("json", serde.encode("json", Salvo.copiar(a.d))))
	confere("semana volta do salvamento", Regras.daSemana(v.extra.ranking, v.ganho) == 30 and v.extra.ranking.faixa == 1, "")

	-- a nuvem cai: os quadros ficam com o último que veio, e nada quebra
	falha = true
	relogio += 100
	a.d.ganho += 5
	M.guardar(a)
	M.ler(relogio)
	M.mostrar(relogio)
	confere("sem nuvem, fica o que já tinha", #quadro.vida.linhas == 10, "")
	falha = false
	relogio += 100
	M.guardar(a)
	confere("voltou: tenta de novo mesmo sem dinheiro novo", nuvem.Ranking_Vida_v1["11"] == math.floor(a.d.ganho), "")
end

------------------------------------------------------------------ Studio e nuvem que nunca respondeu

do
	falha = true
	local S, daqui, telas = servidor(true)
	for i = 1, 6 do
		S.entrou(pessoa(daqui, -i, i * 10, 0))
	end
	S.ler(relogio)
	S.mostrar(relogio)
	confere("só quem está no servidor", #telas.vida.linhas == 6 and telas.vida.linhas[1].id == -6 and telas.vida.linhas[1].nome == "Aqui-6" and #telas.semana0.linhas == 0, serde.encode("json", telas))
	falha = false
	local f = pessoa(daqui, 77, 500, 0)
	S.guardar(f)
	confere("Studio grava à parte", nuvem.Ranking_Vida_v1_Studio["77"] == 500 and nuvem.Ranking_Vida_v1["77"] == nil, "")
end

-- 6 pessoas jogando 2 horas, salvando a cada minuto: dentro do limite do Roblox (gravar 30 + 5 por pessoa, ler 5 + 2 por pessoa, por minuto)
do
	local S, daqui = servidor()
	pedidos.gravar, pedidos.ler, pedidos.tirar = 0, 0, 0
	local todos = {}
	for i = 1, 6 do
		todos[i] = pessoa(daqui, 500 + i, 0, (i - 1) * 9)
	end
	for segundo = 1, 7200 do
		relogio += 1
		for i, f in todos do
			f.d.ganho += i
			if segundo % 60 == i then
				S.guardar(f)
			end
		end
		if segundo % 90 == 0 then
			S.ler(relogio)
		end
	end
	print(string.format("6 pessoas: %.1f gravações e %.1f leituras por minuto", (pedidos.gravar + pedidos.tirar) / 120, pedidos.ler / 120))
	confere("dentro do limite", pedidos.gravar / 120 <= 12.1 and pedidos.ler / 120 <= 5, "")
end

B.fim()
