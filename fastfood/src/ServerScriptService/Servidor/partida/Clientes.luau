-- Fila, pedidos, paciência, pagamento e o salão.
-- Um pedido de N sanduíches é um grupo de N pessoas: uma vai ao balcão, as outras esperam
-- na mesa; quem pediu leva a bandeja e todos comem juntos.
-- Os números de "pedidos" contam sanduíches.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Estado = require(script.Parent.Estado)
local Economia = require(script.Parent.Economia)
local Rotulos = require(script.Parent.Rotulos)
local Figurantes = require(script.Parent.Figurantes)
local Modelos = require(script.Parent.Modelos)
local Pecas = require(script.Parent.Pecas)
local Salao = require(script.Parent.Salao)
local Aparelhos = require(script.Parent.Aparelhos)

local Clientes = {}

type Assento = Salao.Assento

type Pessoa = {
	modelo: Model,
	corpo: BasePart,
	avatar: boolean,
	alvo: Vector3,
	via: { Vector3 }, -- pontos por onde passar antes do alvo (a porta)
	rapidez: number,
	andar: AnimationTrack?, -- só os avatares têm animação
	parado: AnimationTrack?,
	sentar: AnimationTrack?,
	assento: Assento?,
	sentado: boolean,
	comendo: number?, -- segundos desde que o lanche chegou à mesa
	mordidas: number,
	prato: Model?,
	escalaDoPrato: number,
	naMesa: Vector3?,
	naBoca: Vector3?,
	mao: BasePart?, -- ponto que o braço segue
	braco: IKControl?,
}

type Grupo = {
	tamanho: number, -- sanduíches pedidos
	querRefri: boolean, -- pediu um copo de refrigerante por pessoa (com a máquina do garçom)
	comer: number, -- segundos que cada pessoa leva para comer o que pediu
	numero: number, -- quantas pessoas pediram (os bonecos desenhados podem ser menos)
	paciencia: number,
	pacienciaTotal: number,
	pessoas: { Pessoa }, -- a primeira carrega o balão e vai ao balcão
	assentos: { Assento }?, -- lugares guardados
	comida: boolean, -- a bandeja já chegou à mesa
	recebendo: number?, -- segundos pegando a bandeja no balcão
	bandeja: Model?,
	bracos: { IKControl },
	chegou: boolean?, -- já entrou na fila: só então pode ser atendido
	mesaSuja: boolean?, -- só havia mesa suja: reclama, sem gorjeta nem fama
	barra: Frame,
	rosto: TextLabel,
}

local OLHAR = Vector3.new(1, 0, 0) -- o balcão fica a leste da fila, virado para o salão
local PASSADA = 7 -- studs por segundo da animação de andar em velocidade normal
local ALTURA = 1.6
local CHAO = 0.2 -- onde ficam os pés
local MORDIDAS = 4

local agenda: { { quando: number, tamanho: number } } = {}
local fora: { number } = {} -- tamanhos dos pedidos esperando vaga na fila
local fila: { Grupo } = {}
local salao: { Grupo } = {} -- indo para a mesa ou comendo
local saindo: { Pessoa } = {}
local noBalcao: Grupo? = nil -- quem está pegando a bandeja agora
local servirTudo = false -- um clique atende toda a fila que dá, um grupo depois do outro

local relogio = 0
local tempoCaixa = 0
local paciencia = 30
local semCastigo = 0 -- pedidos do marketing que ainda podem ir embora sem tirar fama

local balcao: BasePart
local entrada: Vector3
local saida: Vector3
local porta: Vector3?
local portaSaida: Vector3?
local lugares: { Vector3 } = {}
local pastaVisual: Folder

local sorteio = Random.new()
local mudarFama: (number) -> number

Clientes.perdidos = { pao = 0, carne = 0, demora = 0 }
Clientes.famaGanha = 0 -- hoje, para o relatório
Clientes.famaPerdida = 0

local function marcado(tag: string): BasePart
	local peca = CollectionService:GetTagged(tag)[1]
	assert(peca, "Falta no mapa uma peça com a tag " .. tag)
	return peca :: BasePart
end

function Clientes.preparar(mapa: Instance, visual: Folder)
	pastaVisual = visual
	balcao = marcado("Balcao")
	Rotulos.prompt(balcao, "balcao", "Atender", 12, 0)

	local pontos = mapa:WaitForChild("Pontos")
	entrada = (pontos:WaitForChild("Entrada") :: BasePart).Position
	saida = (pontos:WaitForChild("Saida") :: BasePart).Position
	local ponto = pontos:FindFirstChild("Porta") :: BasePart?
	porta = ponto and ponto.Position
	local saidaDaPorta = pontos:FindFirstChild("PortaSaida") :: BasePart?
	portaSaida = saidaDaPorta and saidaDaPorta.Position
	for i = 1, Config.Clientes.maxVisiveis do
		lugares[i] = (pontos:WaitForChild("Fila" .. i) :: BasePart).Position
	end
end

local function noChao(posicao: Vector3): Vector3
	return Vector3.new(posicao.X, ALTURA, posicao.Z)
end

local function pelaPorta(deslocamento: number): { Vector3 }
	return if porta then { noChao(porta + Vector3.new(deslocamento, 0, 0)) } else {}
end

------------------------------------------------------------------ Pessoas

local function carregarAnimacao(modelo: Model, atributo: string, reserva: string?): AnimationTrack?
	local humanoide = modelo:FindFirstChildOfClass("Humanoid")
	local id = modelo:GetAttribute(atributo) or reserva
	if not humanoide or type(id) ~= "string" then
		return nil
	end
	local animator = humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoide)
	local animacao = Instance.new("Animation")
	animacao.AnimationId = id
	local ok, trilha = pcall(function()
		return animator:LoadAnimation(animacao)
	end)
	if not ok then
		return nil
	end
	trilha.Looped = true
	return trilha
end

local function animar(pessoa: Pessoa, andando: boolean)
	local tocar = if andando then pessoa.andar else pessoa.parado
	local parar = if andando then pessoa.parado else pessoa.andar
	if parar and parar.IsPlaying then
		parar:Stop(0.2)
	end
	if tocar and not tocar.IsPlaying then
		tocar:Play(0.2)
		if andando then
			tocar:AdjustSpeed(Config.Clientes.velocidade * pessoa.rapidez / PASSADA)
		end
	end
end

-- `usados` evita o mesmo amigo duas vezes no grupo.
local function criarPessoa(posicao: Vector3, usados: { [number]: boolean }): Pessoa
	local modelo: Model
	local corpo: BasePart
	local avatar = false

	local figura = Figurantes.pegar(usados)
	local raiz = if figura then figura:FindFirstChild("HumanoidRootPart") else nil
	if figura and raiz and raiz:IsA("BasePart") then
		-- avatar de um amigo: sem nome
		avatar = true
		modelo = figura
		modelo.Name = "Cliente"
		modelo.PrimaryPart = raiz
		corpo = raiz
		local id = modelo:GetAttribute("UserId")
		if type(id) == "number" then
			usados[id] = true
		end
		-- a raiz do avatar fica mais alta que a do bloco: sem isto as pernas entram no chão
		local humanoide = modelo:FindFirstChildOfClass("Humanoid")
		local alturaRaiz = (if humanoide then humanoide.HipHeight else 2) + raiz.Size.Y / 2
		raiz.PivotOffset = CFrame.new(0, ALTURA - CHAO - alturaRaiz, 0)
		modelo:PivotTo(CFrame.new(noChao(posicao)))
	else
		modelo = Instance.new("Model")
		modelo.Name = "Cliente"

		local function peca(nome: string, dimensoes: Vector3, deslocamento: Vector3, cor: Color3): Part
			local parte = Instance.new("Part")
			parte.Name = nome
			parte.Anchored = true
			parte.CanCollide = false
			parte.CanTouch = false
			parte.CanQuery = false
			parte.Material = Enum.Material.SmoothPlastic
			parte.Size = dimensoes
			parte.Position = noChao(posicao) + deslocamento
			parte.Color = cor
			parte.Parent = modelo
			return parte
		end

		corpo = peca("Corpo", Vector3.new(2, 2.8, 1.4), Vector3.zero, Color3.fromHSV(sorteio:NextNumber(), 0.55, 0.85))
		peca("Cabeca", Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 2.2, 0), Color3.fromRGB(235, 190, 150))
		modelo.PrimaryPart = corpo
	end

	modelo.Parent = pastaVisual

	return {
		modelo = modelo,
		corpo = corpo,
		avatar = avatar,
		alvo = noChao(posicao),
		via = {},
		rapidez = sorteio:NextNumber(0.92, 1.08),
		-- as animações só carregam com o boneco já no mundo
		andar = carregarAnimacao(modelo, "AnimAndar"),
		parado = carregarAnimacao(modelo, "AnimParado"),
		sentar = if avatar then carregarAnimacao(modelo, "AnimSentar", "rbxassetid://2506281703") else nil,
		sentado = false,
		mordidas = 0,
		escalaDoPrato = 1,
	}
end

local function mover(pessoa: Pessoa, dt: number): boolean
	local atual = pessoa.modelo:GetPivot().Position
	local passo = Config.Clientes.velocidade * pessoa.rapidez * dt
	local destino = pessoa.via[1] or pessoa.alvo
	local direcao = destino - atual
	if direcao.Magnitude <= 0.05 then
		if pessoa.via[1] then
			table.remove(pessoa.via, 1)
			return false
		end
		animar(pessoa, false)
		return true
	end
	local chegou = direcao.Magnitude <= passo
	local nova = if chegou then destino else atual + direcao.Unit * passo
	local parou = chegou and #pessoa.via == 0
	-- andando, olha para onde vai; ao chegar, volta a olhar para o balcão
	local pose = if parou then CFrame.lookAlong(nova, OLHAR) else CFrame.lookAlong(nova, direcao.Unit)
	pessoa.modelo:PivotTo(pose)
	animar(pessoa, not parou)
	if chegou and pessoa.via[1] then
		table.remove(pessoa.via, 1)
	end
	return parou
end

------------------------------------------------------------------ Lugares à mesa

local function reservar(grupo: Grupo)
	local assentos, suja = Salao.escolher(#grupo.pessoas)
	if not assentos then
		return
	end
	grupo.mesaSuja = suja
	grupo.assentos = assentos
	Salao.ocupar(assentos)
	for j, pessoa in grupo.pessoas do
		pessoa.assento = assentos[j]
	end
end

-- `comeu` deixa a mesa suja.
local function liberar(grupo: Grupo, comeu: boolean?)
	if grupo.assentos then
		Salao.liberar(grupo.assentos, comeu == true)
	end
	grupo.assentos = nil
	for _, pessoa in grupo.pessoas do
		pessoa.assento = nil
	end
end

local function naRua(posicao: Vector3): boolean
	return porta ~= nil and posicao.Z > porta.Z
end

-- só passa pela porta quem precisa atravessar a parede
local function irParaMesa(pessoa: Pessoa)
	local cadeira = (pessoa.assento :: Assento).cadeira.Position
	local atravessa = naRua(pessoa.modelo:GetPivot().Position) ~= naRua(cadeira)
	pessoa.alvo = noChao(cadeira)
	pessoa.via = if atravessa then pelaPorta(0) else {}
end

local function guardarLanche(pessoa: Pessoa)
	if pessoa.prato then
		pessoa.prato:Destroy()
		pessoa.prato = nil
	end
	if pessoa.braco then
		pessoa.braco:Destroy()
		pessoa.braco = nil
	end
	if pessoa.mao then
		pessoa.mao:Destroy()
		pessoa.mao = nil
	end
end

-- Levanta (se estiver sentada) e vai embora.
local function mandarEmbora(pessoa: Pessoa)
	guardarLanche(pessoa)
	if pessoa.sentado then
		pessoa.sentado = false
		if pessoa.sentar then
			pessoa.sentar:Stop(0.2)
		end
		pessoa.modelo:PivotTo(CFrame.new(noChao((pessoa.assento :: Assento).cadeira.Position)))
	end
	-- sai pelo lado da porta, para não atravessar a fila
	-- quem comeu sai pela porta da direita; quem nem sentou sai pela da frente, pelo lado da fila
	if naRua(pessoa.modelo:GetPivot().Position) then
		pessoa.via = {}
	elseif portaSaida and (pessoa.assento or pessoa.sentado) then
		pessoa.via = { noChao(portaSaida) }
	else
		pessoa.via = pelaPorta(-3.5)
	end
	pessoa.alvo = noChao(saida + Vector3.new(sorteio:NextNumber(-2, 2), 0, sorteio:NextNumber(-1.5, 1.5)))
	table.insert(saindo, pessoa)
end

------------------------------------------------------------------ Bandeja

local function guardarBandeja(grupo: Grupo)
	for _, braco in grupo.bracos do
		braco:Destroy()
	end
	table.clear(grupo.bracos)
	if grupo.bandeja then
		grupo.bandeja:Destroy()
		grupo.bandeja = nil
	end
end

local function carregarBandeja(grupo: Grupo)
	local lider = grupo.pessoas[1]
	local bandeja = grupo.bandeja :: Model
	local fundo = (bandeja.PrimaryPart :: BasePart).Size.Z
	local altura = if lider.avatar then -0.1 else 0.4
	local lugar = lider.corpo.CFrame * CFrame.new(0, altura, -(fundo / 2 + 0.75))
	if grupo.recebendo then
		-- está em cima do balcão: os braços vão até ela e depois a puxam
		local topo = balcao.Position.Y + balcao.Size.Y / 2 + 0.1
		local emCima = lugar.Rotation + Vector3.new(lugar.X, topo, lugar.Z) + lider.corpo.CFrame.LookVector * 1.4
		local k = math.clamp((grupo.recebendo / Config.Clientes.tempoRecebendo - 0.35) / 0.55, 0, 1)
		lugar = emCima:Lerp(lugar, k * k * (3 - 2 * k))
	end
	bandeja:PivotTo(lugar)
end

local function pegarBandeja(grupo: Grupo)
	local quantos = math.min(grupo.tamanho, 6)
	local colunas = if quantos <= 2 then quantos else 3
	local largura = if quantos <= 2 then 2.2 else 3.1
	local fundo = if quantos <= 3 then 1.15 else 2

	local modelo = Instance.new("Model")
	modelo.Name = "Bandeja"
	modelo.PrimaryPart = Pecas.bloco(modelo, Vector3.new(largura, 0.14, fundo), CFrame.new(), Color3.fromRGB(186, 74, 60))
	for i = 1, quantos do
		local lanche = Modelos.criar("Hamburguer", 0.9)
		if lanche then
			local meia = (lanche.PrimaryPart :: BasePart).Size.Y / 2
			local x = ((i - 1) % colunas - (colunas - 1) / 2) * 0.98
			local z = if quantos <= 3 then 0 else (((i - 1) // colunas) - 0.5) * 0.95
			lanche:PivotTo(CFrame.new(x, 0.07 + meia, z))
			lanche.Parent = modelo
		end
	end
	grupo.bandeja = modelo

	-- as duas mãos seguram as bordas
	local lider = grupo.pessoas[1]
	local humanoide = lider.modelo:FindFirstChildOfClass("Humanoid")
	for lado, nome in { [-1] = "Left", [1] = "Right" } do
		local braco = lider.modelo:FindFirstChild(nome .. "UpperArm") :: BasePart?
		local mao = lider.modelo:FindFirstChild(nome .. "Hand") :: BasePart?
		if humanoide and braco and mao then
			local alvo = Pecas.bloco(modelo, Vector3.one * 0.2, CFrame.new(lado * (largura / 2 - 0.1), -0.1, fundo / 2 - 0.2), Color3.new(1, 1, 1))
			alvo.Transparency = 1
			local controle = Instance.new("IKControl")
			controle.Type = Enum.IKControlType.Position
			controle.ChainRoot = braco
			controle.EndEffector = mao
			controle.Target = alvo
			controle.SmoothTime = 0.15 -- os braços esticam à vista, sem pular
			controle.Parent = humanoide
			table.insert(grupo.bracos, controle)
		end
	end
	modelo.Parent = pastaVisual
	carregarBandeja(grupo)
end

------------------------------------------------------------------ Grupos

local function criarBalao(corpo: BasePart, tamanho: number): (TextLabel, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(72, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	gui.AlwaysOnTop = true
	gui:SetAttribute("Distancia", Config.Placas.cliente)
	CollectionService:AddTag(gui, "Placa")

	local rosto = Instance.new("TextLabel")
	rosto.Size = UDim2.new(1, 0, 0, 28)
	rosto.BackgroundColor3 = Color3.fromRGB(255, 246, 229)
	rosto.TextColor3 = Color3.fromRGB(58, 42, 32)
	rosto.Font = Enum.Font.GothamBold
	rosto.TextSize = 16
	rosto.Text = `🍔 x{tamanho} 🙂`
	rosto.Parent = gui

	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(1, 0, 0, 8)
	fundo.Position = UDim2.fromOffset(0, 30)
	fundo.BackgroundColor3 = Color3.fromRGB(58, 42, 32)
	fundo.BorderSizePixel = 0
	fundo.Parent = gui

	local barra = Instance.new("Frame")
	barra.Size = UDim2.fromScale(1, 1)
	barra.BorderSizePixel = 0
	barra.BackgroundColor3 = Color3.fromRGB(76, 175, 80)
	barra.Parent = fundo

	gui.Parent = corpo
	return rosto, barra
end

local function pessoasNoRestaurante(): number
	local soma = #saindo
	for _, lista in { fila, salao } do
		for _, grupo in lista do
			soma += #grupo.pessoas
		end
	end
	return soma
end

-- Quem pede fica na fila; sem mesa, os amigos esperam dos dois lados.
local function formacao(j: number): Vector3
	if j == 1 then
		return Vector3.zero
	end
	return Vector3.new(if j % 2 == 0 then -1.8 else 1.8, 0, ((j - 2) // 2) * 1.7)
end

local function criarGrupo(tamanho: number): Grupo
	-- com o restaurante lotado, desenha menos acompanhantes (o pedido não muda)
	local numero, comer = Formulas.pessoasDoPedido(tamanho, Estado.v.dia)
	local quantos = math.clamp(Config.Clientes.pessoasMaximo - pessoasNoRestaurante(), 1, numero)
	local usados: { [number]: boolean } = {}
	local pessoas: { Pessoa } = {}
	for j = 1, quantos do
		local pessoa = criarPessoa(entrada + Vector3.new(-(j - 1) * 1.6, 0, ((j - 1) % 2) * 1.4), usados)
		pessoa.via = pelaPorta(((j - 1) % 2 - 0.5) * 1.6)
		table.insert(pessoas, pessoa)
	end
	local rosto, barra = criarBalao(pessoas[1].corpo, tamanho)
	local grupo: Grupo = {
		tamanho = tamanho,
		comer = comer,
		numero = numero,
		querRefri = sorteio:NextNumber() < Config.Aparelhos.refrigerante.quemQuer,
		paciencia = paciencia,
		pacienciaTotal = paciencia,
		pessoas = pessoas,
		comida = false,
		bracos = {},
		barra = barra,
		rosto = rosto,
	}
	-- os amigos já vão guardando a mesa
	if quantos > 1 then
		reservar(grupo)
		if grupo.assentos then
			for j = 2, quantos do
				irParaMesa(pessoas[j])
			end
		end
	end
	return grupo
end

local function organizarFila()
	local atras = if noBalcao then 1 else 0 -- o primeiro lugar ainda está ocupado
	for i, grupo in fila do
		for j, pessoa in grupo.pessoas do
			-- quem guardou mesa não entra na fila; sem mesa, o grupo espera junto
			if not grupo.assentos then
				pessoa.alvo = noChao(lugares[math.min(i + atras, #lugares)] + formacao(j))
			elseif j == 1 then
				pessoa.alvo = noChao(lugares[math.min(i + atras, #lugares)])
			end
		end
	end
end

local function irEmbora(grupo: Grupo, texto: string)
	grupo.rosto.Text = texto;
	(grupo.barra.Parent :: Frame).Visible = false
	guardarBandeja(grupo)
	for _, pessoa in grupo.pessoas do
		mandarEmbora(pessoa)
	end
	liberar(grupo)
end

------------------------------------------------------------------ Salão

-- Pagou: fica um instante no balcão pegando a bandeja e depois vai para a mesa.
-- Sem lugar, leva para viagem.
local function servir(grupo: Grupo, pago: number)
	if not grupo.assentos then
		reservar(grupo)
		if grupo.assentos then
			for j = 2, #grupo.pessoas do
				irParaMesa(grupo.pessoas[j])
			end
		end
	end
	if grupo.assentos then
		if grupo.mesaSuja then
			-- mesa suja: reclama e não deixa gorjeta
			grupo.rosto.Text = "😒 Que mesa suja!"
		else
			-- quem come sentado numa mesa limpa dá gorjeta e fama
			local gorjeta = grupo.numero * Config.Salao.gorjetaPorPessoa
			Economia.gorjeta(gorjeta)
			Clientes.famaGanha += mudarFama(Config.Fama.mesaLimpa)
			grupo.rosto.Text = `💰 ${pago + gorjeta}`
		end
	else
		grupo.rosto.Text = `💰 ${pago} 🥡`
	end;
	(grupo.barra.Parent :: Frame).Visible = false
	grupo.recebendo = 0
	noBalcao = grupo
	pegarBandeja(grupo)
	table.insert(salao, grupo)
end

local function sentar(pessoa: Pessoa)
	local assento = pessoa.assento :: Assento
	local cadeira, mesa = assento.cadeira, assento.mesa
	local frente = ((mesa.Position - cadeira.Position) * Vector3.new(1, 0, 1)).Unit
	local assentoY = cadeira.Position.Y + cadeira.Size.Y / 2
	local altura = assentoY + (if pessoa.avatar then pessoa.corpo.Size.Y / 2 + 0.5 else pessoa.corpo.Size.Y / 2)

	for _, trilha in { pessoa.andar, pessoa.parado } do
		if trilha and trilha.IsPlaying then
			trilha:Stop(0.2)
		end
	end
	local pose = CFrame.lookAlong(Vector3.new(cadeira.Position.X, altura, cadeira.Position.Z), frente)
	pessoa.modelo:PivotTo(pose * pessoa.corpo.PivotOffset)
	if pessoa.sentar then
		pessoa.sentar:Play(0.2)
	end
	pessoa.sentado = true
end

local function servirPrato(pessoa: Pessoa)
	local assento = pessoa.assento :: Assento
	local cadeira, mesa = assento.cadeira, assento.mesa
	local frente = ((mesa.Position - cadeira.Position) * Vector3.new(1, 0, 1)).Unit

	-- cada um começa num tempo um pouco diferente
	pessoa.comendo = -sorteio:NextNumber(0, 0.6)
	pessoa.mordidas = 0

	local prato = Modelos.criar("Hamburguer", 1.1)
	if not prato then
		return
	end
	local meiaAltura = (prato.PrimaryPart :: BasePart).Size.Y / 2
	local naMesa = mesa.Position - frente * 1.15 + Vector3.new(0, mesa.Size.Y / 2 + meiaAltura, 0)
	local cabeca = (pessoa.modelo:FindFirstChild("Head") or pessoa.modelo:FindFirstChild("Cabeca")) :: BasePart?
	local boca = if cabeca
		then cabeca.Position + frente * 0.75 - Vector3.new(0, 0.3, 0)
		else naMesa + Vector3.new(0, 1.5, 0) - frente * 0.8
	prato:PivotTo(CFrame.new(naMesa))
	prato.Parent = pastaVisual
	pessoa.prato = prato
	pessoa.escalaDoPrato = prato:GetScale()
	pessoa.naMesa = naMesa
	pessoa.naBoca = boca

	-- o braço direito leva o lanche até a boca
	local humanoide = pessoa.modelo:FindFirstChildOfClass("Humanoid")
	local braco = pessoa.modelo:FindFirstChild("RightUpperArm") :: BasePart?
	local mao = pessoa.modelo:FindFirstChild("RightHand") :: BasePart?
	if humanoide and braco and mao then
		local alvo = Pecas.bloco(pastaVisual, Vector3.one * 0.2, CFrame.new(naMesa), Color3.new(1, 1, 1))
		alvo.Name = "AlvoDaMao"
		alvo.Transparency = 1

		local controle = Instance.new("IKControl")
		controle.Type = Enum.IKControlType.Position
		controle.ChainRoot = braco
		controle.EndEffector = mao
		controle.Target = alvo
		controle.Parent = humanoide
		pessoa.mao = alvo
		pessoa.braco = controle
	end
end

-- Leva o lanche à boca, morde e devolve; a cada mordida ele diminui.
local function comer(pessoa: Pessoa, dt: number, total: number)
	local antes = pessoa.comendo :: number
	local t = antes + dt
	pessoa.comendo = t
	local prato = pessoa.prato
	if not prato or t < 0 then
		return
	end

	local ciclo = total / MORDIDAS
	local c = (t % ciclo) / ciclo
	local k = if c < 0.25
		then 0
		elseif c < 0.5 then (c - 0.25) / 0.25
		elseif c < 0.72 then 1
		else 1 - (c - 0.72) / 0.28
	k = k * k * (3 - 2 * k) -- começa e termina devagar

	local mordidas = math.floor(t / ciclo + 0.4)
	if mordidas >= MORDIDAS then
		guardarLanche(pessoa)
		return
	end
	if mordidas ~= pessoa.mordidas then
		pessoa.mordidas = mordidas
		prato:ScaleTo(pessoa.escalaDoPrato * (1 - 0.6 * mordidas / MORDIDAS))
	end

	local posicao = (pessoa.naMesa :: Vector3):Lerp(pessoa.naBoca :: Vector3, k)
	prato:PivotTo(CFrame.new(posicao))
	if pessoa.mao then
		pessoa.mao.Position = posicao
	end
end

local function levantar(grupo: Grupo)
	grupo.rosto.Text = if grupo.mesaSuja then "😒" else "😄"
	for _, pessoa in grupo.pessoas do
		mandarEmbora(pessoa)
	end
	liberar(grupo, true)
end

local function atualizarSalao(dt: number)
	for i = #salao, 1, -1 do
		local grupo = salao[i]
		if grupo.recebendo then
			grupo.recebendo += dt
			if grupo.recebendo >= Config.Clientes.tempoRecebendo then
				grupo.recebendo = nil
				noBalcao = nil
				organizarFila()
				if grupo.assentos then
					irParaMesa(grupo.pessoas[1])
				else
					irEmbora(grupo, grupo.rosto.Text)
					table.remove(salao, i)
					continue
				end
			end
		end
		local terminaram = true
		for j, pessoa in grupo.pessoas do
			if not pessoa.sentado and not (j == 1 and grupo.recebendo) then
				terminaram = false
				if mover(pessoa, dt) then
					sentar(pessoa)
					if j == 1 then
						guardarBandeja(grupo)
						grupo.comida = true
						grupo.rosto.Text = if grupo.mesaSuja then "😒 Mesa suja!" else "😋"
					end
				end
			end
		end
		if grupo.bandeja then
			carregarBandeja(grupo)
		end
		if grupo.comida then
			for _, pessoa in grupo.pessoas do
				if pessoa.sentado then
					if not pessoa.comendo then
						servirPrato(pessoa)
					end
					comer(pessoa, dt, grupo.comer)
					if (pessoa.comendo :: number) < grupo.comer then
						terminaram = false
					end
				end
			end
		else
			terminaram = false
		end
		if terminaram then
			levantar(grupo)
			table.remove(salao, i)
		end
	end
end

------------------------------------------------------------------ Pedidos

local function motivoDaPerda(tamanho: number): string
	local falta = tamanho - Estado.v.sanduiche
	if falta <= 0 then
		return "demora"
	end
	local carne = Estado.v.carne + Estado.v.carneFrita
	if carne < falta and carne <= Estado.v.pao then
		return "carne"
	elseif Estado.v.pao < falta then
		return "pao"
	end
	return "demora" -- os ingredientes estavam na cozinha
end

-- Muda a fama na hora e devolve quanto mudou de verdade (ela para em 0 e no máximo).
function mudarFama(variacao: number): number
	local antes = Estado.v.fama
	Estado.v.fama = Formulas.mudarFama(antes, variacao)
	return math.abs(Estado.v.fama - antes)
end

local function perder(tamanho: number)
	Clientes.perdidos[motivoDaPerda(tamanho)] += tamanho
	Estado.v.perdidosHoje += tamanho
	local perdoados = math.min(tamanho, semCastigo)
	semCastigo -= perdoados
	Clientes.famaPerdida += mudarFama(-(tamanho - perdoados) * Config.Fama.porPerdido)
end

local function removerGrupos(lista: { Grupo })
	for _, grupo in lista do
		guardarBandeja(grupo)
		for _, pessoa in grupo.pessoas do
			guardarLanche(pessoa)
			pessoa.modelo:Destroy()
		end
		liberar(grupo)
	end
	table.clear(lista)
end

function Clientes.reiniciar()
	removerGrupos(fila)
	removerGrupos(salao)
	noBalcao = nil
	servirTudo = false
	for _, pessoa in saindo do
		pessoa.modelo:Destroy()
	end
	table.clear(saindo)
	table.clear(agenda)
	table.clear(fora)
	Clientes.zerarContagem()
end

function Clientes.zerarContagem()
	Clientes.perdidos = { pao = 0, carne = 0, demora = 0 }
	Clientes.famaGanha = 0 -- hoje, para o relatório
	Clientes.famaPerdida = 0
	semCastigo = 0
	Estado.v.atendidosHoje = 0
	Estado.v.perdidosHoje = 0
end

-- Divide os sanduíches do dia em grupos e marca a hora de cada um.
function Clientes.abrir(total: number, extras: number)
	semCastigo = extras
	paciencia = Formulas.paciencia(Estado.v.jogadores)
	relogio = 0
	tempoCaixa = 0
	table.clear(agenda)
	table.clear(fora)

	local maximo = Formulas.pedidoMaximo(Estado.v.dia)
	local tamanhos = {}
	local resta = total
	while resta > 0 do
		local tamanho = math.min(resta, sorteio:NextInteger(1, maximo))
		table.insert(tamanhos, tamanho)
		resta -= tamanho
	end

	-- o último chega a tempo de a paciência dele acabar antes de fechar
	local primeiro = Config.Clientes.primeiraChegada
	local ultimo = math.max(primeiro, Config.Partida.duracaoAberto - paciencia - Config.Clientes.folgaFinal)
	for i, tamanho in tamanhos do
		local parte = if #tamanhos > 1 then (i - 1) / (#tamanhos - 1) else 0
		table.insert(agenda, { quando = primeiro + (ultimo - primeiro) * parte, tamanho = tamanho })
	end
end

-- Fim do expediente: quem ainda não foi atendido conta como perdido.
-- Quem já está comendo termina com calma.
function Clientes.encerrar()
	for _, grupo in fila do
		perder(grupo.tamanho)
		irEmbora(grupo, "😠")
	end
	table.clear(fila)
	for _, tamanho in fora do
		perder(tamanho)
	end
	table.clear(fora)
	for _, chegada in agenda do
		perder(chegada.tamanho)
	end
	table.clear(agenda)
end

-- Entrega ao primeiro da fila que dá para atender com o que está pronto.
function Clientes.atender(jogador: Player?): boolean
	if noBalcao then
		return false -- uma entrega de cada vez
	end
	local refri = Aparelhos.nivel("refrigerante")
	for i, grupo in fila do
		-- com a máquina do garçom, quem pediu refrigerante só sai com os copos cheios
		local copos = if refri == 1 and grupo.querRefri then grupo.numero else 0
		if grupo.chegou and grupo.tamanho <= Estado.v.sanduiche and copos <= Estado.v.copos then
			Estado.v.sanduiche -= grupo.tamanho
			Estado.v.atendidosHoje += grupo.tamanho
			Clientes.famaGanha += mudarFama(grupo.tamanho * Config.Fama.porAtendido)
			Economia.vender(grupo.tamanho)
			-- autoatendimento: todos se servem e pagam o copo no pedido
			Estado.v.copos -= copos
			if refri >= 2 then
				copos = grupo.numero
			end
			if copos > 0 then
				Economia.gorjeta(copos * Config.Aparelhos.refrigerante.copo)
			end
			table.remove(fila, i)
			servir(grupo, grupo.tamanho * Formulas.preco())
			organizarFila()
			if jogador then
				servirTudo = true -- o clique atende também os próximos
			end
			return true
		end
	end
	if jogador then
		if #fila == 0 or not fila[1].chegou then
			Remotos.avisar(jogador, "Ninguém na fila agora.")
		else
			local primeiro = fila[1]
			if primeiro.tamanho <= Estado.v.sanduiche and Aparelhos.nivel("refrigerante") == 1 and primeiro.querRefri then
				Remotos.avisar(jogador, "Falta refrigerante! Encha os copos na máquina.")
				return false
			end
			local motivo = motivoDaPerda(fila[1].tamanho)
			local textos = {
				pao = "Falta pão no armário!",
				carne = "Falta carne frita!",
				demora = "Monte os sanduíches na mesa de montagem!",
			}
			Remotos.avisar(jogador, textos[motivo])
		end
	end
	return false
end

local function atualizarRosto(grupo: Grupo)
	local resto = math.clamp(grupo.paciencia / grupo.pacienciaTotal, 0, 1)
	grupo.barra.Size = UDim2.fromScale(resto, 1)
	local cara, cor = "🙂", Color3.fromRGB(76, 175, 80)
	if resto < 0.25 then
		cara, cor = "😠", Color3.fromRGB(228, 87, 61)
	elseif resto < 0.55 then
		cara, cor = "😐", Color3.fromRGB(244, 166, 58)
	end
	grupo.barra.BackgroundColor3 = cor
	local copo = if grupo.querRefri and Aparelhos.nivel("refrigerante") == 1 then " 🥤" else ""
	grupo.rosto.Text = `🍔 x{grupo.tamanho}{copo} {cara}`
end

local MAXIMO_NO_BALCAO = 6
local pratos: { Model } = {}

-- Mostra em cima do balcão os sanduíches prontos (até o máximo que cabe).
local function mostrarProntos()
	local quantos = math.min(Estado.v.sanduiche, MAXIMO_NO_BALCAO)
	while #pratos > quantos do
		(table.remove(pratos) :: Model):Destroy()
	end
	while #pratos < quantos do
		local prato = Modelos.criar("Hamburguer", 1.6)
		if not prato then
			return
		end
		local altura = (prato.PrimaryPart :: BasePart).Size.Y
		local lado = 3.4 + (#pratos % 3) * 2
		local fileira = (#pratos // 3) * 1.1 - 0.55
		prato:PivotTo(balcao.CFrame * CFrame.new(lado, (balcao.Size.Y + altura) / 2, fileira))
		prato.Parent = pastaVisual
		table.insert(pratos, prato)
	end
end

function Clientes.atualizar(dt: number)
	mostrarProntos()

	local aberto = Estado.v.fase == "Aberto"
	local solo = Estado.v.jogadores <= Config.CaixaGratis.jogadores

	if aberto then
		relogio += dt
		while agenda[1] and agenda[1].quando <= relogio do
			table.insert(fora, table.remove(agenda, 1).tamanho)
		end
		while #fila < Config.Clientes.maxVisiveis and #fora > 0 do
			table.insert(fila, criarGrupo(table.remove(fora, 1)))
			organizarFila()
		end

		if solo then
			tempoCaixa += dt
			if tempoCaixa >= Config.CaixaGratis.intervalo and Clientes.atender(nil) then
				tempoCaixa = 0
			end
		end
	end

	local mudouAFila = false
	for i = #fila, 1, -1 do
		local grupo = fila[i]
		for j, pessoa in grupo.pessoas do
			if j == 1 then
				-- a paciência só conta depois que quem pede chega ao lugar na fila
				local noLugar = mover(pessoa, dt)
				grupo.chegou = grupo.chegou or noLugar
			elseif not grupo.assentos then
				mover(pessoa, dt)
			elseif not pessoa.sentado and mover(pessoa, dt) then
				sentar(pessoa)
			end
		end
		if aberto and grupo.chegou then
			grupo.paciencia -= dt
			if grupo.paciencia <= 0 then
				perder(grupo.tamanho)
				table.remove(fila, i)
				irEmbora(grupo, "😠")
				mudouAFila = true
			else
				atualizarRosto(grupo)
			end
		end
	end
	if mudouAFila then
		organizarFila()
	end

	atualizarSalao(dt)

	for i = #saindo, 1, -1 do
		if mover(saindo[i], dt) then
			saindo[i].modelo:Destroy()
			table.remove(saindo, i)
		end
	end

	-- um clique só: depois de cada entrega, segue para o próximo pedido que dá para atender
	if servirTudo and not noBalcao and not Clientes.atender(nil) then
		servirTudo = false
	end

	-- o botão de entregar só aparece quando há um pedido que dá para atender
	local podeEntregar = false
	for _, grupo in fila do
		if not noBalcao and grupo.chegou and grupo.tamanho <= Estado.v.sanduiche then
			podeEntregar = true
			break
		end
	end
	Estado.v.podeEntregar = podeEntregar

	Rotulos.placa(balcao, `BALCÃO: {#fila} na fila\nentregue os pedidos aqui`, { largura = 200, subir = 6 })
end

return Clientes
