-- O que fica na tela do lobby: a dica do caminhão, as Fichas e o painel da equipe.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Lobby = {}

function Lobby.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer

	-- em cima: para onde ir
	local dica = Ui.vidro(gui, UDim2.fromOffset(380, 42), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0), 21)
	Ui.figura(dica, "caminhao", 52, UDim2.fromOffset(-6, -5))
	local frase = Ui.texto(dica, "Siga a seta e suba em um caminhão", UDim2.fromOffset(310, 42), UDim2.fromOffset(52, 0), 16)
	frase.FontFace = Ui.fontes.forte
	frase.TextColor3 = Ui.cores.branco
	frase.TextXAlignment = Enum.TextXAlignment.Left

	-- as Fichas, no canto
	local placaFichas = Ui.vidro(gui, UDim2.fromOffset(150, 42), UDim2.fromOffset(8, 8), Vector2.zero, 21)
	Ui.figura(placaFichas, "ficha", 52, UDim2.fromOffset(-6, -5))
	local fichas = Ui.texto(placaFichas, "", UDim2.fromOffset(92, 42), UDim2.fromOffset(54, 0), 24)
	fichas.FontFace = Ui.fontes.numero
	fichas.TextColor3 = Ui.cores.branco
	fichas.TextXAlignment = Enum.TextXAlignment.Left
	fichas.TextWrapped = false

	-- o caminhão em que a pessoa está
	local painel = Ui.vidro(gui, UDim2.fromOffset(280, 392), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5), 18)
	painel.Visible = false
	local titulo = Ui.titulo(painel, "", UDim2.fromOffset(252, 34), UDim2.fromOffset(14, 10), 24, Ui.cores.laranja)
	local linha = Ui.forma(painel, UDim2.fromOffset(252, 1), UDim2.fromOffset(14, 48), Ui.cores.branco)
	linha.BackgroundTransparency = 0.85
	local vagas = {}
	for i = 1, Config.Lobby.vagas do
		local y = 58 + (i - 1) * 32
		local fundo = Ui.placaDeVidro(painel, UDim2.fromOffset(252, 28), UDim2.fromOffset(14, y), 10)
		local figura = Ui.figura(fundo, "pessoa", 26, UDim2.fromOffset(4, 1))
		local nome = Ui.texto(fundo, "", UDim2.fromOffset(212, 28), UDim2.fromOffset(36, 0), 15)
		nome.FontFace = Ui.fontes.forte
		nome.TextColor3 = Ui.cores.branco
		nome.TextXAlignment = Enum.TextXAlignment.Left
		nome.TextTruncate = Enum.TextTruncate.AtEnd
		vagas[i] = { figura = figura, nome = nome }
	end
	local situacao = Ui.texto(painel, "", UDim2.fromOffset(252, 26), UDim2.fromOffset(14, 190), 16)
	situacao.FontFace = Ui.fontes.numero
	situacao.TextColor3 = Ui.cores.fraco

	local function pedir(pedido: string)
		Remotos.pegar("Equipe"):FireServer(pedido)
	end
	local modo = Ui.botaoDeVidroLargo(painel, "", Ui.cores.principal, UDim2.fromOffset(252, 46), UDim2.fromOffset(14, 222), function()
		pedir("modo")
	end)
	local comecar = Ui.botaoDeVidroLargo(painel, "COMEÇAR", Ui.cores.destaque, UDim2.fromOffset(252, 52), UDim2.fromOffset(14, 276), function()
		pedir("comecar")
	end)
	comecar.TextSize = 21
	Ui.botaoDeVidroLargo(painel, "SAIR", Ui.cores.apagado, UDim2.fromOffset(252, 44), UDim2.fromOffset(14, 336), function()
		pedir("sair")
	end)

	-- quem caiu da partida e ainda pode voltar
	local quadroVolta = Ui.grupo(gui, UDim2.fromOffset(280, 56), UDim2.new(0.5, 0, 1, -70), Vector2.new(0.5, 1))
	Ui.botaoDeVidroLargo(quadroVolta, "VOLTAR PARA A PARTIDA", Ui.cores.destaque, UDim2.fromScale(1, 1), UDim2.new(), function()
		Remotos.pegar("VoltarPartida"):FireServer()
	end)

	return function()
		quadroVolta.Visible = jogador:GetAttribute("PodeVoltar") == true
		local indice = jogador:GetAttribute("Equipe") or 0
		dica.Visible = Ui.janela == nil and indice == 0
		placaFichas.Visible = Ui.janela == nil
		fichas.Text = `{jogador:GetAttribute("Fichas") or 0}`

		local pasta = ReplicatedStorage:FindFirstChild("Lobby")
		local equipe = pasta and pasta:FindFirstChild("Equipe" .. indice)
		painel.Visible = equipe ~= nil and Ui.janela == nil
		if not equipe then
			return
		end

		local membros = HttpService:JSONDecode(equipe:GetAttribute("Membros") or "[]")
		titulo.Text = `CAMINHÃO {indice}`
		for i, vaga in vagas do
			local membro = membros[i]
			vaga.nome.Text = if membro then membro.nome else "vaga livre"
			vaga.nome.TextTransparency = if membro then 0 else 0.55
			vaga.figura.ImageTransparency = if membro then 0 else 0.6
			Ui.trocarFigura(vaga.figura, if membro and i == 1 then "coroa" else "pessoa")
		end

		local lider = membros[1] ~= nil and membros[1].id == jogador.UserId
		local contagem = equipe:GetAttribute("Contagem") or 0
		local enviando = equipe:GetAttribute("Enviando") == true
		if enviando then
			situacao.Text = "Partindo..."
		elseif contagem > 0 then
			situacao.Text = `Saindo em {contagem}`
		elseif lider then
			situacao.Text = `Aperte Começar em {equipe:GetAttribute("Prazo") or 0}s`
		else
			situacao.Text = `Esperando o líder ({equipe:GetAttribute("Prazo") or 0}s)`
		end

		modo.Text = if equipe:GetAttribute("SoAmigos") then "SÓ AMIGOS" else "ABERTA PARA TODOS"
		modo.BackgroundColor3 = if lider then Ui.cores.principal else Ui.cores.apagado
		comecar.Visible = lider and not enviando and contagem == 0
	end
end

return Lobby
