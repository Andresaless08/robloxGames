-- Depósito de trigo: moinho de madeira com tulha, pedra de moer, estrado com sacos de farinha.
-- Só visual. Quem decide o trigo, a farinha e se está moendo é a Cozinha/Partida; aqui só mostramos.
-- `preparar` monta a arte em cima do bloco invisível com a etiqueta `DepositoDeTrigo`
-- (a frente do moinho olha para +X, para o lado do caminho do trigo).
-- `mostrar` acerta os feixes, os sacos e a pedra girando; só redesenha quando os números mudam.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Pecas = require(script.Parent.Pecas)
local Sons = require(script.Parent.Sons)

local Deposito = {}

local MADEIRA = Color3.fromRGB(176, 126, 78)
local MADEIRA_ESCURA = Color3.fromRGB(104, 70, 46)
local PEDRA = Color3.fromRGB(190, 184, 172)
local PEDRA_MOER = Color3.fromRGB(150, 146, 140)
local TELHA = Color3.fromRGB(138, 78, 46)
local TELHA_ESCURA = Color3.fromRGB(118, 64, 38)
local CREME = Color3.fromRGB(255, 246, 229)
local TRIGO = Color3.fromRGB(222, 186, 96)
local SACO = Color3.fromRGB(236, 224, 196)

local CENTRO_ROSCA = Vector3.new(4.45, 2.2, 2.6) -- pedra de moer, em relação ao chão do bloco
local FEIXES_MAX = 9
local SACOS_MAX = 12

local feixes: { BasePart } = {}
local sacos: { BasePart } = {}
local girantes: { BasePart } = {}
local po: { ParticleEmitter } = {}
local centro = CFrame.new()
local angulo = 0
local moendo = false
local ultimo: string? = nil
local conexao: RBXScriptConnection? = nil
local ronco: Sound?

local function molde(nome: string): BasePart?
	local modelos = ServerStorage:FindFirstChild("Modelos")
	local m = modelos and modelos:FindFirstChild(nome)
	return m and m:Clone() :: BasePart
end

function Deposito.preparar(parte: BasePart, visual: Instance)
	-- o bloco continua lá (etiqueta e colisão), mas invisível
	parte.Transparency = 1
	parte.CanQuery = false
	ronco = Sons.criar(parte, "moinho")
	table.clear(feixes)
	table.clear(sacos)
	table.clear(girantes)
	ultimo = nil
	moendo = false
	if conexao then
		conexao:Disconnect()
	end

	local pasta = Instance.new("Folder")
	pasta.Name = "DepositoDeTrigo"

	-- o pé do moinho fica no chão embaixo do bloco
	local chao = parte.Position.Y - parte.Size.Y / 2
	local base = CFrame.new(parte.Position.X, chao, parte.Position.Z)
	local v3 = Vector3.new

	local function pc(nome: string, tamanho: Vector3, pos: Vector3, cor: Color3, material: Enum.Material?, rot: CFrame?): Part
		local p = Pecas.bloco(pasta, tamanho, base * CFrame.new(pos) * (rot or CFrame.new()), cor, material)
		p.Name = nome
		return p
	end

	-- base de pedra e a casa (molde de malha; a porta olha para +X)
	pc("Alicerce", v3(8, 0.5, 8), v3(0, 0.25, 0), PEDRA, Enum.Material.Cobblestone)
	local casa = molde("CasaMoinho")
	if casa then
		casa.CFrame = base * CFrame.new(-0.7, 0.4 + casa.Size.Y / 2, 0) * CFrame.Angles(0, -math.pi / 2, 0)
		casa.Parent = pasta
	end

	-- alpendre sobre o estrado: dois pilares, viga e telhado de tábuas
	local queda = math.rad(-14)
	for _, z in { -3.2, 3.2 } do
		pc("PilarAlpendre", v3(0.36, 5.6, 0.36), v3(6.3, 2.8, z), MADEIRA_ESCURA, Enum.Material.Wood)
		pc("MaoFrancesa", v3(1.5, 0.22, 0.22), v3(5.8, 5.0, z), MADEIRA_ESCURA, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(-45)))
	end
	pc("Viga", v3(0.36, 0.4, 7.2), v3(6.3, 5.7, 0), MADEIRA_ESCURA, Enum.Material.Wood)
	for k = 0, 3 do
		local x = 3.4 + k * 1.05
		pc("Telha", v3(1.25, 0.16, 7.8), v3(x, 6.75 - k * 0.27, 0), if k % 2 == 0 then TELHA else TELHA_ESCURA, Enum.Material.WoodPlanks, CFrame.Angles(0, 0, queda))
	end
	-- lamparina pendurada, acesa à noite
	pc("Gancho", v3(0.06, 0.6, 0.06), v3(5.6, 5.4, 0), MADEIRA_ESCURA, Enum.Material.Metal)
	local lamparina = pc("Lamparina", v3(0.4, 0.55, 0.4), v3(5.6, 4.9, 0), Color3.fromRGB(255, 158, 66))
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Enabled = lamparina.Color, 14, 0.9, false
	luz.Parent = lamparina
	CollectionService:AddTag(lamparina, "LuzDaNoite")

	-- tulha de madeira atrás do moinho: o trigo é despejado pela boca de cima e desce pela bica
	pc("TulhaFundo", v3(1.6, 0.2, 2.6), v3(-4.8, 4.6, 0), MADEIRA_ESCURA, Enum.Material.Wood)
	pc("TulhaLado", v3(1.6, 3.8, 0.2), v3(-4.8, 6.5, -1.3), MADEIRA, Enum.Material.WoodPlanks)
	pc("TulhaLado", v3(1.6, 3.8, 0.2), v3(-4.8, 6.5, 1.3), MADEIRA, Enum.Material.WoodPlanks)
	pc("TulhaCosta", v3(0.2, 3.8, 2.6), v3(-5.7, 6.5, 0), MADEIRA, Enum.Material.WoodPlanks)
	pc("TulhaFrente", v3(0.2, 3.8, 2.6), v3(-3.9, 6.5, 0), MADEIRA, Enum.Material.WoodPlanks)
	for _, z in { -1.1, 1.1 } do
		pc("Escora", v3(0.3, 4.6, 0.3), v3(-5.4, 2.3, z), MADEIRA_ESCURA, Enum.Material.Wood)
	end
	pc("Bica", v3(1.3, 0.25, 1.6), v3(-3.5, 4.05, 0), MADEIRA, Enum.Material.WoodPlanks, CFrame.Angles(0, 0, math.rad(-35)))
	for i = 1, FEIXES_MAX do
		local col = (i - 1) % 3
		local fila = math.floor((i - 1) / 3)
		local feixe = pc("Feixe", v3(0.5, 0.45, 0.8), v3(-4.4 - 0.4 * col, 8, -0.7 + 0.7 * fila), TRIGO, Enum.Material.Grass)
		feixe.Transparency = 1
		table.insert(feixes, feixe)
	end

	-- estrado na frente da porta, com sacos de farinha empilhados
	pc("Estrado", v3(3.4, 0.6, 7), v3(4.8, 0.9, 0), MADEIRA, Enum.Material.WoodPlanks)
	for _, z in { -2.8, 2.8 } do
		pc("Pilar", v3(0.4, 0.6, 0.4), v3(6.2, 0.3, z), MADEIRA_ESCURA, Enum.Material.Wood)
	end
	for i = 1, SACOS_MAX do
		local col = (i - 1) % 3
		local fila = math.floor((i - 1) / 3)
		local cf = base * CFrame.new(3.75 + 0.95 * col, 1.2 + 0.5, -2.5 + 1 * fila)
		local saco = molde("SacoFarinha")
		if saco then
			saco.CFrame = cf * CFrame.Angles(0, math.pi / 2 + i * 0.7, 0)
			saco.Parent = pasta
		else
			saco = Pecas.empe(pasta, 0.8, 0.7, cf, SACO, Enum.Material.Fabric)
		end
		saco.Name = "Saco"
		saco.Transparency = 1
		table.insert(sacos, saco)
	end

	-- pedra de moer: uma roda de pedra num suporte de madeira, do lado do estrado
	centro = base * CFrame.new(CENTRO_ROSCA)
	pc("Suporte", v3(0.4, 2.7, 0.4), CENTRO_ROSCA + v3(0, 0.35, -1.3), MADEIRA_ESCURA, Enum.Material.Wood)
	pc("Suporte", v3(0.4, 2.7, 0.4), CENTRO_ROSCA + v3(0, 0.35, 1.3), MADEIRA_ESCURA, Enum.Material.Wood)
	pc("Travessa", v3(0.6, 0.4, 3), CENTRO_ROSCA + v3(0, 1.7, 0), MADEIRA_ESCURA, Enum.Material.Wood)
	local disco = Pecas.deitado(pasta, 2, 0.5, centro, PEDRA_MOER, Enum.Material.Slate)
	disco.Name = "PedraDeMoer"
	local olho = Pecas.deitado(pasta, 0.5, 0.6, centro, CREME, Enum.Material.SmoothPlastic)
	olho.Name = "Olho"
	local raio1 = Pecas.bloco(pasta, v3(0.6, 2, 0.2), centro, MADEIRA_ESCURA, Enum.Material.Wood)
	raio1.Name = "Raio"
	local raio2 = Pecas.bloco(pasta, v3(0.6, 0.2, 2), centro, MADEIRA_ESCURA, Enum.Material.Wood)
	raio2.Name = "Raio"
	for _, p in { disco, olho, raio1, raio2 } do
		table.insert(girantes, p)
	end

	-- enquanto mói: trigo caindo da bica e pó de farinha saindo da pedra
	table.clear(po)
	local function chuva(pos: Vector3, cor: Color3, quantos: number, tamanho: number, queda: number)
		local boca = pc("Poeira", v3(0.6, 0.2, 1), pos, cor)
		boca.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(cor)
		e.Size = NumberSequence.new(tamanho, tamanho * 0.5)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = NumberRange.new(0.5, 0.8)
		e.Rate = quantos
		e.Speed = NumberRange.new(0.5, 1.5)
		e.SpreadAngle = Vector2.new(30, 30)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Acceleration = v3(0, -queda, 0)
		e.LightInfluence = 1
		e.Enabled = false
		e.Parent = boca
		table.insert(po, e)
	end
	chuva(v3(-3.2, 3.8, 0), TRIGO, 30, 0.22, 14)
	chuva(CENTRO_ROSCA + v3(0.3, -0.8, 0), CREME, 40, 0.45, 4)

	pasta.Parent = visual

	-- a pedra gira só enquanto estiver moendo
	conexao = RunService.Heartbeat:Connect(function(dt)
		if not moendo then
			return
		end
		angulo += dt * 4
		local giro = centro * CFrame.Angles(angulo, 0, 0)
		for _, p in girantes do
			p.CFrame = giro
		end
	end)
end

-- trigo: feixes na tulha (até 9); farinha: sacos no estrado (até 12); moendo: a pedra gira
function Deposito.mostrar(trigo: number, farinha: number, mo: boolean)
	local chave = `{trigo}|{farinha}`
	if chave ~= ultimo then
		ultimo = chave
		for i, feixe in feixes do
			feixe.Transparency = if i <= trigo then 0 else 1
		end
		for i, saco in sacos do
			saco.Transparency = if i <= farinha then 0 else 1
		end
	end
	moendo = mo
	for _, e in po do
		e.Enabled = mo
	end
	Sons.ligar(ronco, mo)
end

return Deposito
