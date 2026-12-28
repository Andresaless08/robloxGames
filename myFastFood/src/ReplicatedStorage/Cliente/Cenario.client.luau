-- O que é só visual e roda em cada aparelho: placas no idioma do jogador, dia e noite, e as pás do moinho.
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
