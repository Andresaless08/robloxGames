-- Teleporte entre servidores, com novas tentativas quando falha.

local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Envio = {}

local pendentes: { [Player]: { tentativas: number, aoFalhar: ((Player) -> ())? } } = {}

local function teleportar(placeId: number, jogadores: { Player }, opcoes: TeleportOptions): (boolean, any)
	return pcall(function()
		TeleportService:TeleportAsync(placeId, jogadores, opcoes)
	end)
end

-- Sem opções, os jogadores vão para um servidor público (o lobby).
-- Devolve false se nem conseguiu começar o teleporte.
function Envio.enviar(jogadores: { Player }, opcoes: TeleportOptions?, aoFalhar: ((Player) -> ())?): boolean
	local destino = opcoes or Instance.new("TeleportOptions")
	for _, jogador in jogadores do
		pendentes[jogador] = { tentativas = 1, aoFalhar = aoFalhar }
	end
	for tentativa = 1, Config.Teleporte.tentativas do
		local ok, erro = teleportar(game.PlaceId, jogadores, destino)
		if ok then
			return true
		end
		warn("[Envio] " .. tostring(erro))
		task.wait(Config.Teleporte.intervalo * tentativa)
	end
	return false
end

-- O teleporte pode começar e falhar depois; aí o Roblox avisa por aqui.
TeleportService.TeleportInitFailed:Connect(function(jogador, resultado, mensagem, placeId, opcoes)
	local pendente = pendentes[jogador]
	if not pendente then
		return
	end
	warn(`[Envio] {jogador.Name}: {resultado.Name} {mensagem}`)
	if pendente.tentativas >= Config.Teleporte.tentativas then
		pendentes[jogador] = nil
		if pendente.aoFalhar then
			pendente.aoFalhar(jogador)
		end
		return
	end
	pendente.tentativas += 1
	task.wait(Config.Teleporte.intervalo * pendente.tentativas)
	if jogador.Parent then
		teleportar(placeId, { jogador }, opcoes)
	end
end)

Players.PlayerRemoving:Connect(function(jogador)
	pendentes[jogador] = nil
end)

return Envio
