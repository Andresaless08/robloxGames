-- O que os testes de produção e de equipe têm em comum: carregar os módulos do jogo fora do Studio, montar um
-- restaurante inteiro como em Lotes.server, contar o estoque, e o "jogador robô" que segue as dicas.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."
local SERVIDOR = { Salao = true, Cozinha = true, Equipe = true, Salvo = true, Perfil = true, Garagem = true }
for _, nome in { "Amigos", "Entregas", "Veiculos", "Ranking", "Objetos", "Eventos", "Robos" } do
	SERVIDOR["Modulo" .. nome] = true
end
local prontos, pasta = {}, {}
-- o `task` dos módulos; um teste com relógio próprio troca as funções daqui (teste-servidor)
local tempo = {
	spawn = function(funcao, ...)
		funcao(...)
	end,
	wait = function() end,
	agora = os.time,
}
local mundo = { GetServerTimeNow = function()
	return tempo.agora()
end }
function pasta:WaitForChild(nome)
	return if nome == "Compartilhado" then pasta else nome
end
local jogo = {}
function jogo:GetService()
	return pasta
end
local function carregar(nome)
	if not prontos[nome] then
		local onde = if SERVIDOR[nome] then "ServerScriptService/Servidor" else "ReplicatedStorage/Compartilhado"
		prontos[nome] = luau.load(fs.readFile(`{RAIZ}/src/{onde}/{nome}.luau`), { debugName = nome, environment = {
			Vector3 = roblox.Vector3, CFrame = roblox.CFrame, warn = warn, game = jogo, workspace = mundo, task = tempo,
			script = { Parent = pasta }, require = carregar,
		} })()
	end
	return prontos[nome]
end
local Planta, Salao, Cozinha, Equipe = carregar("Planta"), carregar("Salao"), carregar("Cozinha"), carregar("Equipe")
local Tarefas, Numeros, Progresso, Textos = carregar("Tarefas"), carregar("Numeros"), carregar("Progresso"), carregar("Textos")

local feitos, erros = 0, 0
local function confere(nome, certo, detalhe)
	feitos += 1
	if not certo then
		erros += 1
		if erros < 25 then
			print(`ERRO {nome}: {detalhe}`)
		end
	end
end

-- um restaurante inteiro, como em Lotes.server
-- `q`: dinheiro, semente, fama, niveis, equipe, salvo (de Cozinha:guardar), bezerros
local function restaurante(p, agora, q)
	local sorte = q.semente or 7
	local r = { p = p, dinheiro = q.dinheiro or 60, gastou = 0, mao = { n = 0 }, colhido = 0, partes = {}, cenas = {}, equipe = q.equipe or {}, niveis = q.niveis or {}, xp = 0, compraSozinho = q.bezerros == true }
	r.s = Salao.novo(p, Planta.semCaminho(p), q.fama or 0.1, agora, {
		sorteio = function()
			sorte = (sorte * 16807) % 2147483647
			return sorte / 2147483647
		end,
		boneco = function()
			return 1
		end,
		emitir = function(uid, cena)
			r.cenas[uid] = cena
		end,
		pagar = function(v, _, _, xp)
			r.dinheiro += v
			r.xp += xp
		end,
		lanches = function()
			return r.c.e.k.lanches
		end,
		pegar = function(n)
			return r.c:pegarLanches(n)
		end,
		devolver = function(n)
			r.c:devolverLanches(n)
		end,
	}, r.equipe.salon)
	r.c = Cozinha.nova(p, r.s.preso, r.s.balcoes, agora, {
		emitir = function(chave, valor)
			r.partes[chave] = valor
		end,
		dinheiro = function()
			return r.dinheiro
		end,
		niveis = r.niveis,
		equipe = r.equipe,
	}, q.salvo)
	-- conta o trigo colhido, por quem for: é a única coisa que nasce do nada
	local fazer = r.c.fazer
	function r.c:fazer(tarefa, uid, mao, ...)
		local antes = mao.n
		local problema, valores = fazer(self, tarefa, uid, mao, ...)
		if tarefa == "colher_trigo" then
			r.colhido += mao.n - antes
		end
		return problema, valores
	end
	r.t = Equipe.nova(r.c, p, r.s.preso, {
		emitir = function(uid, cena)
			r.cenas[uid] = cena
		end,
		gastar = function(v)
			if r.dinheiro < v then
				return false
			end
			r.dinheiro -= v
			r.gastou += v
			return true
		end,
		podeComprar = function()
			return q.bezerros == true and r.dinheiro >= 120
		end,
	})
	for area, nivel in r.equipe do
		r.t:contratar(area, nivel, agora)
	end
	function r.passo(t)
		r.c:passo(t)
		r.t:passo(t)
		r.s:passo(t)
		r.c:verPedidos(r.s:pedidosAgora())
		r.c:enviar()
	end
	function r.mudou(t)
		r.s:mudou(Planta.semCaminho(p), t)
		r.c:medir(p, r.s.preso, r.s.balcoes, t)
		r.t:mudou(r.s.preso, t)
	end
	function r.usar(id, uid, t)
		local tarefa = Tarefas.qual(r.c.e, id, uid, r.mao, Numeros.jogCarregaInicial)
		if not tarefa then
			return nil
		end
		confere("texto da tarefa", Textos.tem("job." .. tarefa), tarefa)
		return tarefa, r.c:fazer(tarefa, uid, r.mao, Numeros.jogCarregaInicial, t, {
			gastar = function(v)
				if r.dinheiro < v then
					return false
				end
				r.dinheiro -= v
				r.gastou += v
				return true
			end,
			servir = function()
				return r.s:entregar(t)
			end,
		})
	end
	return r
end

-- Põe mais uma ferramenta igual onde couber, sem tapar caminho nenhum. Devolve o uid.
local function segunda(p, id: string): string
	for z = -46, 46, 4 do
		for x = -46, 46, 4 do
			for _, giro in { 0, 90 } do
				local cx, cz, g = Planta.encaixar(id, x, z, giro)
				local o = { id = id, x = cx, z = cz, giro = g }
				if not Planta.problemaObjeto(p, o) then
					local uid = Planta.por(p, id, cx, cz, g)
					if #Planta.semCaminho(p) == 0 then
						return uid
					end
					p.objetos[uid] = nil
				end
			end
		end
	end
	error("não coube: " .. id)
end

-- tudo o que existe de pão e de carne, em qualquer forma (menos o que já foi comido)
local function contar(r)
	local k = r.c.e.k
	local maos = r.t:maos()
	table.insert(maos, r.mao)
	local comidos = r.s.servidos + r.s:nasBandejas()
	local lanches = k.lanches + k.monta + comidos
	local pao = k.trigo + k.moe + k.farinha + k.massa + k.sova + k.pronta + k.assa + k.assado + k.pao + lanches
	local carne = k.frig * Progresso.valor(r.niveis, "carnes") + k.doca + k.cru + k.moi + k.moida + k.frita + k.fritas + lanches
	for _ in r.c.boisAndando do
		carne += Progresso.valor(r.niveis, "carnes")
	end
	for _, m in maos do
		pao += if m.item == "trigo" or m.item == "farinha" or m.item == "lanche" then m.n else 0
		carne += if m.item == "carne" or m.item == "lanche" then m.n else 0
	end
	return pao, carne
end

local function negativo(r): string?
	for nome, v in r.c.e.k do
		if type(v) == "number" and (v < 0 or v ~= v) then
			return `{nome} = {v}`
		end
	end
	for chave, v in r.c.e do
		if v.bois and (v.milho < 0 or v.milho > Tarefas.COCHO or #v.bois > Progresso.valor(r.niveis, "bois")) then
			return `curral {chave}: {v.milho} milhos, {#v.bois} bois`
		end
	end
	return if r.mao.n < 0 or r.mao.n > Numeros.jogCarregaInicial or (r.mao.n == 0) ~= (r.mao.item == nil) then `mão com {r.mao.n} {r.mao.item}` else nil
end

-- o robô: anda até o lugar da dica (4 s por viagem) e aperta o botão
local function robo(r, t)
	if t < (r.livre or 0) then
		return
	end
	r.livre = t + 0.5
	local codigo, id, uid = Tarefas.guia(r.c.e, r.mao, r.dinheiro, r.compraSozinho)
	if not codigo then
		r.parado = (r.parado or 0) + 0.5
		return
	end
	confere("texto da dica", Textos.tem(codigo), codigo)
	if id == "dock" then
		uid = "dock"
	elseif not uid then
		for outro, o in r.p.objetos do
			uid = if o.id == id then outro else uid
		end
	end
	local pao, carne = contar(r)
	local tarefa, problema = r.usar(id, uid, t)
	confere(`a dica {codigo} funciona`, tarefa and not problema, `{id} {uid} não faz nada: {problema}`)
	local pao2, carne2 = contar(r)
	if tarefa == "colher_trigo" then
		confere("colhe até 5", pao2 - pao >= 1 and pao2 - pao <= 5, `{pao2 - pao}`)
	else
		confere(`{tarefa}: não cria nem perde pão`, pao == pao2, `{pao} virou {pao2}`)
	end
	confere(`{tarefa}: não cria nem perde carne`, carne == carne2, `{carne} virou {carne2}`)
	r.livre = t + 4
	r.vezes = r.vezes or {}
	r.vezes[tarefa or "?"] = (r.vezes[tarefa or "?"] or 0) + 1
end


local function fim()
	print(`{feitos} conferências, {erros} erros`)
end

return { segunda = segunda, carregar = carregar, confere = confere, restaurante = restaurante, contar = contar, negativo = negativo, robo = robo, fim = fim, jogo = jogo, pasta = pasta, tempo = tempo }
