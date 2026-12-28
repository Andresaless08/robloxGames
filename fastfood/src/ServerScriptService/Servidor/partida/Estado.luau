-- Números da partida. O servidor altera Estado.v e publica como atributos
-- em ReplicatedStorage.Estado, que os jogadores só conseguem ler.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)

local Estado = { v = {} :: { [string]: any } }

local pasta = Instance.new("Folder")
pasta.Name = "Estado"

function Estado.iniciar()
	pasta.Parent = ReplicatedStorage
end

function Estado.publicar()
	for nome, valor in Estado.v do
		pasta:SetAttribute(nome, valor)
	end
end

-- Fase em que os jogadores podem trabalhar.
function Estado.podeTrabalhar(): boolean
	return Formulas.podeTrabalhar(Estado.v.fase, Estado.v.fama)
end

return Estado
