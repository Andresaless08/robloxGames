-- Botões de teste (tecla T). Só existem no Studio; o servidor ignora fora dele.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Testes = {}

local COMANDOS = {
	{ "Pular fase", "pularFase" },
	{ "Pular dia", "pularDia" },
	{ "+$100", "dinheiro" },
	{ "Fama +10", "famaMais" },
	{ "Fama -10", "famaMenos" },
	{ "Tempo rápido", "rapido" },
	{ "Reiniciar", "reiniciar" },
	{ "+500 Fichas", "fichas" },
}

function Testes.criar(gui: ScreenGui)
	if not RunService:IsStudio() or not Config.Teste.ComandosNoStudio then
		return
	end

	local barra = Ui.painel(gui, UDim2.fromOffset(#COMANDOS * 84 + 6, 40), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1))
	barra.BackgroundTransparency = 0.5
	-- escondida para não atrapalhar quem está testando o jogo: a tecla T mostra
	barra.Visible = false
	UserInputService.InputBegan:Connect(function(entrada, jaUsada)
		if not jaUsada and entrada.KeyCode == Enum.KeyCode.T then
			barra.Visible = not barra.Visible
		end
	end)
	for i, comando in COMANDOS do
		local botao = Ui.botao(barra, comando[1], Ui.cores.principalEscuro, UDim2.fromOffset(80, 32), UDim2.fromOffset((i - 1) * 84 + 5, 4), function()
			Remotos.pegar("Teste"):FireServer(comando[2])
		end)
		botao.TextSize = 12
	end
end

return Testes
