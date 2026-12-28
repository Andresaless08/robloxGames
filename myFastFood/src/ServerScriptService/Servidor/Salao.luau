-- O salão de um restaurante: grupos chegam pela estrada, sentam, pedem, comem, pagam e vão embora;
-- o garçom (se foi contratado) ou o jogador leva os hambúrgueres do balcão e limpa as mesas. Ninguém desiste por demora:
-- a espera muda o humor (feliz, triste, furioso), e o humor muda quanta fama o cliente dá. O pagamento
-- é sempre inteiro. Aqui só se decide. Quem desenha é cada aparelho (Cliente/Gente), a partir das
-- "cenas": por onde a pessoa anda, desde quando, e o que faz ao chegar.
-- Não usa nada do Roblox, para dar para testar sem abrir o Studio (ferramentas/testar-salao.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))

local VEL_CLIENTE, VEL_GARCOM = 10, 12 -- studs por segundo (o jogador anda a 16)
local FECHADO = 20 -- segundos até quem está esperando ir embora de um restaurante que não tem como servir
local VEL_MAXIMA = 22
local COMER, PEGAR, SERVIR, LIMPAR = 18, 0.6, 0.8, 2.5
local GRUPOS_NA_FILA = 2
local FRENTE = -Mapa.LOTE / 2
local LUGARES = { 0, 2, 1, 3 } -- ordem das cadeiras: dois ficam de frente um para o outro
local PASSAGENS = { -1, 1, -4, 4 } -- x por onde cada um passa entre os postes do estacionamento

local Salao = {}
Salao.__index = Salao

export type Cena = {
	v: any, -- qual boneco
	p: { { number } }, -- pontos por onde passa
	t: number, -- quando começou
	vel: number,
	senta: boolean?, -- ao chegar
	olhar: { number }?, -- ao chegar, olha para este ponto
	leva: number?, -- hambúrgueres na bandeja
	faz: string?, -- "pega", "serve" ou "limpa"
	balao: string?, -- "pedido", "fila", ou o humor de quem sai: "feliz", "triste", "furioso"
	n: number?, -- quantos hambúrgueres o balão mostra
	come: { number }?, -- desde quando e por quanto tempo
	espera: { number }?, -- desde quando espera, e com quantos segundos fica triste e furioso
	humor: string?, -- com que humor foi servido
	sujo: number?, -- não é pessoa: são pratos sujos na mesa
}

-- `mundo`: emitir(uid, cena ou nil), pagar(valor, x, z, xp de fama), sorteio() de 0 a 1, boneco(usados),
-- e os hambúrgueres do balcão: lanches() quantos há, pegar(n) devolve quantos deu, devolver(n).
-- `nivel` = o do garçom, ou nil se ninguém foi contratado
function Salao.novo(planta: Planta.Dados, presos: { string }, fama: number, agora: number, mundo: any, nivel: number?)
	local self = setmetatable({
		planta = planta,
		fama = fama,
		mundo = mundo,
		grupos = {},
		pessoas = {}, -- [uid]
		ocupada = {}, -- [mesa] = grupo
		suja = {}, -- [mesa] = true
		vaga = {}, -- lugares da fila
		proximo = 1,
		chegada = agora + 3,
		servidos = 0,
		semServir = 0, -- foram embora de um restaurante que não tinha como servir
		semLugar = 0, -- passaram direto: a fila da calçada estava cheia
	}, Salao)
	self:_medir(presos)
	if nivel then
		self:contratar(nivel, agora)
	end
	return self
end

function Salao:_medir(presos: { string })
	self.preso = Planta.grade(self.planta)
	self.arvore = Caminho.daEntrada(self.preso)
	self.semCaminho = {}
	for _, uid in presos do
		self.semCaminho[uid] = true
	end
	-- mesas em ordem, para o resultado não depender da sorte da tabela
	self.mesas, self.montagem, self.acessos, self.balcoes = {}, nil, {}, {}
	for uid, o in self.planta.objetos do
		if not self.semCaminho[uid] then
			if o.id == "table" then
				local acesso = self:_acessos(o)
				if acesso then
					self.acessos[uid] = acesso
					table.insert(self.mesas, uid)
				end
			elseif o.id == "assembly" then
				self.montagem = uid
			elseif o.id == "counter" then
				table.insert(self.balcoes, uid)
			end
		end
	end
	table.sort(self.mesas, function(a, b)
		return tonumber(a) < tonumber(b)
	end)
	-- os hambúrgueres prontos ficam no balcão mais perto da montagem; sem balcão, nela mesma
	local m = self.planta.objetos[self.montagem or ""]
	local function distancia(uid: string): number
		local o = self.planta.objetos[uid]
		return if m then (o.x - m.x) ^ 2 + (o.z - m.z) ^ 2 else 0
	end
	table.sort(self.balcoes, function(a, b)
		local da, db = distancia(a), distancia(b)
		return if da == db then tonumber(a) < tonumber(b) else da < db
	end)
	self.entrega = if m then self.balcoes[1] or self.montagem else nil
end

-- O que o dono precisa resolver para o salão funcionar: código do texto, ou nil.
function Salao:dica(): string?
	if not self.montagem then
		return "salon.no_station"
	elseif #self.mesas == 0 then
		return "salon.no_table"
	end
	return nil
end

------------------------------------------------------------------ pessoas e cenas

function Salao:_emitir(pessoa)
	self.mundo.emitir(pessoa.uid, pessoa.cena)
end

function Salao:_onde(pessoa, agora: number): (number, number)
	local x, z = Caminho.em(pessoa.cena.p, (agora - pessoa.cena.t) * pessoa.cena.vel)
	return x, z
end

-- Muda o que a pessoa faz sem tirá-la do lugar.
function Salao:_mudar(pessoa, campos: { [string]: any }, tirar: { string }?)
	local cena = table.clone(pessoa.cena)
	for _, nome in tirar or {} do
		cena[nome] = nil
	end
	for nome, valor in campos do
		cena[nome] = valor
	end
	pessoa.cena = cena
	self:_emitir(pessoa)
end

function Salao:_andar(pessoa, pontos, agora: number, campos: { [string]: any }, aoChegar, refazer)
	local cena: any = { v = pessoa.v, p = pontos, t = agora, vel = pessoa.vel }
	for nome, valor in campos do
		cena[nome] = valor
	end
	pessoa.cena = cena
	pessoa.chega = cena.t + Caminho.comprimento(pontos) / pessoa.vel
	pessoa.aoChegar, pessoa.refazer = aoChegar, refazer
	self:_emitir(pessoa)
end

function Salao:_tirar(pessoa)
	self.pessoas[pessoa.uid] = nil
	self.mundo.emitir(pessoa.uid, nil)
end

------------------------------------------------------------------ rotas

-- Da praça até a entrada do lote: pela calçada, e pela faixa de pedestre do estacionamento.
local function rua(lado: number, passagem: number)
	return { { 13.1 * lado, FRENTE - 114 }, { 13.1 * lado, FRENTE - 46 }, { passagem, FRENTE - 29 }, { passagem, FRENTE - 3 } }
end

-- De onde a pessoa está até a cadeira.
function Salao:_entrar(x: number, z: number, grupo, passagem: number, acesso)
	if z >= FRENTE then
		return self:_ateACadeira(Caminho.achar(self.planta, self.preso, x, z, acesso.metas), acesso)
	end
	local dentro = self:_rotaDaEntrada(acesso)
	local pontos = { { x, z } }
	for _, p in rua(grupo.lado, passagem) do
		if p[2] > z + 0.1 then
			table.insert(pontos, p)
		end
	end
	return table.move(dentro, 1, #dentro, #pontos + 1, pontos)
end

function Salao:_sair(pessoa, grupo, agora: number)
	local x, z = self:_onde(pessoa, agora)
	local pontos = { { x, z } }
	local acesso = pessoa.volta -- como chegou à cadeira em que está
	pessoa.volta = nil
	if acesso and acesso.preso == self.preso then
		pontos = Caminho.virar(self:_rotaDaEntrada(acesso))
	elseif z >= FRENTE then
		-- a planta mudou enquanto comia: sai pela mesma quina da mesa por onde entrou
		if acesso then
			table.move(acesso.quinas, 1, #acesso.quinas, 2, pontos)
		end
		local ultimo = pontos[#pontos]
		local dentro = Caminho.sair(self.planta, self.preso, self.arvore, ultimo[1], ultimo[2])
		if not dentro then
			return nil
		end
		table.move(dentro, 2, #dentro, #pontos + 1, pontos)
	end
	local r = rua(grupo.lado, pessoa.passagem)
	for k = #r, 1, -1 do
		if r[k][2] < pontos[#pontos][2] - 0.1 then
			table.insert(pontos, r[k])
		end
	end
	return pontos
end

-- Centro da cadeira `lugar` (0 a 3) de uma mesa.
function Salao.cadeira(mesa: Planta.Objeto, lugar: number): (number, number)
	local a = math.rad(mesa.giro + 90 * lugar)
	return mesa.x + math.sin(a) * 3.4, mesa.z + math.cos(a) * 3.4
end

-- Como chegar a cada cadeira: de onde se anda até ela, e as quinas da mesa por onde passar antes
-- (a cadeira pode estar encostada na parede; o canto da mesa é chão livre). Só vale lugar a que se
-- chega da entrada. Se uma cadeira não tem jeito, a mesa não serve: nil.
function Salao:_acessos(mesa: Planta.Objeto)
	local function metasDe(x: number, z: number)
		local metas = Caminho.pertoDoPonto(self.planta, self.preso, x, z, 2.9)
		for c in table.clone(metas) do
			if not self.arvore.ordem[c] then
				metas[c] = nil
			end
		end
		return if next(metas) then metas else nil
	end
	local quinas, dasQuinas = {}, {}
	for q = 0, 3 do -- a quina q fica entre as cadeiras q e q + 1
		local a = math.rad(mesa.giro + 90 * q + 45)
		quinas[q] = { mesa.x + math.sin(a) * 4.6, mesa.z + math.cos(a) * 4.6 }
		dasQuinas[q] = metasDe(quinas[q][1], quinas[q][2])
	end
	local lista = {}
	for lugar = 0, 3 do
		local cadeira = { Salao.cadeira(mesa, lugar) }
		local metas = metasDe(cadeira[1], cadeira[2])
		local achou = if metas then { metas = metas, quinas = {} } else nil
		for _, voltas in { { 0 }, { 3 }, { 0, 1 }, { 3, 2 } } do
			if achou then
				break
			end
			local por = {}
			for _, q in voltas do
				table.insert(por, quinas[(lugar + q) % 4]) -- da cadeira para fora
			end
			metas = dasQuinas[(lugar + voltas[#voltas]) % 4]
			achou = if metas then { metas = metas, quinas = por } else nil
		end
		if not achou then
			return nil
		end
		achou.cadeira, achou.preso = cadeira, self.preso
		lista[lugar] = achou
	end
	return lista
end

-- Da entrada até a cadeira. Guardado: enquanto a planta não muda, o caminho é o mesmo.
function Salao:_rotaDaEntrada(acesso)
	if not acesso.rota then
		acesso.rota = self:_ateACadeira(Caminho.entrar(self.preso, self.arvore, acesso.metas), acesso)
	end
	return acesso.rota
end

function Salao:_ateACadeira(rota, acesso)
	if rota then
		for q = #acesso.quinas, 1, -1 do
			table.insert(rota, acesso.quinas[q])
		end
		table.insert(rota, acesso.cadeira)
	end
	return rota
end

------------------------------------------------------------------ grupos

function Salao:_mesaLivre(): string?
	for _, uid in self.mesas do
		if not self.ocupada[uid] and not self.suja[uid] then
			return uid
		end
	end
	return nil
end

function Salao:_vagaLivre(): number?
	for k = 1, GRUPOS_NA_FILA do
		if not self.vaga[k] then
			return k
		end
	end
	return nil
end

function Salao:_chegar(agora: number)
	local n = math.floor(self.mundo.sorteio() * 4 - 1e-6) + 1
	n = math.clamp(n, 1, 4)
	local mesa, vaga = self:_mesaLivre(), self:_vagaLivre()
	-- quem já está na fila tem a vez
	for _, g in self.grupos do
		if g.vaga then
			mesa = nil
		end
	end
	if not mesa and not vaga then
		self.semLugar += n
		return
	end
	local grupo = { pessoas = {}, lado = if self.mundo.sorteio() < 0.5 then -1 else 1, estado = "vindo" }
	local usados = {} -- ninguém aparece duas vezes no mesmo restaurante, se der
	for _, p in self.pessoas do
		usados[p.v] = true
	end
	for k = 1, n do
		local pessoa = { uid = `c{self.proximo}`, v = self.mundo.boneco(usados), vel = VEL_CLIENTE, passagem = PASSAGENS[k] }
		self.proximo += 1
		-- atrás um do outro na calçada
		local p = rua(grupo.lado, pessoa.passagem)[1]
		pessoa.cena = { v = pessoa.v, p = { { p[1] + (k % 2 - 0.5) * 1.8, p[2] - k * 2 } }, t = agora, vel = pessoa.vel }
		self.pessoas[pessoa.uid] = pessoa
		grupo.pessoas[k] = pessoa
	end
	table.insert(self.grupos, grupo)
	if mesa then
		self:_sentar(grupo, mesa, agora)
	else
		self:_fila(grupo, vaga, agora)
	end
end

-- Espera na calçada, ao lado da entrada.
function Salao:_fila(grupo, vaga: number, agora: number)
	grupo.vaga, self.vaga[vaga] = vaga, true
	local lado = if vaga == 1 then 1 else -1
	local faltam = #grupo.pessoas
	for k, pessoa in grupo.pessoas do
		local x, z = self:_onde(pessoa, agora)
		local pontos = { { x, z } }
		for _, p in rua(grupo.lado, pessoa.passagem) do
			table.insert(pontos, p)
		end
		table.insert(pontos, { lado * (3 + 2.1 * k), FRENTE - 3 })
		self:_andar(pessoa, pontos, agora, { olhar = { 0, FRENTE + 20 } }, function(quando)
			faltam -= 1
			if faltam == 0 and grupo.estado == "vindo" then
				grupo.estado = "fila"
				self:_esperar(grupo, quando)
				self:_mudar(grupo.pessoas[1], { balao = "fila", espera = grupo.espera })
			end
		end)
	end
end

function Salao:_sentar(grupo, mesa: string, agora: number)
	local o = self.planta.objetos[mesa]
	local rotas = {}
	for k, pessoa in grupo.pessoas do
		if pessoa.sentado then
			continue
		end
		local acesso = if self.acessos[mesa] then self.acessos[mesa][LUGARES[k]] else nil
		local x, z = self:_onde(pessoa, agora)
		local rota = acesso and self:_entrar(x, z, grupo, pessoa.passagem, acesso)
		if not rota then
			self:_irEmbora(grupo, nil, agora)
			return
		end
		pessoa.acesso = acesso
		rotas[k] = rota
	end
	if grupo.vaga then
		self.vaga[grupo.vaga], grupo.vaga = nil, nil
	end
	grupo.estado, grupo.mesa, grupo.ondeMesa = "sentando", mesa, { o.x, o.z, o.giro }
	self.ocupada[mesa] = grupo
	for k, pessoa in grupo.pessoas do
		if not pessoa.sentado then
			self:_andar(pessoa, rotas[k], agora, { senta = true, olhar = { o.x, o.z }, espera = grupo.espera }, function(quando)
				pessoa.sentado, pessoa.volta = true, pessoa.acesso
				for _, outro in grupo.pessoas do
					if not outro.sentado then
						return
					end
				end
				grupo.estado = "pedindo"
				self:_esperar(grupo, quando)
				self:_mudar(grupo.pessoas[1], { balao = "pedido", n = #grupo.pessoas, espera = grupo.espera })
			end, function(quando)
				self:_sentar(grupo, mesa, quando)
			end)
		end
	end
end

-- A espera conta uma vez só, da fila até o hambúrguer.
function Salao:_esperar(grupo, agora: number)
	if not grupo.espera then
		local k = self:_fase()
		grupo.espera = { agora, Numeros.esperaTriste[k], Numeros.esperaFurioso[k] }
	end
	for _, p in grupo.pessoas do -- todos mostram o humor; o balão é só do primeiro
		self:_mudar(p, { espera = grupo.espera })
	end
end

function Salao.humor(espera: { number }, agora: number): string
	local passou = agora - espera[1]
	return if passou >= espera[3] then "furioso" elseif passou >= espera[2] then "triste" else "feliz"
end

-- XP de fama de um cliente servido com este humor: quanto maior a fama, mais XP.
function Salao:xp(humor: string): number
	local cheio = Numeros.famaXp[self:_fase()]
	return if humor == "feliz" then cheio elseif humor == "triste" then cheio * Numeros.famaTriste / 100 else 0
end

-- `humor`: "feliz", "triste", "furioso" ou nil
function Salao:_irEmbora(grupo, humor: string?, agora: number)
	if grupo.mesa then
		if self.ocupada[grupo.mesa] == grupo then
			self.ocupada[grupo.mesa] = nil
		end
		grupo.mesa = nil
	end
	if grupo.vaga then
		self.vaga[grupo.vaga], grupo.vaga = nil, nil
	end
	grupo.estado = "saindo"
	for k, pessoa in grupo.pessoas do
		if self.pessoas[pessoa.uid] then
			pessoa.sentado = false
			local rota = self:_sair(pessoa, grupo, agora)
			if rota then
				self:_andar(pessoa, rota, agora, { balao = if k == 1 then humor else nil, humor = pessoa.humor }, function()
					self:_tirar(pessoa)
				end, function(quando)
					local outra = self:_sair(pessoa, grupo, quando)
					if outra then
						self:_andar(pessoa, outra, quando, {}, pessoa.aoChegar, pessoa.refazer)
					else
						self:_tirar(pessoa)
					end
				end)
			else
				self:_tirar(pessoa) -- ficou preso entre paredes: some, para não atravessar
			end
		end
	end
end

function Salao:_cuidar(grupo, agora: number)
	local comeram, servidos = 0, 0
	for _, p in grupo.pessoas do
		servidos += if p.come then 1 else 0
		comeram += if p.come and agora >= p.come then 1 else 0
	end
	local todos = comeram == #grupo.pessoas
	if grupo.estado == "fila" then
		local mesa = self:_mesaLivre()
		if mesa then
			self:_sentar(grupo, mesa, agora)
			return
		end
	elseif grupo.estado ~= "pedindo" then
		return
	elseif todos then
		self:_pagar(grupo, servidos, agora)
		return
	end
	-- só vai embora sem comer quando não há mesmo como servir (tiraram a montagem, fecharam o caminho)
	local semJeito = self:dica() ~= nil or (grupo.mesa ~= nil and self.semCaminho[grupo.mesa] == true)
	grupo.semJeito = if semJeito then grupo.semJeito or agora else nil
	if grupo.semJeito and agora - grupo.semJeito > FECHADO and comeram == servidos then
		self.semServir += #grupo.pessoas - servidos
		self:_pagar(grupo, servidos, agora)
	end
end

-- Quem comeu paga, a mesa fica suja, e o grupo vai embora.
function Salao:_pagar(grupo, servidos: number, agora: number)
	local pior, xp = nil, 0
	for _, p in grupo.pessoas do
		if p.come then
			xp += self:xp(p.humor)
			pior = if pior == "furioso" or p.humor == "furioso" then "furioso" elseif pior == "triste" then pior else p.humor
		end
	end
	if servidos > 0 then
		local x, z, giro = grupo.ondeMesa[1], grupo.ondeMesa[2], grupo.ondeMesa[3]
		self.mundo.pagar(servidos * self:valor(), x, z, xp)
		if self:_mesaNoLugar(grupo.mesa, grupo.ondeMesa) then
			self.suja[grupo.mesa] = grupo.ondeMesa
			self.mundo.emitir("m" .. grupo.mesa, { sujo = servidos, p = { { x, z } }, t = agora, vel = 0, giro = giro })
		end
	end
	self.servidos += servidos
	self:_irEmbora(grupo, pior, agora)
end

-- Fama 0.1 a 0.9 = 1, 1.0 a 1.9 = 2, e assim até 5.
function Salao:_fase(): number
	return Progresso.fase(self.fama)
end

function Salao:valor(): number
	return Numeros.valorPedido[self:_fase()]
end

------------------------------------------------------------------ garçom

-- Chega (ou sobe de nível). Mais nível: mais rápido e mais hambúrgueres na bandeja.
function Salao:contratar(nivel: number, agora: number)
	self.nivel = nivel
	if self.garcom then
		self.garcom.vel = math.min(VEL_MAXIMA, VEL_GARCOM * Progresso.rapidez(nivel))
	else
		self:_porGarcom(agora)
	end
end

function Salao:_porGarcom(agora: number)
	-- começa ao lado do balcão; sem ele, na entrada
	local x, z
	local perto = if self.entrega then Caminho.pertoDoObjeto(self.planta, self.preso, self.entrega) else {}
	local px, pz = Caminho.porta(self.preso, 0)
	local rota = Caminho.entrar(self.preso, self.arvore, perto)
	if rota then
		x, z = rota[#rota][1], rota[#rota][2]
	elseif px then
		x, z = px, pz
	end
	local w = self.garcom or { uid = "g", v = "garcom", vel = math.min(VEL_MAXIMA, VEL_GARCOM * Progresso.rapidez(self.nivel)) }
	self.garcom = w
	w.cena = { v = "garcom", p = { { x or 0, z or FRENTE - 3 } }, t = agora, vel = w.vel }
	w.chega, w.ate, w.depois, w.casa = nil, nil, nil, self.entrega
	self:_largar()
	self.pessoas[w.uid] = w
	self:_emitir(w)
end

-- Vai até o objeto e, ao chegar, continua. Devolve false se não há caminho.
function Salao:_garcomVai(uid: string, leva: number, agora: number, depois): boolean
	local w, o = self.garcom, self.planta.objetos[uid]
	if not o then
		return false
	end
	local x, z = self:_onde(w, agora)
	local rota = Caminho.achar(self.planta, self.preso, x, z, Caminho.pertoDoObjeto(self.planta, self.preso, uid))
	if not rota then
		return false
	end
	self:_andar(w, rota, agora, { leva = leva, olhar = { o.x, o.z } }, depois, function(quando)
		-- o caminho fechou: larga a tarefa e escolhe de novo
		local px, pz = self:_onde(w, quando)
		w.cena = { v = w.v, p = { { px, pz } }, t = quando, vel = w.vel }
		w.chega, w.ate, w.depois = nil, nil, nil
		self:_largar()
		self:_emitir(w)
	end)
	return true
end

-- O que ele levava volta para o balcão.
function Salao:_largar()
	local w = self.garcom
	if (w.mao or 0) > 0 then
		self.mundo.devolver(w.mao)
	end
	w.mao = 0
end

function Salao:_garcomFaz(oque: string, tempo: number, agora: number, depois)
	self:_mudar(self.garcom, { faz = oque })
	self.garcom.ate, self.garcom.depois = agora + tempo / Progresso.rapidez(self.nivel), depois
end

-- Quem do grupo ainda espera o hambúrguer.
function Salao:_pedidos(grupo)
	local lista = {}
	for _, p in grupo.pessoas do
		if not p.come then
			table.insert(lista, p)
		end
	end
	return lista
end

-- Põe até `n` hambúrgueres na mesa do grupo. Devolve quantos foram aceitos.
function Salao:_entregar(grupo, n: number, agora: number): number
	if grupo.estado ~= "pedindo" then
		return 0
	end
	local pedidos = self:_pedidos(grupo)
	local servidos = math.min(n, #pedidos)
	for i = 1, servidos do
		local p = pedidos[i]
		p.come, p.humor = agora + COMER, Salao.humor(grupo.espera, agora)
		self:_mudar(p, { come = { agora, COMER }, humor = p.humor }, { "espera" })
	end
	if servidos == #pedidos then
		self:_mudar(grupo.pessoas[1], {}, { "balao", "espera", "n" })
	elseif servidos > 0 then
		-- o balão é do primeiro, que já come: continua mostrando a espera dos outros
		self:_mudar(grupo.pessoas[1], { n = #pedidos - servidos, espera = grupo.espera })
	end
	return servidos
end

-- O próximo grupo que espera o hambúrguer e tem caminho até a mesa.
function Salao:_esperando()
	for _, grupo in self.grupos do
		if grupo.estado == "pedindo" and not self.semCaminho[grupo.mesa] and #self:_pedidos(grupo) > 0 then
			return grupo
		end
	end
	return nil
end

-- Leva o que está na bandeja até a mesa; se sobrar, segue para a próxima que espera.
function Salao:_levar(grupo, agora: number): boolean
	local w = self.garcom
	return self:_garcomVai(grupo.mesa, w.mao, agora, function(t1)
		self:_garcomFaz("serve", SERVIR, t1, function(t2)
			w.mao -= self:_entregar(grupo, w.mao, t2)
			local outro = if w.mao > 0 then self:_esperando() else nil
			if not outro or not self:_levar(outro, t2) then
				self:_largar()
				self:_mudar(w, {}, { "leva", "faz" })
			end
		end)
	end)
end

-- Pega no balcão o bastante para todos os que esperam, até onde cabe, começando por este grupo.
function Salao:_servir(grupo, agora: number): boolean
	local w = self.garcom
	return self:_garcomVai(self.entrega, 0, agora, function(t1)
		self:_garcomFaz("pega", PEGAR, t1, function(t2)
			local faltam = 0
			for _, g in self.grupos do
				faltam += if g.estado == "pedindo" and not self.semCaminho[g.mesa] then #self:_pedidos(g) else 0
			end
			local primeiro = if grupo.estado == "pedindo" and #self:_pedidos(grupo) > 0 then grupo else self:_esperando()
			if not primeiro then
				return
			end
			w.mao = self.mundo.pegar(math.min(faltam, Progresso.carga(self.nivel)))
			if w.mao == 0 then
				return -- alguém pegou antes
			end
			if not self:_levar(primeiro, t2) then
				self:_largar()
			end
		end)
	end)
end

------------------------------------------------------------------ o jogador também serve e limpa

function Salao:servir(mesa: string, n: number, agora: number): number
	local grupo = self.ocupada[mesa]
	return if grupo then self:_entregar(grupo, n, agora) else 0
end

function Salao:limparMesa(mesa: string)
	if self.suja[mesa] then
		self.suja[mesa] = nil
		self.mundo.emitir("m" .. mesa, nil)
	end
end

-- [mesa] = quantos esperam o hambúrguer, ou -1 se está suja.
function Salao:mesasAgora(): { [string]: number }
	local lista = {}
	for uid in self.suja do
		lista[uid] = -1
	end
	for _, grupo in self.grupos do
		if grupo.estado == "pedindo" then
			local n = #self:_pedidos(grupo)
			if n > 0 then
				lista[grupo.mesa] = n
			end
		end
	end
	return lista
end

-- Quem já come e ainda não pagou: dinheiro e fama que entram no salvamento se o dono sair agora.
function Salao:aReceber(): (number, number)
	local n, xp = 0, 0
	for _, grupo in self.grupos do
		if grupo.estado ~= "saindo" then
			for _, p in grupo.pessoas do
				if p.come then
					n += 1
					xp += self:xp(p.humor)
				end
			end
		end
	end
	return n * self:valor(), xp
end

function Salao:_garcomAge(agora: number)
	local w = self.garcom
	if w.chega or (w.descansa and agora < w.descansa) then
		return
	end
	if w.ate then
		if agora < w.ate then
			return
		end
		local depois = w.depois
		w.ate, w.depois = nil, nil
		if w.cena.faz then
			self:_mudar(w, {}, { "faz" })
		end
		depois(agora)
		if w.chega or w.ate then
			return
		end
	end
	if self.entrega and self.mundo.lanches() > 0 then
		local grupo = self:_esperando()
		if grupo and self:_servir(grupo, agora) then
			w.casa = nil
			return
		end
	end
	for _, mesa in self.mesas do
		if self.suja[mesa] then
			if self:_garcomVai(mesa, 0, agora, function(t1)
				if self.suja[mesa] then
					self:_garcomFaz("limpa", LIMPAR, t1, function()
						self:limparMesa(mesa)
					end)
				end
			end) then
				w.casa = nil
				return
			end
		end
	end
	if self.entrega and w.casa ~= self.entrega then
		if self:_garcomVai(self.entrega, 0, agora, function() end) then
			w.casa = self.entrega
			return
		end
		self:_porGarcom(agora) -- ficou preso entre paredes: volta para o lugar dele
	end
	w.descansa = agora + 0.5
end

------------------------------------------------------------------ o tempo e as mudanças da planta

function Salao:passo(agora: number)
	local chegaram = {}
	for _, pessoa in self.pessoas do
		if pessoa.chega and agora >= pessoa.chega then
			table.insert(chegaram, pessoa)
		end
	end
	for _, pessoa in chegaram do
		if pessoa.chega and agora >= pessoa.chega then
			pessoa.chega = nil
			pessoa.aoChegar(agora)
		end
	end
	for k = #self.grupos, 1, -1 do
		local vivo = false
		for _, p in self.grupos[k].pessoas do
			vivo = vivo or self.pessoas[p.uid] ~= nil
		end
		if not vivo then
			table.remove(self.grupos, k)
		end
	end
	for _, grupo in table.clone(self.grupos) do
		self:_cuidar(grupo, agora)
	end
	if self.garcom then
		self:_garcomAge(agora)
	end
	if agora >= self.chegada then
		-- clientes por minuto conforme a fama; cada grupo tem 2,5 em média
		local porMinuto = Numeros.chegamComeco + (Numeros.chegamMaximo - Numeros.chegamComeco) * (self.fama - Numeros.famaInicial) / (5 - Numeros.famaInicial)
		self.chegada = agora + 60 * Numeros.pessoasPorMesa / porMinuto * (0.7 + 0.6 * self.mundo.sorteio())
		if self.montagem and #self.mesas > 0 then
			self:_chegar(agora)
		end
	end
end

-- O dono mexeu na planta.
function Salao:mudou(presos: { string }, agora: number)
	local antes = self.preso
	self:_medir(presos)
	for uid, onde in table.clone(self.suja) do
		if not self:_mesaNoLugar(uid, onde) then
			self.suja[uid] = nil
			self.mundo.emitir("m" .. uid, nil)
		end
	end
	for _, grupo in table.clone(self.grupos) do
		if grupo.mesa and not self:_mesaNoLugar(grupo.mesa, grupo.ondeMesa) then
			-- tiraram a mesa: levantam, sem reclamar, e quem já foi servido paga
			local servidos = 0
			for _, p in grupo.pessoas do
				servidos += if p.come then 1 else 0
			end
			self:_pagar(grupo, servidos, agora)
		end
	end
	for _, pessoa in table.clone(self.pessoas) do
		if pessoa.chega and pessoa.refazer and self.pessoas[pessoa.uid] then
			if Caminho.tapou(antes, self.preso, pessoa.cena.p, (agora - pessoa.cena.t) * pessoa.cena.vel) then
				pessoa.refazer(agora)
			end
		end
	end
	-- o garçom estava indo para um móvel que saiu do lugar, ou ficou debaixo de um novo
	local w = self.garcom
	if not w then
		return
	end
	local x, z = self:_onde(w, agora)
	local c = Caminho.celula(x, z)
	if (w.chega and w.cena.olhar and not self:_temObjetoEm(w.cena.olhar)) then
		w.refazer(agora)
	end
	if not w.chega and c and self.preso[c] then
		w.casa = nil
	end
	if w.casa and w.casa ~= self.entrega then
		w.casa = nil
	end
end

function Salao:_mesaNoLugar(uid: string, onde: { number }): boolean
	local o = self.planta.objetos[uid]
	return o ~= nil and o.x == onde[1] and o.z == onde[2] and o.giro == onde[3]
end

function Salao:_temObjetoEm(ponto: { number }): boolean
	for _, o in self.planta.objetos do
		if o.x == ponto[1] and o.z == ponto[2] then
			return true
		end
	end
	return false
end

function Salao:limpar()
	for uid in self.pessoas do
		self.mundo.emitir(uid, nil)
	end
	for uid in self.suja do
		self.mundo.emitir("m" .. uid, nil)
	end
end

return Salao
