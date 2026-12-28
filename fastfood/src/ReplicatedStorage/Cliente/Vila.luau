-- O que é só de ver no lobby: a hora do céu, as pás do moinho girando, a janela que os
-- pontos do cenário abrem e a seta que leva até um caminhão (é lá que o jogo começa).

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Acoes = require(script.Parent.Acoes)
local Seta = require(script.Parent.Seta)
local Ui = require(script.Parent.Ui)
local Treino = require(script.Parent.Treino)

local Vila = {}

local VOLTA = math.rad(25) -- por segundo

-- O caminhão mais perto que ainda aceita gente (nem cheio, nem só de amigos, nem já saindo).
local function caminhaoParaEntrar(raiz: BasePart): BasePart?
	local pasta = ReplicatedStorage:FindFirstChild("Lobby")
	local melhor, menor = nil, math.huge
	for _, piso in CollectionService:GetTagged("Caminhonete") do
		if piso:IsA("BasePart") and piso:IsDescendantOf(workspace) then
			local equipe = pasta and pasta:FindFirstChild("Equipe" .. tostring(piso:GetAttribute("Indice")))
			local livre = true
			if equipe then
				local membros = HttpService:JSONDecode(equipe:GetAttribute("Membros") or "[]")
				livre = #membros < Config.Lobby.vagas
					and equipe:GetAttribute("Enviando") ~= true
					and not (equipe:GetAttribute("SoAmigos") == true and #membros > 0)
			end
			local distancia = (piso.Position - raiz.Position).Magnitude
			if livre and distancia < menor then
				melhor, menor = piso, distancia
			end
		end
	end
	return melhor
end

-- Devolve a função que desliga tudo.
function Vila.iniciar(gui: ScreenGui): () -> ()
	local jogador = Players.LocalPlayer
	Lighting.ClockTime = Config.Lobby.hora
	require(script.Parent.Gestos).iniciar()
	local pararTreino = Treino.iniciar()
	local pararAcoes = Acoes.iniciar(gui)

	-- a seta fica no caminhão até a pessoa subir em um
	local seta = Seta.criar()
	local alvo: BasePart? = nil
	local espera = 0

	local conexoes = {
		RunService.RenderStepped:Connect(function(dt)
			for _, modelo in CollectionService:GetTagged("Gira") do
				if modelo:IsA("Model") and modelo.PrimaryPart and modelo:IsDescendantOf(workspace) then
					modelo:PivotTo(modelo:GetPivot() * CFrame.Angles(0, 0, VOLTA * dt))
				end
			end

			local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local naEquipe = (jogador:GetAttribute("Equipe") or 0) ~= 0
			espera -= dt
			if espera <= 0 then
				espera = 0.4
				alvo = if raiz and not naEquipe then caminhaoParaEntrar(raiz) else nil
			end
			seta.apontar(if alvo and not naEquipe then alvo else nil)
		end),
		ProximityPromptService.PromptTriggered:Connect(function(prompt)
			local janela = prompt:GetAttribute("Janela")
			if janela then
				Ui.janela = janela
			end
		end),
	}

	return function()
		pararTreino()
		pararAcoes()
		seta.destruir()
		for _, conexao in conexoes do
			conexao:Disconnect()
		end
		if Ui.janela == "classe" or Ui.janela == "presente" then
			Ui.janela = nil
		end
	end
end

return Vila
