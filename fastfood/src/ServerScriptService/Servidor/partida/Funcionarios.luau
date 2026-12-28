-- Ajudantes contratados: cada um anda pelo mapa fazendo uma parte do trabalho.
-- Pegam e deixam as coisas no mesmo estoque que os jogadores, sempre com o que houver
-- na hora em que chegam. Números em Config.Funcionarios; uniformes em Uniformes.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Estado = require(script.Parent.Estado)
local Economia = require(script.Parent.Economia)
local Fazenda = require(script.Parent.Fazenda)
local Cozinha = require(script.Parent.Cozinha)
local Clientes = require(script.Parent.Clientes)
local Salao = require(script.Parent.Salao)
local Transporte = require(script.Parent.Transporte)
local Carregar = require(script.Parent.Carregar)
local Rotulos = require(script.Parent.Rotulos)
local Uniformes = require(script.Parent.Uniformes)
local Gestos = require(script.Parent.Gestos)
local Vagas = require(script.Parent.Vagas)
local Sons = require(script.Parent.Sons)

local Funcionarios = {}

local regras = Config.Funcionarios
local ESTOQUE_BASTA = 20 -- com tanto pronto, o ajudante para de trazer mais
local SANDUICHES_BASTA = 12
local CHAO = 0.2 -- altura do piso

type Ajudante = {
	area: string,
	indice: number, -- lugar na lista da área
	papel: string, -- a tarefa preferida (e o uniforme)
	nivel: number,
	vivo: boolean,
	modelo: Model?,
	item: string?,
	quantos: number,
	andando: AnimationTrack?,
	parado: AnimationTrack?,
}

local contratados: { [string]: { Ajudante } } = {} -- por área, na ordem em que entraram

local NOMES = {
	limpeza = "Limpeza",
	atendente = "Atendente",
	trigo = "Agricultor de trigo",
	padeiro = "Padeiro",
	milho = "Agricultor de milho",
	vaqueiro = "Vaqueiro",
	chapeiro = "Chapeiro",
	montador = "Montador",
}
local pasta: Folder
local lados: { [BasePart]: Vector3 } = {} -- o lado de cada estação por onde se chega

local function marcado(tag: string): BasePart
	return CollectionService:GetTagged(tag)[1] :: BasePart
end

-- O que o nível dá: quanto se leva e a rapidez.
local function doNivel(a: Ajudante)
	return regras.niveis[a.nivel]
end

-- A tela da equipe lê daqui: quantos há em cada área e o nível de cada um.
local function publicar()
	for _, area in regras.ordem do
		local lista = contratados[area]
		Estado.v["fn_" .. area] = #lista
		for i = 1, regras.areas[area].max do
			Estado.v[`fnivel_{area}_{i}`] = if lista[i] then lista[i].nivel else 0
		end
	end
end

local function rotular(a: Ajudante)
	local raiz = a.modelo and a.modelo.PrimaryPart
	if raiz then
		local nome, nivel = NOMES[a.papel], a.nivel
		local texto = if nivel > 1 then `{nome} • nível {nivel}` else nome
		Rotulos.placa(raiz, texto, { largura = 150, altura = 20, subir = 4.2, distancia = 30 })
	end
end

------------------------------------------------------------------ Andar

local function noChao(p: Vector3): Vector3
	return Vector3.new(p.X, CHAO, p.Z)
end

local function animar(a: Ajudante, andando: boolean)
	local tocar = if andando then a.andando else a.parado
	local parar = if andando then a.parado else a.andando
	if parar and parar.IsPlaying then
		parar:Stop(0.2)
	end
	if tocar and not tocar.IsPlaying then
		tocar:Play(0.2)
	end
end

-- Espera respeitando o botão de acelerar o tempo. Devolve false se foi dispensado.
local function esperar(a: Ajudante, segundos: number): boolean
	task.wait(segundos / (Estado.v.escala or 1))
	return a.vivo
end

local function caminho(de: Vector3, ate: Vector3): { Vector3 }?
	local percurso = PathfindingService:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false })
	local ok = pcall(function()
		percurso:ComputeAsync(de + Vector3.new(0, 2, 0), ate + Vector3.new(0, 2, 0))
	end)
	if not ok or percurso.Status ~= Enum.PathStatus.Success then
		return nil
	end
	local pontos = {}
	for _, ponto in percurso:GetWaypoints() do
		table.insert(pontos, noChao(ponto.Position))
	end
	return pontos
end

-- Anda até o ponto pelo caminho calculado (em linha reta se não houver caminho).
local function andarAte(a: Ajudante, destino: Vector3, pontos: { Vector3 }?): boolean
	-- dispensado enquanto o caminho era calculado: o boneco já não existe
	if not a.vivo then
		return false
	end
	local modelo = a.modelo :: Model
	destino = noChao(destino)
	local atual = noChao(modelo:GetPivot().Position)
	if (destino - atual).Magnitude < 1 then
		animar(a, false)
		return a.vivo
	end
	local lista = pontos or caminho(atual, destino) or {}
	table.insert(lista, destino)
	animar(a, true)
	for _, ponto in lista do
		while a.vivo do
			local posicao = noChao(modelo:GetPivot().Position)
			local falta = ponto - posicao
			if falta.Magnitude < 0.05 then
				break
			end
			local passo = regras.velocidade * doNivel(a).rapidez * (Estado.v.escala or 1) * task.wait()
			local nova = if falta.Magnitude <= passo then ponto else posicao + falta.Unit * passo
			modelo:PivotTo(CFrame.lookAlong(nova, falta.Unit))
		end
		if not a.vivo then
			return false
		end
	end
	animar(a, false)
	return true
end

local paredes = RaycastParams.new()
paredes.FilterType = Enum.RaycastFilterType.Include

-- Há parede entre este ponto e a estação? (um lado da fritadeira fica fora do prédio)
local function atrasDaParede(de: Vector3, parte: BasePart): boolean
	paredes.FilterDescendantsInstances = CollectionService:GetTagged("ParedeSome")
	local origem = Vector3.new(de.X, 2, de.Z)
	local ate = Vector3.new(parte.Position.X, 2, parte.Position.Z)
	return workspace:Raycast(origem, ate - origem, paredes) ~= nil
end

-- Chega ao lado de uma estação: tenta os quatro lados, o mais perto primeiro.
local function irAte(a: Ajudante, parte: BasePart): boolean
	local atual = noChao((a.modelo :: Model):GetPivot().Position)
	local guardado = lados[parte]
	if guardado then
		local ok = andarAte(a, guardado, nil)
		if ok then
			(a.modelo :: Model):PivotTo(CFrame.lookAt(guardado, noChao(parte.Position)))
		end
		return ok
	end
	local candidatos = {}
	local mundo = parte.CFrame:VectorToWorldSpace(parte.Size)
	local x, z = math.min(math.abs(mundo.X) / 2, 8) + 2, math.min(math.abs(mundo.Z) / 2, 8) + 2
	for _, lado in { Vector3.new(0, 0, -z), Vector3.new(0, 0, z), Vector3.new(-x, 0, 0), Vector3.new(x, 0, 0) } do
		local ponto = noChao(parte.Position + lado)
		if not atrasDaParede(ponto, parte) then
			table.insert(candidatos, ponto)
		end
	end
	if #candidatos == 0 then
		table.insert(candidatos, noChao(parte.Position + Vector3.new(0, 0, z)))
	end
	table.sort(candidatos, function(p, q)
		return (p - atual).Magnitude < (q - atual).Magnitude
	end)
	for _, candidato in candidatos do
		local pontos = caminho(atual, candidato)
		if pontos then
			-- estação fixa: o mesmo lado serve sempre (campos e vacas também não se mexem muito)
			lados[parte] = candidato
			local ok = andarAte(a, candidato, pontos)
			if ok then
				(a.modelo :: Model):PivotTo(CFrame.lookAt(candidato, noChao(parte.Position)))
			end
			return ok
		end
	end
	return andarAte(a, candidatos[1], nil)
end

------------------------------------------------------------------ Mãos

local function segurar(a: Ajudante, item: string?, quantos: number)
	a.item = if quantos > 0 then item else nil
	a.quantos = if quantos > 0 then quantos else 0
	if a.modelo then
		Carregar.empilhar(a.modelo, a.item, a.quantos)
	end
end

-- Deixa o que leva no lugar certo do estoque.
local function largar(a: Ajudante, destino: BasePart?)
	local item, quantos = a.item, a.quantos
	if not item then
		return
	end
	segurar(a, nil, 0)
	local v = Estado.v
	if item == "trigo" then
		v.trigoNoMoinho += quantos
	elseif item == "milho" then
		Fazenda.porNoCocho(quantos, destino)
	elseif item == "carne" then
		v.carneNoMoedor += quantos
	elseif item == "farinha" then
		v.farinhaNaMesa += quantos
	else
		v[item] += quantos
	end
end

-- Tira de um estoque o que couber nas mãos.
local function pegarDoEstoque(a: Ajudante, nome: string, item: string)
	local quantos = math.min(doNivel(a).leva, Estado.v[nome])
	if quantos > 0 then
		Estado.v[nome] -= quantos
		segurar(a, item, quantos)
	end
end

-- Faz o gesto virado para a peça e espera terminar. Devolve false se foi dispensado.
local function fazer(a: Ajudante, gesto: string, parte: BasePart, segundos: number, item: string?): boolean
	local duracao = segundos / doNivel(a).rapidez
	Gestos.mostrar(a.modelo :: Model, gesto, parte, duracao, item)
	return esperar(a, duracao)
end

-- Espera um lugar livre no aparelho (por alguns segundos). Devolve a função que o devolve.
local function esperarVaga(a: Ajudante, parte: BasePart, acao: string): (() -> ())?
	for _ = 1, 40 do
		local liberar = Vagas.pegar(parte, acao)
		if liberar then
			return liberar
		end
		if not esperar(a, 0.25) then
			return nil
		end
	end
	return nil
end

-- Vai até a estação e faz o gesto lá, ocupando um lugar. `acao` é o aparelho (para o tempo e as
-- vagas), quando o gesto é de outra ação; `antes` roda já com o lugar ocupado.
local function irFazer(a: Ajudante, gesto: string, parte: BasePart, item: string?, acao: string?, antes: (() -> ())?): boolean
	if not irAte(a, parte) then
		return false
	end
	local nome = acao or gesto
	local liberar = esperarVaga(a, parte, nome)
	if not liberar then
		return false
	end
	if antes then
		antes()
	end
	local ok = fazer(a, gesto, parte, Config.Gestos[nome] or regras.pausa, item)
	liberar()
	return ok
end

local function irColher(a: Ajudante, campo: BasePart, tipo: string): boolean
	if not irAte(a, campo) then
		return false
	end
	local liberar = esperarVaga(a, campo, "colher")
	if not liberar then
		return false
	end
	Sons.tocar(campo, tipo)
	local ok = fazer(a, "colher_" .. tipo, campo, Config.Colheita.segundos)
	liberar()
	return ok
end

------------------------------------------------------------------ O trabalho de cada um

-- Cada função faz uma ida e volta; devolve false quando não há o que fazer.
local TAREFAS: { [string]: (Ajudante) -> boolean } = {}

function TAREFAS.limpeza(a)
	local mesa = Salao.mesaSuja()
	if not mesa then
		return false
	end
	if irAte(a, mesa) and fazer(a, "mesa", mesa, regras.pausa * 2) and mesa.Parent then
		Salao.limpar(nil, mesa)
	end
	return true
end

function TAREFAS.atendente(a)
	local balcao = marcado("Balcao")
	-- sem cliente esperando, vai ajudar nas outras tarefas do salão
	if not Estado.v.podeEntregar then
		return false
	end
	local posto = noChao((balcao.CFrame * CFrame.new(0, 0, -(balcao.Size.Z / 2 + 1.8))).Position)
	if not andarAte(a, posto, nil) then
		return true
	end
	(a.modelo :: Model):PivotTo(CFrame.lookAlong(posto, Vector3.new(-1, 0, 0)))
	if Estado.v.podeEntregar and esperar(a, regras.serveACada / doNivel(a).rapidez) and Clientes.atender(nil) then
		Gestos.mostrar(a.modelo :: Model, "balcao", balcao, Config.Gestos.balcao)
	end
	task.wait(0.2)
	return true
end

function TAREFAS.trigo(a)
	local deposito = marcado("DepositoDeTrigo")
	if a.item then
		if irFazer(a, "moinho", deposito, "trigo") then
			largar(a)
		end
		return true
	end
	if Estado.v.farinha + Estado.v.trigoNoMoinho >= ESTOQUE_BASTA then
		return false
	end
	local campo = Fazenda.campoComColheita("trigo")
	if not campo then
		return false
	end
	if irColher(a, campo, "trigo") then
		segurar(a, "trigo", Fazenda.colherDe(campo, doNivel(a).leva))
	end
	return true
end

function TAREFAS.padeiro(a)
	local v = Estado.v
	if a.item == "pao" then
		largar(a) -- o pão agora vai direto do forno para o armário
	elseif a.item == "farinha" then
		if irFazer(a, "moinho", marcado("MesaDeMassa"), "farinha", "massa") and a.item then
			largar(a)
		end
	elseif v.farinhaNaMesa > 0 and Cozinha.fornoLivre() then
		if irFazer(a, "moinho", marcado("MesaDeMassa"), nil, "massa") and v.farinhaNaMesa > 0 and Cozinha.fornoLivre() then
			local quantos = v.farinhaNaMesa
			v.farinhaNaMesa = 0
			Cozinha.enfornar(quantos)
		end
	elseif v.paoNoForno > 0 then
		if irFazer(a, "forno", marcado("Forno")) and v.paoNoForno > 0 then
			v.pao += v.paoNoForno
			v.paoNoForno = 0
		end
	elseif v.farinha > 0 and v.pao + v.paoNoForno + v.farinhaNoForno < ESTOQUE_BASTA then
		if irFazer(a, "moinho", marcado("DepositoDeTrigo"), "farinha") then
			pegarDoEstoque(a, "farinha", "farinha")
		end
	else
		return false
	end
	return true
end

-- Leva só o milho das vacas que vão fazer falta; o que sobrar na mão espera.
function TAREFAS.milho(a)
	local cocho, _, total = Fazenda.milhoQueFalta()
	if not cocho then
		return false
	end
	if a.item then
		if irFazer(a, "cocho", cocho, "milho") then
			local agora, falta = Fazenda.milhoQueFalta()
			local quantos = if agora == cocho then math.min(a.quantos, falta) else 0
			if quantos > 0 then
				Fazenda.porNoCocho(quantos, cocho)
				segurar(a, "milho", a.quantos - quantos)
			end
		end
		return true
	end
	local campo = Fazenda.campoComColheita("milho")
	if not campo then
		return false
	end
	if irColher(a, campo, "milho") then
		segurar(a, "milho", Fazenda.colherDe(campo, math.min(doNivel(a).leva, total)))
	end
	return true
end

function TAREFAS.vaqueiro(a)
	local v = Estado.v
	if a.item then
		if irFazer(a, "moinho", marcado("Moedor"), "carne", "moedor") then
			largar(a)
		end
		return true
	end
	if v.carneNoCaminhao > 0 then
		if irFazer(a, "caminhao", Transporte.portaDoCaminhao(), "carne") then
			segurar(a, "carne", Transporte.retirar(doNivel(a).leva))
		end
		return true
	end
	local estoque = v.carneNaDoca + v.carneNoMoedor + v.carne + v.carneFrita + v.carneChegando
	local vaca = if estoque < ESTOQUE_BASTA then Fazenda.vacaPronta() else nil
	if not vaca then
		return false
	end
	lados[vaca] = nil -- cada vaca está num canto do pasto
	if irFazer(a, "vaca", vaca) and vaca.Parent then
		Fazenda.escolher(nil, vaca)
	end
	return true
end

function TAREFAS.chapeiro(a)
	local v = Estado.v
	if v.carneNaDoca <= 0 or v.carne + v.carneFrita >= ESTOQUE_BASTA or not Cozinha.cestoLivre() then
		return false
	end
	-- põe a carne no cesto e fica fritando até acabar
	irFazer(a, "fritadeira", marcado("Fritadeira"), nil, nil, function()
		Cozinha.fritar(nil)
	end)
	return true
end

-- Sanduíche estraga no fim do dia: o montador só faz o que ainda falta entregar hoje.
local function faltaMontar(): boolean
	local v = Estado.v
	local faltam = v.pedidosHoje - v.atendidosHoje - v.perdidosHoje
	return v.pao > 0 and v.carneFrita > 0 and v.sanduiche < math.min(SANDUICHES_BASTA, faltam)
end

function TAREFAS.montador(a)
	local mesa = marcado("Cozinha")
	if not irAte(a, mesa) then
		return true
	end
	if not faltaMontar() then
		return false
	end
	-- um jogador pode ter montado o último enquanto ele trabalhava
	local liberar = esperarVaga(a, mesa, "montar")
	if not liberar then
		return false
	end
	local pronto = fazer(a, "montar", mesa, regras.montaACada)
	liberar()
	if pronto and faltaMontar() then
		Cozinha.montarUm()
	end
	return true
end

-- Onde cada um espera quando não há o que fazer.
local CASAS = {
	limpeza = "Balcao",
	atendente = "Balcao",
	trigo = "DepositoDeTrigo",
	padeiro = "Forno",
	vaqueiro = "Doca",
	chapeiro = "Fritadeira",
	montador = "Cozinha",
}

------------------------------------------------------------------ Vida

local function trilha(modelo: Model, atributo: string): AnimationTrack?
	local humanoide = modelo:FindFirstChildOfClass("Humanoid")
	local id = modelo:GetAttribute(atributo)
	if not humanoide or type(id) ~= "string" then
		return nil
	end
	local animator = humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoide)
	local animacao = Instance.new("Animation")
	animacao.AnimationId = id
	local ok, resultado = pcall(function()
		return animator:LoadAnimation(animacao)
	end)
	if not ok then
		return nil
	end
	resultado.Looped = true
	return resultado
end

-- Quem leva alguma coisa termina a viagem, qualquer que seja a sua tarefa preferida.
local DONO_DO_ITEM = {
	trigo = "trigo",
	milho = "milho",
	carne = "vaqueiro",
	farinha = "padeiro",
	pao = "padeiro",
}

-- Faz uma ida e volta. Primeiro o que já leva, depois a tarefa preferida, depois as outras da área.
local function trabalhar(a: Ajudante): boolean
	local dono = if a.item then DONO_DO_ITEM[a.item] else nil
	if dono then
		return TAREFAS[dono](a)
	end
	if TAREFAS[a.papel](a) then
		return true
	end
	for _, tarefa in regras.areas[a.area].tarefas do
		if tarefa ~= a.papel and TAREFAS[tarefa](a) then
			return true
		end
	end
	return false
end

local function viver(a: Ajudante)
	local modelo = Uniformes.criar(a.papel)
	if not a.vivo then
		modelo:Destroy()
		return
	end
	a.modelo = modelo
	-- entra pela porta da cozinha
	modelo:PivotTo(CFrame.new(-4 + a.indice * 1.5, CHAO, -10))
	modelo.Parent = pasta
	a.andando = trilha(modelo, "AnimAndar")
	a.parado = trilha(modelo, "AnimParado")
	rotular(a)
	animar(a, false)

	while a.vivo do
		local ocupado = false
		if Estado.podeTrabalhar() then
			ocupado = trabalhar(a)
		end
		if not ocupado and a.vivo then
			irAte(a, if a.papel == "milho" then Fazenda.primeiroCocho() else marcado(CASAS[a.papel]))
			task.wait(0.5)
		end
		task.wait()
	end
end

function Funcionarios.preparar(visual: Instance)
	pasta = Instance.new("Folder")
	pasta.Name = "Funcionarios"
	pasta.Parent = visual
end

local function dispensar(a: Ajudante)
	a.vivo = false
	largar(a)
	if a.modelo then
		a.modelo:Destroy()
		a.modelo = nil
	end
end

-- A tarefa preferida do próximo contratado: a da área que tem menos gente.
local function tarefaNova(area: string): string
	local tarefas = regras.areas[area].tarefas
	local melhor, menos = tarefas[1], math.huge
	for _, tarefa in tarefas do
		local quantos = 0
		for _, a in contratados[area] do
			if a.papel == tarefa then
				quantos += 1
			end
		end
		if quantos < menos then
			melhor, menos = tarefa, quantos
		end
	end
	return melhor
end

-- Quanto custa o próximo contratado desta área hoje.
function Funcionarios.proximaDiaria(area: string): number?
	local lista = contratados[area]
	if not lista or #lista >= regras.areas[area].max then
		return nil
	end
	return Formulas.diaria(area, Estado.v.dia, 1, #lista + 1)
end

-- Devolve (ok, mensagem).
function Funcionarios.contratar(area: string): (boolean, string)
	local dados = regras.areas[area]
	if not dados then
		return false, ""
	end
	if #contratados[area] >= dados.max then
		return false, `{dados.nome}: já tem gente demais.`
	end
	if Estado.v.dia < regras.liberaNoDia then
		return false, `Os funcionários chegam a partir do dia {regras.liberaNoDia}.`
	end
	-- no fechamento não se paga agora: a diária da manhã, logo em seguida, já é a primeira
	local diaria = Funcionarios.proximaDiaria(area) :: number
	local pagou
	if Estado.v.fase == "Fechamento" then
		pagou = Estado.v.dinheiro >= diaria
	else
		pagou = Economia.pagarSalario(diaria)
	end
	if not pagou then
		return false, "Dinheiro insuficiente."
	end
	local lista = contratados[area]
	local a: Ajudante = {
		area = area,
		indice = #lista + 1,
		papel = tarefaNova(area),
		nivel = 1,
		vivo = true,
		quantos = 0,
	}
	table.insert(lista, a)
	publicar()
	task.spawn(viver, a)
	return true, `{dados.nome}: novo funcionário.`
end

-- Sobe de nível um funcionário (`id` é "area:número"). Devolve (ok, mensagem).
function Funcionarios.melhorar(id: string): (boolean, string)
	local area, numero = string.match(id, "^(%a+):(%d+)$")
	local a = if area and contratados[area] then contratados[area][tonumber(numero) :: number] else nil
	if not a then
		return false, "Contrate antes de melhorar."
	end
	local proximo = regras.niveis[a.nivel + 1]
	if not proximo then
		return false, "Já está no nível máximo."
	end
	if not Economia.pagar(proximo.custo) then
		return false, "Dinheiro insuficiente."
	end
	a.nivel += 1
	publicar()
	rotular(a)
	return true, `{regras.areas[a.area].nome}: funcionário nível {a.nivel}.`
end

-- Cada manhã cobra de novo a diária, haja dinheiro ou não: quem não faz as contas quebra.
function Funcionarios.novaManha()
	for _, area in regras.ordem do
		for i, a in contratados[area] do
			Economia.cobrarSalario(Formulas.diaria(area, Estado.v.dia, a.nivel, i))
		end
	end
	publicar()
end

-- No fim do dia, o que estiver nas mãos vai para o estoque.
function Funcionarios.fimDoDia()
	for _, area in regras.ordem do
		for _, a in contratados[area] do
			largar(a)
		end
	end
end

function Funcionarios.reiniciar()
	for _, area in regras.ordem do
		for _, a in contratados[area] do
			a.item, a.quantos = nil, 0
			dispensar(a)
		end
		contratados[area] = {}
	end
	publicar()
end

for _, area in regras.ordem do
	contratados[area] = {}
end

return Funcionarios
