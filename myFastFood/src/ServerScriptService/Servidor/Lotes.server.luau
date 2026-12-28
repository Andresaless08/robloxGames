-- Quem é dono de cada lote, o dinheiro, a fama, o inventário, o que cada um leva na mão, os pedidos de
-- construção, de compra e de trabalho, o salvamento, e o relógio dos salões, das cozinhas e das equipes.
-- O aparelho só pede: aqui se confere dono, lugar, limite e preço. Nada se vende: o que sai volta ao inventário.
-- Salva a cada minuto, ao sair e quando o servidor fecha (Salvo prepara, Perfil grava).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))
local Textos = require(Compartilhado:WaitForChild("Textos"))
local Cozinha = require(script.Parent:WaitForChild("Cozinha"))
local Equipe = require(script.Parent:WaitForChild("Equipe"))
local Figurantes = require(script.Parent:WaitForChild("Figurantes"))
local Obra = require(script.Parent:WaitForChild("Obra"))
local Perfil = require(script.Parent:WaitForChild("Perfil"))
local Salao = require(script.Parent:WaitForChild("Salao"))
local Salvo = require(script.Parent:WaitForChild("Salvo"))

local SALVAR = 60 -- segundos entre um salvamento e outro

local remotos = Instance.new("Folder")
remotos.Name = "Remotos"
local Pedir = Instance.new("RemoteFunction")
Pedir.Name = "Pedir"
Pedir.Parent = remotos
local Estado = Instance.new("RemoteEvent")
Estado.Name = "Estado"
Estado.Parent = remotos

-- Conta a todos os aparelhos o que mudou em cada lote, em pacotes numerados. Quem entra depois pede
-- o retrato de agora. No aparelho, quem recebe é Cliente/Canal.
local function novoCanal(nome: string)
	local remoto = Instance.new("RemoteEvent")
	remoto.Name = nome
	remoto.Parent = remotos
	local canal = {}
	local agora, pacote, numeroDoPacote = {}, {}, 0
	for lote = 1, Mapa.LOTES do
		agora[lote] = {}
	end
	function canal.por(lote: number, chave: string, valor: any)
		agora[lote][chave] = valor
		table.insert(pacote, { lote, chave, valor or false })
	end
	function canal.aviso(lote: number, chave: string, valor: any) -- só passa, não fica no retrato
		table.insert(pacote, { lote, chave, valor })
	end
	function canal.limpar(lote: number)
		for chave in table.clone(agora[lote]) do
			canal.por(lote, chave, nil)
		end
	end
	function canal.enviar()
		if #pacote > 0 then
			numeroDoPacote += 1
			remoto:FireAllClients(numeroDoPacote, pacote)
			pacote = {}
		end
	end
	function canal.retrato()
		canal.enviar()
		local lista = {}
		for lote, doLote in agora do
			for chave, valor in doLote do
				table.insert(lista, { lote, chave, valor })
			end
		end
		return numeroDoPacote, lista
	end
	return canal
end
local canais = { Gente = novoCanal("Gente"), Cozinha = novoCanal("Cozinha") }
remotos.Parent = ReplicatedStorage

type Ficha = {
	lote: number?,
	planta: any,
	obra: any,
	salao: any,
	cozinha: any,
	turma: any, -- os funcionários do campo, do gado e da cozinha
	d: Salvo.Dados, -- tudo o que se salva; antes de ler da nuvem, são só os números do começo
	pronto: boolean?, -- já leu da nuvem: só depois disso pode pegar lote, e só depois disso grava
	perdeu: boolean?, -- outro servidor assumiu os dados: aqui não grava mais
	salvo: number, -- quando salvou
	onde: Vector3?, -- onde fez o último trabalho, para a Agility
	mao: Tarefas.Mao, -- um tipo de item por vez
	ocupado: boolean?, -- no meio de uma tarefa demorada
	ultima: number, -- quando fez a última tarefa
	presos: { string },
	pedidos: number,
	janela: number,
	acabando: boolean?,
}
local fichas: { [Player]: Ficha } = {}
local donos: { [number]: Player } = {}

------------------------------------------------------------------ salão e cozinha

-- O que o dono precisa resolver para funcionar: código do texto (e o objeto que falta), ou false.
local PRECISA = { "mill", "dough", "oven", "rack", "pen", "grinder", "fridge", "fryer" }
local function dica(f: Ficha): any
	if not f.salao then
		return false
	end
	local codigo = f.salao:dica()
	if codigo then
		return { codigo }
	end
	for _, id in PRECISA do
		if Planta.contar(f.planta, id) == 0 then
			return { "kitchen.missing", id }
		end
	end
	return false
end

local function fama(f: Ficha): number
	return Progresso.fama(f.d.passo)
end

-- em cima do restaurante, para todos verem
local function mostrarFama(f: Ficha)
	workspace.Map["Lot" .. f.lote :: number]:SetAttribute("Fama", fama(f))
end

local function ganhar(jogador: Player, f: Ficha, valor: number, xp: number)
	local d = f.d
	local antes = d.passo
	d.dinheiro += valor
	d.ganho += valor
	d.passo, d.xpFama = Progresso.somarFama(antes, d.xpFama, xp)
	Estado:FireClient(jogador, { dinheiro = d.dinheiro, passo = d.passo, xpFama = d.xpFama })
	if d.passo ~= antes then
		f.salao.fama = fama(f)
		mostrarFama(f)
	end
end

local function abrir(jogador: Player, f: Ficha, numero: number)
	local agora = workspace:GetServerTimeNow()
	f.salao = Salao.novo(f.planta, f.presos, fama(f), agora, {
		sorteio = math.random,
		boneco = Figurantes.sortear,
		emitir = function(uid, cena)
			canais.Gente.por(numero, uid, cena)
		end,
		pagar = function(valor, x, z, xp)
			valor = math.floor(valor * (1 + Catalogo.bonus(f.planta.objetos) / 100) + 0.5)
			canais.Gente.aviso(numero, "$", { valor, x, z })
			ganhar(jogador, f, valor, xp)
		end,
		lanches = function()
			return f.cozinha.e.k.lanches
		end,
		pegar = function(n)
			return f.cozinha:pegarLanches(n)
		end,
		devolver = function(n)
			f.cozinha:devolverLanches(n)
		end,
	}, f.d.equipe.salon)
	f.cozinha = Cozinha.nova(f.planta, f.salao.preso, f.salao.balcoes, agora, {
		emitir = function(chave, valor)
			canais.Cozinha.por(numero, chave, valor)
		end,
		dinheiro = function()
			return f.d.dinheiro
		end,
		niveis = f.d.niveis,
		equipe = f.d.equipe,
	}, f.d.cozinha)
	f.turma = Equipe.nova(f.cozinha, f.planta, f.salao.preso, {
		emitir = function(uid, cena)
			canais.Gente.por(numero, uid, cena)
		end,
		gastar = function(valor)
			if f.d.dinheiro < valor then
				return false
			end
			f.d.dinheiro -= valor
			Estado:FireClient(jogador, { dinheiro = f.d.dinheiro })
			return true
		end,
		podeComprar = function()
			return f.d.bezerros and Progresso.liberou(fama(f), Progresso.FAMA_BEZERRO) and f.d.dinheiro >= Numeros.precoBezerro + Progresso.RESERVA
		end,
	})
	for area, nivel in f.d.equipe do
		f.turma:contratar(area, nivel, agora)
	end
end

Figurantes.iniciar()

------------------------------------------------------------------

local function avisar(jogador: Player)
	local f = fichas[jogador]
	if f then
		local d = f.d
		Estado:FireClient(jogador, {
			tudo = true, -- os outros avisos trazem só o que mudou
			lote = f.lote,
			pronto = f.pronto,
			planta = f.planta,
			dinheiro = d.dinheiro,
			passo = d.passo,
			xpFama = d.xpFama,
			niveis = d.niveis,
			equipe = d.equipe,
			forca = d.forca,
			agilidade = d.agilidade,
			bezerros = d.bezerros,
			estoque = d.estoque,
			comprados = d.comprados,
			presos = f.presos,
			dica = dica(f),
		})
	end
end

-- telhado e caminhos são refeitos uma vez só quando chegam vários pedidos seguidos
local function acabar(jogador: Player)
	local f = fichas[jogador]
	if f.acabando then
		return
	end
	f.acabando = true
	task.delay(0.15, function()
		f.acabando = nil
		if fichas[jogador] == f and f.lote then
			f.obra:acabamento(f.planta)
			f.presos = Planta.semCaminho(f.planta)
			local agora = workspace:GetServerTimeNow()
			f.salao:mudou(f.presos, agora)
			f.cozinha:medir(f.planta, f.salao.preso, f.salao.balcoes, agora)
			f.turma:mudou(f.salao.preso, agora)
			avisar(jogador)
		end
	end)
end

------------------------------------------------------------------ pegar e devolver o lote

local mapa = workspace:WaitForChild("Map")
local placas: { [number]: Model } = {} -- a placa FREE LOT de cada lote

local function nomeDoLote(numero: number, jogador: Player?)
	for _, d in mapa["Lot" .. numero]:GetDescendants() do
		if d:IsA("TextLabel") and d.Name == "lot.number" then
			d:SetAttribute("name", if jogador then jogador.DisplayName else nil)
			d:SetAttribute("Texto", if jogador then "lot.owner" else "lot.number")
		end
	end
end

local function pegar(jogador: Player, numero: number)
	local f = fichas[jogador]
	if not f or not f.pronto or f.lote or donos[numero] then
		return
	end
	donos[numero], f.lote = jogador, numero
	placas[numero].Parent = nil
	nomeDoLote(numero, jogador)
	f.d.planta = f.d.planta or Planta.inicial()
	f.planta = f.d.planta
	f.obra = Obra.nova(numero)
	f.obra:tudo(f.planta)
	f.presos = Planta.semCaminho(f.planta)
	abrir(jogador, f, numero)
	mostrarFama(f)
	avisar(jogador)
end

------------------------------------------------------------------ salvar

-- Tudo como está agora, numa cópia separada.
local function retrato(f: Ficha): any
	local d = f.d
	if not f.lote then
		return Salvo.copiar(d)
	end
	local maos = f.turma:maos()
	table.insert(maos, f.mao)
	if f.salao.garcom then
		table.insert(maos, { item = "lanche", n = f.salao.garcom.mao or 0 })
	end
	d.cozinha = f.cozinha:guardar(maos)
	local copia = Salvo.copiar(d)
	-- quem está comendo pagaria daqui a pouco
	local valor, xp = f.salao:aReceber()
	copia.dinheiro += valor
	copia.ganho += valor
	copia.passo, copia.xpFama = Progresso.somarFama(copia.passo, copia.xpFama, xp)
	return copia
end

-- Espera a nuvem. Saindo, tenta mais vezes.
local function salvar(jogador: Player, f: Ficha, sair: boolean)
	if not f.pronto or f.perdeu then
		return
	end
	f.salvo = os.clock()
	local dados = retrato(f)
	for vez = 1, if sair then 5 else 1 do
		local resposta = Perfil.gravar(jogador.UserId, dados, sair)
		if resposta == "ok" then
			return
		elseif resposta == "perdeu" then
			f.perdeu = true
			warn(`{jogador.UserId}: outro servidor assumiu os dados; este não grava mais`)
			if not sair then
				jogador:Kick(Textos.t("save.other_server", Textos.idiomaDe(jogador.LocaleId)))
			end
			return
		end
		if sair then
			task.wait(2 * vez)
		end
	end
	warn(`{jogador.UserId}: não deu para salvar agora`)
end

for numero = 1, Mapa.LOTES do
	local placa = mapa:WaitForChild("Lot" .. numero):WaitForChild("FreeSign")
	placas[numero] = placa
	placa:FindFirstChildWhichIsA("ProximityPrompt", true).Triggered:Connect(function(jogador)
		pegar(jogador, numero)
	end)
end

local saindo: { [number]: boolean } = {} -- [UserId] = ainda gravando a saída

-- Agility: mais rápido a cada nível
local function andar(jogador: Player, f: Ficha)
	local humanoide = jogador.Character and jogador.Character:WaitForChild("Humanoid", 10)
	if humanoide then
		(humanoide :: Humanoid).WalkSpeed = Progresso.andar(f.d.agilidade)
	end
end

local function entrou(jogador: Player)
	if fichas[jogador] then
		return
	end
	local f: Ficha = {
		d = Salvo.ler(nil),
		salvo = os.clock(),
		presos = {},
		mao = { n = 0 },
		ultima = 0,
		pedidos = 0,
		janela = 0,
	}
	fichas[jogador] = f
	jogador.CharacterAdded:Connect(function()
		f.onde = nil
		andar(jogador, f)
	end)
	avisar(jogador)
	-- lê o que salvou; enquanto a nuvem não responde, tenta de novo e não deixa pegar lote
	while fichas[jogador] == f do
		if saindo[jogador.UserId] then -- saiu e voltou para o mesmo servidor: primeiro termina de gravar
			task.wait(0.2)
			continue
		end
		local resposta, dados = Perfil.ler(jogador.UserId)
		if resposta == "ok" then
			if fichas[jogador] ~= f then -- saiu enquanto lia: devolve a vez, sem mudar nada
				Perfil.gravar(jogador.UserId, dados, true)
				return
			end
			f.d, f.pronto, f.salvo = Salvo.ler(dados), true, os.clock()
			andar(jogador, f)
			avisar(jogador)
			return
		end
		task.wait(if resposta == "ocupado" then 5 else 8)
	end
end
Players.PlayerAdded:Connect(entrou)
for _, jogador in Players:GetPlayers() do
	task.spawn(entrou, jogador)
end

local gravando = 0 -- quantos ainda estão salvando ao sair
local function saiu(jogador: Player)
	local f = fichas[jogador]
	fichas[jogador] = nil
	if not f then
		return
	end
	gravando += 1
	saindo[jogador.UserId] = true
	task.spawn(function() -- o retrato é tirado já, antes de limpar o lote
		pcall(salvar, jogador, f, true)
		gravando -= 1
		saindo[jogador.UserId] = nil
	end)
	if f.lote then
		f.salao:limpar()
		f.turma:limpar()
		canais.Cozinha.limpar(f.lote)
		f.obra:limpar()
		donos[f.lote] = nil
		nomeDoLote(f.lote, nil)
		mapa["Lot" .. f.lote]:SetAttribute("Fama", nil)
		placas[f.lote].Parent = mapa["Lot" .. f.lote]
	end
end
Players.PlayerRemoving:Connect(saiu)

-- O servidor vai fechar: salva todos e espera (a Roblox dá 30 segundos).
game:BindToClose(function()
	for jogador in table.clone(fichas) do
		saiu(jogador)
	end
	local fim = os.clock() + 27
	while gravando > 0 and os.clock() < fim do
		task.wait(0.1)
	end
end)

------------------------------------------------------------------ pedidos do dono

local function guardar(f: Ficha, id: string)
	f.d.estoque[id] = (f.d.estoque[id] or 0) + 1
end

-- Usa o do inventário; se não tem, compra. Devolve o código do texto quando não dá.
local function gastar(f: Ficha, id: string): (string?, { [string]: any }?)
	local d = f.d
	if (d.estoque[id] or 0) > 0 then
		d.estoque[id] -= 1
		return nil
	end
	local precisa = Catalogo.porId[id].fama
	if not Progresso.liberou(fama(f), precisa) then
		return "build.need_fame", { n = string.format("%.1f", precisa or 0) }
	end
	local limite = Catalogo.limite(id, fama(f))
	if limite and Planta.contar(f.planta, id) >= limite then
		return "build.limit"
	end
	local preco = Catalogo.preco(id, d.comprados[id] or 0)
	if d.dinheiro < preco then
		return "build.no_money", { n = preco }
	end
	d.dinheiro -= preco
	d.comprados[id] = (d.comprados[id] or 0) + 1
	return nil
end

-- Paga uma melhoria ou um funcionário, se a fama e o dinheiro dão.
local function pagar(f: Ficha, oferta: { preco: number, fama: number }?): (string?, { [string]: any }?)
	if not oferta then
		return "build.max"
	elseif not Progresso.liberou(fama(f), oferta.fama) then
		return "build.need_fame", { n = string.format("%.1f", oferta.fama) }
	elseif f.d.dinheiro < oferta.preco then
		return "build.no_money", { n = oferta.preco }
	end
	f.d.dinheiro -= oferta.preco
	return nil
end

local ACOES: { [string]: (Ficha, any, any, any, any) -> (string?, { [string]: any }?) } = {}

function ACOES.parede(f, chave, id)
	local problema = Planta.problemaParede(f.planta, chave, id)
	if problema then
		return problema
	end
	local falta, valores = gastar(f, id)
	if falta then
		return falta, valores
	end
	if f.planta.paredes[chave] then
		guardar(f, f.planta.paredes[chave])
	end
	f.planta.paredes[chave] = id
	f.obra:parede(chave, id)
	return nil
end

function ACOES.piso(f, chave, id)
	local problema = Planta.problemaPiso(f.planta, chave, id)
	if problema then
		return problema
	end
	local falta, valores = gastar(f, id)
	if falta then
		return falta, valores
	end
	if f.planta.pisos[chave] then
		guardar(f, f.planta.pisos[chave])
	end
	f.planta.pisos[chave] = id
	f.obra:piso(chave, id)
	return nil
end

local function montar(id: any, x: any, z: any, giro: any): Planta.Objeto?
	if not (Planta.numeroBom(x) and Planta.numeroBom(z) and Planta.numeroBom(giro)) then
		return nil
	end
	local a, b, c = Planta.encaixar(x, z, giro)
	return { id = id, x = a, z = b, giro = c }
end

function ACOES.objeto(f, id, x, z, giro)
	local o = montar(id, x, z, giro)
	local problema = if o then Planta.problemaObjeto(f.planta, o) else "build.bad_place"
	if problema or not o then
		return problema
	end
	local falta, valores = gastar(f, id)
	if falta then
		return falta, valores
	end
	f.obra:objeto(Planta.por(f.planta, id, o.x, o.z, o.giro), o)
	return nil
end

function ACOES.mover(f, uid, x, z, giro)
	local antes = type(uid) == "string" and f.planta.objetos[uid]
	if not antes then
		return "build.bad_place"
	end
	local o = montar(antes.id, x, z, giro)
	local problema = if o then Planta.problemaObjeto(f.planta, o, uid) else "build.bad_place"
	if problema or not o then
		return problema
	end
	f.planta.objetos[uid] = o
	f.obra:objeto(uid, o)
	return nil
end

function ACOES.tirar(f, tipo, chave)
	local lista = if tipo == "parede" then f.planta.paredes elseif tipo == "piso" then f.planta.pisos elseif tipo == "objeto" then f.planta.objetos else nil
	local antes = lista and type(chave) == "string" and lista[chave]
	if not lista or not antes then
		return "build.bad_place"
	end
	guardar(f, if tipo == "objeto" then antes.id else antes)
	lista[chave] = nil
	f.obra:apagar(tipo, chave)
	return nil
end

------------------------------------------------------------------ melhorias e funcionários

-- como ACOES, mas não mexem na planta: não precisa refazer telhado nem caminhos
local COMPRAS: { [string]: (Ficha, any) -> (string?, { [string]: any }?) } = {}

function COMPRAS.melhorar(f, chave)
	local existe = false
	for _, m in Progresso.MELHORIAS do
		existe = existe or m.chave == chave
	end
	if not existe then
		return "build.bad_place"
	end
	local problema, valores = pagar(f, Progresso.melhoria(f.d.niveis, chave))
	if not problema then
		f.d.niveis[chave] = Progresso.nivel(f.d.niveis, chave) + 1
		f.cozinha:melhorou()
	end
	return problema, valores
end

-- Contrata quem ainda não trabalha na área; se já trabalha, sobe o nível.
function COMPRAS.contratar(f, area)
	local existe = false
	for _, a in Progresso.AREAS do
		existe = existe or a.area == area
	end
	if not existe then
		return "build.bad_place"
	end
	local equipe = f.d.equipe
	local problema, valores = pagar(f, if equipe[area] then Progresso.treinar(equipe, area) else Progresso.contratar(equipe))
	if not problema then
		equipe[area] = (equipe[area] or 0) + 1
		local agora = workspace:GetServerTimeNow()
		if area == "salon" then
			f.salao:contratar(equipe[area], agora)
		else
			f.turma:contratar(area, equipe[area], agora)
		end
		f.cozinha:melhorou() -- os aparelhos veem quem já trabalha
	end
	return problema, valores
end

function COMPRAS.bezerros(f, liga)
	f.d.bezerros = liga == true
	return nil
end

------------------------------------------------------------------ trabalhar: colher, assar, servir...

-- Skills: Strength cresce com o que se entrega; Agility, com o que se anda entre um trabalho e outro.
local ENTREGAS = { guardar_trigo = true, por_farinha = true, por_milho = true, moer = true, servir = true }
local function praticar(jogador: Player, f: Ficha, tarefa: string, onde: Vector3, entregou: number)
	local d = f.d
	if ENTREGAS[tarefa] then
		d.forca += entregou * Progresso.XP_POR_ITEM
	end
	if f.onde then
		local antes = Progresso.skill(d.agilidade)
		d.agilidade += math.min(Progresso.STUDS_MAXIMO, (onde - f.onde).Magnitude) * Progresso.XP_POR_STUD
		if Progresso.skill(d.agilidade) ~= antes then
			task.spawn(andar, jogador, f)
		end
	end
	f.onde = onde
	Estado:FireClient(jogador, { forca = d.forca, agilidade = d.agilidade })
end

local LONGE = Tarefas.ALCANCE + 4 -- um pouco mais que no aparelho, por causa do atraso da internet
local ENTRE = 0.2 -- segundos entre uma tarefa e outra

local function mostrarMao(jogador: Player, mao: Tarefas.Mao)
	jogador:SetAttribute("Item", mao.item or "")
	jogador:SetAttribute("Quantidade", mao.n)
end

local function lugar(jogador: Player, f: Ficha): Vector3?
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	return raiz and Mapa.noLote(f.lote :: number, (raiz :: BasePart).Position) or nil
end

-- O gesto: quem desenha é o aparelho de cada um (Cliente/Gestos).
local function gesto(jogador: Player, nome: string, item: string?, alvo: Vector3, segundos: number)
	local boneco = jogador.Character
	if boneco then
		boneco:SetAttribute("Gesto", nome)
		boneco:SetAttribute("GestoItem", item or "")
		boneco:SetAttribute("GestoAlvo", alvo)
		boneco:SetAttribute("GestoSegundos", segundos)
		boneco:SetAttribute("GestoVez", (boneco:GetAttribute("GestoVez") or 0) + 1) -- por último: é o que o aparelho espera
	end
end

-- `uid` é o objeto da planta, ou "dock". Se demora, a resposta só volta no fim.
local function usar(jogador: Player, f: Ficha, uid: any): (boolean, string?, { [string]: any }?)
	if f.ocupado or not f.lote or type(uid) ~= "string" or os.clock() - f.ultima < ENTRE then
		return false
	end
	local cabe = Progresso.carrega(f.d.forca)
	local function qual(): (string?, Vector3?, Vector3?)
		local o = f.planta.objetos[uid]
		local onde = lugar(jogador, f)
		if not onde or not (o or uid == "dock") then
			return nil
		end
		local x1, x2, z1, z2 = Tarefas.DOCA.x, Tarefas.DOCA.x, Tarefas.DOCA.z, Tarefas.DOCA.z
		if o then
			x1, x2, z1, z2 = Planta.areaObjeto(o)
		end
		local perto = Vector3.new(math.clamp(onde.X, x1, x2), onde.Y, math.clamp(onde.Z, z1, z2))
		if (perto - onde).Magnitude > LONGE then
			return nil
		end
		return Tarefas.qual(f.cozinha.e, if o then o.id else "dock", uid, f.mao, cabe), onde, perto
	end
	local tarefa, onde, perto = qual()
	if not tarefa or not onde or not perto then
		return false
	end
	local dados = Tarefas.LISTA[tarefa]
	gesto(jogador, dados.gesto, f.mao.item, Mapa.lote(f.lote) * perto, dados.segundos or 0.6)
	if dados.segundos then
		f.ocupado = true
		task.wait(dados.segundos)
		f.ocupado = nil
		if fichas[jogador] ~= f then
			return false
		end
		-- saiu do lugar, ou alguém fez antes: não vale
		local outra, agora = qual()
		if outra ~= tarefa or (agora :: Vector3 - onde).Magnitude > 3 then
			return false, "job.moved"
		end
	end
	f.ultima = os.clock()
	local agora = workspace:GetServerTimeNow()
	local levava = f.mao.n
	local problema, valores = f.cozinha:fazer(tarefa, uid, f.mao, cabe, agora, {
		gastar = function(valor)
			if f.d.dinheiro < valor then
				return false
			end
			f.d.dinheiro -= valor
			Estado:FireClient(jogador, { dinheiro = f.d.dinheiro })
			return true
		end,
		servir = function(mesa, n)
			return f.salao:servir(mesa, n, agora)
		end,
		limpar = function(mesa)
			f.salao:limparMesa(mesa)
		end,
	})
	mostrarMao(jogador, f.mao)
	if not problema then
		praticar(jogador, f, tarefa, onde, math.max(0, levava - f.mao.n))
	end
	return problema == nil, problema, valores
end

------------------------------------------------------------------ a porta de entrada dos pedidos

-- Resposta: true, ou false com o código do texto e os valores dele.
Pedir.OnServerInvoke = function(jogador: Player, acao: any, a: any, b: any, c: any, d: any)
	local f = fichas[jogador]
	if not f then
		return false, "build.bad_place"
	end
	-- no máximo 60 pedidos por segundo
	local agora = os.clock()
	if agora - f.janela > 1 then
		f.janela, f.pedidos = agora, 0
	end
	f.pedidos += 1
	if f.pedidos > 60 then
		return false, "build.bad_place"
	end
	if acao == "retrato" then
		local canal = type(a) == "string" and canais[a]
		if canal then
			return canal.retrato()
		end
		return false
	end
	if acao == "usar" then
		return usar(jogador, f, a)
	end
	if acao == "largar" then
		if f.ocupado then
			return false
		end
		f.mao = { n = 0 }
		mostrarMao(jogador, f.mao)
		return true
	end
	if acao == "estado" then
		avisar(jogador)
		return true
	end
	if acao == "camera" then
		-- construindo, a parede entre a câmera e o jogador fica transparente em vez de empurrar a câmera
		jogador.DevCameraOcclusionMode = if a == true then Enum.DevCameraOcclusionMode.Invisicam else Enum.DevCameraOcclusionMode.Zoom
		return true
	end
	local compra = type(acao) == "string" and COMPRAS[acao]
	if compra and f.lote then
		local problema, valores = compra(f, a)
		if problema then
			return false, problema, valores
		end
		avisar(jogador)
		return true
	end
	local faz = type(acao) == "string" and ACOES[acao]
	if not f.lote or not faz then
		return false, "build.bad_place"
	end
	local problema, valores = faz(f, a, b, c, d)
	if problema then
		return false, problema, valores
	end
	avisar(jogador)
	acabar(jogador)
	return true
end

------------------------------------------------------------------ o relógio

while true do
	task.wait(0.1)
	local agora = workspace:GetServerTimeNow()
	for jogador, f in fichas do
		if f.pronto and os.clock() - f.salvo > SALVAR then
			task.spawn(salvar, jogador, f, false)
		end
		if f.salao then
			-- um erro em um restaurante não para os outros
			local ok, erro = pcall(function()
				f.cozinha:passo(agora)
				f.turma:passo(agora)
				f.salao:passo(agora)
				f.cozinha:verMesas(f.salao:mesasAgora())
				f.cozinha:enviar()
			end)
			if not ok then
				warn("Lote " .. tostring(f.lote) .. ": " .. tostring(erro))
			end
		end
	end
	canais.Gente.enviar()
	canais.Cozinha.enviar()
end
