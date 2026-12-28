-- Cozinha de brincar, o lado de cada jogador: o botão de cada máquina só aparece quando há o
-- que fazer ali, com o texto que o servidor mandou (atributo "T_<máquina>" do jogador).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Acoes = require(script.Parent.Acoes)
local Ui = require(script.Parent.Ui)

local Treino = {}

-- Devolve a função que desliga tudo.
function Treino.iniciar(): () -> ()
	local jogador = Players.LocalPlayer
	local espera = 0
	local conexao = RunService.Heartbeat:Connect(function(dt)
		espera -= dt
		if espera > 0 then
			return
		end
		espera = 0.15
		for _, parte in CollectionService:GetTagged("EstacaoDeTreino") do
			if parte:IsA("BasePart") and parte:IsDescendantOf(workspace) then
				local prompt = parte:FindFirstChildOfClass("ProximityPrompt")
				local texto = jogador:GetAttribute("T_" .. tostring(parte:GetAttribute("Estacao")))
				if prompt then
					Acoes.preparar(prompt) -- o botão é o quadrado da tela
					local ligado = type(texto) == "string" and texto ~= "" and Ui.janela == nil
					prompt.Enabled = ligado
					if ligado then
						prompt.ActionText = texto
					end
				end
			end
		end
	end)

	return function()
		conexao:Disconnect()
	end
end

return Treino
