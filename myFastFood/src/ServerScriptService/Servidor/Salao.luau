-- O salão de um restaurante: cada grupo chega pela estrada, os amigos já vão sentar e um só entra na fila do
-- caixa. Ali o caixa (se foi contratado) ou o jogador entrega o pedido e recebe; a pessoa leva a bandeja para a
-- mesa, todos comem e vão embora. Ninguém desiste por demora: a espera muda o humor (feliz, triste, furioso), e
-- o humor muda quanta fama o cliente dá. O pagamento é sempre inteiro. Aqui só se decide. Quem desenha é cada
-- aparelho (Cliente/Gente), a partir das "cenas": por onde a pessoa anda, desde quando, e o que faz ao chegar.
-- Não usa nada do Roblox, para dar para testar sem abrir o Studio (ferramentas/testar-salao.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))

local VEL_CLIENTE = 10 -- studs por segundo (o jogador anda a 16)
local FECHADO = 20 -- segundos até quem está esperando ir embora de um restaurante que não tem como servir
local COMER = 18
local DISTANCIA = 2.6 -- entre uma pessoa e outra na fila do caixa
local GRUPOS_NA_FILA = 2 -- na calçada, esperando mesa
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
	faz: string?, -- "serve"
	balao: string?, -- "pedido", "fila", ou o humor de quem acabou de ser servido: "feliz", "triste", "furioso"
	n: number?, -- quantos hambúrgueres o balão mostra
	come: { number }?, -- desde quando e por quanto tempo
	espera: { number }?, -- desde quando espera, e com quantos segundos fica triste e furioso
	humor: string?, -- com que humor foi servido
}

-- `mundo`: emitir(uid, cena ou nil), pagar(valor, x, z, xp de fama), sorteio() de 0 a 1, boneco(usados),
-- e os hambúrgueres do balcão: lanches() quantos há, pegar(n) devolve quantos deu, devolver(n).
-- `nivel` = o do caixa, ou nil se ninguém foi contratado
function Salao.novo(planta: Planta.Dados, presos: { string }, fama: number, agora: number, mundo: any, nivel: number?)
	local self = setmetatable({
		planta = planta,
		fama = fama,
		mundo = mundo,
		grupos = {},
		pessoas = {}, -- [uid]
		ocupada = {}, -- [mesa] = grupo
		vaga = {}, -- lugares da calçada
		fila = {}, -- grupos na fila do caixa, por ordem
		proximo = 1,
		chegada = agora + 3,
		servidos = 0,
		felizes = 0,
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
	local caixa
	for uid, o in self.planta.objetos do
		if not self.semCaminho[uid] then
			local serve = Catalogo.serve(o.id) -- a mesa e o balcão de luxo servem do mesmo jeito
			if serve == "table" then
				local acesso = self:_acessos(o)
				if acesso then
					self.acessos[uid] = acesso
					table.insert(self.mesas, uid)
				end
			elseif o.id == "assembly" then
				self.montagem = uid
			elseif serve == "counter" then
				table.insert(self.balcoes, uid)
			elseif o.id == "checkout" then
				caixa = uid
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
	-- a fila: do caixa até a rua, pelo mesmo caminho de quem entra. Assim ela cabe em qualquer restaurante
	local linha = if caixa then self:_linhaDaFila(self.planta.objetos[caixa]) else nil
	self.caixa = if linha then caixa else nil
	local igual = self.linha ~= nil and linha ~= nil and #self.linha == #linha
	for k, ponto in if igual then linha else {} do
		igual = igual and ponto[1] == self.linha[k][1] and ponto[2] == self.linha[k][2]
	end
	if not igual then
		self.linha = linha
	end
end

-- Quantas mesas esta planta serve de verdade: com caminho até as cadeiras e até o caixa. Para experimentar uma mudança.
function Salao.serve(planta: Planta.Dados, presos: { string }): number
	local s: any = setmetatable({ planta = planta }, Salao)
	s:_medir(presos)
	return if s.caixa then #s.mesas else 0
end

-- Um ponto em volta do objeto, em medidas dele: z negativo é a frente.
local function emVolta(o: Planta.Objeto, z: number): (number, number)
	local a = math.rad(o.giro)
	return o.x + z * math.sin(a), o.z + z * math.cos(a)
end

-- Pontos da fila, do caixa para fora; nil se os clientes não chegam na frente dele.
function Salao:_linhaDaFila(o: Planta.Objeto)
	local x, z = emVolta(o, -3.5)
	local metas = {}
	for c in Caminho.pertoDoPonto(self.planta, self.preso, x, z, 1.3) do
		if self.arvore.ordem[c] then
			metas[c] = true
		end
	end
	local rota = Caminho.entrar(self.preso, self.arvore, metas)
	if not rota then
		return nil
	end
	local linha = Caminho.virar(rota)
	table.insert(linha, { PASSAGENS[1], FRENTE - 3 })
	table.insert(linha, { PASSAGENS[1], FRENTE - 29 })
	return linha
end

-- O que o dono precisa resolver para o salão funcionar: código do texto, ou nil.
function Salao:dica(): string?
	if not self.montagem then
		return "salon.no_station"
	elseif not self.caixa then
		return "salon.no_checkout"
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
	return mesa.x + math.sin(a) * 2.9, mesa.z + math.cos(a) * 2.9
end

-- Como chegar a cada cadeira: de onde se anda até ela, e as quinas da mesa por onde passar antes
-- (a cadeira pode estar encostada na parede; o canto da mesa é chão livre). Só vale lugar a que se
-- chega da entrada. Se uma cadeira não tem jeito, a mesa não serve: nil.
function Salao:_acessos(mesa: Planta.Objeto)
	local function metasDe(x: number, z: number)
		local metas = Caminho.pertoDoPonto(self.planta, self.preso, x, z, 3.6)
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
		if not self.ocupada[uid] then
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

-- `quem` = bonecos certos (o crítico), em vez de um grupo sorteado. Devolve o grupo, ou nil se não coube.
function Salao:chegar(agora: number, quem: { string }?)
	local n = if quem then #quem else math.clamp(math.floor(self.mundo.sorteio() * 4 - 1e-6) + 1, 1, 4)
	local mesa, vaga = self:_mesaLivre(), self:_vagaLivre()
	-- quem já está na fila tem a vez
	for _, g in self.grupos do
		if g.vaga then
			mesa = nil
		end
	end
	if not mesa and not vaga then
		self.semLugar += if quem then 0 else n
		return nil
	end
	local grupo = { pessoas = {}, bandeja = 0, lado = if self.mundo.sorteio() < 0.5 then -1 else 1, estado = "vindo" }
	local usados = {} -- ninguém aparece duas vezes no mesmo restaurante, se der
	for _, p in self.pessoas do
		usados[p.v] = true
	end
	for k = 1, n do
		local pessoa = { uid = `c{self.proximo}`, v = if quem then quem[k] else self.mundo.boneco(usados), vel = VEL_CLIENTE, passagem = PASSAGENS[k] }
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
		self:_calcada(grupo, vaga, agora)
	end
	return grupo
end

-- Sem mesa livre: espera na calçada, ao lado da entrada.
function Salao:_calcada(grupo, vaga: number, agora: number)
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
				grupo.estado = "calcada"
				self:_esperar(grupo, quando)
				self:_mudar(grupo.pessoas[1], { balao = "fila", espera = grupo.espera })
			end
		end)
	end
end

-- Um lugar da mesa para esta pessoa. Devolve false se não há caminho.
function Salao:_sentarUm(grupo, k: number, agora: number): boolean
	local pessoa, o = grupo.pessoas[k], self.planta.objetos[grupo.mesa]
	local acesso = if self.acessos[grupo.mesa] then self.acessos[grupo.mesa][LUGARES[k]] else nil
	local x, z = self:_onde(pessoa, agora)
	local rota = acesso and self:_entrar(x, z, grupo, pessoa.passagem, acesso)
	if not rota then
		return false
	end
	local leva = if k == 1 and grupo.estado == "levando" then #grupo.pessoas else nil
	self:_andar(pessoa, rota, agora, {
		senta = true, olhar = { o.x, o.z }, leva = leva, balao = if leva then pessoa.humor else nil,
		humor = pessoa.humor, espera = if pessoa.humor then nil else grupo.espera,
	}, function(quando)
		pessoa.sentado, pessoa.volta = true, acesso
		self:_comer(grupo, quando)
	end, function(quando)
		if not self:_sentarUm(grupo, k, quando) then
			self:_irEmbora(grupo, quando)
		end
	end)
	return true
end

-- Os amigos já vão sentar; o primeiro vai para o caixa.
function Salao:_sentar(grupo, mesa: string, agora: number)
	local o = self.planta.objetos[mesa]
	if grupo.vaga then
		self.vaga[grupo.vaga], grupo.vaga = nil, nil
	end
	grupo.estado, grupo.mesa, grupo.ondeMesa = "pedindo", mesa, { o.x, o.z, o.giro }
	self.ocupada[mesa] = grupo
	for k = 2, #grupo.pessoas do
		grupo.pessoas[k].sentado, grupo.pessoas[k].volta = false, nil
		if not self:_sentarUm(grupo, k, agora) then
			self:_irEmbora(grupo, agora)
			return
		end
	end
	if not table.find(self.fila, grupo) then
		table.insert(self.fila, grupo)
		self:_irParaVaga(#self.fila, agora)
	end
end

-- Com a comida na mesa e todos sentados, comem.
function Salao:_comer(grupo, agora: number)
	if grupo.estado ~= "levando" then
		return
	end
	for _, p in grupo.pessoas do
		if not p.sentado then
			return
		end
	end
	grupo.estado, grupo.come = "comendo", agora + COMER
	for _, p in grupo.pessoas do
		self:_mudar(p, { come = { agora, COMER } }, { "leva", "balao" })
	end
end

------------------------------------------------------------------ a fila do caixa

-- O pedaço da linha entre duas distâncias do caixa, no sentido em que se anda.
local function trecho(linha, de: number, ate: number)
	local x1, z1 = Caminho.em(linha, de)
	local x2, z2 = Caminho.em(linha, ate)
	local meio, d = {}, 0
	for k, ponto in linha do
		if k > 1 then
			d += Caminho.comprimento({ linha[k - 1], ponto })
		end
		if d > math.min(de, ate) + 0.01 and d < math.max(de, ate) - 0.01 then
			table.insert(meio, if de < ate then #meio + 1 else 1, ponto)
		end
	end
	table.insert(meio, 1, { x1, z1 })
	table.insert(meio, { x2, z2 })
	return meio
end

-- O primeiro do grupo anda até a vaga `k` da fila (1 = na frente do caixa).
function Salao:_irParaVaga(k: number, agora: number)
	local grupo, linha = self.fila[k], self.linha
	local pessoa = grupo.pessoas[1]
	grupo.noCaixa = false
	local x, z = self:_onde(pessoa, agora)
	if not linha then -- tiraram o caixa: espera onde está
		grupo.linha = nil
		self:_andar(pessoa, { { x, z } }, agora, { balao = if grupo.espera then "fila" else nil, espera = grupo.espera }, function() end)
		return
	end
	local total = Caminho.comprimento(linha)
	local alvo = math.min((k - 1) * DISTANCIA, total)
	local pontos, naLinha
	local segue = false -- anda pela linha, sempre em direção ao caixa
	if grupo.linha == linha then
		-- já anda por ela: a distância até o caixa é a da vaga antiga mais o que ainda falta andar
		local falta = Caminho.comprimento(pessoa.cena.p) - (agora - pessoa.cena.t) * pessoa.cena.vel
		naLinha = grupo.alvo + math.max(0, falta)
	end
	if naLinha and naLinha <= total then
		pontos, segue = trecho(linha, naLinha, alvo), naLinha >= alvo
	elseif z < FRENTE then
		pontos = { { x, z } }
		for i, p in rua(grupo.lado, pessoa.passagem) do
			if i <= 2 and p[2] > z + 0.1 then
				table.insert(pontos, p)
			end
		end
		local entra = total - math.max(0, z - (FRENTE - 29))
		local resto = trecho(linha, entra, alvo)
		segue = entra >= alvo
		table.move(resto, 1, #resto, #pontos + 1, pontos)
	else
		-- mudaram a planta: do lugar em que está até a vaga; se ela fica na rua, até a entrada
		local fora = total - 26 - Caminho.comprimento({ linha[#linha - 2], linha[#linha - 1] })
		local px, pz = Caminho.em(linha, math.min(alvo, fora))
		pontos = Caminho.achar(self.planta, self.preso, x, z, { [Caminho.celula(px, pz) :: number] = true })
		if not pontos then
			table.remove(self.fila, k)
			self:_irEmbora(grupo, agora)
			self:_andarFila(k, agora)
			return
		end
		local resto = trecho(linha, math.min(alvo, fora), alvo)
		table.move(resto, 1, #resto, #pontos + 1, pontos)
	end
	grupo.linha, grupo.alvo = if segue then linha else nil, alvo
	local o = self.planta.objetos[self.caixa]
	local olhar = { o.x, o.z }
	if k > 1 then
		olhar = { Caminho.em(linha, alvo - DISTANCIA) }
	end
	self:_andar(pessoa, pontos, agora, { olhar = olhar, balao = if grupo.espera then "fila" else nil, espera = grupo.espera }, function(quando)
		self:_esperar(grupo, quando)
		grupo.linha = linha
		grupo.noCaixa = self.fila[1] == grupo
		self:_mudar(pessoa, if grupo.noCaixa then { balao = "pedido", n = self:_falta(grupo) } else { balao = "fila" })
	end, function(quando)
		local vaga = table.find(self.fila, grupo)
		if vaga then
			self:_irParaVaga(vaga, quando)
		end
	end)
end

-- Todos da vaga `de` para trás andam um lugar.
function Salao:_andarFila(de: number, agora: number)
	for _, grupo in { table.unpack(self.fila, de) } do
		local k = table.find(self.fila, grupo)
		if k then
			self:_irParaVaga(k, agora)
		end
	end
end

function Salao:_falta(grupo): number
	return if grupo.estado == "pedindo" then #grupo.pessoas - grupo.bandeja else 0
end

-- Quem está na frente do caixa e ainda espera.
function Salao:_vez()
	local grupo = self.fila[1]
	return if grupo and grupo.noCaixa then grupo else nil
end

-- Entrega ao primeiro da fila o que houver de pronto. Completou o pedido: paga e vai para a mesa.
-- Devolve quantos hambúrgueres saíram.
function Salao:entregar(agora: number): number
	local grupo = self:_vez()
	if not grupo then
		return 0
	end
	local n = self.mundo.pegar(math.min(self:_falta(grupo), self.mundo.lanches()))
	grupo.bandeja += n
	if self:_falta(grupo) > 0 then
		if n > 0 then
			self:_mudar(grupo.pessoas[1], { n = self:_falta(grupo) })
		end
		return n
	end
	local humor, quantos = Salao.humor(grupo.espera, agora), #grupo.pessoas
	for _, p in grupo.pessoas do
		p.humor = humor
		self:_mudar(p, { humor = humor }, { "espera", "balao", "n" })
	end
	local o = self.planta.objetos[self.caixa]
	self.servidos += quantos
	self.felizes += if humor == "feliz" then quantos else 0
	self.mundo.pagar(quantos * self:valor(), o.x, o.z, quantos * self:xp(humor))
	table.remove(self.fila, 1)
	grupo.estado, grupo.bandeja, grupo.noCaixa = "levando", 0, false
	if not self:_sentarUm(grupo, 1, agora) then
		self:_irEmbora(grupo, agora)
	end
	self:_andarFila(1, agora)
	return n
end

-- A espera conta uma vez só, da fila até o hambúrguer.
function Salao:_esperar(grupo, agora: number)
	if not grupo.espera then
		local k, calma = self:_fase(), self.paciencia or 1
		grupo.espera = { agora, Numeros.esperaTriste[k] * calma, Numeros.esperaFurioso[k] * calma }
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

function Salao:_irEmbora(grupo, agora: number)
	local naFila = table.find(self.fila, grupo)
	if naFila then
		table.remove(self.fila, naFila)
	end
	if grupo.bandeja > 0 then -- pedido pela metade: volta para o balcão
		self.mundo.devolver(grupo.bandeja)
		grupo.bandeja = 0
	end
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
	for _, pessoa in grupo.pessoas do
		if self.pessoas[pessoa.uid] then
			pessoa.sentado = false
			local rota = self:_sair(pessoa, grupo, agora)
			if rota then
				self:_andar(pessoa, rota, agora, { humor = pessoa.humor }, function()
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
	if naFila then
		self:_andarFila(naFila, agora)
	end
end

function Salao:_cuidar(grupo, agora: number)
	if grupo.estado == "comendo" then
		if agora >= grupo.come then
			self:_irEmbora(grupo, agora)
		end
		return
	elseif grupo.estado == "calcada" then
		local mesa = self:_mesaLivre()
		if mesa and self.caixa then
			self:_sentar(grupo, mesa, agora)
			return
		end
	elseif grupo.estado ~= "pedindo" then
		return
	end
	-- só vai embora sem comer quando não há mesmo como servir (tiraram a montagem, fecharam o caminho)
	local semJeito = self:dica() ~= nil or (grupo.mesa ~= nil and self.semCaminho[grupo.mesa] == true)
	grupo.semJeito = if semJeito then grupo.semJeito or agora else nil
	if grupo.semJeito and agora - grupo.semJeito > FECHADO then
		self.semServir += #grupo.pessoas
		self:_irEmbora(grupo, agora)
	end
end

-- Fama 0.1 a 0.9 = 1, 1.0 a 1.9 = 2, e assim até 5.
function Salao:_fase(): number
	return Progresso.fase(self.fama)
end

function Salao:valor(): number
	return Numeros.valorPedido[self:_fase()]
end

------------------------------------------------------------------ quem trabalha no caixa

-- Chega (ou sobe de nível). Mais nível: atende mais rápido.
function Salao:contratar(nivel: number, agora: number)
	self.nivel = nivel
	if not self.atendente then
		self:_porAtendente(agora)
	end
end

-- Fica parado atrás do caixa, de frente para o cliente. Sem caixa, espera na entrada.
function Salao:_porAtendente(agora: number)
	local o = self.planta.objetos[self.caixa or ""]
	local x, z, olhar = 0, FRENTE - 3, nil
	if o then
		olhar = { o.x, o.z }
		x, z = emVolta(o, 3.5)
		local lugar = Caminho.posto(self.planta, self.preso, self.caixa, 1)
		if lugar then
			x, z = lugar[1], lugar[2]
		end
	end
	local w = self.atendente
	if w and w.cena.p[1][1] == x and w.cena.p[1][2] == z then
		return
	end
	w = w or { uid = "g", v = "garcom", vel = VEL_CLIENTE }
	self.atendente = w
	w.cena = { v = w.v, p = { { x, z } }, t = agora, vel = w.vel, olhar = olhar }
	self.entrega = nil
	self:_emitir(w)
end

-- Segundos para entregar `n` hambúrgueres: o caixa e o robô (ModuloRobos; `robo` = ritmo dele) dividem o trabalho.
function Salao:_demora(n: number): number
	local ritmo = 0
	if self.nivel then
		ritmo += 1 / Progresso.atender(self.nivel, n)
	end
	if self.robo then
		ritmo += self.robo / Progresso.atender(#Numeros.funcCarrega, n)
	end
	return 1 / ritmo
end

function Salao:_atender(agora: number)
	local w, grupo = self.atendente, self:_vez()
	if self.entrega then -- a hora em que a de agora fica pronta
		if agora < self.entrega then
			return
		end
		self.entrega = nil
		if w then
			self:_mudar(w, {}, { "faz" })
		end
		self:entregar(agora)
	elseif grupo and self.caixa and self.mundo.lanches() > 0 and (w or self.robo) then
		self.entrega = agora + self:_demora(math.min(self:_falta(grupo), self.mundo.lanches()))
		if w then
			self:_mudar(w, { faz = "serve" })
		end
	end
end

-- `pede` = quantos hambúrgueres faltam a quem está na frente do caixa; `total` = a todos da fila.
function Salao:pedidosAgora(): { [string]: number }
	local vez, total = self:_vez(), 0
	for _, grupo in self.fila do
		total += self:_falta(grupo)
	end
	return { pede = if vez then self:_falta(vez) else 0, total = total }
end

-- Hambúrgueres já entregues de pedidos que ainda não se completaram: no salvamento, voltam para o balcão.
function Salao:nasBandejas(): number
	local n = 0
	for _, grupo in self.fila do
		n += grupo.bandeja
	end
	return n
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
	self:_atender(agora)
	if agora >= self.chegada then
		-- clientes por minuto conforme a fama; cada grupo tem 2,5 em média
		local porMinuto = Numeros.chegamComeco + (Numeros.chegamMaximo - Numeros.chegamComeco) * (self.fama - Numeros.famaInicial) / (5 - Numeros.famaInicial)
		porMinuto *= self.movimento or 1 -- na Hora do Movimento vem mais gente, com mais paciência (ModuloEventos)
		self.chegada = agora + 60 * Numeros.pessoasPorMesa / porMinuto * (0.7 + 0.6 * self.mundo.sorteio())
		if self.montagem and self.caixa and #self.mesas > 0 then
			self:chegar(agora)
		end
	end
end

-- O dono mexeu na planta.
function Salao:mudou(presos: { string }, agora: number)
	local antes, linha = self.preso, self.linha
	self:_medir(presos)
	for _, grupo in table.clone(self.grupos) do
		if grupo.mesa and grupo.estado ~= "saindo" and not self:_mesaNoLugar(grupo.mesa, grupo.ondeMesa) then
			-- tiraram a mesa: quem ainda espera a comida vai para outra livre; sem outra, vão embora
			if self.ocupada[grupo.mesa] == grupo then
				self.ocupada[grupo.mesa] = nil
			end
			grupo.mesa = nil
			local outra = if grupo.estado == "pedindo" then self:_mesaLivre() else nil
			if outra then
				self:_sentar(grupo, outra, agora)
			else
				self:_irEmbora(grupo, agora)
			end
		end
	end
	if self.linha ~= linha then
		self:_andarFila(1, agora)
	end
	for _, pessoa in table.clone(self.pessoas) do
		if pessoa.chega and pessoa.refazer and self.pessoas[pessoa.uid] then
			if Caminho.tapou(antes, self.preso, pessoa.cena.p, (agora - pessoa.cena.t) * pessoa.cena.vel) then
				pessoa.refazer(agora)
			end
		end
	end
	if self.atendente then
		self:_porAtendente(agora)
	end
end

function Salao:_mesaNoLugar(uid: string, onde: { number }): boolean
	local o = self.planta.objetos[uid]
	return o ~= nil and o.x == onde[1] and o.z == onde[2] and o.giro == onde[3]
end

function Salao:limpar()
	for uid in self.pessoas do
		self.mundo.emitir(uid, nil)
	end
	if self.atendente then
		self.mundo.emitir(self.atendente.uid, nil)
	end
end

return Salao
