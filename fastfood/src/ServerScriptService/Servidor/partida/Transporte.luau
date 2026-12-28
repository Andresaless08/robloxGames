-- Os dois caminhões da partida. O de gado sai do frigorífico, sobe de ré até o
-- curral, recebe as vacas escolhidas e volta. Depois do preparo, o do frigorífico
-- encosta ao lado da cozinha, abre as portas e espera levarem as caixas; vazio,
-- vai embora. O servidor só diz para onde cada um vai e desde quando: quem desenha
-- o movimento é o aparelho do jogador (Cliente/Caminhoes).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Rotas = require(ReplicatedStorage.Compartilhado.Rotas)
local Estado = require(script.Parent.Estado)
local Carregar = require(script.Parent.Carregar)
local Rotulos = require(script.Parent.Rotulos)
local Sons = require(script.Parent.Sons)

local Transporte = {}

local FIM_DO_FRIO = 14.5 -- z onde o caminhão do frigorífico encosta: a traseira fica na porta de carne (z 23 a 31)

type Caminhao = {
	modelo: Model,
	raiz: BasePart,
	colisoes: { BasePart },
	fim: number,
	estado: string, -- "dentro", "indo", "parado", "fechando" ou "voltando"
	tempo: number,
	rota: Rotas.Rota?,
	motor: Sound?,
}

type Lote = { falta: number, carne: number }

local gado: Caminhao
local frio: Caminhao
local pasta: Folder
local porta: Part -- o botão atrás do caminhão do frigorífico

local ocupadas: { [number]: boolean } = {} -- vagas reservadas para uma vaca
local aBordo: { { modelo: Model, carne: number } } = {}
local preparando: { Lote } = {}
local prontas = 0 -- carne pronta, esperando o caminhão do frigorífico
local carga = 0 -- carne dentro do caminhão do frigorífico
local espera = 0

------------------------------------------------------------------ Montagem

local function soldar(a: BasePart, b: BasePart): Weld
	local solda = Instance.new("Weld")
	solda.Part0 = a
	solda.Part1 = b
	solda.C0 = a.CFrame:ToObjectSpace(b.CFrame)
	solda.Parent = b
	return solda
end

local function soltar(parte: BasePart)
	parte.Anchored = false
	parte.Massless = true
end

-- Solda o caminhão num ponto só, para andar inteiro. Portas, rampa e rodas ficam
-- presas cada uma na sua dobradiça, que o aparelho do jogador gira. O caminhão
-- já vai para o lugar antes de soldar: fora do mundo, as soldas não arrastam as peças.
local function montar(nome: string, lugar: CFrame): (Model, BasePart, { BasePart })
	local molde = ServerStorage.Modelos:FindFirstChild(nome)
	assert(molde, `Falta o molde {nome} (rode ferramentas/montar-caminhoes.luau)`)
	local modelo = molde:Clone() :: Model
	modelo.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local raiz = modelo.PrimaryPart :: BasePart
	modelo:PivotTo(lugar)
	local colisoes = {}

	local dobradicas: { [Instance]: BasePart } = {}
	for _, filho in modelo:GetDescendants() do
		if filho:IsA("Model") and filho.PrimaryPart then
			local eixo = filho.PrimaryPart
			if eixo.Name == "Dobradica" or eixo.Name == "Eixo" then
				dobradicas[filho] = eixo
			end
		end
	end

	for _, parte in modelo:GetDescendants() do
		if not parte:IsA("BasePart") then
			continue
		end
		if parte.CanCollide then
			table.insert(colisoes, parte)
			parte.CanCollide = false
		end
		if parte == raiz then
			continue
		end
		local eixo = dobradicas[parte.Parent :: Instance]
		if eixo == parte then
			soldar(raiz, parte).Name = "Junta"
		else
			soldar(eixo or raiz, parte)
		end
		soltar(parte)
	end
	raiz.Anchored = true
	return modelo, raiz, colisoes
end

local function colidir(c: Caminhao, sim: boolean)
	for _, parte in c.colisoes do
		parte.CanCollide = sim
	end
end

local function parar(c: Caminhao, lugar: CFrame)
	c.raiz.CFrame = lugar
	c.modelo:SetAttribute("Rota", "")
	c.modelo:SetAttribute("Lugar", lugar)
end

local function novo(nome: string, portao: Vector2): Caminhao
	-- dentro do frigorífico, olhando para a saída
	local lugar = CFrame.new(portao.X, 0, portao.Y)
	local modelo, raiz, colisoes = montar(nome, lugar)
	local c: Caminhao = { modelo = modelo, raiz = raiz, colisoes = colisoes, fim = 0, estado = "dentro", tempo = 0 }
	modelo:SetAttribute("Aberto", false)
	parar(c, lugar)
	c.motor = Sons.criar(raiz, "caminhao")
	CollectionService:AddTag(modelo, "Caminhao")
	modelo.Parent = pasta
	return c
end

local function partir(c: Caminhao, rota: string, estado: string)
	c.rota = Rotas.montar(rota, c.fim)
	c.estado = estado
	c.tempo = 0
	colidir(c, false)
	Sons.ligar(c.motor, true) -- dá a partida e fica ligado enquanto anda
	c.modelo:SetAttribute("Fim", c.fim)
	c.modelo:SetAttribute("Inicio", workspace:GetServerTimeNow())
	c.modelo:SetAttribute("Rota", rota)
end

-- Devolve true no instante em que o caminhão chega.
local function andar(c: Caminhao, dt: number): boolean
	local rota = c.rota
	if not rota then
		return false
	end
	c.tempo += dt
	if c.tempo < rota.duracao then
		return false
	end
	c.rota = nil
	Sons.ligar(c.motor, false)
	parar(c, Rotas.posicao(rota, rota.duracao))
	return true
end

-- Um caminhão na estrada de cada vez, para não se atravessarem.
local function estradaLivre(): boolean
	return gado.rota == nil and frio.rota == nil
end

local function mostrarCaixas(quantas: number)
	local caixas = frio.modelo:FindFirstChild("Caixas")
	if not caixas then
		return
	end
	for _, caixa in caixas:GetChildren() do
		local visivel = (tonumber(caixa.Name:match("%d+")) or 0) <= quantas
		for _, d in caixa:GetDescendants() do
			if d:IsA("BasePart") then
				if d:GetAttribute("Original") == nil then
					d:SetAttribute("Original", d.Transparency)
				end
				d.Transparency = if visivel then d:GetAttribute("Original") else 1
			elseif d:IsA("SurfaceGui") then
				d.Enabled = visivel
			end
		end
	end
end

------------------------------------------------------------------ Ligar

local function publicar()
	local chegando = prontas
	for _, vaca in aBordo do
		chegando += vaca.carne
	end
	for _, lote in preparando do
		chegando += lote.carne
	end
	local parado = frio.estado == "parado"
	if not parado then
		chegando += carga
	end
	Estado.v.carneChegando = chegando
	Estado.v.carneNoCaminhao = if parado then carga else 0
end

function Transporte.preparar(visual: Instance)
	pasta = Instance.new("Folder")
	pasta.Name = "Caminhoes"
	pasta.Parent = visual

	porta = Instance.new("Part")
	porta.Name = "PortaDoCaminhao"
	porta.Anchored = true
	porta.CanCollide = false
	porta.CanQuery = false
	porta.CanTouch = false
	porta.Transparency = 1
	porta.Size = Vector3.new(1, 1, 1)
	porta.Position = Vector3.new(30, 3, FIM_DO_FRIO + 12)
	porta.Parent = pasta
	Rotulos.prompt(porta, "caminhao", "Pegar carne", 9, 0)
end

function Transporte.reiniciar()
	for _, c in { gado, frio } do
		c.modelo:Destroy()
	end
	table.clear(ocupadas)
	table.clear(aBordo)
	table.clear(preparando)
	prontas, carga, espera = 0, 0, 0

	gado = novo("CaminhaoGado", Rotas.PORTAO_GADO)
	frio = novo("CaminhaoFrio", Rotas.PORTAO_FRIO)
	-- encosta com a rampa no curral: o z depende de onde fica a dobradiça
	local rampa = gado.modelo:FindFirstChild("Rampa") :: Model
	gado.fim = gado.raiz.CFrame:PointToObjectSpace((rampa.PrimaryPart :: BasePart).Position).Z + 2
	frio.fim = FIM_DO_FRIO
	mostrarCaixas(0)
	publicar()
end

------------------------------------------------------------------ Vacas

-- O caminho para subir no caminhão (pontos no chão e no piso) e a vaga. Nada se
-- ele não está esperando no curral ou já não cabe ninguém.
function Transporte.reservarVaga(): ({ Vector3 }?, number?)
	if gado.estado ~= "parado" or gado.tempo < Config.Caminhoes.portas then
		return nil, nil
	end
	for i = 1, Config.Caminhoes.vagasDeGado do
		local vaga = gado.modelo:FindFirstChild("Vaga" .. i) :: BasePart?
		if vaga and not ocupadas[i] then
			ocupadas[i] = true
			local rampa = (gado.modelo:FindFirstChild("Rampa") :: Model).PrimaryPart :: BasePart
			local topo = gado.raiz.CFrame:PointToObjectSpace(rampa.Position)
			local pe = gado.raiz.CFrame * Vector3.new(0, 0, topo.Z + 4.5)
			return { pe, rampa.Position, vaga.Position }, i
		end
	end
	return nil, nil
end

-- A vaca chegou à vaga: passa a fazer parte do caminhão.
function Transporte.embarcar(modelo: Model, vaga: number, carne: number)
	local lugar = gado.modelo:FindFirstChild("Vaga" .. vaga) :: BasePart
	local pivo = modelo:GetPivot()
	local altura = pivo.Position.Y - lugar.Position.Y
	modelo:PivotTo(gado.raiz.CFrame.Rotation + lugar.Position + Vector3.new(0, altura, 0))
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			soltar(d)
			soldar(gado.raiz, d)
		elseif d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	modelo.Parent = gado.modelo
	table.insert(aBordo, { modelo = modelo, carne = carne })
	espera = 0
	publicar()
end

------------------------------------------------------------------ Carne

-- Tira até `maximo` caixas do caminhão parado. Devolve quantas saíram.
function Transporte.retirar(maximo: number): number
	if frio.estado ~= "parado" or carga <= 0 then
		return 0
	end
	local quantidade = math.min(maximo, carga)
	carga -= quantidade
	mostrarCaixas(carga)
	espera = 0
	publicar()
	return quantidade
end

-- Onde se chega para descarregar.
function Transporte.portaDoCaminhao(): BasePart
	return porta
end

function Transporte.pegarCarne(jogador: Player)
	if frio.estado ~= "parado" or carga <= 0 then
		Remotos.avisar(jogador, "O caminhão do frigorífico ainda não chegou.")
		return
	end
	local espaco = Carregar.espaco(jogador, "carne")
	if espaco <= 0 then
		Remotos.avisar(jogador, "Mãos cheias!")
		return
	end
	Carregar.adicionar(jogador, "carne", Transporte.retirar(espaco))
end

------------------------------------------------------------------ Ciclo

local function atualizarGado(dt: number, temVacaEsperando: boolean)
	if andar(gado, dt) then
		gado.tempo = 0
		if gado.estado == "indo" then
			gado.estado = "parado"
			espera = 0
			colidir(gado, true)
			gado.modelo:SetAttribute("Aberto", true)
			Sons.tocar(gado.raiz, "buzina")
		else
			gado.estado = "dentro"
			for _, vaca in aBordo do
				vaca.modelo:Destroy()
				table.insert(preparando, { falta = Config.Caminhoes.preparo, carne = vaca.carne })
			end
			table.clear(aBordo)
			table.clear(ocupadas)
		end
		return
	end

	if gado.estado == "dentro" then
		if temVacaEsperando and estradaLivre() then
			partir(gado, "gadoIda", "indo")
		end
	elseif gado.estado == "parado" then
		gado.tempo += dt
		local reservadas = 0
		for _ in ocupadas do
			reservadas += 1
		end
		-- ninguém subindo, e ou está cheio ou não falta vaca
		local podeIr = reservadas == #aBordo and (#aBordo >= Config.Caminhoes.vagasDeGado or not temVacaEsperando)
		espera = if podeIr then espera + dt else 0
		if espera >= Config.Caminhoes.esperaPorVaca then
			gado.estado = "fechando"
			gado.tempo = 0
			gado.modelo:SetAttribute("Aberto", false)
		end
	elseif gado.estado == "fechando" then
		gado.tempo += dt
		if gado.tempo >= Config.Caminhoes.portas and estradaLivre() then
			partir(gado, "gadoVolta", "voltando")
		end
	end
end

local function atualizarFrio(dt: number)
	if andar(frio, dt) then
		frio.tempo = 0
		if frio.estado == "indo" then
			frio.estado = "parado"
			espera = 0
			colidir(frio, true)
			frio.modelo:SetAttribute("Aberto", true)
			Sons.tocar(frio.raiz, "buzina")
			Remotos.avisar(nil, "O caminhão do frigorífico chegou!")
		else
			frio.estado = "dentro"
		end
		return
	end

	if frio.estado == "dentro" then
		if prontas > 0 and estradaLivre() then
			carga, prontas = prontas, 0
			mostrarCaixas(carga)
			partir(frio, "frioIda", "indo")
		end
	elseif frio.estado == "parado" then
		if carga <= 0 then
			frio.tempo += dt
			if frio.tempo >= Config.Caminhoes.esperaVazio then
				frio.estado = "fechando"
				frio.tempo = 0
				frio.modelo:SetAttribute("Aberto", false)
			end
		end
	elseif frio.estado == "fechando" then
		frio.tempo += dt
		if frio.tempo >= Config.Caminhoes.portas and estradaLivre() then
			partir(frio, "frioVolta", "voltando")
		end
	end
end

function Transporte.atualizar(dt: number, temVacaEsperando: boolean)
	for i = #preparando, 1, -1 do
		local lote = preparando[i]
		lote.falta -= dt
		if lote.falta <= 0 then
			prontas += lote.carne
			table.remove(preparando, i)
		end
	end
	atualizarGado(dt, temVacaEsperando)
	atualizarFrio(dt)
	publicar()

	if Estado.v.carneNoCaminhao > 0 then
		local texto = `CAMINHÃO DO FRIGORÍFICO\n{Estado.v.carneNoCaminhao} carnes para pegar`
		Rotulos.placa(porta, texto, { largura = 220, subir = 6 })
	else
		local placa = porta:FindFirstChild("Placa")
		if placa then
			placa:Destroy()
		end
	end
end

return Transporte
