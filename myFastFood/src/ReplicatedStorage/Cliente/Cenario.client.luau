-- O que é só visual e roda em cada aparelho: a fama em cima de cada restaurante, placas no idioma do jogador, dia e noite, e as pás do moinho.
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mapa = require(ReplicatedStorage:WaitForChild("Compartilhado"):WaitForChild("Mapa"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Textos = require(ReplicatedStorage:WaitForChild("Compartilhado"):WaitForChild("Textos"))

require(script.Parent:WaitForChild("Ceu")).iniciar()

local idioma = Textos.idiomaDe(LocalizationService.RobloxLocaleId)

-- toda placa guarda o código do texto no atributo "Texto"; os outros atributos são os valores
local function traduzir(rotulo: Instance)
	local codigo = rotulo:GetAttribute("Texto")
	if codigo then
		local texto = Textos.t(codigo, idioma, rotulo:GetAttributes())
		if rotulo:IsA("TextLabel") then
			rotulo.Text = texto
		elseif rotulo:IsA("ProximityPrompt") then
			rotulo.ActionText = texto
		end
	end
end
local function cuidar(rotulo: Instance)
	if rotulo:IsA("TextLabel") or rotulo:IsA("ProximityPrompt") then
		traduzir(rotulo)
		-- o servidor troca o código quando o lote ganha dono
		rotulo:GetAttributeChangedSignal("Texto"):Connect(function()
			traduzir(rotulo)
		end)
	end
end
for _, d in workspace:GetDescendants() do
	cuidar(d)
end
workspace.DescendantAdded:Connect(cuidar)

-- a estrela e a fama em cima de cada restaurante com dono
for n = 1, Mapa.LOTES do
	local lote = workspace:WaitForChild("Map"):WaitForChild("Lot" .. n)
	local onde = Instance.new("Attachment")
	onde.Name = "FameSpot"
	onde.Parent = workspace.Terrain
	onde.WorldPosition = Mapa.lote(n) * Vector3.new(0, 30, -48)
	local jogador = game:GetService("Players").LocalPlayer
	local gui = Ui.criar("BillboardGui", { Name = "FameTag", Size = UDim2.new(8, 24, 3, 9), Adornee = onde, MaxDistance = 420, LightInfluence = 0, Enabled = false, ResetOnSpawn = false }, jogador:WaitForChild("PlayerGui"))
	local fundo = Ui.vidro({ Size = UDim2.fromScale(1, 1) }, gui)
	Ui.icone("estrela", { Position = UDim2.fromScale(0.06, 0.12), Size = UDim2.fromScale(0.32, 0.76) }, fundo)
	local valor = Ui.texto({ Position = UDim2.fromScale(0.4, 0.12), Size = UDim2.fromScale(0.54, 0.76) }, fundo)
	local function mostrar()
		local fama = lote:GetAttribute("Fama")
		gui.Enabled = fama ~= nil and not jogador:GetAttribute("Construindo")
		valor.Text = string.format("%.1f", fama or 0)
	end
	lote:GetAttributeChangedSignal("Fama"):Connect(mostrar)
	jogador:GetAttributeChangedSignal("Construindo"):Connect(mostrar)
	mostrar()
end

-- Portas: a folha gira na dobradiça quando alguém chega perto, para o lado de lá de quem vem.
local PERTO, ABERTA = 5.5, math.rad(84)
local folhas: { [Model]: { fechada: CFrame, meio: Vector3, lado: number, k: number, quer: number, vira: number } } = {}
local function cuidarDaFolha(f: Instance)
	if f:IsA("Model") and f:IsDescendantOf(workspace) then
		local fechada, lado = f:GetPivot(), f:GetAttribute("Lado") or 1
		folhas[f] = { fechada = fechada, meio = (fechada * CFrame.new(1.8 * lado, 0, 0)).Position, lado = lado, k = 0, quer = 0, vira = 1 }
	end
end
for _, f in CollectionService:GetTagged("DoorLeaf") do
	cuidarDaFolha(f)
end
CollectionService:GetInstanceAddedSignal("DoorLeaf"):Connect(cuidarDaFolha)
CollectionService:GetInstanceRemovedSignal("DoorLeaf"):Connect(function(f)
	folhas[f :: Model] = nil
end)
task.spawn(function()
	local palco = workspace:WaitForChild("Crowd")
	while true do
		task.wait(0.12)
		local camera = workspace.CurrentCamera.CFrame.Position
		local gente: { Vector3 } = {}
		local function juntar(m: Instance)
			local raiz = m:FindFirstChild("HumanoidRootPart")
			if raiz then
				table.insert(gente, (raiz :: BasePart).Position)
			end
		end
		for _, j in game:GetService("Players"):GetPlayers() do
			if j.Character then
				juntar(j.Character)
			end
		end
		for _, pasta in palco:GetChildren() do
			for _, m in pasta:GetChildren() do
				juntar(m)
			end
		end
		for _, f in folhas do
			f.quer = 0
			if (f.meio - camera).Magnitude < 140 then
				for _, p in gente do
					if math.abs(p.X - f.meio.X) < PERTO and math.abs(p.Z - f.meio.Z) < PERTO and math.abs(p.Y - f.meio.Y) < 8 then
						f.quer = 1
						if f.k == 0 then
							f.vira = if f.fechada:PointToObjectSpace(p).Z > 0 then 1 else -1
						end
						break
					end
				end
			end
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	for m, f in folhas do
		if f.k ~= f.quer then
			f.k = if f.quer > f.k then math.min(1, f.k + dt * 4) else math.max(0, f.k - dt * 2.5)
			local s = f.k * f.k * (3 - 2 * f.k)
			m:PivotTo(f.fechada * CFrame.Angles(0, f.lado * f.vira * ABERTA * s, 0))
		end
	end
	for _, pas in CollectionService:GetTagged("Blades") do
		local eixo = pas:FindFirstChild("Axle")
		if eixo and pas:IsDescendantOf(workspace) then
			local centro = eixo.CFrame
			local volta = centro * CFrame.Angles(0, 0, dt * (if pas:GetAttribute("Veloz") then 2.6 else 0.6)) * centro:Inverse()
			pas:PivotTo(volta * pas:GetPivot())
		end
	end
end)
