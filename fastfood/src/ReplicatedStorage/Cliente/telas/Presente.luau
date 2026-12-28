-- Janela do presente da Dona Mimosa, aberta falando com ela na praça do lobby.

local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Presente = {}

local LARGURA = 420

-- A janela de avaliação é do próprio Roblox: só funciona no jogo publicado, e não para o dono do jogo.
local function pedirAvaliacao(falhou: (() -> ())?)
	task.spawn(function()
		local ok = pcall(function()
			SocialService:PromptFeedbackSubmissionAsync()
		end)
		if not ok and falhou then
			falhou()
		end
	end)
end

-- O botão que fica sempre à mão no lobby, no alto da pilha da direita (embaixo ele cobria o pulo no celular).
local function botaoDaTela(gui: ScreenGui): Frame
	local quadro = Ui.grupo(gui, UDim2.fromOffset(76, 76), Ui.colunaDaDireita(0), Vector2.new(1, 0))
	Ui.aoMudarTela(function()
		quadro.Position = Ui.colunaDaDireita(0)
	end)
	Ui.botaoDeVidro(quadro, "avaliar", "Avaliar", 76, UDim2.new(), function()
		pedirAvaliacao()
	end)
	return quadro
end

function Presente.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer
	local valor = Config.Presente.dinheiro

	local painel = Ui.painel(gui, UDim2.fromOffset(LARGURA, 168), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	painel.Visible = false
	painel.ZIndex = 9
	Ui.toldo(painel, LARGURA)
	local titulo = Ui.titulo(painel, "PRESENTE DA MIMOSA", UDim2.fromOffset(LARGURA - 70, 30), UDim2.fromOffset(12, 20), 19)
	titulo.TextWrapped = false
	Ui.fechar(painel, UDim2.fromOffset(LARGURA - 42, 20), function()
		Ui.janela = nil
	end)

	Ui.texto(painel, `Na sua sala, sua equipe começa com +${valor} moedas.`, UDim2.fromOffset(LARGURA - 24, 26), UDim2.fromOffset(12, 58), 17)

	local pegar = Ui.botao(painel, "PEGAR PRESENTE", Ui.cores.destaque, UDim2.fromOffset(LARGURA - 28, 56), UDim2.fromOffset(14, 96), function()
		Remotos.pegar("Presente"):FireServer()
	end)

	-- só depois do presente: os botões de apoiar o jogo. Nada aqui é condição para ganhar.
	local convite = Ui.texto(painel, "Está gostando? Me conta!", UDim2.fromOffset(LARGURA - 24, 20), UDim2.fromOffset(12, 164), 15)
	local avaliar = Ui.botao(painel, "👍 AVALIAR O JOGO", Ui.cores.principal, UDim2.fromOffset(LARGURA - 28, 52), UDim2.fromOffset(14, 190), function()
		pedirAvaliacao()
	end)
	local favoritar = Ui.botao(painel, "⭐ FAVORITAR O JOGO", Ui.cores.principal, UDim2.fromOffset(LARGURA - 28, 52), UDim2.fromOffset(14, 250), function()
		-- abre a confirmação do próprio Roblox (no Studio pode não abrir)
		pcall(function()
			AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
	end)
	local dica = Ui.texto(painel, "O 👍 também fica na página do jogo, no Roblox.", UDim2.fromOffset(LARGURA - 24, 20), UDim2.fromOffset(12, 310), 13)

	local atalho = botaoDaTela(gui)

	return function(papel: string?)
		local noLobby = papel == "lobby"
		if not noLobby and Ui.janela == "presente" then
			Ui.janela = nil
		end
		painel.Visible = noLobby and Ui.janela == "presente"
		atalho.Visible = noLobby and Ui.janela == nil and (jogador:GetAttribute("Equipe") or 0) == 0
		if not painel.Visible then
			return
		end
		local pego = jogador:GetAttribute("Presente") == true
		pegar.Text = if pego then "PRESENTE PEGO ✔" else "PEGAR PRESENTE"
		pegar.BackgroundColor3 = if pego then Ui.cores.bomEscuro else Ui.cores.destaque
		painel.Size = UDim2.fromOffset(LARGURA, if pego then 344 else 168)
		convite.Visible, avaliar.Visible, favoritar.Visible, dica.Visible = pego, pego, pego, pego
	end
end

return Presente
