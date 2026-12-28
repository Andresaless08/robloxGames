-- Liga o servidor e decide o papel dele: lobby ou partida.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)

Remotos.criar()
-- as melhorias permanentes valem no lobby e na partida
require(script.Parent.Oficina).iniciar()
require(script.Parent.Etiqueta).iniciar()
require(script.Parent.Moderacao).iniciar()

-- Servidor reservado = partida. O dono 0 separa dos servidores VIP comprados
-- por jogadores, que também têm PrivateServerId mas abrem como lobby.
local reservado = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local ehPartida = reservado

if RunService:IsStudio() then
	reservado = false
	ehPartida = Config.Teste.IniciarComoPartida
	-- um teste automático pode pedir o papel
	local argumentos = game:GetService("StudioTestService"):GetTestArgs()
	if type(argumentos) == "table" and argumentos.papel then
		ehPartida = argumentos.papel == "partida"
	end
end

local function iniciarPartida()
	require(script.Parent.partida.Servico).iniciar(reservado)
	ReplicatedStorage:SetAttribute("Papel", "partida")
end

if ehPartida then
	iniciarPartida()
else
	local Lobby = require(script.Parent.lobby.Lobby)
	local Mural = require(script.Parent.lobby.Mural)
	Lobby.iniciar(function()
		Mural.parar()
		Lobby.parar()
		iniciarPartida()
	end)
	Mural.iniciar()
	ReplicatedStorage:SetAttribute("Papel", "lobby")
end
