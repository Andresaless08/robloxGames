-- Recados entre servidores (MemoryStore): quem é a equipe de cada partida e
-- para qual partida cada pessoa pode voltar. Os recados são temporários: só
-- duram enquanto a partida continua avisando que está no ar. Só funciona no
-- jogo publicado; no Studio sem publicação as chamadas falham, avisam no
-- console e o jogo segue.

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Reservas = {}

export type DadosDaPartida = {
	jogadores: { number },
	lider: number,
	soAmigos: boolean,
}

local function tentar(funcao: () -> any): (boolean, any)
	local ok, resultado = pcall(funcao)
	if not ok then
		warn("[Reservas] " .. tostring(resultado))
		return false, nil
	end
	return true, resultado
end

function Reservas.gravarPartida(id: string, dados: DadosDaPartida): boolean
	return (tentar(function()
		MemoryStoreService:GetHashMap("Partidas"):SetAsync(id, dados, Config.Reconexao.validade)
	end))
end

-- O segundo valor é true quando a consulta falhou (não dá para saber se acabou).
function Reservas.lerPartida(id: string): (DadosDaPartida?, boolean)
	local ok, dados = tentar(function()
		return MemoryStoreService:GetHashMap("Partidas"):GetAsync(id)
	end)
	return dados, not ok
end

function Reservas.apagarPartida(id: string)
	tentar(function()
		MemoryStoreService:GetHashMap("Partidas"):RemoveAsync(id)
	end)
end

-- Ao entrar numa partida, é para ela que a pessoa volta se cair.
function Reservas.marcarVolta(userId: number, id: string)
	tentar(function()
		MemoryStoreService:GetHashMap("Volta"):SetAsync(tostring(userId), id, Config.Reconexao.validade)
	end)
end

-- Aviso periódico: mantém o recado vivo sem passar por cima de uma partida
-- mais nova em que a pessoa tenha entrado.
function Reservas.renovarVolta(userId: number, id: string)
	tentar(function()
		return MemoryStoreService:GetHashMap("Volta"):UpdateAsync(tostring(userId), function(atual)
			if atual == nil or atual == id then
				return id
			end
			return nil -- cancela
		end, Config.Reconexao.validade)
	end)
end

function Reservas.lerVolta(userId: number): string?
	local _, id = tentar(function()
		return MemoryStoreService:GetHashMap("Volta"):GetAsync(tostring(userId))
	end)
	return id
end

return Reservas
