-- Abertura da partida: a equipe se junta na porta da frente e o vovô passa o restaurante.
-- O servidor põe os bonecos no lugar e diz qual fala está na vez (Estado.v.fala); a câmera
-- e a legenda ficam no aparelho de cada jogador (Cliente/telas/Abertura).
-- Números e textos em Config.Abertura.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Estado = require(script.Parent.Estado)
local Vigia = require(script.Parent.Vigia)
local Vovo = require(script.Parent.Vovo)

local ANIM_PARADO = "rbxassetid://507766388"
local ANIM_ACENAR = "rbxassetid://507770239"

local FRENTE = Vector3.new(0, 0, 1) -- para a rua
-- onde fica cada um da equipe, ao lado do vovô
local LUGARES = { 4.5, -4.5, 8.5, -8.5 }

local Abertura = {}

local porta = Vector3.zero
local pasta: Instance
local vovo: Model? = nil
local acenar: AnimationTrack? = nil
local presos: { [Player]: Model } = {}

function Abertura.preparar(mapa: Instance, visual: Instance)
	pasta = visual
	local pontos = mapa:FindFirstChild("Pontos")
	local ponto = pontos and pontos:FindFirstChild("Porta") :: BasePart?
	porta = if ponto then ponto.Position else Vector3.new(-4, 1, 66)
end

function Abertura.duracao(): number
	local regras = Config.Abertura
	local total = regras.antes + regras.depois
	for _, fala in regras.falas do
		total += fala.segundos
	end
	return total
end

local function noChao(x: number, z: number): Vector3
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar: { Instance } = {}
	for _, jogador in Players:GetPlayers() do
		if jogador.Character then
			table.insert(ignorar, jogador.Character)
		end
	end
	if vovo then
		table.insert(ignorar, vovo)
	end
	filtro.FilterDescendantsInstances = ignorar
	local batida = workspace:Raycast(Vector3.new(x, 7, z), Vector3.new(0, -20, 0), filtro)
	return Vector3.new(x, if batida then batida.Position.Y else 0, z)
end

local function animacao(modelo: Model, id: string): AnimationTrack?
	local humanoide = modelo:FindFirstChildOfClass("Humanoid")
	if not humanoide then
		return nil
	end
	local animator = humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoide)
	local animacaoNova = Instance.new("Animation")
	animacaoNova.AnimationId = id
	local ok, trilha = pcall(function()
		return animator:LoadAnimation(animacaoNova)
	end)
	return if ok then trilha else nil
end

local function soltar()
	for _, personagem in presos do
		local raiz = personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		if raiz then
			raiz.Anchored = false
		end
	end
	table.clear(presos)
end

function Abertura.terminar()
	soltar()
	if vovo then
		vovo:Destroy()
		vovo = nil
	end
	acenar = nil
	Estado.v.fala = 0
end

function Abertura.comecar()
	Abertura.terminar()
	local lugar = noChao(porta.X, porta.Z + 2)
	Estado.v.palco = lugar
	local boneco = Vovo.criar()
	boneco.Name = "Vovo"
	boneco:PivotTo(CFrame.lookAt(lugar, lugar + FRENTE))
	boneco.Parent = pasta
	vovo = boneco
	local parado = animacao(boneco, ANIM_PARADO)
	if parado then
		parado:Play()
	end
	acenar = animacao(boneco, ANIM_ACENAR)
end

-- Põe cada um no seu lugar (o boneco pode nascer depois de a cena começar).
-- Devolve true quando já há alguém na porta: só então o tempo da cena anda.
function Abertura.juntar(lista: { Player }): boolean
	local alguem = false
	for i, jogador in lista do
		local personagem = jogador.Character
		local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoide = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if not (personagem and raiz and humanoide and personagem.Parent) then
			continue
		end
		if presos[jogador] ~= personagem then
			local x = porta.X + (LUGARES[i] or 0)
			local chao = noChao(x, porta.Z + 2.6)
			local centro = chao + Vector3.new(0, humanoide.HipHeight + raiz.Size.Y / 2, 0)
			Vigia.liberar(jogador)
			personagem:PivotTo(CFrame.lookAt(centro, centro + FRENTE))
			raiz.AssemblyLinearVelocity = Vector3.zero
			raiz.Anchored = true
			presos[jogador] = personagem
		end
		alguem = true
	end
	return alguem
end

-- Diz qual fala está na vez, pelo tempo que já passou. 0 = ainda só a fachada.
function Abertura.narrar(passado: number)
	local regras = Config.Abertura
	local fim = regras.antes
	local vez = 0
	for i, fala in regras.falas do
		if passado >= fim then
			vez = i
		end
		fim += fala.segundos
	end
	if vez == #regras.falas and Estado.v.fala ~= vez and acenar then
		acenar:Play()
	end
	Estado.v.fala = vez
end

return Abertura
