-- O recorde de dias escrito em cima da cabeça de cada jogador, no lobby e na partida.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)

local Etiqueta = {}

local NOME = "Recorde"

local function escrever(jogador: Player)
	local personagem = jogador.Character
	local cabeca = personagem and personagem:FindFirstChild("Head")
	local placa = cabeca and cabeca:FindFirstChild(NOME)
	local texto = placa and placa:FindFirstChildOfClass("TextLabel")
	if not texto then
		return
	end
	-- sem o atributo os dados ainda não chegaram
	local recorde = jogador:GetAttribute("Recorde")
	texto.Visible = recorde ~= nil
	if recorde == 0 then
		texto.Text = "🌱 Novato"
	elseif recorde then
		texto.Text = `🏆 {Formulas.emDias(recorde)}`
	end
	local classe = Config.Classes.papeis[jogador:GetAttribute("Classe") or ""]
	if classe and recorde then
		texto.Text ..= `\n{classe.nome}`
	end
end

local function criar(jogador: Player, personagem: Model)
	local cabeca = personagem:WaitForChild("Head", 10)
	if not cabeca or cabeca:FindFirstChild(NOME) then
		return
	end
	local placa = Instance.new("BillboardGui")
	placa.Name = NOME
	placa.Size = UDim2.fromOffset(170, 44)
	placa.StudsOffsetWorldSpace = Vector3.new(0, Config.Ranking.alturaDaEtiqueta, 0)
	placa.MaxDistance = Config.Ranking.distanciaDaEtiqueta

	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.GothamBold
	texto.TextSize = 16
	texto.TextYAlignment = Enum.TextYAlignment.Bottom
	texto.TextColor3 = Color3.fromRGB(255, 214, 92)
	texto.TextStrokeTransparency = 0.3
	texto.Parent = placa

	placa.Parent = cabeca
	escrever(jogador)
end

function Etiqueta.iniciar()
	local function entrou(jogador: Player)
		jogador.CharacterAdded:Connect(function(personagem)
			criar(jogador, personagem)
		end)
		for _, atributo in { "Recorde", "Classe" } do
			jogador:GetAttributeChangedSignal(atributo):Connect(function()
				escrever(jogador)
			end)
		end
		if jogador.Character then
			task.spawn(criar, jogador, jogador.Character)
		end
	end
	Players.PlayerAdded:Connect(entrou)
	for _, jogador in Players:GetPlayers() do
		entrou(jogador)
	end
end

return Etiqueta
