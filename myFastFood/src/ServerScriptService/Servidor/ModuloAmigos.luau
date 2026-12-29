-- Amigo que ajuda no restaurante, os primeiros 10 minutos e o aviso do que está travando.
-- Quem chama cada função é Lotes.server; o que ela recebe está descrito lá, em "novidades".
-- Nada aqui dá passos nem prêmios por clique: só se olha o que aconteceu na cozinha, no salão e na planta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasAmigos"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))
local Salao = require(script.Parent:WaitForChild("Salao"))

local OLHAR = 0.5 -- segundos entre uma olhada e outra em quem visita e no que trava
local CONVITE = 20 -- segundos até poder chamar a mesma pessoa de novo

local ModuloAmigos = { nome = "amigos" }
local api: any

------------------------------------------------------------------ quem pode ajudar

local amizades: { [string]: boolean } = {} -- "id:id" de quem é amigo no Roblox
local function par(a: any, b: any): string
	local x, y = a.jogador.UserId, b.jogador.UserId
	return `{math.min(x, y)}:{math.max(x, y)}`
end

-- O que o dono disse desta pessoa vale mais; sem ter dito nada, valem os amigos do Roblox, se ele deixa.
local function pode(q: any, dono: any): boolean
	local dito = dono.x.amigos.quem[q.jogador.UserId]
	if dito ~= nil then
		return dito
	end
	return dono.d.extra.amigos.aberto and amizades[par(q, dono)] == true
end

-- A lista da janela Amigos do dono.
local function contar(f: any)
	local lista = {}
	for _, q in api.fichas do
		if q ~= f and q.x.amigos then
			table.insert(lista, { id = q.jogador.UserId, nome = q.jogador.DisplayName, amigo = amizades[par(q, f)] == true, pode = pode(q, f), aqui = q.x.amigos.em == f })
		end
	end
	table.sort(lista, function(a, b)
		return a.nome < b.nome
	end)
	api.mandar(f, { ajudantes = lista })
end
local function contarTodos()
	for _, f in api.fichas do
		if f.lote and f.x.amigos then
			contar(f)
		end
	end
end

local function conhecer(q: any, outro: any)
	task.spawn(function()
		for _ = 1, 3 do -- pergunta à Roblox, que às vezes não responde
			local ok, amigo = pcall(function()
				return q.jogador:IsFriendsWith(outro.jogador.UserId)
			end)
			if ok then
				amizades[par(q, outro)] = amigo
				if amigo then
					contarTodos()
				end
				return
			end
			task.wait(5)
		end
	end)
end

------------------------------------------------------------------ o que se leva de um restaurante para outro

local function devolverMao(q: any, f: any)
	local de = q.maoDe or q
	if q.mao.n == 0 or de == f or not de.cozinha or not de.lote then
		return
	end
	api.todas("devolver", de, q.mao) -- item de uma novidade
	de.cozinha:devolver(q.mao)
	if q.mao.n > 0 then
		return -- item de novidade que ela não quis de volta: continua na mão (o pedido urgente sai do lote)
	end
	q.mao.item, q.mao.n, q.maoDe = nil, 0, nil
	api.mostrarMao(q.jogador, q.mao)
	api.recado(q, "friend.returned", nil, true)
end

------------------------------------------------------------------ visitas: o aparelho de quem ajuda precisa conhecer o lote

local function mostrarLote(q: any, f: any)
	api.mandar(q, { visita = { lote = f.lote, planta = f.planta, nome = f.jogador.DisplayName } })
end

local function sair(q: any)
	q.x.amigos.em = nil
	devolverMao(q, q)
	api.mandar(q, { visita = false })
end

local function verVisitas(f: any)
	local mudou = false
	for _, q in api.fichas do
		if q ~= f and q.x.amigos then
			local aqui = api.onde(q) == f
			if aqui and q.x.amigos.em ~= f then
				if q.x.amigos.em then
					sair(q)
				end
				q.x.amigos.em = f
				devolverMao(q, f) -- o que trouxe do restaurante dele
				mostrarLote(q, f)
				mudou = true
			elseif not aqui and q.x.amigos.em == f then
				sair(q)
				mudou = true
			end
		end
	end
	if mudou then
		contar(f)
	end
end

------------------------------------------------------------------ os primeiros 10 minutos

local DEMORA = 60 -- segundos com o dinheiro na mão sem fazer o passo: a seta volta para a cozinha e não insiste

local function olharEnsino(f: any, x: any, agora: number)
	local feitos, k = f.d.extra.amigos.feitos, f.cozinha.e.k
	-- pão que entrou no armário e carne que entrou no moedor, por quem for: o estoque só cresce assim
	local pao, carne = k.pao, k.cru + k.moi + k.moida
	local fez = {
		servir = f.salao.servidos > 0,
		pao = pao > x.pao,
		mesa = Planta.contar(f.planta, "table") >= 2,
		carne = carne > x.carne,
		contratar = Progresso.contratados(f.d.equipe) > 0,
	}
	x.pao, x.carne = pao, carne
	for i, passo in Regras.PASSOS do
		if fez[passo] and not feitos[passo] then
			feitos[passo] = true
			api.receber(f, Numeros.ensinoPremio[i], 0, true)
			api.recado(f, "done." .. passo, { n = Numeros.ensinoPremio[i] }, true)
		end
	end
	x.ensino, x.n = Regras.passo(feitos)
	x.custo = nil
	if x.ensino == "mesa" then
		x.custo = if (f.d.estoque.table or 0) > 0 then 0 else Catalogo.preco("table", f.d.comprados.table or 0)
	elseif x.ensino == "contratar" then
		x.custo = (Progresso.contratar(f.d.equipe) :: any).preco
	end
	x.podia = if x.custo and f.d.dinheiro >= x.custo then x.podia or agora else nil
	x.adiou = x.podia ~= nil and agora - x.podia > DEMORA
end

-- Onde sugerir a segunda mesa: o lugar mais perto das outras, dentro se couber, em que as cadeiras têm caminho e a
-- fila do caixa continua passando. Conferir é pesado: um lugar por olhada.
local function procurarLugar(f: any, x: any)
	local p = f.planta
	if not x.lugares then
		local cx, cz, dentro = 0, -40, Planta.dentro(p)
		for _, o in p.objetos do
			if o.id == "table" then
				cx, cz = o.x, o.z
				break
			end
		end
		local lista = {}
		for a = -54, 54, Planta.PASSO do
			for b = -54, 54, Planta.PASSO do
				if not Planta.problemaObjeto(p, { id = "table", x = a, z = b, giro = 0 }) then
					local fora = if dentro[Planta.quadradoEm(a, b)] then 0 else 1000
					table.insert(lista, { a, b, math.abs(a - cx) + math.abs(b - cz) + fora })
				end
			end
		end
		table.sort(lista, function(a, b) -- o melhor fica no fim
			return if a[3] ~= b[3] then a[3] > b[3] elseif a[1] ~= b[1] then a[1] > b[1] else a[2] > b[2]
		end)
		x.lugares, x.lugar = lista, nil
	end
	local q = if x.lugar then nil else table.remove(x.lugares)
	if q then
		local outra = table.clone(p)
		outra.objetos = table.clone(p.objetos)
		Planta.por(outra, "table", q[1], q[2], 0)
		local presos = Planta.semCaminho(outra)
		if #presos <= #f.presos and Salao.serve(outra, presos) > #f.salao.mesas then
			x.lugar = { q[1], q[2] }
		end
	end
end

------------------------------------------------------------------ o que está travando

local MEMORIA = 45 -- segundos: o que importa é o que se repete, não um cliente que esperou
local APARECE, SOME = 0.35, 0.12 -- parte do tempo travado para o aviso aparecer e para sumir
local TROCA, FICA = 0.15, 20 -- quanto o outro problema tem de ser pior, e o tempo mínimo de cada aviso
local TIPOS = { "lugar", "caixa", "pao", "carne", "montagem" }

-- O que segura as pessoas neste instante.
local function sinais(f: any): { [string]: boolean }
	local k, m, s = f.cozinha.e.k, f.cozinha.e.m, f.salao
	local calcada, comendo = 0, 0
	for _, g in s.grupos do
		calcada += if g.estado == "calcada" then 1 else 0
		comendo += if g.estado == "comendo" or g.estado == "levando" then 1 else 0
	end
	local r = {}
	-- gente na calçada só é falta de mesa se quem está nas mesas já tem a comida; se não, o problema é a fila
	r.lugar = calcada > 0 and comendo * 2 >= #s.mesas
	local pede = m.pede or 0
	if pede > 0 and k.lanches >= pede then
		r.caixa = calcada > 0 or (s.fila[2] ~= nil and s.fila[2].espera ~= nil) -- está pronto, e tem mais gente esperando
	elseif pede > 0 then
		local paes = k.trigo + k.moe + k.farinha + k.massa + k.sova + k.pronta + k.assa + k.assado
		local carnes = k.doca + k.cru + k.moi + k.moida + k.frita
		if k.pao == 0 and (k.fritas > 0 or paes <= carnes) then
			r.pao = true
		elseif k.fritas == 0 then
			r.carne = true
		else
			r.montagem = true
		end
	end
	return r
end

-- Quem segura o pão ou a carne: do fim para o começo, a primeira máquina com serviço acumulado na frente (quem vem
-- antes dela para sozinho quando ela não dá conta). Sem nada acumulado, falta colher ou criar.
local MONTE = 6
local function acumulado(f: any, tipo: string): string
	local k = f.cozinha.e.k
	for _, q in if tipo == "pao"
		then { { "oven", k.pronta + k.assado }, { "dough", k.massa }, { "mill", k.trigo + k.farinha } }
		else { { "fryer", k.moida }, { "grinder", k.cru }, { "cattle", k.doca } } do
		if q[2] :: number >= MONTE then
			return q[1] :: string
		end
	end
	-- campo todo colhido, ou curral cheio: o lugar é que ficou pequeno
	local sobra = false
	for _, valor in f.cozinha.e do
		if tipo == "pao" and type(valor) == "table" and valor.u and valor.t == "trigo" then
			sobra = sobra or Tarefas.prontos(valor) > 0
		elseif tipo == "carne" and type(valor) == "table" and valor.bois then
			sobra = sobra or #valor.bois < Progresso.valor(f.d.niveis, "bois")
		end
	end
	return if tipo == "pao" then (if sobra then "field" else "trigo") else (if sobra then "cattle" else "bois")
end

-- O que o dono pode comprar para resolver. Sem nada para comprar agora, só o nome do problema.
local function remedio(f: any, tipo: string): any
	local fama = api.fama(f)
	if tipo == "lugar" then
		local limite = Catalogo.limite("table", fama) :: number
		if Planta.contar(f.planta, "table") < limite then
			return { tipo = tipo, verbo = "mesa" }
		end
		for fase, mesas in Numeros.mesasPorFama do
			if mesas > limite then
				return { tipo = tipo, verbo = "fama", n = string.format("%.1f", fase - 1) }
			end
		end
		return nil -- já tem todas: o salão não cresce mais
	end
	local function da(oferta: any): boolean
		return oferta ~= nil and Progresso.liberou(fama, oferta.fama)
	end
	local quem = if tipo == "caixa" then "salon" elseif tipo == "montagem" then "assembly" else acumulado(f, tipo)
	if Numeros[quem .. "Valores"] then -- "trigo" ou "bois"
		if da(Progresso.melhoria(f.d.niveis, quem)) then
			return { tipo = tipo, verbo = "melhorar", quem = quem }
		end
		quem = if quem == "trigo" then "field" else "cattle"
	end
	if f.d.equipe[quem] then
		return if da(Progresso.treinar(f.d.equipe, quem)) then { tipo = tipo, verbo = "treinar", quem = quem } else { tipo = tipo }
	end
	return if da(Progresso.contratar(f.d.equipe, quem)) then { tipo = tipo, verbo = "contratar", quem = quem } else { tipo = tipo }
end

local function olharTrava(f: any, x: any, agora: number)
	local r, melhor = sinais(f), nil
	for _, tipo in TIPOS do
		x.p[tipo] += ((if r[tipo] then 1 else 0) - x.p[tipo]) * OLHAR / MEMORIA
		if not melhor or x.p[tipo] > x.p[melhor] then
			melhor = tipo
		end
	end
	local antes = x.tipo
	local passou = agora - x.desde > FICA
	if x.tipo and passou and x.p[x.tipo] < SOME then
		x.tipo = nil
	end
	if x.p[melhor] > APARECE and (not x.tipo or (passou and x.p[melhor] > x.p[x.tipo] + TROCA)) then
		x.tipo = melhor
	end
	-- comprou alguma coisa: o conselho muda na hora
	local tem = Progresso.contratados(f.d.equipe) + Planta.contar(f.planta, "table")
	for _, lista in { f.d.equipe, f.d.niveis } do
		for _, nivel in lista do
			tem += nivel
		end
	end
	if x.tipo ~= antes or tem ~= x.tem or passou then
		x.desde = if x.tipo ~= antes or passou then agora else x.desde
		x.tem = tem
		x.trava = if x.tipo then remedio(f, x.tipo) else nil
	end
end

------------------------------------------------------------------ o que o Lotes chama

function ModuloAmigos.iniciar(a: any)
	api = a
	api.devolverMao = devolverMao
	function api.podeAjudar(q: any, dono: any): boolean
		-- quem ainda não leu o salvamento perderia o que ganhasse
		return q.pronto == true and q.x.amigos ~= nil and dono.x.amigos ~= nil and pode(q, dono)
	end
end

function ModuloAmigos.entrou(f: any)
	f.x.amigos = { quem = {}, chamou = {}, ajudou = {}, olha = 0 }
	local a = f.d.extra.amigos
	if not a.comecou then
		a.comecou = true
		if f.d.passo > 0 or Progresso.contratados(f.d.equipe) > 0 then -- salvo antes do ensino: já sabe jogar
			for _, passo in Regras.PASSOS do
				a.feitos[passo] = true
			end
		elseif f.d.ganho > 0 then
			a.feitos.servir = true
		end
	end
	for _, outro in api.fichas do
		if outro ~= f and outro.x.amigos then
			conhecer(f, outro)
		end
	end
	contarTodos()
end

function ModuloAmigos.abrir(f: any, agora: number)
	local x, k = f.x.amigos, f.cozinha.e.k
	x.pao, x.carne = k.pao, k.cru + k.moi + k.moida
	x.p, x.desde = {}, agora
	x.lugares = nil
	for _, tipo in TIPOS do
		x.p[tipo] = 0
	end
	contar(f)
end

function ModuloAmigos.mudou(f: any)
	f.x.amigos.lugares = nil
	for _, q in api.fichas do
		if q.x.amigos and q.x.amigos.em == f then
			mostrarLote(q, f)
		end
	end
end

function ModuloAmigos.passo(f: any, agora: number)
	local x = f.x.amigos
	local ensinando = Regras.passo(f.d.extra.amigos.feitos) ~= nil
	if ensinando then
		olharEnsino(f, x, agora)
	end
	if agora >= x.olha then
		x.olha = agora + OLHAR
		verVisitas(f)
		if not ensinando then
			olharTrava(f, x, agora)
		elseif not f.d.extra.amigos.feitos.mesa then
			procurarLugar(f, x)
		end
	end
	local t, lugar = x.trava, if x.ensino == "mesa" then x.lugar else nil
	local chave = `{x.ensino} {x.n} {x.custo} {x.adiou} {lugar and lugar[1]} {lugar and lugar[2]} {t and t.tipo} {t and t.verbo} {t and t.quem}`
	if chave ~= x.chave then
		x.chave = chave
		api.publicar(f, "amigos", { ensino = x.ensino, n = x.n, custo = x.custo, adiou = x.adiou, lugar = lugar, trava = t })
	end
end

-- O que o amigo tem na mão é do dono do lote: cada salvamento leva só o que é seu.
function ModuloAmigos.guardar(f: any, maos: { any })
	local i = table.find(maos, f.mao)
	if i and f.maoDe and f.maoDe ~= f then
		table.remove(maos, i)
	end
	for _, q in api.fichas do
		if q ~= f and q.maoDe == f and q.mao.n > 0 then
			table.insert(maos, { item = q.mao.item, n = q.mao.n })
		end
	end
end

function ModuloAmigos.saiu(f: any)
	devolverMao(f, f) -- o que era do amigo
	if f.lote then -- o dono vai embora: leva junto, no salvamento, o que estava com quem ajudava
		for _, q in api.fichas do
			if q ~= f and q.x.amigos then
				if q.maoDe == f then
					devolverMao(q, q)
				end
				if q.x.amigos.em == f then
					sair(q)
				end
			end
		end
	end
	contarTodos()
end

-- O bônus é dinheiro do jogo, não do dono. Vale por trabalho feito, até o teto do dia.
function ModuloAmigos.ajudou(dono: any, q: any, tarefa: string, agora: number)
	if not dono.x.amigos.ajudou[q.jogador.UserId] then
		dono.x.amigos.ajudou[q.jogador.UserId] = true
		api.recado(dono, "friend.helping", { name = q.jogador.DisplayName }, true)
	end
	if not Regras.VALE[tarefa] and not (Tarefas.LISTA[tarefa] :: any).entrega then
		return
	end
	local a, hoje = q.d.extra.amigos, agora // 86400
	if a.dia ~= hoje then
		a.dia, a.ajudas = hoje, 0
	end
	if a.ajudas < Numeros.ajudaTarefas then
		a.ajudas += 1
		api.receber(q, Regras.bonus(api.fama(q)), 0, true)
		api.mandar(q, { ajudas = a.ajudas })
		if a.ajudas == Numeros.ajudaTarefas then
			api.recado(q, "friend.max", nil, true)
		end
	end
end

ModuloAmigos.PEDIDOS = {
	amigos_ver = function(f)
		contar(f)
		return nil
	end,
	amigos_aberto = function(f, liga)
		f.d.extra.amigos.aberto = liga == true
		contar(f)
		return nil
	end,
	-- liberar ou parar uma pessoa do servidor; vale até o dono sair
	amigos_pode = function(f, id, liga)
		local q = nil
		for _, outro in api.fichas do
			q = if outro ~= f and outro.jogador.UserId == id then outro else q
		end
		if not q or not q.x.amigos then
			return "friend.gone"
		elseif not f.lote then
			return "build.bad_place"
		end
		local x = f.x.amigos
		x.quem[id] = liga == true
		if liga == true and os.clock() - (x.chamou[id] or -CONVITE) >= CONVITE then
			x.chamou[id] = os.clock()
			api.recado(q, "friend.invited", { name = f.jogador.DisplayName }, true)
		end
		contar(f)
		return nil
	end,
}

return ModuloAmigos
