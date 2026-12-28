-- Placas de texto e botões de interação colocados sobre as peças do mapa.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Rotulos = {}

export type Opcoes = {
	largura: number?,
	altura: number?,
	subir: number?,
	distancia: number?, -- quão perto é preciso estar para ver
}

function Rotulos.placa(parte: BasePart, texto: string, opcoes: Opcoes?)
	local gui = parte:FindFirstChild("Placa") :: BillboardGui?
	if not gui then
		local o: Opcoes = opcoes or {}
		local novo = Instance.new("BillboardGui")
		novo.Name = "Placa"
		novo.Size = UDim2.fromOffset(o.largura or 170, o.altura or 46)
		novo.StudsOffsetWorldSpace = Vector3.new(0, o.subir or 5, 0)
		novo.AlwaysOnTop = true
		-- quem liga e desliga é o aparelho do jogador (Cliente/Placas)
		novo:SetAttribute("Distancia", o.distancia or Config.Placas.distancia)
		novo:SetAttribute("Encolher", true)
		CollectionService:AddTag(novo, "Placa")

		local rotulo = Instance.new("TextLabel")
		rotulo.Name = "Texto"
		rotulo.Size = UDim2.fromScale(1, 1)
		rotulo.BackgroundColor3 = Color3.fromRGB(255, 246, 229)
		rotulo.BackgroundTransparency = 0.15
		rotulo.TextColor3 = Color3.fromRGB(58, 42, 32)
		rotulo.Font = Enum.Font.GothamBold
		rotulo.TextScaled = true
		rotulo.Parent = novo

		local canto = Instance.new("UICorner")
		canto.Parent = rotulo
		local limite = Instance.new("UITextSizeConstraint")
		limite.MaxTextSize = 16
		limite.Parent = rotulo

		novo.Parent = parte
		gui = novo
	end
	local rotulo = (gui :: BillboardGui):FindFirstChild("Texto") :: TextLabel
	rotulo.Text = texto
end

function Rotulos.prompt(parte: BasePart, acao: string, texto: string, distancia: number, segurar: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = texto
	prompt.ObjectText = ""
	prompt.MaxActivationDistance = distancia
	prompt.HoldDuration = segurar
	prompt.RequiresLineOfSight = false
	-- quem desenha o botão é o aparelho do jogador (Cliente/Acoes): quadrado na tela
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt:SetAttribute("Acao", acao)
	-- quem mostra ou esconde o botão é o aparelho do jogador (Cliente/Interacao)
	CollectionService:AddTag(prompt, "Botao")
	prompt.Parent = parte
	return prompt
end

return Rotulos
