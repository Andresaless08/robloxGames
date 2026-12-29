-- Peças de tela de vidro escuro com brilho azul, as do modo construção do Vila Feliz (Tema.Obra).
-- Só desenho: quem liga aos dados são TelaObra e Painel. "Aceso" (azul) quer dizer escolhido.
local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent:WaitForChild("Ui"))

local rgb = Color3.fromRGB
local BRANCO = Color3.new(1, 1, 1)

local Vidro = {}

Vidro.COR = {
	vidro = rgb(20, 26, 38), linha = rgb(38, 47, 64), fundo = rgb(27, 34, 48), claro = rgb(62, 74, 98), apoio = rgb(190, 202, 222), escuro = rgb(12, 16, 26),
	azul = rgb(44, 142, 255), azulEscuro = rgb(12, 88, 226), brilho = rgb(70, 176, 255), contorno = rgb(170, 224, 255),
	vermelho = rgb(240, 84, 78), vermelhoEscuro = rgb(188, 40, 44), verde = rgb(74, 206, 120), verdeEscuro = rgb(24, 122, 62), dourado = rgb(255, 208, 74),
}
local C = Vidro.COR

-- ícones brancos do Vila Feliz: folhas de 8 colunas, 128 px cada
local FOLHAS = {
	["rbxassetid://134608812018550"] = {
		"casa", "parede", "porta", "janela", "piso", "telhado", "sofa", "rolo", "mover", "martelo", "lixeira", "desfazer", "refazer", "girar", "mira", "roda",
		"caixa", "moeda", "fechar", "direita", "esquerda", "check", "cozinha", "quarto", "banheiro", "crianca", "luz", "estrela", "grade", "info", "coluna", "natural",
	},
	["rbxassetid://128621008590218"] = {
		"oferta", "sacola", "familia", "metas", "presente", "mamadeira", "lua", "escola", "coracao", "maleta", "talheres", "maca",
	},
}
local BRILHO = "rbxassetid://99047433639163"
local LUGAR: { [string]: { any } } = {}
for folha, nomes in FOLHAS do
	for i, nome in nomes do
		LUGAR[nome] = { folha, Vector2.new((i - 1) % 8, (i - 1) // 8) * 128 }
	end
end

function Vidro.icone(nome: string, lado: number, props: { [string]: any }, pai: Instance?): ImageLabel
	local i = Ui.criar("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(lado, lado),
		Image = LUGAR[nome][1], ImageRectOffset = LUGAR[nome][2], ImageRectSize = Vector2.new(128, 128), ScaleType = Enum.ScaleType.Fit,
	})
	for chave, valor in props do
		i[chave] = valor
	end
	i.Parent = pai
	return i
end

-- Texto de tamanho fixo que encolhe se não couber.
function Vidro.texto(props: { [string]: any }, letra: number, pai: Instance?): TextLabel
	local t = Ui.texto(props, pai)
	Ui.criar("UITextSizeConstraint", { MaxTextSize = letra, MinTextSize = 8 }, t)
	return t
end

-- Superfície de vidro, com a borda mais clara em cima.
function Vidro.painel(props: { [string]: any }, raio: number, pai: Instance?): Frame
	local f = Ui.criar("Frame", { BackgroundColor3 = C.vidro, BackgroundTransparency = 0.14, BorderSizePixel = 0, Active = true })
	Ui.canto(f, raio)
	local borda = Ui.borda(f, BRANCO, 1.2)
	borda.Transparency = 0.5
	Ui.criar("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.3, 0.8) }, borda)
	Ui.criar("UIGradient", { Rotation = 90, Color = ColorSequence.new(BRANCO, rgb(196, 206, 226)) }, f)
	for nome, valor in props do
		f[nome] = valor
	end
	f.Parent = pai
	return f
end

function Vidro.brilho(pai: Instance, transparencia: number): ImageLabel
	return Ui.criar("ImageLabel", {
		Name = "Glow", BackgroundTransparency = 1, Image = BRILHO, ImageColor3 = C.brilho, ImageTransparency = transparencia,
		ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(110, 110, 146, 146), SliceScale = 0.42,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 42, 1, 42), ZIndex = 0,
	}, pai)
end

function Vidro.animar(o: Instance, tempo: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	TweenService:Create(o, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- Afunda ao apertar.
function Vidro.apertavel(b: GuiButton)
	local escala = Ui.criar("UIScale", {}, b)
	b.MouseButton1Down:Connect(function()
		Vidro.animar(escala, 0.07, { Scale = 0.94 })
	end)
	local function solta()
		Vidro.animar(escala, 0.14, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	b.MouseButton1Up:Connect(solta)
	b.MouseLeave:Connect(solta)
end

export type Botao = { botao: TextButton, face: Frame, estilo: (string) -> () }

local ESTILOS = {
	normal = { C.linha, C.fundo },
	azul = { C.azul, C.azulEscuro },
	vermelho = { C.vermelho, C.vermelhoEscuro },
	verde = { C.verde, C.verdeEscuro },
}
-- Botão: brilho atrás e face na frente. `estilo`: "normal", "azul", "vermelho" ou "verde".
function Vidro.botao(props: { [string]: any }, raio: number, aoClicar: () -> (), pai: Instance?): Botao
	local b = Ui.criar("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1 })
	for nome, valor in props do
		b[nome] = valor
	end
	local brilho = Vidro.brilho(b, 0.15)
	local face = Ui.criar("Frame", { Name = "Face", BackgroundColor3 = BRANCO, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, b)
	Ui.canto(face, raio)
	local tinta = Ui.criar("UIGradient", { Rotation = 90 }, face)
	local borda = Ui.borda(face, BRANCO, 1.2)
	Vidro.apertavel(b)
	b.Activated:Connect(aoClicar)
	b.Parent = pai
	local atual = ""
	local function estilo(nome: string)
		if nome == atual then
			return
		end
		atual = nome
		local aceso = nome ~= "normal"
		tinta.Color = ColorSequence.new(ESTILOS[nome][1], ESTILOS[nome][2])
		face.BackgroundTransparency = if aceso then 0 else 0.12
		brilho.Visible = nome == "azul" or nome == "vermelho"
		brilho.ImageColor3 = if nome == "vermelho" then C.vermelho else C.brilho
		borda.Color = if nome == "azul" then C.contorno else BRANCO
		borda.Thickness, borda.Transparency = if nome == "azul" then 2.2 else 1.2, if aceso then 0.15 else 0.82
	end
	estilo("normal")
	return { botao = b, face = face, estilo = estilo }
end

-- Bolinha de cor. `cor` nil = a original do móvel (risco cortado).
function Vidro.bolinha(lado: number, cor: Color3?, aoClicar: () -> (), pai: Instance?): { botao: TextButton, marcar: (boolean) -> () }
	local b = Ui.criar("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(lado, lado) })
	local disco = Ui.criar("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(lado - 12, lado - 12), BackgroundColor3 = cor or C.linha, BorderSizePixel = 0 }, b)
	Ui.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, disco)
	local borda = Ui.borda(disco, BRANCO, 1.5)
	if not cor then
		Vidro.icone("natural", lado - 22, { Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 0.2 }, disco)
	end
	Vidro.apertavel(b)
	b.Activated:Connect(aoClicar)
	b.Parent = pai
	return {
		botao = b,
		marcar = function(sim: boolean)
			disco.Size = UDim2.fromOffset(lado - (if sim then 8 else 12), lado - (if sim then 8 else 12))
			borda.Color, borda.Thickness, borda.Transparency = if sim then C.brilho else BRANCO, if sim then 3.5 else 1.5, if sim then 0 else 0.55
		end,
	}
end

return Vidro
