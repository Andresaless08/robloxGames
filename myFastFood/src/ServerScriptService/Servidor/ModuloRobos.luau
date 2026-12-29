-- Burger Factory: vende as cinco partes, liga os quatro robôs, sorteia quando cada um para e confere o conserto.
-- O trabalho deles é contado onde já se conta o dos funcionários: Cozinha:comRobos, Equipe:porRobo e Salao.robo.
-- As regras e o que se publica estão em Compartilhado/RegrasRobos. Os ganchos são os de Lotes.server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local RegrasRobos = require(Compartilhado:WaitForChild("RegrasRobos"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))

local ROBOS, PARTES = RegrasRobos.ROBOS, RegrasRobos.PARTES
local LONGE = Tarefas.ALCANCE + 6 -- studs até o robô, ao acabar o conserto
local EMBALAR = Progresso.posto("assembly", #Numeros.funcCarrega) -- segundos por hambúrguer embalado para os veículos

local ModuloRobos = { nome = "robos", PEDIDOS = {}, FAZER = {} }
local api: any
ModuloRobos.sorteio = math.random :: () -> number -- os testes trocam

function ModuloRobos.iniciar(a: any)
	api = a
end

------------------------------------------------------------------ o que cada robô faz agora

-- f.x.robos = { r = { [k] = { para, parado, tipo, vez, x, z, olhar } }, agora, medir, embalou }
--   para = hora em que ele para; vez = quantas vezes já parou, para o conserto não valer para outra parada

local function estado(q, agora: number): string
	if q.parado then
		return "parado"
	end
	return if q.tipo == "bateria" and q.para - agora <= RegrasRobos.AVISO then "fraco" else "ok"
end

-- Alguém no lote está com uma bateria na mão? O robô que anda espera por ela.
local function trazemBateria(f: any): boolean
	for _, q in api.fichas do
		if q.mao.item == "bateria" and api.onde(q) == f then
			return true
		end
	end
	return false
end

-- O carregador colocado no lote, se dá para chegar nele.
local function carregador(f: any): string?
	for uid, o in f.planta.objetos do
		if o.id == "robot_charger" and not table.find(f.presos, uid) then
			return uid
		end
	end
	return nil
end

-- Um lugar para quem não anda: ao lado da máquina dele, aonde se chega da entrada, longe dos funcionários, da fila
-- do caixa e do outro robô. Sem as máquinas, espera na entrada.
local function vaga(f: any, k: number): ({ number }, { number }?)
	local salao = f.salao
	local outros = {}
	for j, p in f.turma.fixos do
		if j ~= k then
			table.insert(outros, p)
		end
	end
	for _, cena in f.turma.postos do
		if cena then
			table.insert(outros, cena.p[1])
		end
	end
	if salao.atendente then
		table.insert(outros, salao.atendente.cena.p[1])
	end
	for d = 0, if salao.linha then 16 else -1, 2 do
		table.insert(outros, { Caminho.em(salao.linha, d) })
	end
	local melhor, olhar, menor = nil, nil, math.huge
	for vez, id in ROBOS[k].perto do
		for uid, o in f.planta.objetos do
			if o.id ~= id then
				continue
			end
			for c in Caminho.pertoDoObjeto(f.planta, salao.preso, uid) do
				if salao.arvore.ordem[c] then
					local x, z = Caminho.centro(c)
					-- perto do meio da máquina; em cima de alguém, só se não houver outro lugar
					local nota = vez * 1000 + (x - o.x) ^ 2 + (z - o.z) ^ 2 + c / 1e6
					for _, p in outros do
						nota += if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < 7 then 1e5 else 0
					end
					if nota < menor then
						melhor, olhar, menor = { x, z }, { o.x, o.z }, nota
					end
				end
			end
		end
	end
	if melhor then
		return melhor, olhar
	end
	local x, z = Caminho.porta(salao.preso, 4 * k - 14)
	return { x or 0, z }, nil
end

local function publicar(f: any)
	local d, x = f.d.extra.robos, f.x.robos
	local r, pedidos = {}, 0
	for k, q in x.r do
		local agora = estado(q, x.agora)
		r[k] = { estado = agora, tipo = if agora == "ok" then nil else q.tipo, x = q.x, z = q.z, olhar = q.olhar }
		pedidos += if agora == "parado" then 0 else PARTES[k + 1].pedidos
	end
	api.publicar(f, "robos", {
		partes = d.partes, dourado = d.partes == #PARTES, pedidos = pedidos, bateria = d.bateria, carregador = carregador(f), r = r,
	})
end

-- Alguma coisa mudou em um robô: refaz o ritmo de todos.
local function ligar(f: any)
	local x = f.x.robos
	local areas, soma = {}, 0
	f.salao.robo = nil
	for k, robo in ROBOS do
		local q = x.r[k]
		if not q then
			continue
		end
		local agora = estado(q, x.agora)
		local ritmo = if agora == "parado" then 0 elseif agora == "fraco" then RegrasRobos.LENTO else 1
		if ritmo > 0 then
			for _, area in robo.areas do
				areas[area] = ritmo
			end
			soma += ritmo * PARTES[k + 1].producao / 100
			f.salao.robo = if robo.nome == "salon" then ritmo else f.salao.robo
		end
		if robo.anda then
			f.turma:ritmoRobo(robo.anda, if agora == "fraco" and x.esperam then 0 else ritmo, x.agora)
			q.x, q.z = f.turma:ondeRobo(robo.anda, x.agora)
		end
	end
	f.cozinha:comRobos(areas, 1 + soma)
	publicar(f)
end

-- Onde ficam os que não andam. Devolve se algum mudou de lugar.
local function medir(f: any): boolean
	local mudou = false
	for k, q in f.x.robos.r do
		if ROBOS[k].perto then
			local p, olhar = vaga(f, k)
			f.turma.fixos[k] = p
			if q.x ~= p[1] or q.z ~= p[2] or (q.olhar and q.olhar[1]) ~= (olhar and olhar[1]) or (q.olhar and q.olhar[2]) ~= (olhar and olhar[2]) then
				q.x, q.z, q.olhar, mudou = p[1], p[2], olhar, true
			end
		end
	end
	return mudou
end

local function horas(x: any): { [number]: number }
	local para = {}
	for k, q in x.r do
		para[k] = q.para
	end
	return para
end

-- Volta a trabalhar (ou começa): sorteia quando para de novo.
local function carregar(f: any, k: number)
	local x = f.x.robos
	local para = horas(x)
	para[k] = nil
	RegrasRobos.marcar(para, k, f.d.extra.robos.bateria, x.agora, ModuloRobos.sorteio)
	local q = x.r[k]
	q.parado, q.tipo = nil, nil
	for j, quando in para do
		x.r[j].para = quando
	end
end

local function chegar(f: any, k: number)
	local x, robo = f.x.robos, ROBOS[k]
	x.r[k] = { vez = 0 }
	if robo.anda then
		f.turma:porRobo(robo.anda, x.agora, function(cena)
			api.publicar(f, robo.cena, if cena then { cena = cena } else nil)
		end)
	end
end

------------------------------------------------------------------ ganchos

-- Os móveis de luxo e o título. Uma vez só.
local function premiar(f: any)
	local d = f.d.extra.robos
	if d.partes < #PARTES then
		return
	end
	f.jogador:SetAttribute("BurgerFactory", true) -- o título em cima do nome (TelaRobos)
	if d.premio then
		return
	end
	d.premio = true
	for _ = 1, RegrasRobos.MESAS do
		api.guardar(f, "table_gold")
	end
	for _ = 1, RegrasRobos.BALCOES do
		api.guardar(f, "counter_gold")
	end
end

function ModuloRobos.entrou(f: any)
	premiar(f)
end

function ModuloRobos.abrir(f: any, agora: number)
	local d = f.d.extra.robos
	f.x.robos = { r = {}, agora = agora, medir = 0, embalou = 0 }
	if d.partes == 0 then
		return
	end
	local x = f.x.robos
	for k = 1, d.partes - 1 do
		chegar(f, k)
		local q, salvo = x.r[k], d.r[k] or {}
		q.parado, q.tipo = salvo.parado, salvo.tipo
		if salvo.resta then
			q.para = agora + salvo.resta
			for j, outro in x.r do -- salvamento estragado: perto demais de outro, sorteia de novo
				if j ~= k and outro.para and math.abs(outro.para - q.para) < RegrasRobos.ENTRE - 1 then
					q.para = nil
				end
			end
		end
	end
	for k, q in x.r do -- depois de saber a hora de todos
		if not q.parado and not q.para then
			carregar(f, k)
		end
	end
	medir(f)
	ligar(f)
end

function ModuloRobos.mudou(f: any, _agora: number)
	if next(f.x.robos.r) then
		medir(f)
		ligar(f) -- o que anda pode ter saído do lugar
	end
end

function ModuloRobos.passo(f: any, agora: number)
	local x = f.x.robos
	x.agora = agora
	if next(x.r) == nil then
		return
	end
	local mudou, fraco = false, false
	for k, q in x.r do
		if q.parado then
			continue
		end
		if not q.tipo and q.para - agora <= RegrasRobos.AVISO then
			q.tipo = RegrasRobos.sortearTipo(f.d.extra.robos.saco, ModuloRobos.sorteio)
			mudou = true
		end
		-- a espera de um minuto vale também depois de um atraso do servidor, quando duas horas vencem no mesmo passo
		if agora >= q.para and agora >= (x.ultima or 0) + RegrasRobos.ENTRE - 1 then
			q.parado, q.para, q.vez, x.ultima = true, nil, q.vez + 1, agora
			mudou = true
		end
		fraco = fraco or (ROBOS[k].anda ~= nil and estado(q, agora) == "fraco")
	end
	if agora >= x.medir then
		x.medir = agora + 0.5
		local esperam = fraco and trazemBateria(f)
		mudou = mudou or fraco or esperam ~= (x.esperam or false) -- o robô fraco anda: a seta vai atrás dele
		x.esperam = esperam
		mudou = medir(f) or mudou
	end
	if mudou then
		ligar(f)
	end
	-- o do caixa também embala para os veículos (ModuloEntregas)
	local salao, entregas = x.r[4], f.x.entregas
	if salao and not salao.parado and entregas and entregas.embalarSozinho then
		x.embalou += (agora - (x.antes or agora)) / EMBALAR * f.salao.robo
		local n = math.floor(x.embalou)
		if n > 0 then
			x.embalou -= n
			entregas:embalarSozinho(n, agora)
		end
	end
	x.antes = agora
end

-- Fora do jogo a bateria não gasta: guarda quanto falta, não a hora.
function ModuloRobos.guardar(f: any, _maos: any)
	local d, x = f.d.extra.robos, f.x.robos
	for k, q in x.r do
		d.r[k] = { resta = if q.para then math.max(0, q.para - x.agora) else nil, tipo = q.tipo, parado = q.parado }
	end
end

------------------------------------------------------------------ comprar

-- `parte` vem do cartão tocado: dois toques seguidos não compram duas.
function ModuloRobos.PEDIDOS.robos_comprar(f: any, parte: any): (string?, any?)
	local d, x = f.d.extra.robos, f.x.robos
	if not f.lote or not x then
		return "build.bad_place"
	elseif parte ~= d.partes + 1 then
		return "robots.before"
	end
	local problema, valores = api.pagar(f, RegrasRobos.proximaParte(d.partes))
	if problema then
		return problema, valores
	end
	d.partes += 1
	if d.partes == 1 then
		publicar(f)
		return nil
	end
	local k = d.partes - 1
	chegar(f, k)
	carregar(f, k)
	if k == 1 and (f.d.estoque.robot_charger or 0) + Planta.contar(f.planta, "robot_charger") == 0 then
		api.guardar(f, "robot_charger")
	end
	premiar(f)
	medir(f)
	ligar(f)
	return nil
end

-- A bateria nova já entra nos robôs que estão trabalhando; o que parou continua esperando a troca.
function ModuloRobos.PEDIDOS.robos_bateria(f: any): (string?, any?)
	local d, x = f.d.extra.robos, f.x.robos
	if not f.lote or not x then
		return "build.bad_place"
	elseif d.partes < 2 then
		return "robots.need_robot"
	end
	local problema, valores = api.pagar(f, RegrasRobos.proximaBateria(d.bateria))
	if problema then
		return problema, valores
	end
	d.bateria += 1
	for k, q in x.r do
		if not q.parado and not q.tipo then
			carregar(f, k)
		end
	end
	ligar(f)
	return nil
end

------------------------------------------------------------------ baterias e conserto

local function robo(uid: string): number
	for k, q in ROBOS do
		if "robot_" .. q.nome == uid then
			return k
		end
	end
	return 0
end

local function voltar(f: any, k: number)
	carregar(f, k)
	ligar(f)
end

local FAZER = ModuloRobos.FAZER
function FAZER.pegar_bateria(_dono: any, quem: any): string?
	quem.mao.item, quem.mao.n = "bateria", 1
	return nil
end
function FAZER.devolver_bateria(_dono: any, quem: any): string?
	quem.mao.item, quem.mao.n = nil, 0
	return nil
end
-- Um amigo saiu do lote com a bateria na mão: ela volta para o carregador.
function ModuloRobos.devolver(_f: any, mao: any)
	if mao.item == "bateria" then
		mao.item, mao.n = nil, 0
	end
end
-- a usada volta sozinha para o carregador e recarrega de graça
function FAZER.trocar_bateria(dono: any, quem: any, uid: string): string?
	quem.mao.item, quem.mao.n = nil, 0
	voltar(dono, robo(uid))
	return nil
end
function FAZER.dar_corda(dono: any, _quem: any, uid: string): string?
	voltar(dono, robo(uid))
	return nil
end

-- Abre o joguinho dos parafusos no aparelho de quem apertou. Robô consertado só em robos_conserto.
function FAZER.consertar_robo(dono: any, quem: any, uid: string, agora: number): string?
	local k = robo(uid)
	local q, antes = dono.x.robos.r[k], quem.x.conserto
	local denovo = antes and antes.dono == dono and antes.k == k and antes.vez == q.vez
	if not denovo then
		quem.x.conserto = { dono = dono, k = k, vez = q.vez, desde = agora }
	end
	api.mandar(quem, { conserto = { k = k, vez = q.vez } })
	return if denovo then "robots.fixing" else nil -- abrir de novo não conta como mais um trabalho
end

-- Acabou o joguinho. Confere se é a mesma parada, se a pessoa está ali e se deu tempo de apertar tudo.
function ModuloRobos.PEDIDOS.robos_conserto(f: any): (string?, any?)
	local c = f.x.conserto
	local dono = c and c.dono
	local q = dono and api.fichas[dono.jogador] == dono and dono.lote and api.onde(f) == dono and dono.x.robos.r[c.k]
	if not q or not q.parado or q.tipo ~= "defeito" or q.vez ~= c.vez then
		f.x.conserto = nil
		return "job.moved"
	end
	local raiz = f.jogador.Character and f.jogador.Character:FindFirstChild("HumanoidRootPart")
	local onde = raiz and Mapa.noLote(dono.lote, raiz.Position)
	if not onde or (onde.X - q.x) ^ 2 + (onde.Z - q.z) ^ 2 > LONGE * LONGE then
		return "job.moved"
	elseif dono.x.robos.agora - c.desde < RegrasRobos.CONSERTO then
		return "robots.fixing"
	end
	f.x.conserto = nil
	voltar(dono, c.k)
	return nil
end

return ModuloRobos
