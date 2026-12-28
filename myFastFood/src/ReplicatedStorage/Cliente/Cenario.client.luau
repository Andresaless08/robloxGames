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
	onde.WorldPosition = Mapa.lote(n) * Vector3.new(0, 25, -48)
	local gui = Ui.criar("BillboardGui", { Name = "FameTag", Size = UDim2.new(8, 24, 3, 9), Adornee = onde, MaxDistance = 420, LightInfluence = 0, Enabled = false, ResetOnSpawn = false }, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
	local fundo = Ui.vidro({ Size = UDim2.fromScale(1, 1) }, gui)
	Ui.icone("estrela", { Position = UDim2.fromScale(0.06, 0.12), Size = UDim2.fromScale(0.32, 0.76) }, fundo)
	local valor = Ui.texto({ Position = UDim2.fromScale(0.4, 0.12), Size = UDim2.fromScale(0.54, 0.76) }, fundo)
	local function mostrar()
		local fama = lote:GetAttribute("Fama")
		gui.Enabled = fama ~= nil
		valor.Text = string.format("%.1f", fama or 0)
	end
	lote:GetAttributeChangedSignal("Fama"):Connect(mostrar)
	mostrar()
end

RunService.RenderStepped:Connect(function(dt)
	for _, pas in CollectionService:GetTagged("Blades") do
		local eixo = pas:FindFirstChild("Axle")
		if eixo and pas:IsDescendantOf(workspace) then
			local centro = eixo.CFrame
			local volta = centro * CFrame.Angles(0, 0, dt * (if pas:GetAttribute("Veloz") then 2.6 else 0.6)) * centro:Inverse()
			pas:PivotTo(volta * pas:GetPivot())
		end
	end
end)
