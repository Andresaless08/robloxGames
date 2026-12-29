-- Janelas das novidades, com a mesma cara do Painel: vidro escuro, toldo no alto e cartões. Abre uma por vez.
--   local j = Janela.criar("delivery", "delivery.title")   -- nome, código do título
--   local c = j.cartao(1, "caixa", function() ... end)     -- ordem, ícone, ao tocar no botão (ou nil: sem botão)
--   c.titulo.Text, c.linha1.Text, c.linha2.Text, c.botao   -- c.quadro.Visible esconde
--   Janela.oferta(c.botao, { preco =, fama = }, verbo)     -- o botão diz o preço ou o que falta
--   Janela.abrir("delivery"); Janela.fechar(); Janela.aberta
--   j.aoAbrir = function() ... end                         -- redesenhar o que está dentro
local Compartilhado = game:GetService("ReplicatedStorage"):WaitForChild("Compartilhado")
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local COR = Ui.COR

local Janela = {}
Janela.aberta = nil :: string?
Janela.aoMudar = function() end

local ctx: any
local todas: { [string]: any } = {}

function Janela.iniciar(novo: any)
	ctx = novo
end

function Janela.medidas()
	for _, j in todas do
		local tela = (j.quadro.Parent :: ScreenGui).AbsoluteSize
		local e = Ui.escala()
		local largura, altura = math.min(tela.X - 24, j.largura * e), math.min(tela.Y - 30, j.altura * e)
		local alto = Ui.dedo(50)
		j.quadro.Size = UDim2.fromOffset(largura, altura)
		j.titulo.Size = UDim2.new(1, -alto - 40, 0, alto)
		j.xis.Size = UDim2.fromOffset(alto, alto)
		j.lista.Position, j.lista.Size = UDim2.fromOffset(10, alto + 30), UDim2.new(1, -16, 1, -alto - 38)
		j.grade.CellSize = UDim2.fromOffset(math.floor((largura - 26 - 8 * (j.colunas - 1)) / j.colunas), math.max(76, math.floor(j.alturaCartao * e)))
		for _, c in j.cartoes do
			if c.botao then
				c.botao.Size = UDim2.new(0.27, 0, 0, Ui.dedo(60))
			end
		end
	end
end

local function mostrar()
	for nome, j in todas do
		j.quadro.Visible = nome == Janela.aberta
	end
	Janela.aoMudar()
end

function Janela.abrir(nome: string)
	Janela.aberta = if Janela.aberta == nome then nil else nome
	if Janela.aberta then
		todas[nome].aoAbrir()
	end
	mostrar()
end

function Janela.fechar()
	if Janela.aberta then
		Janela.aberta = nil
		mostrar()
	end
end

-- `opcoes`: largura, altura, colunas, alturaCartao
function Janela.criar(nome: string, titulo: string, opcoes: any?): any
	opcoes = opcoes or {}
	local quadro = Ui.vidro({ Name = nome, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), BackgroundTransparency = 0.04, ZIndex = 5, Visible = false, Active = true }, ctx.tela)
	Ui.borda(quadro, Color3.new(1, 1, 1), 1).Transparency = 0.8
	Ui.toldo(quadro)
	local j: any = {
		quadro = quadro, cartoes = {}, aoAbrir = function() end,
		largura = opcoes.largura or 780, altura = opcoes.altura or 484, colunas = opcoes.colunas or 2, alturaCartao = opcoes.alturaCartao or 92,
		titulo = Ui.texto({ Text = ctx.t(titulo), Position = UDim2.fromOffset(18, 20), TextXAlignment = Enum.TextXAlignment.Left }, quadro),
		xis = Ui.criar("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 20), BackgroundColor3 = COR.cartao, BorderSizePixel = 0 }, quadro),
		lista = Ui.criar("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		}, quadro),
	}
	Ui.criar("UITextSizeConstraint", { MaxTextSize = 28 }, j.titulo)
	j.grade = Ui.criar("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, j.lista)
	Ui.canto(j.xis, 12)
	Ui.apertavel(j.xis)
	Ui.icone("xis", { Position = UDim2.fromScale(0.25, 0.25), Size = UDim2.fromScale(0.5, 0.5) }, j.xis)
	j.xis.Activated:Connect(Janela.fechar)

	function j.cartao(ordem: number, icone: string, aoTocar: (() -> ())?): any
		local c = Ui.criar("Frame", { BackgroundColor3 = COR.cartao, BorderSizePixel = 0, LayoutOrder = ordem }, j.lista)
		Ui.canto(c, 12)
		Ui.borda(c, Color3.new(1, 1, 1), 1).Transparency = 0.86
		local largura = if aoTocar then 0.47 else 0.75
		local function linha(y: number, alto: number, cor: Color3): TextLabel
			return Ui.texto({ Position = UDim2.fromScale(0.215, y), Size = UDim2.fromScale(largura, alto), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = cor }, c)
		end
		local q: any = {
			quadro = c, figura = Ui.icone(icone, { Position = UDim2.fromScale(0.025, 0.14), Size = UDim2.fromScale(0.17, 0.72) }, c),
			titulo = linha(0.1, 0.3, COR.texto), linha1 = linha(0.42, 0.22, COR.fraco), linha2 = linha(0.67, 0.22, COR.laranja),
		}
		q.titulo.Text, q.linha1.Text, q.linha2.Text = "", "", ""
		if aoTocar then
			q.botao = Ui.botao({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.975, 0.5) }, "", COR.verde, c)
			local pedindo = false
			q.botao.Activated:Connect(function()
				if not pedindo then
					pedindo = true
					pcall(aoTocar)
					pedindo = false
				end
			end)
		end
		table.insert(j.cartoes, q)
		Janela.medidas()
		return q
	end
	todas[nome] = j
	Janela.medidas()
	return j
end

-- O botão mostra o preço, ou o que falta: fama, dinheiro. nil = não há mais o que comprar.
function Janela.oferta(botao: TextButton, o: { preco: number, fama: number? }?, verbo: string?)
	local estado = ctx.estado()
	if not o then
		botao.Text, botao.BackgroundColor3 = ctx.t("up.max"), COR.linha
	elseif not Progresso.liberou(estado.fama, o.fama) then
		botao.Text, botao.BackgroundColor3 = ctx.t("build.fame", { n = string.format("%.1f", o.fama or 0) }), COR.linha
	else
		botao.Text = (if verbo then verbo .. "\n" else "") .. Ui.dinheiro(o.preco)
		botao.BackgroundColor3 = if estado.dinheiro >= o.preco then COR.verdeAgua else COR.perigo
	end
end

return Janela
