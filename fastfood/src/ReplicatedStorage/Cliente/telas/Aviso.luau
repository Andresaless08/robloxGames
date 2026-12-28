-- Avisos curtos no alto da tela. Um por vez: o novo substitui o anterior.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Aviso = {}

function Aviso.criar(gui: ScreenGui)
	local quadro = Ui.vidro(gui, UDim2.fromOffset(460, 40), UDim2.new(0.5, 0, 0, 68), Vector2.new(0.5, 0), 20)
	quadro.Visible = false
	local texto = Ui.texto(quadro, "", UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), 16)
	texto.FontFace = Ui.fontes.forte
	texto.TextColor3 = Ui.cores.branco

	local numero = 0
	Remotos.pegar("Aviso").OnClientEvent:Connect(function(mensagem: string)
		numero += 1
		local este = numero
		texto.Text = mensagem
		quadro.Visible = true
		task.delay(3, function()
			if numero == este then
				quadro.Visible = false
			end
		end)
	end)
end

return Aviso
