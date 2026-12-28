--!nonstrict
-- A engrenagem: botão na pilha da direita e a janela de ajustes (idioma, som, qualidade).
-- Vale no lobby e na partida.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Ui = require(script.Parent.Parent.Ui)
local Ajustes = require(script.Parent.Parent.Ajustes)

local Telas = {}

local LARGURA, ALTURA = 380, 282
local LADO = 56 -- o botão é menor que os outros, para caber embaixo deles
local PASSOS_DO_SOM = Config.Ajustes.niveisDeSom

-- Desenha a engrenagem por cima do ícone do botão: roda com 8 dentes e furo no meio.
local function desenharEngrenagem(botao: GuiObject, lado: number)
	local miolo = math.floor(lado * 0.62)
	local figura = botao:FindFirstChildWhichIsA("ImageLabel")
	if figura then
		figura.Visible = false
	end
	local quadro = Instance.new("Frame")
	quadro.BackgroundTransparency = 1
	quadro.Size = UDim2.fromOffset(miolo, miolo)
	quadro.Position = UDim2.fromOffset((lado - miolo) // 2, 4)
	local cor = Color3.fromRGB(236, 240, 244)
	for i = 0, 3 do
		local dente = Instance.new("Frame")
		dente.AnchorPoint = Vector2.new(0.5, 0.5)
		dente.Position = UDim2.fromScale(0.5, 0.5)
		dente.Size = UDim2.fromOffset(math.max(5, math.floor(miolo * 0.22)), miolo)
		dente.Rotation = i * 45
		dente.BackgroundColor3 = cor
		dente.BorderSizePixel = 0
		Ui.canto(dente, 2)
		dente.Parent = quadro
	end
	local corpo = Instance.new("Frame")
	corpo.AnchorPoint = Vector2.new(0.5, 0.5)
	corpo.Position = UDim2.fromScale(0.5, 0.5)
	corpo.Size = UDim2.fromOffset(math.floor(miolo * 0.72), math.floor(miolo * 0.72))
	corpo.BackgroundColor3 = cor
	corpo.BorderSizePixel = 0
	Ui.canto(corpo, UDim.new(0.5, 0))
	corpo.Parent = quadro
	local furo = Instance.new("Frame")
	furo.AnchorPoint = Vector2.new(0.5, 0.5)
	furo.Position = UDim2.fromScale(0.5, 0.5)
	furo.Size = UDim2.fromOffset(math.floor(miolo * 0.3), math.floor(miolo * 0.3))
	furo.BackgroundColor3 = Ui.cores.vidro
	furo.BorderSizePixel = 0
	Ui.canto(furo, UDim.new(0.5, 0))
	furo.Parent = quadro
	quadro.Parent = botao
end

function Telas.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer
	local papelAtual = "partida"

	local abrir = Ui.grupo(gui, UDim2.fromOffset(LADO, LADO), UDim2.new(1, -10, 0, 172), Vector2.new(1, 0))
	local botao = Ui.botaoDeVidro(abrir, "seta", "Ajustes", LADO, UDim2.new(), function()
		Ui.janela = "ajustes"
	end)
	desenharEngrenagem(botao, LADO)

	local painel = Ui.painel(gui, UDim2.fromOffset(LARGURA, ALTURA), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	painel.Visible = false
	painel.ZIndex = 9
	Ui.toldo(painel, LARGURA)
	Ui.titulo(painel, "AJUSTES", UDim2.fromOffset(LARGURA - 70, 30), UDim2.fromOffset(12, 20), 19)
	Ui.fechar(painel, UDim2.fromOffset(LARGURA - 42, 20), function()
		Ui.janela = nil
	end)

	local function legenda(texto: string, y: number)
		local rotulo = Ui.texto(painel, texto, UDim2.fromOffset(100, 36), UDim2.fromOffset(16, y), 16)
		rotulo.TextXAlignment = Enum.TextXAlignment.Left
		return rotulo
	end
	local function escolha(texto: string, x: number, y: number, largura: number, aoClicar: () -> ()): TextButton
		return Ui.botaoDeVidroLargo(painel, texto, Ui.cores.chip, UDim2.fromOffset(largura, 36), UDim2.fromOffset(x, y), aoClicar)
	end

	-- idioma
	legenda("Idioma", 66)
	local idiomas = {
		pt = escolha("Português", 118, 66, 118, function()
			Ajustes.mudarIdioma("pt")
		end),
		en = escolha("English", 244, 66, 118, function()
			Ajustes.mudarIdioma("en")
		end),
	}

	-- som: menos, barrinhas e mais
	legenda("Som", 118)
	local menos = escolha("-", 118, 118, 36, function()
		Ajustes.mudarSom(Ajustes.som() - 1)
	end)
	local barras = {}
	local larguraDaBarra = 11
	for i = 1, PASSOS_DO_SOM do
		barras[i] = Ui.forma(painel, UDim2.fromOffset(larguraDaBarra, 24), UDim2.fromOffset(160 + (i - 1) * (larguraDaBarra + 3), 124), Ui.cores.chip, 3)
	end
	escolha("+", 326, 118, 36, function()
		Ajustes.mudarSom(Ajustes.som() + 1)
	end)

	-- qualidade
	legenda("Qualidade", 170)
	local qualidades = {}
	local nomes = { baixa = "Baixa", media = "Média", alta = "Alta" }
	for i, q in Config.Ajustes.qualidades do
		qualidades[q] = escolha(nomes[q], 118 + (i - 1) * 82, 170, 76, function()
			Ajustes.mudarQualidade(q)
		end)
	end
	local dica = Ui.texto(painel, "Baixa deixa o jogo mais leve no celular.", UDim2.fromOffset(LARGURA - 32, 40), UDim2.fromOffset(16, 218), 14)
	dica.TextColor3 = Ui.cores.fraco

	local function pintar(botaoDaEscolha: TextButton, marcado: boolean)
		botaoDaEscolha.BackgroundColor3 = if marcado then Ui.cores.bomEscuro else Ui.cores.chip
	end

	return function(papel: string?)
		papelAtual = papel or papelAtual
		-- no lobby a pilha da direita é mais alta (Avaliar, Melhorias e Classe); na partida há só Equipe e Loja
		abrir.Position = if papelAtual == "lobby" then Ui.colunaDaDireita(3) else UDim2.new(1, -10, 0, 172)
		abrir.Visible = Ui.janela == nil
		painel.Visible = Ui.janela == "ajustes"
		if not painel.Visible then
			return
		end
		local idioma = Ajustes.idioma()
		for nome, b in idiomas do
			pintar(b, nome == idioma)
		end
		local som = Ajustes.som()
		for i, barra in barras do
			barra.BackgroundColor3 = if i <= som then Ui.cores.verde else Ui.cores.chip
		end
		pintar(menos, false)
		local q = Ajustes.qualidade()
		for nome, b in qualidades do
			pintar(b, nome == q)
		end
	end
end

return Telas
