-- A produção de um restaurante: campos, moinho, forno, gado, moedor, fritadeira e balcão.
-- Aqui só se decide e se conta. Cada aparelho desenha (Cliente/Producao) a partir da tabela `e`,
-- descrita em Compartilhado/Tarefas. As horas são absolutas: ninguém precisa mandar "falta tanto".
-- Não usa nada do Roblox, para dar para testar sem abrir o Studio (ferramentas/testar-cozinha.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))

local MOER_TRIGO = 4 -- segundos; tudo o que estiver no moinho de uma vez
local FRIGORIFICO = 8 -- segundos por boi
local VEL_BOI = 7
local FUNDO = Mapa.LOTE / 2
local PORTAO = -11 -- x do portão por onde o boi entra no frigorífico
-- o que já vem pronto na primeira vez, para servir logo e aprender um passo por vez
local COMECO = { pao = 6, fritas = 4, moida = 4, lanches = 1, milho = 4, bois = { 0, 1 } }

local Cozinha = {}
Cozinha.__index = Cozinha

-- `mundo`: emitir(chave, valor ou nil), dinheiro(), e as tabelas niveis (melhorias) e equipe (funcionários).
-- `salvo` = o que Cozinha:guardar devolveu da outra vez; sem ele, começa com um pouco de tudo.
function Cozinha.nova(planta: Planta.Dados, preso: { boolean }, balcoes: { string }, agora: number, mundo: any, salvo: any?)
	local self = setmetatable({
		mundo = mundo,
		e = {
			k = {
				trigo = 0, moe = 0, farinha = 0, massa = 0, assa = 0, assado = 0, pao = COMECO.pao,
				frig = 0, doca = 0, cru = 0, moida = COMECO.moida, frita = 0, fritas = COMECO.fritas,
				lanches = COMECO.lanches, feitos = 0, tem = {}, balcoes = {}, niv = mundo.niveis or {}, equipe = mundo.equipe or {},
			},
			m = {},
		} :: any,
		sujos = {}, -- partes de `e` que mudaram e ainda não foram contadas aos aparelhos
		guardados = { field_wheat = {}, field_corn = {}, pen = {} }, -- plantas e bois do que está no inventário
		boisAndando = {}, -- [chave] = quando chega
		proximo = 1,
	}, Cozinha)
	if salvo then
		self:_voltar(salvo, agora)
	end
	self:medir(planta, preso, balcoes, agora, not salvo)
	self.sujos.m = true
	return self
end

------------------------------------------------------------------ o dono mexeu na planta

local LETRA = { field_wheat = "f", field_corn = "f", pen = "p" }

function Cozinha:_campoNovo(id: string, agora: number, pronto: boolean?)
	local tipo = if id == "field_wheat" then "trigo" else "milho"
	return { t = tipo, u = table.create(Progresso.valor(self.e.k.niv, tipo), if pronto then 0 else agora + Numeros.segundosCrescer) }
end

-- Subiu o nível de alguma coisa. No campo, os pés novos já nascem prontos: dá para ver o que se comprou.
function Cozinha:melhorou()
	local function encher(campo)
		for i = #campo.u + 1, Progresso.valor(self.e.k.niv, campo.t) do
			campo.u[i] = 0
		end
	end
	for chave, valor in self.e do
		if valor.u then
			encher(valor)
			self.sujos[chave] = true
		end
	end
	for _, id in { "field_wheat", "field_corn" } do
		for _, campo in self.guardados[id] do
			encher(campo)
		end
	end
	self.sujos.k = true
end

------------------------------------------------------------------ salvar e voltar

local CONTADORES = { "trigo", "farinha", "massa", "assado", "pao", "frig", "doca", "cru", "moida", "fritas", "lanches", "feitos" }

-- Uma cópia simples de tudo, para o salvamento. O que está no meio do caminho conta como pronto.
-- `maos` = o que cada um está levando: volta para o lugar de onde veio.
function Cozinha:guardar(maos: { Tarefas.Mao })
	local e = self.e
	local k = {}
	for _, nome in CONTADORES do
		k[nome] = e.k[nome]
	end
	k.trigo += e.k.moe
	k.assado += e.k.assa
	k.fritas += e.k.frita
	for _ in self.boisAndando do
		k.frig += 1
	end
	local function copiar(valor)
		if valor.u then
			local u = {}
			for i, quando in valor.u do
				u[i] = math.ceil(quando)
			end
			return { t = valor.t, u = u }
		end
		local bois = {}
		for i, boi in valor.bois do
			bois[i] = { k = boi.k, comeu = boi.comeu, ate = if boi.ate then math.ceil(boi.ate) else nil }
		end
		return { milho = valor.milho, bois = bois }
	end
	local lugares, guardados, milho = {}, {}, 0
	for chave, valor in e do
		if valor.u or valor.bois then
			lugares[chave] = copiar(valor)
		end
	end
	for id, lista in self.guardados do
		guardados[id] = {}
		for i, valor in lista do
			guardados[id][i] = copiar(valor)
		end
	end
	for _, mao in maos do
		if mao.item == "milho" then
			milho += mao.n
		elseif mao.item then
			local onde = if mao.item == "carne" then "doca" elseif mao.item == "lanche" then "lanches" else mao.item
			k[onde] += mao.n
		end
	end
	for _, curral in lugares do -- o milho da mão vai para o cocho que tiver espaço
		if curral.bois then
			local cabe = math.min(milho, Tarefas.COCHO - curral.milho)
			curral.milho += cabe
			milho -= cabe
		end
	end
	return { k = k, lugares = lugares, guardados = guardados }
end

-- Confere cada número: um salvamento estragado não pode travar a cozinha.
function Cozinha:_voltar(salvo: any, agora: number)
	local function inteiro(v: any, maior: number): number
		return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, maior) else 0
	end
	local function tabela(v: any): any
		return if type(v) == "table" then v else {}
	end
	local function ler(id: string, v: any)
		if id == "pen" then
			local curral, usados = { milho = inteiro(v.milho, Tarefas.COCHO), bois = {} }, {}
			for _, boi in tabela(v.bois) do
				local lugar = inteiro(tabela(boi).k, #Tarefas.LUGARES_BOI)
				if lugar > 0 and not usados[lugar] then
					usados[lugar] = true
					local ate = inteiro(boi.ate, agora + Numeros.segundosBoi)
					table.insert(curral.bois, { k = lugar, comeu = inteiro(boi.comeu, Numeros.milhoPorBoi), ate = if ate > 0 then ate else nil })
				end
			end
			return curral
		end
		local campo = self:_campoNovo(id, agora, true)
		for i in campo.u do
			campo.u[i] = inteiro(tabela(v.u)[i], agora + Numeros.segundosCrescer)
		end
		return campo
	end
	local k = self.e.k
	for _, nome in CONTADORES do
		k[nome] = inteiro(tabela(salvo.k)[nome], 1e6)
	end
	k.frigFim = if k.frig > 0 then agora + FRIGORIFICO else nil
	for chave, valor in tabela(salvo.lugares) do
		if type(chave) == "string" and type(valor) == "table" then
			local letra = string.sub(chave, 1, 1)
			if letra == "p" or letra == "f" then
				self.e[chave] = ler(if letra == "p" then "pen" elseif valor.t == "trigo" then "field_wheat" else "field_corn", valor)
				self.sujos[chave] = true
			end
		end
	end
	for id, lista in self.guardados do
		for _, valor in tabela(tabela(salvo.guardados)[id]) do
			if type(valor) == "table" then
				table.insert(lista, ler(id, valor))
			end
		end
	end
end

function Cozinha:medir(planta: Planta.Dados, preso: { boolean }, balcoes: { string }, agora: number, comeco: boolean?)
	local antes = self.preso
	self.planta, self.preso = planta, preso
	local e = self.e
	for chave, valor in table.clone(e) do
		local uid = string.sub(chave, 2)
		if (valor.u or valor.bois) and not planta.objetos[uid] then
			-- foi para o inventário com tudo o que tinha: guardar e colocar de novo não faz crescer
			table.insert(self.guardados[if valor.bois then "pen" elseif valor.t == "trigo" then "field_wheat" else "field_corn"], valor)
			e[chave] = nil
			self.sujos[chave] = true
		end
	end
	local ordem = {}
	for uid in planta.objetos do
		table.insert(ordem, uid)
	end
	table.sort(ordem, function(a, b)
		return tonumber(a) < tonumber(b)
	end)
	local tem, currais = {}, 0
	for _, uid in ordem do
		local id = planta.objetos[uid].id
		tem[id] = tem[id] or uid
		local chave = if LETRA[id] then LETRA[id] .. uid else nil
		if chave and not e[chave] then
			local valor = table.remove(self.guardados[id])
			if not valor and id == "pen" then
				currais += 1
				valor = { milho = 0, bois = {} }
				if comeco and currais == 1 then
					valor.milho = COMECO.milho
					for k, comeu in COMECO.bois do
						valor.bois[k] = { k = k, comeu = comeu }
					end
				end
			end
			e[chave] = valor or self:_campoNovo(id, agora, comeco)
			self.sujos[chave] = true
		end
	end
	e.k.tem, e.k.balcoes = tem, balcoes
	self.sujos.k = true
	-- o caminho de algum boi foi tapado: dá a volta
	for chave in table.clone(self.boisAndando) do
		local v = e[chave]
		if antes and Caminho.tapou(antes, preso, v.p, (agora - v.t) * v.vel) then
			local x, z = Caminho.em(v.p, (agora - v.t) * v.vel)
			self:_andar(chave, { { x, z } }, agora)
		end
	end
end

------------------------------------------------------------------ gado

-- Do último ponto até dentro do frigorífico. Sem caminho, o boi some do lote e chega lá do mesmo jeito.
function Cozinha:_andar(chave: string, pontos, agora: number)
	local u = pontos[#pontos]
	if u[2] < FUNDO then
		local metas = {}
		for a = FUNDO - 6, FUNDO + 5 do -- a abertura da cerca do fundo
			local c = (Mapa.LOTE - 1) * Mapa.LOTE + a + 1
			if not self.preso[c] then
				metas[c] = true
			end
		end
		local rota = Caminho.achar(self.planta, self.preso, u[1], u[2], metas)
		if not rota then
			self.boisAndando[chave], self.e[chave] = nil, nil
			self.sujos[chave] = true
			self:_chegou(agora)
			return
		end
		table.move(rota, 2, #rota, #pontos + 1, pontos)
		table.insert(pontos, { PORTAO + 2, FUNDO + 3.5 })
	end
	table.insert(pontos, { PORTAO, FUNDO + 6 })
	table.insert(pontos, { PORTAO, FUNDO + 14 })
	self.e[chave] = { p = pontos, t = agora, vel = VEL_BOI }
	self.boisAndando[chave] = agora + Caminho.comprimento(pontos) / VEL_BOI
	self.sujos[chave] = true
end

function Cozinha:_chegou(agora: number)
	local k = self.e.k
	k.frig += 1
	k.frigFim = k.frigFim or agora + FRIGORIFICO
	self.sujos.k = true
end

function Cozinha:_sairDoCurral(uid: string, boi, agora: number)
	local o = self.planta.objetos[uid]
	local a = math.rad(o.giro)
	local function em(x: number, z: number)
		return { o.x + x * math.cos(a) + z * math.sin(a), o.z - x * math.sin(a) + z * math.cos(a) }
	end
	local lugar = Tarefas.LUGARES_BOI[boi.k]
	local chave = "v" .. self.proximo
	self.proximo += 1
	self:_andar(chave, { em(lugar[1], lugar[2]), em(0, -6.5), em(0, -10.5) }, agora)
end

------------------------------------------------------------------ o tempo

function Cozinha:passo(agora: number)
	local e, sujos = self.e, self.sujos
	local k = e.k
	-- cada máquina: terminou? começa a próxima?
	if k.moe > 0 and agora >= k.moeFim then
		k.farinha += k.moe
		k.moe = 0
		sujos.k = true
	end
	if k.moe == 0 and k.trigo > 0 and k.tem.mill then
		k.moe, k.trigo, k.moeFim = k.trigo, 0, agora + MOER_TRIGO
		sujos.k = true
	end
	if k.assa > 0 and agora >= k.assaFim then
		k.assado += k.assa
		k.assa = 0
		sujos.k = true
	end
	if k.frita > 0 and agora >= k.fritaFim then
		k.fritas += k.frita
		k.frita = 0
		sujos.k = true
	end
	if k.moiFim and agora >= k.moiFim then
		k.cru -= 1
		k.moida += 1
		k.moiFim = nil
		sujos.k = true
	end
	if k.cru > 0 and not k.moiFim and k.tem.grinder then
		k.moiFim = agora + Progresso.valor(k.niv, "moedor")
		sujos.k = true
	end
	if k.frigFim and agora >= k.frigFim then
		k.frig -= 1
		k.doca += Progresso.valor(k.niv, "carnes")
		k.frigFim = if k.frig > 0 then agora + FRIGORIFICO else nil
		sujos.k = true
	end
	for chave, quando in table.clone(self.boisAndando) do
		if agora >= quando then
			self.boisAndando[chave], e[chave] = nil, nil
			sujos[chave] = true
			self:_chegou(agora)
		end
	end

	local bois = 0
	for chave, valor in table.clone(e) do
		if valor.u then
			for i, quando in valor.u do
				if quando ~= 0 and agora >= quando then
					valor.u[i] = 0
					sujos[chave] = true
				end
			end
		elseif valor.bois then
			bois += #valor.bois
			for i = #valor.bois, 1, -1 do
				local boi = valor.bois[i]
				if boi.ate and agora >= boi.ate then
					boi.comeu, boi.ate = boi.comeu + 1, nil
					sujos[chave] = true
				end
				if boi.comeu >= Numeros.milhoPorBoi then
					table.remove(valor.bois, i)
					sujos[chave] = true
					self:_sairDoCurral(string.sub(chave, 2), boi, agora)
				elseif not boi.ate and valor.milho > 0 then
					valor.milho -= 1
					boi.ate = agora + Numeros.segundosBoi / Numeros.milhoPorBoi
					sujos[chave] = true
				end
			end
		end
	end

	-- sem gado, sem carne e sem dinheiro: o próximo bezerro é de graça, para ninguém travar
	for _, valor in self.guardados.pen do
		bois += #valor.bois
	end
	local semNada = bois + k.frig + k.doca + k.cru + k.moida + k.frita + k.fritas + k.lanches == 0 and next(self.boisAndando) == nil
	local gratis = semNada and self.mundo.dinheiro() < Numeros.precoBezerro or nil
	if gratis ~= k.gratis then
		k.gratis = gratis
		sujos.k = true
	end
end

-- Conta aos aparelhos o que mudou.
function Cozinha:enviar()
	for chave in self.sujos do
		self.mundo.emitir(chave, self.e[chave])
	end
	table.clear(self.sujos)
end

-- `mesas` = [uid] = quantos esperam, ou -1 se está suja (Salao:mesasAgora)
function Cozinha:verMesas(mesas: { [string]: number })
	local m = self.e.m
	local igual = true
	for uid, n in mesas do
		igual = igual and m[uid] == n
	end
	for uid in m do
		igual = igual and mesas[uid] ~= nil
	end
	if not igual then
		self.e.m = mesas
		self.sujos.m = true
	end
end

------------------------------------------------------------------ hambúrgueres do balcão

function Cozinha:pegarLanches(n: number): number
	local k = self.e.k
	n = math.min(n, k.lanches)
	if n > 0 then
		k.lanches -= n
		self.sujos.k = true
	end
	return n
end

function Cozinha:devolverLanches(n: number)
	self.e.k.lanches += n
	self.sujos.k = true
end

------------------------------------------------------------------ o que as pessoas fazem

-- Faz a tarefa (o nome vem de Tarefas.qual, agora mesmo). `mao` é mudada aqui.
-- `fora`: gastar(valor) devolve se deu; servir(mesa, n) devolve quantos serviu; limpar(mesa).
-- Devolve o código do texto quando não dá.
function Cozinha:fazer(tarefa: string, uid: string, mao: Tarefas.Mao, cabe: number, agora: number, fora: any): (string?, { [string]: any }?)
	local e = self.e
	local k = e.k
	self.sujos.k = true
	local function ganhar(item: string, n: number)
		mao.item, mao.n = item, mao.n + n
	end
	local function usar(n: number): number
		n = math.min(n, mao.n)
		mao.n -= n
		if mao.n == 0 then
			mao.item = nil
		end
		return n
	end
	if tarefa == "colher_trigo" or tarefa == "colher_milho" then
		local campo = e["f" .. uid]
		local n = math.min(Numeros.porColhida, cabe - mao.n)
		local colhidos = 0
		for i, quando in campo.u do
			if quando == 0 and colhidos < n then
				campo.u[i] = agora + Numeros.segundosCrescer
				colhidos += 1
			end
		end
		self.sujos["f" .. uid] = true
		ganhar(campo.t, colhidos)
	elseif tarefa == "guardar_trigo" then
		k.trigo += usar(mao.n)
	elseif tarefa == "pegar_farinha" then
		local n = math.min(k.farinha, cabe - mao.n)
		k.farinha -= n
		ganhar("farinha", n)
	elseif tarefa == "por_farinha" then
		k.massa += usar(mao.n)
	elseif tarefa == "sovar" then
		k.assa = math.min(k.massa, Progresso.valor(k.niv, "forno"))
		k.massa -= k.assa
		k.assaFim = agora + Numeros.segundosForno
	elseif tarefa == "tirar_pao" then
		k.pao += k.assado
		k.assado = 0
	elseif tarefa == "por_milho" then
		local curral = e["p" .. uid]
		curral.milho += usar(Tarefas.COCHO - curral.milho)
		self.sujos["p" .. uid] = true
	elseif tarefa == "comprar_bezerro" then
		if not k.gratis and not fora.gastar(Numeros.precoBezerro) then
			return "build.no_money", { n = Numeros.precoBezerro }
		end
		k.gratis = nil
		local bois, usados = e["p" .. uid].bois, {}
		for _, boi in bois do
			usados[boi.k] = true
		end
		local lugar = 1
		while usados[lugar] do
			lugar += 1
		end
		table.insert(bois, { k = lugar, comeu = 0 })
		self.sujos["p" .. uid] = true
	elseif tarefa == "pegar_carne" then
		local n = math.min(k.doca, cabe - mao.n)
		k.doca -= n
		ganhar("carne", n)
	elseif tarefa == "moer" then
		k.cru += usar(mao.n)
	elseif tarefa == "fritar" then
		k.frita = math.min(k.moida, Progresso.valor(k.niv, "frita"))
		k.moida -= k.frita
		k.fritaFim = agora + Numeros.segundosFritar
	elseif tarefa == "montar" then
		k.pao -= 1
		k.fritas -= 1
		k.lanches += 1
		k.feitos += 1
	elseif tarefa == "pegar_lanche" then
		ganhar("lanche", self:pegarLanches(cabe - mao.n))
	elseif tarefa == "devolver_lanche" then
		self:devolverLanches(usar(mao.n))
	elseif tarefa == "servir" then
		usar(fora.servir(uid, mao.n))
	elseif tarefa == "limpar" then
		fora.limpar(uid)
	end
	return nil
end

return Cozinha
