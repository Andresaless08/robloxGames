-- Os lugares de cada aparelho (Config.Vagas). Quem vai trabalhar pega um lugar e o devolve
-- no fim; com todos ocupados, ninguém mais usa, nem jogador nem funcionário.
-- Quem decide é o servidor; a peça só ganha o atributo `Cheia` para o botão sumir no cliente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Vagas = {}

local usadas: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function limite(acao: string): number
	return Config.Vagas[acao] or math.huge
end

function Vagas.cheia(parte: Instance, acao: string): boolean
	return (usadas[parte] or 0) >= limite(acao)
end

local function publicar(parte: Instance, acao: string)
	parte:SetAttribute("Cheia", Vagas.cheia(parte, acao))
end

-- Devolve a função que desocupa o lugar, ou nil se não há vaga.
function Vagas.pegar(parte: Instance, acao: string): (() -> ())?
	if Vagas.cheia(parte, acao) then
		return nil
	end
	usadas[parte] = (usadas[parte] or 0) + 1
	publicar(parte, acao)
	local devolvida = false
	return function()
		if devolvida then
			return
		end
		devolvida = true
		usadas[parte] = math.max(0, (usadas[parte] or 1) - 1)
		publicar(parte, acao)
	end
end

return Vagas
