-- Roda no aparelho do jogador: monta as telas do lobby ou da partida
-- e as mantém atualizadas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local jogador = Players.LocalPlayer
local telas = script.Parent:WaitForChild("telas")
local playerGui = jogador:WaitForChild("PlayerGui")

require(script.Parent:WaitForChild("Traducao")).iniciar()
require(script.Parent:WaitForChild("Placas")).iniciar()

local function novaTela(nome: string, ordem: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = nome
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = ordem
	return gui
end

local avisos = novaTela("Avisos", 5)
require(telas:WaitForChild("Aviso")).criar(avisos)
avisos.Parent = playerGui

-- o botão das melhorias fica por cima das telas do lobby e da partida
local melhorias = novaTela("Melhorias", 3)
local atualizarMelhorias = require(telas:WaitForChild("Melhorias")).criar(melhorias)
melhorias.Parent = playerGui

-- a engrenagem (som, qualidade, idioma) vale no lobby e na partida
local ajustes = novaTela("Ajustes", 4)
local atualizarAjustes = require(telas:WaitForChild("Ajustes")).criar(ajustes)
ajustes.Parent = playerGui
require(script.Parent:WaitForChild("Ajustes")).iniciar()

require(script.Parent:WaitForChild("Caminhoes")).iniciar()

local tela: ScreenGui? = nil
local atualizar: () -> () = function() end
local desligarVila: (() -> ())? = nil

local function montarLobby(gui: ScreenGui)
	local equipe = require(telas:WaitForChild("Lobby")).criar(gui)
	local classes = require(telas:WaitForChild("Classes")).criar(gui)
	local presente = require(telas:WaitForChild("Presente")).criar(gui)
	desligarVila = require(script.Parent:WaitForChild("Vila")).iniciar(gui)
	atualizar = function()
		equipe()
		classes()
		presente("lobby")
	end
end

local function montarPartida(gui: ScreenGui)
	local estado = ReplicatedStorage:WaitForChild("Estado")
	local atualizadores = {
		require(telas:WaitForChild("Hud")).criar(gui),
		require(telas:WaitForChild("Manha")).criar(gui),
		require(telas:WaitForChild("Guia")).criar(gui),
		require(telas:WaitForChild("Relatorio")).criar(gui),
		require(telas:WaitForChild("Funcionarios")).criar(gui),
		require(telas:WaitForChild("Abertura")).criar(),
	}
	require(telas:WaitForChild("Testes")).criar(gui)
	require(script.Parent.Interacao).iniciar()
	desligarVila = require(script.Parent:WaitForChild("Acoes")).iniciar(gui)
	require(script.Parent:WaitForChild("Ceu")).iniciar()
	require(script.Parent:WaitForChild("Paredes")).iniciar()
	require(script.Parent:WaitForChild("Gestos")).iniciar()
	atualizar = function()
		if estado:GetAttribute("fase") then
			for _, funcao in atualizadores do
				funcao(estado)
			end
		end
	end
end

local papelAtual: string? = nil

while true do
	local papel = ReplicatedStorage:GetAttribute("Papel")
	if papel and papel ~= papelAtual then
		papelAtual = papel
		atualizar = function() end
		if tela then
			tela:Destroy()
		end
		if desligarVila then
			desligarVila()
			desligarVila = nil
		end
		local gui = novaTela("Jogo", 0)
		if papel == "lobby" then
			montarLobby(gui)
		else
			montarPartida(gui)
		end
		gui.Parent = playerGui
		tela = gui
	end
	atualizar()
	atualizarMelhorias(papelAtual)
	atualizarAjustes(papelAtual)
	task.wait(0.1)
end
