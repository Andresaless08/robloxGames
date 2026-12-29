-- Os funcionários do lote (o do caixa é do Salao). Os do campo e do gado olham o que falta na sua área, andam até
-- lá e fazem a mesma tarefa que o jogador faria (Tarefas e Cozinha:fazer), com o mesmo estoque.
-- Os das máquinas ficam parados na frente delas: aqui só se escolhe o lugar; o trabalho é contado em Cozinha:passo.
-- Aqui só se decide; quem desenha é Cliente/Gente, pelas "cenas", como as dos clientes.
-- Não usa nada do Roblox, para dar para testar sem abrir o Studio (ferramentas/testar-equipe.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))

local VEL, VEL_MAXIMA = 12, 22 -- studs por segundo (o jogador anda a 16)
local DEMORA = 1.2 -- segundos de cada tarefa rápida no nível 1; as que já demoram contam esse tempo a mais
local DESCANSO = 0.5 -- sem nada para fazer, olha de novo depois disto
local FUNDO = Mapa.LOTE / 2
local FORA = { "field", "cattle" }

local Equipe = {}
Equipe.__index = Equipe

-- robos = [área] = o robô que anda nela; fixos = onde estão os robôs que não andam (ModuloRobos).
-- `mundo`: emitir(uid, cena ou nil), gastar(valor) devolve se deu, podeComprar() se já compra bezerro sozinho
function Equipe.nova(cozinha: any, planta: Planta.Dados, preso: { boolean }, mundo: any)
	return setmetatable({ cozinha = cozinha, planta = planta, preso = preso, mundo = mundo, gente = {}, postos = {}, robos = {}, fixos = {} }, Equipe)
end

-- Robô do campo ou do gado (ModuloRobos): mais um da área, de nível 10, ao lado do humano. Quem desenha os robôs não
-- é Gente: a cena sai por `emitir(cena ou nil)`.
function Equipe:porRobo(area: string, agora: number, emitir: (any) -> ())
	local w = { uid = "r" .. area, area = area, nivel = #Numeros.funcCarrega, mao = { n = 0 }, evita = {}, ritmo = 1, emitir = emitir }
	w.vel = math.min(VEL_MAXIMA, VEL * Progresso.rapidez(w.nivel))
	self.gente[w.uid], self.robos[area] = w, w
	self:_nascer(w, agora)
end

-- 1 = normal; 0.5 = bateria acabando; 0 = parado onde está, com o que leva nas mãos.
function Equipe:ritmoRobo(area: string, ritmo: number, agora: number)
	local w = self.robos[area]
	if w.ritmo ~= ritmo then
		local x, z = self:_onde(w, agora)
		w.ritmo, w.vel = ritmo, math.min(VEL_MAXIMA, VEL * Progresso.rapidez(w.nivel)) * math.max(ritmo, 0.1)
		w.tarefa, w.chega, w.ate, w.descansa = nil, nil, nil, nil
		self:_cena(w, { { x, z } }, agora, { olhar = w.cena.olhar })
	end
end

-- Onde está o robô; se fecharam o caminho até ele, volta para a entrada do lote.
function Equipe:ondeRobo(area: string, agora: number): (number, number)
	local w = self.robos[area]
	if not self:_livre(w, agora) then
		self:_nascer(w, agora)
	end
	return self:_onde(w, agora)
end

-- Chega (ou sobe de nível).
function Equipe:contratar(area: string, nivel: number, agora: number)
	if Progresso.POSTOS[area] then
		self.postos[area] = self.postos[area] or false
		self:_porPostos(agora)
	end
	if not table.find(FORA, area) then
		return
	end
	local w = self.gente[area]
	if not w then
		w = { uid = "w" .. area, area = area, mao = { n = 0 }, evita = {} }
		self.gente[area] = w
		self:_nascer(w, agora)
	end
	w.nivel = nivel
	w.vel = math.min(VEL_MAXIMA, VEL * Progresso.rapidez(nivel))
end

-- Cada um na frente da sua máquina, virado para ela. Máquina guardada no inventário: ele não aparece.
function Equipe:_porPostos(agora: number)
	local outros = {}
	for _, a in Progresso.TODAS do -- sempre na mesma ordem
		local antes = self.postos[a.area]
		if antes == nil then
			continue
		end
		local lugar2 = if a.base then a.area else a.item
		local uid = self.cozinha.e.k.tem[lugar2]
		local lugar = uid and Caminho.posto(self.planta, self.preso, uid, -1, outros)
		if not lugar then
			if antes then
				self.mundo.emitir("w" .. a.area, nil)
			end
			self.postos[a.area] = false
			continue
		end
		table.insert(outros, lugar)
		local o = self.planta.objetos[uid]
		if not antes or antes.p[1][1] ~= lugar[1] or antes.p[1][2] ~= lugar[2] or antes.olhar[1] ~= o.x or antes.olhar[2] ~= o.z then
			-- `posto`: mexe as mãos enquanto a máquina dele trabalha (Cliente/Gente)
			local cena = { v = a.base or a.area, p = { lugar }, t = agora, vel = VEL, olhar = { o.x, o.z }, posto = lugar2 }
			self.postos[a.area] = cena
			self.mundo.emitir("w" .. a.area, cena)
		end
	end
end

-- Entra pela frente do lote.
function Equipe:_nascer(w, agora: number)
	local x, z = Caminho.porta(self.preso, 4)
	w.tarefa, w.chega, w.ate = nil, nil, nil
	self:_cena(w, { { x or 4, if x then z else -FUNDO - 3 } }, agora, {})
end

------------------------------------------------------------------ cenas e caminhos

function Equipe:_cena(w, pontos, agora: number, campos: { [string]: any })
	local cena: any = { v = w.area, p = pontos, t = agora, vel = w.vel or VEL }
	if w.mao.n > 0 then
		cena.carga = { w.mao.item, w.mao.n }
	end
	for nome, valor in campos do
		cena[nome] = valor
	end
	self:_contar(w, cena)
end

function Equipe:_contar(w, cena: any)
	w.cena = cena
	if w.emitir then
		w.emitir(cena)
	else
		self.mundo.emitir(w.uid, cena)
	end
end

-- Com robôs há dois em cada área: cada um para num canto, longe de onde os outros estão ou vão parar.
function Equipe:_longe(w, metas)
	if next(self.robos) == nil then
		return metas
	end
	local outros = {}
	for _, p in self.fixos do
		table.insert(outros, p)
	end
	for _, q in self.gente do
		if q ~= w then
			table.insert(outros, q.cena.p[#q.cena.p])
		end
	end
	for _, cena in self.postos do
		if cena then
			table.insert(outros, cena.p[1])
		end
	end
	local boas = {}
	for c in metas do
		local x, z = Caminho.centro(c)
		local livre = true
		for _, p in outros do
			livre = livre and (p[1] - x) ^ 2 + (p[2] - z) ^ 2 > 6
		end
		boas[c] = livre or nil
	end
	return if next(boas) then boas else metas
end

function Equipe:_onde(w, agora: number): (number, number)
	local x, z = Caminho.em(w.cena.p, (agora - w.cena.t) * w.cena.vel)
	return x, z
end

-- A abertura da cerca do fundo, por onde se vai à doca do frigorífico.
function Equipe:_fundo()
	local metas = {}
	for a = FUNDO - 6, FUNDO + 5 do
		local c = (Mapa.LOTE - 1) * Mapa.LOTE + a + 1
		if not self.preso[c] then
			metas[c] = true
		end
	end
	return metas
end

-- De onde ele está até o objeto, ou até a doca. nil = não dá para chegar.
function Equipe:_rota(w, uid: string, agora: number)
	local x, z = self:_onde(w, agora)
	local pontos = { { x, z } }
	if z >= FUNDO then
		if uid == "dock" then
			return pontos
		end
		-- volta pela abertura mais perto
		local melhor, menor = nil, math.huge
		for c in self:_fundo() do
			local cx = (c - 1) % Mapa.LOTE + 0.5 - FUNDO
			if math.abs(cx - x) < menor then
				melhor, menor = cx, math.abs(cx - x)
			end
		end
		if not melhor then
			return nil
		end
		x, z = melhor, FUNDO - 0.5
	end
	local metas = if uid == "dock" then self:_fundo() else self:_longe(w, Caminho.pertoDoObjeto(self.planta, self.preso, uid))
	local rota = Caminho.achar(self.planta, self.preso, x, z, metas)
	if not rota then
		return nil
	end
	table.move(rota, if #pontos == 1 and pontos[1][2] < FUNDO then 2 else 1, #rota, 2, pontos)
	if uid == "dock" then
		table.insert(pontos, { Tarefas.DOCA.x + (if w.emitir then 2.8 else 0), Tarefas.DOCA.z - 2.5 })
	end
	return pontos
end

------------------------------------------------------------------ o que falta fazer em cada área

-- Todos os lugares de um tipo, em ordem.
function Equipe:_lugares(id: string): { string }
	local lista = {}
	for uid, o in self.planta.objetos do
		if o.id == id then
			table.insert(lista, uid)
		end
	end
	table.sort(lista, function(a, b)
		return tonumber(a) < tonumber(b)
	end)
	return lista
end

function Equipe:_campo(id: string, w): string?
	local e = self.cozinha.e
	local melhor, mais = nil, 0
	for _, uid in self:_lugares(id) do
		local n = if e["f" .. uid] then Tarefas.prontos(e["f" .. uid]) else 0
		for _, q in if w.emitir then self.gente else {} do -- o robô deixa para o humano o campo em que ele está
			n *= if q ~= w and q.tarefa and q.tarefa[2] == uid then 0.01 else 1
		end
		if n > mais then
			melhor, mais = uid, n
		end
	end
	return melhor
end

-- O curral com menos milho no cocho, entre os que têm espaço; `comGado` = só os que têm bois.
function Equipe:_cocho(comGado: boolean): (string?, number)
	local e = self.cozinha.e
	local melhor, menor = nil, Tarefas.COCHO
	for _, uid in self:_lugares("pen") do
		local curral = e["p" .. uid]
		if curral and curral.milho < menor and (not comGado or #curral.bois > 0) then
			melhor, menor = uid, curral.milho
		end
	end
	return melhor, menor
end

local PRECISA = { trigo = "mill", carne = "grinder" }
local GUARDA = { trigo = "guardar_trigo", carne = "moer" }

-- Lista de { tarefa, uid }, da mais urgente para a menos.
function Equipe:_vontades(w)
	local e, lista = self.cozinha.e, {}
	local k, mao, cabe = e.k, w.mao, Progresso.carga(w.nivel)
	local function quer(tarefa: string, uid: string?)
		if uid then
			table.insert(lista, { tarefa, uid })
		end
	end
	local function colher(tipo: string)
		quer("colher_" .. tipo, self:_campo(if tipo == "trigo" then "field_wheat" else "field_corn", w))
	end
	-- mãos ocupadas: enche mais um pouco no campo, depois guarda
	if mao.item then
		if mao.item == "trigo" and mao.n < cabe then
			colher("trigo")
		elseif mao.item == "milho" then
			local _, tem = self:_cocho(true)
			if mao.n < math.min(cabe, Tarefas.COCHO - tem) then
				colher("milho")
			end
			quer("por_milho", (self:_cocho(true)))
			quer("por_milho", (self:_cocho(false)))
		else
			quer(GUARDA[mao.item], k.tem[PRECISA[mao.item]])
		end
		return lista
	end

	local folga = 20 + 5 * w.nivel -- estoque que ele deixa pronto antes de descansar
	local _, milho = self:_cocho(true)
	if w.area == "field" then
		if k.tem.mill and k.trigo + k.moe + k.farinha < folga then
			colher("trigo")
		end
		if milho < 6 then -- ajuda o do gado, ou faz por ele
			colher("milho")
		end
	else
		if milho < 3 then
			colher("milho")
		end
		if k.gratis or (k.doca + k.frig < folga and self.mundo.podeComprar()) then -- com carne sobrando, não gasta
			for _, uid in self:_lugares("pen") do
				if e["p" .. uid] and #e["p" .. uid].bois < Progresso.valor(k.niv, "bois") then
					quer("comprar_bezerro", uid)
					break
				end
			end
		end
		if k.doca > 0 and k.tem.grinder and k.cru + k.moi + k.moida + k.frita + k.fritas < folga then
			quer("pegar_carne", "dock")
		end
		if milho < math.max(Tarefas.COCHO / 2, Tarefas.COCHO - cabe) then -- quem carrega muito não espera o cocho esvaziar
			colher("milho")
		end
	end
	return lista
end

------------------------------------------------------------------ fazer

-- Ainda dá para fazer isto aqui?
function Equipe:_pode(w, tarefa: string, uid: string): boolean
	local o, e = self.planta.objetos[uid], self.cozinha.e
	return (o ~= nil or uid == "dock") and Tarefas.qual(e, if o then o.id else "dock", uid, w.mao, Progresso.carga(w.nivel)) == tarefa
end

function Equipe:_agir(w, agora: number)
	if w.chega then
		if agora < w.chega then
			return
		end
		w.chega = nil
		if not self:_pode(w, w.tarefa[1], w.tarefa[2]) then
			w.tarefa = nil
		else
			local dados = Tarefas.LISTA[w.tarefa[1]]
			w.ate = agora + (DEMORA + (dados.segundos or 0)) / Progresso.rapidez(w.nivel) / (w.ritmo or 1)
			local cena = table.clone(w.cena)
			cena.faz = "pega"
			self:_contar(w, cena)
			return
		end
	elseif w.ate then
		if agora < w.ate then
			return
		end
		w.ate = nil
		local tarefa, uid = w.tarefa[1], w.tarefa[2]
		w.tarefa = nil
		if self:_pode(w, tarefa, uid) then
			self.cozinha:fazer(tarefa, uid, w.mao, Progresso.carga(w.nivel), agora, { gastar = self.mundo.gastar })
		end
		local x, z = self:_onde(w, agora)
		self:_cena(w, { { x, z } }, agora, { olhar = w.cena.olhar })
	elseif w.descansa and agora < w.descansa then
		return
	end

	local tentou = false
	for _, q in self:_vontades(w) do
		local evita = w.evita[q[2]]
		if not evita or agora > evita then
			local rota = self:_rota(w, q[2], agora)
			if rota then
				local o = self.planta.objetos[q[2]] or Tarefas.DOCA
				w.tarefa, w.descansa = q, nil
				self:_cena(w, rota, agora, { olhar = { o.x, o.z } })
				w.chega = agora + Caminho.comprimento(rota) / w.cena.vel
				return
			end
			w.evita[q[2]] = agora + 5 -- cercado por paredes: tenta outra coisa
			tentou = true
		end
	end
	if tentou and not self:_livre(w, agora) then
		self:_nascer(w, agora) -- ficou preso entre paredes: recomeça na entrada
	end
	if w.mao.item == "milho" and not self:_cocho(false) then
		w.mao = { n = 0 } -- os cochos encheram no caminho: o resto não tem onde ficar
		local x, z = self:_onde(w, agora)
		self:_cena(w, { { x, z } }, agora, {})
	end
	w.descansa = agora + DESCANSO
end

-- Consegue ir de onde está até a entrada do lote?
function Equipe:_livre(w, agora: number): boolean
	local x, z = self:_onde(w, agora)
	return z >= FUNDO or Caminho.achar(self.planta, self.preso, x, z, Caminho.entrada(self.preso)) ~= nil
end

function Equipe:passo(agora: number)
	for _, area in FORA do
		if self.gente[area] then
			self:_agir(self.gente[area], agora)
		end
		if self.robos[area] and self.robos[area].ritmo > 0 then
			self:_agir(self.robos[area], agora)
		end
	end
end

-- O dono mexeu na planta: quem ia para um lugar que mudou, ou por um caminho que fechou, escolhe de novo.
function Equipe:mudou(preso: { boolean }, agora: number)
	local antes = self.preso
	self.preso = preso
	self:_porPostos(agora)
	for _, w in self.gente do
		w.evita = {}
		local o = w.tarefa and (self.planta.objetos[w.tarefa[2]] or (w.tarefa[2] == "dock" and Tarefas.DOCA))
		local olhar = w.cena.olhar
		local sumiu = w.tarefa and (not o or not olhar or olhar[1] ~= o.x or olhar[2] ~= o.z)
		-- vale também para quem está parado: a obra pode ser em cima dele
		if sumiu or Caminho.tapou(antes, preso, w.cena.p, (agora - w.cena.t) * w.cena.vel) then
			local x, z = Caminho.livre(preso, self:_onde(w, agora))
			w.tarefa, w.chega, w.ate, w.descansa = nil, nil, nil, nil
			self:_cena(w, { { x, z } }, agora, {})
		end
	end
end

-- O que eles levam, para o salvamento.
function Equipe:maos(): { Tarefas.Mao }
	local lista = {}
	for _, w in self.gente do
		table.insert(lista, w.mao)
	end
	return lista
end

function Equipe:limpar()
	for _, w in self.gente do
		self:_contar(w, nil)
	end
	for area, cena in self.postos do
		if cena then
			self.mundo.emitir("w" .. area, nil)
		end
	end
end

return Equipe
