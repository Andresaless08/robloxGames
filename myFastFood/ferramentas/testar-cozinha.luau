-- Testa a produção sem abrir o Studio:  lune run ferramentas/testar-cozinha.luau
-- Um "jogador robô" segue só as dicas do jogo (Tarefas.guia) e faz o hambúrguer do campo ao balcão.
-- Confere que nada se perde nem aparece do nada, que nunca trava, e que dois restaurantes não se misturam.
-- Uma parte só: ... testar-cozinha.luau 2
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."
local prontos, pasta = {}, {}
function pasta:WaitForChild(nome)
	return if nome == "Compartilhado" then pasta else nome
end
local jogo = {}
function jogo:GetService()
	return pasta
end
local function carregar(nome)
	if not prontos[nome] then
		local onde = if nome == "Salao" or nome == "Cozinha" then "ServerScriptService/Servidor" else "ReplicatedStorage/Compartilhado"
		prontos[nome] = luau.load(fs.readFile(`{RAIZ}/src/{onde}/{nome}.luau`), { debugName = nome, environment = {
			Vector3 = roblox.Vector3, CFrame = roblox.CFrame, warn = warn, game = jogo,
			script = { Parent = pasta }, require = carregar,
		} })()
	end
	return prontos[nome]
end
local Planta, Salao, Cozinha, Tarefas, Numeros, Textos =
	carregar("Planta"), carregar("Salao"), carregar("Cozinha"), carregar("Tarefas"), carregar("Numeros"), carregar("Textos")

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
local function restaurante(p, agora, dinheiro, semente)
	local sorte = semente
	local r = { p = p, dinheiro = dinheiro, gastou = 0, mao = { n = 0 }, colhido = 0, partes = {} }
	r.s = Salao.novo(p, Planta.semCaminho(p), 0.1, agora, {
		sorteio = function()
			sorte = (sorte * 16807) % 2147483647
			return sorte / 2147483647
		end,
		boneco = function()
			return 1
		end,
		emitir = function() end,
		pagar = function(v)
			r.dinheiro += v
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
	})
	r.c = Cozinha.nova(p, r.s.preso, r.s.balcoes, agora, {
		emitir = function(chave, valor)
			r.partes[chave] = valor
		end,
		dinheiro = function()
			return r.dinheiro
		end,
	})
	function r.passo(t)
		r.c:passo(t)
		r.s:passo(t)
		r.c:verMesas(r.s:mesasAgora())
		r.c:enviar()
	end
	function r.mudou(t)
		r.s:mudou(Planta.semCaminho(p), t)
		r.c:medir(p, r.s.preso, r.s.balcoes, t)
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
			servir = function(mesa, n)
				return r.s:servir(mesa, n, t)
			end,
			limpar = function(mesa)
				r.s:limparMesa(mesa)
			end,
		})
	end
	return r
end

-- tudo o que existe de pão e de carne, em qualquer forma (menos o que já foi comido)
local function contar(r)
	local k, m = r.c.e.k, r.mao
	local comidos = r.s.servidos + (r.s.garcom.mao or 0)
	for _, g in r.s.grupos do
		if g.estado ~= "saindo" then
			for _, q in g.pessoas do
				comidos += if q.come then 1 else 0
			end
		end
	end
	local lanches = k.lanches + comidos + (if m.item == "lanche" then m.n else 0)
	local pao = k.trigo + k.moe + k.farinha + k.massa + k.assa + k.assado + k.pao + lanches + (if m.item == "trigo" or m.item == "farinha" then m.n else 0)
	local carne = k.frig * Numeros.carnesValores[1] + k.doca + k.cru + k.moida + k.frita + k.fritas + lanches + (if m.item == "carne" then m.n else 0)
	for _ in r.c.boisAndando do
		carne += Numeros.carnesValores[1]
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
		if v.bois and (v.milho < 0 or v.milho > Tarefas.COCHO or #v.bois > Numeros.boisValores[1]) then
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
	local codigo, id, uid = Tarefas.guia(r.c.e, r.mao, r.dinheiro)
	if not codigo then
		r.parado = (r.parado or 0) + 0.5
		if r.c.e.k.lanches >= 5 and r.mao.n == 0 then -- balcão cheio: serve também
			for mesa, n in r.c.e.m do
				if n > 0 then
					r.usar("counter", r.s.balcoes[1], t)
					break
				end
			end
		end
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
		r.colhido += pao2 - pao
		confere("colhe até 5", pao2 - pao >= 1 and pao2 - pao <= 5, `{pao2 - pao}`)
	else
		confere(`{tarefa}: não cria nem perde pão`, pao == pao2, `{pao} virou {pao2}`)
	end
	confere(`{tarefa}: não cria nem perde carne`, carne == carne2, `{carne} virou {carne2}`)
	r.livre = t + 4
	r.vezes = r.vezes or {}
	r.vezes[tarefa or "?"] = (r.vezes[tarefa or "?"] or 0) + 1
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
print(`{feitos} conferências, {erros} erros`)
