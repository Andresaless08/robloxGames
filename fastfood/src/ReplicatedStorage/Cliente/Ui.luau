-- Peças de interface reaproveitadas pelas telas: vidro escuro com letras claras (como a tela
-- de jogo), toldo listrado de lanchonete, botões verde-azulados e etiquetas de preço vermelhas.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = {}

-- Janela grande aberta ("equipe", "melhorias", "classe", "presente"... ou nil). Enquanto há uma, o resto sai da frente.
Ui.janela = nil :: string?

-- Quanto da direita da tela a loja ocupa agora (0 = fechada). O botão Equipe desvia dela.
Ui.bordaDaLoja = 0

Ui.cores = {
	principal = Color3.fromHex("#14706C"), -- verde-azulado
	principalEscuro = Color3.fromHex("#105250"),
	destaque = Color3.fromHex("#E4573D"), -- tomate
	painel = Color3.fromHex("#141B22"), -- vidro escuro
	texto = Color3.fromHex("#F2F5F8"),
	titulo = Color3.fromHex("#F4A63A"),
	creme = Color3.fromHex("#FFF6E5"),
	moldura = Color3.fromHex("#F3DCAE"),
	linha = Color3.fromHex("#4B5865"),
	chip = Color3.fromHex("#2B3640"),
	laranja = Color3.fromHex("#F4A63A"),
	bom = Color3.fromHex("#5BD66B"), -- texto verde sobre vidro
	bomEscuro = Color3.fromHex("#2C7A3F"), -- fundo de botão ou selo verde
	perigo = Color3.fromHex("#FF6B57"),
	apagado = Color3.fromHex("#7C8791"),
	-- tela de jogo (Hud): vidro escuro
	vidro = Color3.fromHex("#12171D"),
	branco = Color3.fromHex("#FFFFFF"),
	fraco = Color3.fromHex("#AEB9C4"),
	verde = Color3.fromHex("#5BD66B"),
	alerta = Color3.fromHex("#FF5B47"),
}

local OSWALD = "rbxasset://fonts/families/Oswald.json"
local NUNITO = "rbxasset://fonts/families/Nunito.json"

Ui.fontes = {
	titulo = Font.new(OSWALD, Enum.FontWeight.SemiBold),
	corpo = Font.new(NUNITO, Enum.FontWeight.Bold),
	forte = Font.new(NUNITO, Enum.FontWeight.ExtraBold),
	numero = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold),
}

-- Folha de ícones (arte/originais/icones-interface.png): 6 colunas, 128 px cada.
local FOLHA = "rbxassetid://131324893052388"
local ICONES = {
	"lua", "sol", "moeda", "estrela", "pao", "farinha",
	"carne", "hamburguer", "lista", "vaca", "bezerro", "floco",
	"caminhao", "trigo", "milho", "pasto", "mesa", "seta",
	"ficha", "equipe", "check", "xis", "sapato", "megafone",
	"etiqueta", "vassoura", "bandeja", "chefe", "chapeu", "frigideira",
	"coroa", "loja", "pessoa",
}
local LUGAR: { [string]: Vector2 } = {}
for i, nome in ICONES do
	LUGAR[nome] = Vector2.new((i - 1) % 6, (i - 1) // 6) * 128
end

-- Folha colorida da tela de jogo (arte/originais/icones-hud.png), na mesma grade.
local FOLHA_COLORIDA = "rbxassetid://103583027082096"
local COLORIDOS = {
	"lua", "sol", "moeda", "estrela", "pao", "farinha",
	"carne", "hamburguer", "lista", "vaca", "bezerro", "floco",
	"caminhao", "loja",
}
local LUGAR_COLORIDO: { [string]: Vector2 } = {}
for i, nome in COLORIDOS do
	LUGAR_COLORIDO[nome] = Vector2.new((i - 1) % 6, (i - 1) // 6) * 128
end

-- Segunda folha colorida (arte/originais/icones-hud2.png, desenhada por ferramentas/montar-icones.py).
local FOLHA_COLORIDA2 = "rbxassetid://92019499739140"
local COLORIDOS2 = {
	"trigo", "milho", "pasto", "mesa", "seta", "ficha",
	"equipe", "check", "xis", "sapato", "megafone", "etiqueta",
	"vassoura", "bandeja", "chefe", "chapeu", "frigideira", "coroa",
	"pessoa", "copo", "rolo", "moedor", "forno", "maquina",
}
local LUGAR_COLORIDO2: { [string]: Vector2 } = {}
for i, nome in COLORIDOS2 do
	LUGAR_COLORIDO2[nome] = Vector2.new((i - 1) % 6, (i - 1) // 6) * 128
end

-- Terceira folha colorida (arte/originais/icones-hud3.png, gerada por IA), na mesma grade.
local FOLHA_COLORIDA3 = "rbxassetid://70789013473361"
local COLORIDOS3 = {
	"melhoria", "avaliar", "fama", "caminhao_gado", "caixa_carne", "geladeira",
	"moinho", "cocho", "lixeira",
}
local LUGAR_COLORIDO3: { [string]: Vector2 } = {}
for i, nome in COLORIDOS3 do
	LUGAR_COLORIDO3[nome] = Vector2.new((i - 1) % 6, (i - 1) // 6) * 128
end

------------------------------------------------------------------ Tamanho da tela

-- Os painéis encolhem em telas pequenas (celular).
function Ui.escala(): number
	return math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.7, 1.15)
end

-- Lugar de um botão quadrado na coluna do alto da direita (0 = o de cima; âncora (1, 0)).
function Ui.colunaDaDireita(indice: number): UDim2
	return UDim2.new(1, -10, 0, 8 + indice * (math.floor(76 * Ui.escala()) + 8))
end

-- Chama `acao(escala)` agora e sempre que a tela mudar de tamanho.
function Ui.aoMudarTela(acao: (number) -> ())
	local function ajustar()
		acao(Ui.escala())
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
	ajustar()
end

------------------------------------------------------------------ Enfeites

function Ui.canto(objeto: GuiObject, raio: (number | UDim)?)
	local canto = Instance.new("UICorner")
	canto.CornerRadius = if typeof(raio) == "UDim" then raio else UDim.new(0, (raio :: number?) or 10)
	canto.Parent = objeto
end

function Ui.borda(objeto: GuiObject, cor: Color3, espessura: number?, transparencia: number?): UIStroke
	local borda = Instance.new("UIStroke")
	borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borda.Color = cor
	borda.Thickness = espessura or 2
	borda.Transparency = transparencia or 0
	borda.Parent = objeto
	return borda
end

local function sombreado(objeto: GuiObject, embaixo: number)
	local gradiente = Instance.new("UIGradient")
	gradiente.Rotation = 90
	gradiente.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(embaixo, embaixo, embaixo))
	gradiente.Parent = objeto
end

function Ui.forma(pai: Instance, tamanho: UDim2, posicao: UDim2, cor: Color3, raio: (number | UDim)?): Frame
	local quadro = Instance.new("Frame")
	quadro.Size = tamanho
	quadro.Position = posicao
	quadro.BackgroundColor3 = cor
	quadro.BorderSizePixel = 0
	if raio then
		Ui.canto(quadro, raio)
	end
	quadro.Parent = pai
	return quadro
end

function Ui.tracejado(pai: Instance, x: number, y: number, largura: number)
	for i = 0, (largura - 6) // 10 do
		Ui.forma(pai, UDim2.fromOffset(6, 2), UDim2.fromOffset(x + i * 10, y), Ui.cores.linha)
	end
end

-- Toldo listrado no alto de um painel.
function Ui.toldo(painel: Instance, largura: number)
	-- CanvasGroup: corta as listras nos cantos arredondados, como uma faixa só
	local faixa = Instance.new("CanvasGroup")
	faixa.Name = "Toldo"
	faixa.Size = UDim2.fromOffset(largura + 12, 22)
	faixa.Position = UDim2.fromOffset(-6, -10)
	faixa.BackgroundColor3 = Ui.cores.creme
	faixa.BorderSizePixel = 0
	Ui.canto(faixa, 9)
	local listras = math.floor((largura + 12) / 27 + 0.5)
	local passo = (largura + 12) / listras
	for i = 1, listras, 2 do
		local x = math.floor((i - 1) * passo)
		Ui.forma(faixa, UDim2.fromOffset(math.ceil(passo), 22), UDim2.fromOffset(x, 0), Ui.cores.destaque)
	end
	sombreado(faixa, 0.88)
	faixa.Parent = painel
end

------------------------------------------------------------------ Painéis

local function novoPainel(pai: Instance, tamanho: UDim2, posicao: UDim2, ancora: Vector2): Frame
	local quadro = Instance.new("Frame")
	quadro.Size = tamanho
	quadro.Position = posicao
	quadro.AnchorPoint = ancora
	quadro.BorderSizePixel = 0

	local escala = Instance.new("UIScale")
	Ui.aoMudarTela(function(s)
		escala.Scale = s
	end)
	escala.Parent = quadro

	quadro.Parent = pai
	return quadro
end

-- Janela de vidro escuro.
function Ui.painel(pai: Instance, tamanho: UDim2, posicao: UDim2, ancora: Vector2): Frame
	local quadro = novoPainel(pai, tamanho, posicao, ancora)
	quadro.BackgroundColor3 = Ui.cores.painel
	quadro.BackgroundTransparency = 0.1
	Ui.canto(quadro, 14)
	Ui.borda(quadro, Ui.cores.branco, 1, 0.8)
	return quadro
end

-- Placa verde-azulada com moldura creme (barra de cima, menus).
function Ui.placa(pai: Instance, tamanho: UDim2, posicao: UDim2, ancora: Vector2): Frame
	local quadro = novoPainel(pai, tamanho, posicao, ancora)
	quadro.BackgroundColor3 = Ui.cores.principal
	quadro.BackgroundTransparency = 0.08
	Ui.canto(quadro, 16)
	Ui.borda(quadro, Ui.cores.moldura, 2)
	sombreado(quadro, 0.8)
	return quadro
end

-- Vidro escuro com um fio de luz na borda: é o fundo de tudo na tela de jogo.
local function envidracar(quadro: GuiObject, raio: number)
	quadro.BackgroundColor3 = Ui.cores.vidro
	quadro.BackgroundTransparency = 0.25
	Ui.canto(quadro, raio)
	Ui.borda(quadro, Ui.cores.branco, 1, 0.82)
end

-- Painel de vidro solto na tela (encolhe no celular).
function Ui.vidro(pai: Instance, tamanho: UDim2, posicao: UDim2, ancora: Vector2, raio: number?): Frame
	local quadro = novoPainel(pai, tamanho, posicao, ancora)
	envidracar(quadro, raio or 14)
	return quadro
end

-- Pedaço de vidro dentro de um grupo.
function Ui.placaDeVidro(pai: Instance, tamanho: UDim2, posicao: UDim2, raio: number?): Frame
	local quadro = Ui.forma(pai, tamanho, posicao, Ui.cores.vidro)
	envidracar(quadro, raio or 12)
	return quadro
end

-- Só agrupa botões soltos, sem fundo.
function Ui.grupo(pai: Instance, tamanho: UDim2, posicao: UDim2, ancora: Vector2): Frame
	local quadro = novoPainel(pai, tamanho, posicao, ancora)
	quadro.BackgroundTransparency = 1
	return quadro
end

------------------------------------------------------------------ Textos e ícones

function Ui.texto(pai: Instance, conteudo: string, tamanho: UDim2, posicao: UDim2, letra: number?): TextLabel
	local rotulo = Instance.new("TextLabel")
	rotulo.BackgroundTransparency = 1
	rotulo.Size = tamanho
	rotulo.Position = posicao
	rotulo.FontFace = Ui.fontes.corpo
	rotulo.TextSize = letra or 16
	rotulo.TextColor3 = Ui.cores.texto
	rotulo.TextWrapped = true
	rotulo.Text = conteudo
	rotulo.Parent = pai
	return rotulo
end

-- Texto com a letra dos títulos (Oswald), alinhado à esquerda.
function Ui.titulo(pai: Instance, conteudo: string, tamanho: UDim2, posicao: UDim2, letra: number?, cor: Color3?): TextLabel
	local rotulo = Ui.texto(pai, conteudo, tamanho, posicao, letra or 19)
	rotulo.FontFace = Ui.fontes.titulo
	rotulo.TextColor3 = cor or Ui.cores.titulo
	rotulo.TextXAlignment = Enum.TextXAlignment.Left
	return rotulo
end

function Ui.icone(pai: Instance, nome: string, cor: Color3, lado: number, posicao: UDim2): ImageLabel
	local imagem = Instance.new("ImageLabel")
	imagem.BackgroundTransparency = 1
	imagem.Image = FOLHA
	imagem.ImageRectSize = Vector2.new(128, 128)
	imagem.ImageRectOffset = LUGAR[nome] or Vector2.zero
	imagem.ImageColor3 = cor
	imagem.Size = UDim2.fromOffset(lado, lado)
	imagem.Position = posicao
	imagem.Parent = pai
	return imagem
end

function Ui.trocarIcone(imagem: ImageLabel, nome: string)
	imagem.ImageRectOffset = LUGAR[nome] or Vector2.zero
end

-- Ícone colorido da tela de jogo. Enquanto um nome não tem versão colorida, usa o desenho
-- de uma cor só, em dourado.
function Ui.trocarFigura(imagem: ImageLabel, nome: string)
	local lugar = LUGAR_COLORIDO[nome]
	local lugar2 = LUGAR_COLORIDO2[nome]
	local lugar3 = LUGAR_COLORIDO3[nome]
	imagem.Image = if lugar then FOLHA_COLORIDA elseif lugar2 then FOLHA_COLORIDA2 elseif lugar3 then FOLHA_COLORIDA3 else FOLHA
	imagem.ImageRectOffset = lugar or lugar2 or lugar3 or LUGAR[nome] or Vector2.zero
	imagem.ImageColor3 = if lugar or lugar2 or lugar3 then Ui.cores.branco else Ui.cores.laranja
end

function Ui.figura(pai: Instance, nome: string, lado: number, posicao: UDim2): ImageLabel
	local imagem = Ui.icone(pai, nome, Ui.cores.branco, lado, posicao)
	Ui.trocarFigura(imagem, nome)
	return imagem
end

-- Bolinha com um ícone no meio.
function Ui.chip(pai: Instance, nome: string, lado: number, posicao: UDim2, fundo: Color3, cor: Color3): (Frame, ImageLabel)
	local bola = Ui.forma(pai, UDim2.fromOffset(lado, lado), posicao, fundo, UDim.new(0.5, 0))
	local miolo = math.floor(lado * 0.62)
	local icone = Ui.icone(bola, nome, cor, miolo, UDim2.fromScale(0.5, 0.5))
	icone.AnchorPoint = Vector2.new(0.5, 0.5)
	if LUGAR_COLORIDO[nome] or LUGAR_COLORIDO2[nome] or LUGAR_COLORIDO3[nome] then
		Ui.trocarFigura(icone, nome) -- tem versão colorida
	end
	return bola, icone
end

------------------------------------------------------------------ Botões

-- Cresce um pouco com o mouse em cima e afunda ao apertar.
function Ui.animar(botao: GuiButton)
	local escala = Instance.new("UIScale")
	escala.Parent = botao
	local mouse = false
	local function ir(valor: number)
		TweenService:Create(escala, TweenInfo.new(0.12), { Scale = valor }):Play()
	end
	botao.MouseEnter:Connect(function()
		if UserInputService.MouseEnabled then
			mouse = true
			ir(1.04)
		end
	end)
	botao.MouseLeave:Connect(function()
		mouse = false
		ir(1)
	end)
	botao.MouseButton1Down:Connect(function()
		ir(0.95)
	end)
	botao.MouseButton1Up:Connect(function()
		ir(if mouse then 1.04 else 1)
	end)
end

-- O botão cresce a partir do meio: a âncora passa para o centro sem mudar o lugar.
local function peloCentro(botao: GuiObject, tamanho: UDim2, posicao: UDim2)
	botao.AnchorPoint = Vector2.new(0.5, 0.5)
	botao.Position = posicao + UDim2.new(tamanho.X.Scale / 2, tamanho.X.Offset / 2, tamanho.Y.Scale / 2, tamanho.Y.Offset / 2)
end

-- Botão arredondado em forma de pílula.
function Ui.botao(pai: Instance, conteudo: string, cor: Color3, tamanho: UDim2, posicao: UDim2, aoClicar: () -> ()): TextButton
	local botao = Instance.new("TextButton")
	botao.Size = tamanho
	peloCentro(botao, tamanho, posicao)
	botao.BackgroundColor3 = cor
	botao.BorderSizePixel = 0
	botao.AutoButtonColor = false
	botao.FontFace = Ui.fontes.titulo
	botao.TextSize = 17
	botao.TextColor3 = Ui.cores.creme
	botao.TextWrapped = true
	botao.Text = conteudo
	Ui.canto(botao, UDim.new(0.5, 0))
	Ui.borda(botao, Ui.cores.moldura, 2, 0.1)
	sombreado(botao, 0.82)
	Ui.animar(botao)
	botao.Activated:Connect(aoClicar)
	botao.Parent = pai
	return botao
end

-- Botão quadrado de vidro da tela de jogo: figura grande e o nome embaixo. Devolve também o
-- selo do canto (vazio = escondido).
function Ui.botaoDeVidro(pai: Instance, figura: string, nome: string, lado: number, posicao: UDim2, aoClicar: () -> ()): (TextButton, (string) -> ())
	local tamanho = UDim2.fromOffset(lado, lado)
	local botao = Instance.new("TextButton")
	botao.Size = tamanho
	peloCentro(botao, tamanho, posicao)
	botao.BorderSizePixel = 0
	botao.AutoButtonColor = false
	botao.Text = ""
	envidracar(botao, 16)
	Ui.animar(botao)
	botao.Activated:Connect(aoClicar)

	local miolo = math.floor(lado * 0.62)
	Ui.figura(botao, figura, miolo, UDim2.fromOffset((lado - miolo) // 2, 4))
	local rotulo = Ui.texto(botao, nome, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -21), 14)
	rotulo.FontFace = Ui.fontes.numero
	rotulo.TextColor3 = Ui.cores.branco

	local selo = Ui.forma(botao, UDim2.fromOffset(34, 18), UDim2.new(1, -28, 0, -6), Ui.cores.destaque, UDim.new(0.5, 0))
	selo.Visible = false
	local textoDoSelo = Ui.texto(selo, "", UDim2.fromScale(1, 1), UDim2.new(), 12)
	textoDoSelo.FontFace = Ui.fontes.numero
	textoDoSelo.TextColor3 = Ui.cores.branco

	botao.Parent = pai
	return botao, function(conteudo: string)
		selo.Visible = conteudo ~= ""
		textoDoSelo.Text = conteudo
	end
end

-- Botão largo de vidro, com a cor por baixo (botões de uma placa ou de uma lista).
function Ui.botaoDeVidroLargo(pai: Instance, conteudo: string, cor: Color3, tamanho: UDim2, posicao: UDim2, aoClicar: () -> ()): TextButton
	local botao = Instance.new("TextButton")
	botao.Size = tamanho
	peloCentro(botao, tamanho, posicao)
	botao.BorderSizePixel = 0
	botao.AutoButtonColor = false
	botao.FontFace = Ui.fontes.numero
	botao.TextSize = 17
	botao.TextColor3 = Ui.cores.branco
	botao.TextWrapped = true
	botao.Text = conteudo
	botao.BackgroundColor3 = cor
	botao.BackgroundTransparency = 0.12
	Ui.canto(botao, 14)
	Ui.borda(botao, Ui.cores.branco, 1, 0.7)
	Ui.animar(botao)
	botao.Activated:Connect(aoClicar)
	botao.Parent = pai
	return botao
end

-- Botão redondo de fechar.
function Ui.fechar(pai: Instance, posicao: UDim2, aoClicar: () -> ()): TextButton
	local botao = Ui.botao(pai, "", Ui.cores.chip, UDim2.fromOffset(32, 32), posicao, aoClicar)
	local icone = Ui.icone(botao, "xis", Ui.cores.texto, 16, UDim2.fromScale(0.5, 0.5))
	icone.AnchorPoint = Vector2.new(0.5, 0.5)
	return botao
end

------------------------------------------------------------------ Quadrados

export type DadosDoCartao = {
	nome: string,
	ganho: string?,
	estado: string?,
	preco: string?, -- nil esconde a etiqueta
	disponivel: boolean?, -- etiqueta apagada quando não dá para comprar
	escolhido: boolean?, -- fica sempre pintado de verde
}

export type Cartao = {
	botao: TextButton,
	definir: (DadosDoCartao) -> (),
}

-- Botão quadrado: ícone em cima, nome, o que dá e a etiqueta de preço no canto.
function Ui.cartao(pai: Instance, icone: string, tamanho: Vector2, posicao: Vector2, aoClicar: () -> ()): Cartao
	local largura, altura = tamanho.X, tamanho.Y
	local alto = altura >= 120

	local botao = Instance.new("TextButton")
	botao.Size = UDim2.fromOffset(largura, altura)
	peloCentro(botao, botao.Size, UDim2.fromOffset(posicao.X, posicao.Y))
	botao.BackgroundColor3 = Ui.cores.chip
	botao.BackgroundTransparency = 0.35
	botao.BorderSizePixel = 0
	botao.AutoButtonColor = false
	botao.Text = ""
	Ui.canto(botao, 12)
	local borda = Ui.borda(botao, Ui.cores.linha, 1.5)
	Ui.animar(botao)
	botao.Activated:Connect(aoClicar)
	botao.Parent = pai

	local bola, figura = Ui.chip(botao, icone, 38, UDim2.fromOffset((largura - 38) // 2, 9), Ui.cores.chip, Ui.cores.titulo)

	local function linha(y: number, h: number, letra: number): TextLabel
		return Ui.texto(botao, "", UDim2.fromOffset(largura - 8, h), UDim2.fromOffset(4, y), letra)
	end
	local nome = linha(50, 20, 16)
	nome.FontFace = Ui.fontes.titulo
	local ganho = linha(70, if alto then 30 else 16, if alto then 11 else 12)
	ganho.FontFace = Ui.fontes.forte
	local estado = linha(if alto then 102 else 86, if alto then altura - 106 else 16, 11)

	-- etiqueta de preço, com a ponta para a esquerda
	local etiqueta = Ui.forma(botao, UDim2.fromOffset(40, 20), UDim2.fromOffset(largura - 45, 6), Ui.cores.destaque, 3)
	local ponta = Ui.forma(etiqueta, UDim2.fromOffset(14, 14), UDim2.fromOffset(0, 10), Ui.cores.destaque, 2)
	ponta.AnchorPoint = Vector2.new(0.5, 0.5)
	ponta.Rotation = 45
	local preco = Ui.texto(etiqueta, "", UDim2.fromScale(1, 1), UDim2.new(), 14)
	preco.FontFace = Ui.fontes.titulo
	preco.TextColor3 = Color3.new(1, 1, 1)
	preco.TextWrapped = false
	preco.ZIndex = 2

	local emCima, escolhido = false, false
	local function pintar()
		local cheio = emCima or escolhido
		botao.BackgroundColor3 = if cheio then Ui.cores.principal else Ui.cores.chip
		botao.BackgroundTransparency = if cheio then 0.02 else 0.35
		borda.Color = if cheio then Ui.cores.moldura else Ui.cores.linha
		nome.TextColor3 = if cheio then Ui.cores.creme else Ui.cores.texto
		ganho.TextColor3 = if cheio then Ui.cores.moldura else Ui.cores.bom
		estado.TextColor3 = if cheio then Ui.cores.creme else Ui.cores.texto
		estado.TextTransparency = if cheio then 0.15 else 0.35
		bola.BackgroundColor3 = if cheio then Ui.cores.creme else Ui.cores.painel
		figura.ImageColor3 = Ui.cores.titulo
	end
	botao.MouseEnter:Connect(function()
		if UserInputService.MouseEnabled then
			emCima = true
			pintar()
		end
	end)
	botao.MouseLeave:Connect(function()
		emCima = false
		pintar()
	end)
	pintar()

	return {
		botao = botao,
		definir = function(dados: DadosDoCartao)
			nome.Text = dados.nome
			ganho.Text = dados.ganho or ""
			estado.Text = dados.estado or ""
			local valor = dados.preco
			etiqueta.Visible = valor ~= nil
			if valor then
				preco.Text = valor
				local larga = math.max(36, 16 + #valor * 7)
				etiqueta.Size = UDim2.fromOffset(larga, 20)
				etiqueta.Position = UDim2.fromOffset(largura - larga - 5, 6)
				local cor = if dados.disponivel == false then Ui.cores.apagado else Ui.cores.destaque
				etiqueta.BackgroundColor3 = cor
				ponta.BackgroundColor3 = cor
			end
			local marcado = dados.escolhido == true
			if marcado ~= escolhido then
				escolhido = marcado
				pintar()
			end
		end,
	}
end

return Ui
