-- Desenha os caminhões no aparelho do jogador: o caminho (com a mesma conta do
-- servidor), as rodas girando, as portas e a rampa, e os portões do frigorífico.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Rotas = require(ReplicatedStorage.Compartilhado.Rotas)

local Caminhoes = {}

local PERTO_DO_PORTAO = 24 -- o portão sobe quando um caminhão chega a essa distância

-- quanto cada dobradiça gira quando aberta
local ABERTURAS: { [string]: CFrame } = {
	Rampa = CFrame.identity, -- a rampa já vem abaixada: o que gira é o "fechada"
	PortaEsq = CFrame.Angles(0, math.rad(-105), 0),
	PortaDir = CFrame.Angles(0, math.rad(105), 0),
}
local RAMPA_FECHADA = CFrame.Angles(math.rad(-115), 0, 0)

type Peca = { junta: Weld, base: CFrame }
type Caminhao = {
	rodas: { Peca & { raio: number } },
	dobradicas: { Peca & { nome: string } },
	abertura: number,
	giro: number,
	rota: Rotas.Rota?,
	chave: string,
	antes: Vector3?,
}

local caminhoes: { [Model]: Caminhao } = {}

local function juntaDe(modelo: Instance): (Weld?, BasePart?)
	local eixo = modelo:IsA("Model") and modelo.PrimaryPart
	if not eixo then
		return nil, nil
	end
	return eixo:FindFirstChild("Junta") :: Weld?, eixo
end

local function conhecer(modelo: Model): Caminhao
	local c: Caminhao = { rodas = {}, dobradicas = {}, abertura = 0, giro = 0, chave = "" }
	local rodas = modelo:FindFirstChild("Rodas")
	for _, roda in if rodas then rodas:GetChildren() else {} do
		local junta = juntaDe(roda)
		if junta and roda:IsA("Model") then
			local _, tamanho = roda:GetBoundingBox()
			table.insert(c.rodas, { junta = junta, base = junta.C0, raio = math.max(0.5, tamanho.Y / 2) })
		end
	end
	for nome in ABERTURAS do
		local parte = modelo:FindFirstChild(nome)
		if parte then
			local junta = juntaDe(parte)
			if junta then
				table.insert(c.dobradicas, { junta = junta, base = junta.C0, nome = nome })
			end
		end
	end
	return c
end

local function atualizarCaminhao(modelo: Model, c: Caminhao, dt: number)
	local raiz = modelo.PrimaryPart
	if not raiz then
		return
	end

	local nome = modelo:GetAttribute("Rota") or ""
	if nome ~= "" then
		local inicio = modelo:GetAttribute("Inicio") or 0
		local chave = nome .. inicio
		if chave ~= c.chave then
			c.chave = chave
			c.rota = Rotas.montar(nome, modelo:GetAttribute("Fim") or 0)
		end
		local antes = raiz.CFrame
		raiz.CFrame = Rotas.posicao(c.rota :: Rotas.Rota, workspace:GetServerTimeNow() - inicio)
		-- para a frente as rodas giram num sentido; de ré, no outro
		local andou = (raiz.Position - antes.Position):Dot(antes.LookVector)
		if math.abs(andou) < 6 then
			c.giro += andou
		end
	else
		local lugar = modelo:GetAttribute("Lugar")
		if lugar and (raiz.Position - lugar.Position).Magnitude > 0.05 then
			raiz.CFrame = lugar
		end
	end

	for _, roda in c.rodas do
		roda.junta.C0 = roda.base * CFrame.Angles(-c.giro / roda.raio, 0, 0)
	end

	local alvo = if modelo:GetAttribute("Aberto") then 1 else 0
	local passo = dt / Config.Caminhoes.portas
	c.abertura += math.clamp(alvo - c.abertura, -passo, passo)
	for _, d in c.dobradicas do
		local giro = if d.nome == "Rampa"
			then RAMPA_FECHADA:Lerp(CFrame.identity, c.abertura)
			else CFrame.identity:Lerp(ABERTURAS[d.nome], c.abertura)
		d.junta.C0 = d.base * giro
	end
end

------------------------------------------------------------------ Portões

local ALTURA_DO_PORTAO = 0.35 -- segundos para subir ou descer

local portoes: { [Instance]: { partes: { BasePart }, base: { CFrame }, topo: number, altura: number, aberto: number, meio: Vector3 } } = {}

local function conhecerPortao(portao: Instance)
	local partes, base = {}, {}
	local topo, chao = -math.huge, math.huge
	local soma = Vector3.zero
	for _, d in portao:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(partes, d)
			table.insert(base, d.CFrame)
			topo = math.max(topo, d.Position.Y + d.Size.Y / 2)
			chao = math.min(chao, d.Position.Y - d.Size.Y / 2)
			soma += d.Position
		end
	end
	if #partes == 0 then
		return nil
	end
	return { partes = partes, base = base, topo = topo, altura = topo - chao, aberto = 0, meio = soma / #partes }
end

local function atualizarPortoes(dt: number)
	for _, portao in CollectionService:GetTagged("PortaoDoFrigorifico") do
		local p = portoes[portao]
		if not p then
			p = conhecerPortao(portao)
			if not p then
				continue
			end
			portoes[portao] = p
		end
		local perto = false
		for modelo in caminhoes do
			local raiz = modelo.PrimaryPart
			if raiz and modelo:GetAttribute("Rota") ~= "" then
				local d = raiz.Position - p.meio
				perto = perto or Vector2.new(d.X, d.Z).Magnitude < PERTO_DO_PORTAO
			end
		end
		local alvo = if perto then 1 else 0
		local passo = dt / ALTURA_DO_PORTAO
		if p.aberto == alvo then
			continue
		end
		p.aberto += math.clamp(alvo - p.aberto, -passo, passo)
		for i, parte in p.partes do
			-- a porta de enrolar sobe e o que passa do vão some dentro da parede
			local cf = p.base[i] + Vector3.new(0, p.altura * p.aberto, 0)
			parte.CFrame = cf
			parte.LocalTransparencyModifier = if cf.Position.Y > p.topo then 1 else 0
		end
	end
end

function Caminhoes.iniciar()
	-- Heartbeat continua rodando com a janela minimizada (os testes usam isso)
	RunService.Heartbeat:Connect(function(dt)
		for _, modelo in CollectionService:GetTagged("Caminhao") do
			if modelo:IsA("Model") and not caminhoes[modelo] then
				caminhoes[modelo] = conhecer(modelo)
			end
		end
		for modelo, c in caminhoes do
			if not modelo.Parent then
				caminhoes[modelo] = nil
				continue
			end
			atualizarCaminhao(modelo, c, dt)
		end
		atualizarPortoes(dt)
	end)
end

return Caminhoes
