-- Botão e painel das melhorias permanentes, só no lobby.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Melhorias = {}

local NOMES = {
	carne = { nome = "Carne", icone = "carne" },
	pao = { nome = "Pão", icone = "pao" },
	trigo = { nome = "Trigo", icone = "trigo" },
	milho = { nome = "Milho", icone = "milho" },
	velocidade = { nome = "Velocidade", icone = "sapato" },
	marketing = { nome = "Marketing", icone = "megafone" },
	preco = { nome = "Preço", icone = "etiqueta" },
}

local CARTAO, VAO, COLUNAS = Vector2.new(132, 128), 8, 4
local LARGURA = 10 * 2 + COLUNAS * CARTAO.X + (COLUNAS - 1) * VAO

-- Pacotes de Fichas por Robux: só aparecem os de produto já criado no site.
function Melhorias.vendidos()
	local vendidos = {}
	for _, pacote in Config.Melhorias.pacotes do
		if pacote.id ~= 0 then
			table.insert(vendidos, pacote)
		end
	end
	return vendidos
end

-- A fileira de botões para comprar Fichas (também usada na janela das classes).
function Melhorias.botoesDeFichas(painel: Instance, largura: number, y: number)
	local vendidos = Melhorias.vendidos()
	for i, pacote in vendidos do
		local cada = math.floor((largura - 20 - (#vendidos - 1) * VAO) / #vendidos)
		local x = 10 + (i - 1) * (cada + VAO)
		Ui.botao(painel, `+{pacote.fichas} Fichas (Robux)`, Ui.cores.destaque, UDim2.fromOffset(cada, 44), UDim2.fromOffset(x, y), function()
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, pacote.id)
		end)
	end
end

function Melhorias.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer

	-- à direita, em cima do botão Classe
	local abrir = Ui.grupo(gui, UDim2.fromOffset(76, 76), Ui.colunaDaDireita(1), Vector2.new(1, 0))
	Ui.aoMudarTela(function()
		abrir.Position = Ui.colunaDaDireita(1)
	end)
	Ui.botaoDeVidro(abrir, "melhoria", "Melhorias", 76, UDim2.new(), function()
		Ui.janela = "melhorias"
	end)

	local vendidos = Melhorias.vendidos()
	local filas = math.ceil(#Config.Melhorias.ordem / COLUNAS)
	local fimDosCartoes = 76 + filas * (CARTAO.Y + VAO)
	local altura = fimDosCartoes + (if #vendidos > 0 then 56 else 4)

	local painel = Ui.painel(gui, UDim2.fromOffset(LARGURA, altura), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	painel.Visible = false
	painel.ZIndex = 9
	Ui.toldo(painel, LARGURA)
	local titulo = Ui.titulo(painel, "", UDim2.fromOffset(LARGURA - 70, 30), UDim2.fromOffset(12, 20), 19)
	Ui.fechar(painel, UDim2.fromOffset(LARGURA - 42, 20), function()
		Ui.janela = nil
	end)
	local explica = Ui.texto(
		painel,
		"Valem para sempre. Cada dia sobrevivido dá algumas Fichas.",
		UDim2.fromOffset(LARGURA - 24, 20),
		UDim2.fromOffset(12, 50),
		13
	)
	explica.TextXAlignment = Enum.TextXAlignment.Left

	local cartoes = {}
	for i, nome in Config.Melhorias.ordem do
		local coluna, fila = (i - 1) % COLUNAS, (i - 1) // COLUNAS
		local posicao = Vector2.new(10 + coluna * (CARTAO.X + VAO), 76 + fila * (CARTAO.Y + VAO))
		cartoes[nome] = Ui.cartao(painel, NOMES[nome].icone, CARTAO, posicao, function()
			Remotos.pegar("Melhorar"):FireServer(nome)
		end)
	end

	Melhorias.botoesDeFichas(painel, LARGURA, fimDosCartoes + 2)

	return function(papel: string?)
		-- as melhorias só se compram no lobby
		local noLobby = papel == "lobby"
		if not noLobby and Ui.janela == "melhorias" then
			Ui.janela = nil
		end
		abrir.Visible = noLobby and Ui.janela == nil and (jogador:GetAttribute("Equipe") or 0) == 0
		painel.Visible = noLobby and Ui.janela == "melhorias"
		local fichas = jogador:GetAttribute("Fichas") or 0
		if not painel.Visible then
			return
		end
		titulo.Text = `SUAS MELHORIAS • {fichas} FICHAS`
		for nome, cartao in cartoes do
			local nivel = Formulas.nivelDe(jogador, nome)
			local custo = Formulas.custoDaMelhoria(nome, nivel + 1)
			local agora
			if nome == "velocidade" then
				agora = `+{math.round((Config.Melhorias.velocidade[nivel] or 0) * 100)}% ao andar`
			elseif nome == "marketing" then
				agora = `+{math.round((Config.Melhorias.marketing[nivel] or 0) * 100)}% de clientes (equipe)`
			elseif nome == "preco" then
				agora = `sanduíche a ${Config.Preco.sanduiche + (Config.Melhorias.preco[nivel] or 0)} (equipe)`
			else
				agora = `leva {Formulas.capacidade(jogador, nome)} por vez`
			end
			cartao.definir({
				nome = NOMES[nome].nome,
				ganho = agora,
				estado = if custo then `nível {nivel}/{#Config.Melhorias.custos}` else "NO MÁXIMO ✔",
				preco = if custo then `{custo} F` else nil,
				disponivel = custo ~= nil and fichas >= custo,
				escolhido = custo == nil,
			})
		end
	end
end

return Melhorias
