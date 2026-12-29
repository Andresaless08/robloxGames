-- O painel de melhorias, equipe e habilidades. Só mostra e pede: preço, fama e nível quem confere é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Vidro = require(script.Parent:WaitForChild("Vidro"))
local COR = Ui.COR

local Painel = {}

Painel.aberto = nil :: string? -- "upgrades", "team" ou "skills"
Painel.aoMudar = function() end
Painel.aoErrar = function(_codigo: string, _valores: any) end

local ABAS = { "upgrades", "team", "skills" }
local estado: any = nil
local pedir: RemoteFunction
local t: (string, any?) -> string
local janela: Frame
local linhaAbas: Frame
local fechar: ImageButton
local abas: { [string]: Vidro.Botao } = {}
local listas: { [string]: ScrollingFrame } = {}
local cartoes: { [string]: any } = {}
local pedindo = false

local function comprar(acao: string, valor: any)
	if pedindo then
		return
	end
	pedindo = true
	local ok, foi, codigo, valores = pcall(pedir.InvokeServer, pedir, acao, valor)
	pedindo = false
	if ok and not foi and codigo then
		Painel.aoErrar(codigo, valores)
	end
end

Painel.comprar = comprar

-- Um cartão: desenho, título, duas linhas, e um botão ou uma barra.
local function cartao(aba: string, ordem: number, icone: string, aoTocar: (() -> ())?)
	local c = Ui.criar("Frame", { BackgroundColor3 = COR.cartao, BorderSizePixel = 0, LayoutOrder = ordem }, listas[aba])
	Ui.canto(c, 12)
	Ui.borda(c, Color3.new(1, 1, 1), 1).Transparency = 0.86
	Ui.icone(icone, { Position = UDim2.fromScale(0.025, 0.14), Size = UDim2.fromScale(0.17, 0.72) }, c)
	local largura = if aoTocar then 0.47 else 0.75
	local function linha(y: number, alto: number, cor: Color3): TextLabel
		return Ui.texto({ Position = UDim2.fromScale(0.215, y), Size = UDim2.fromScale(largura, alto), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = cor }, c)
	end
	local q: any = { quadro = c, titulo = linha(0.1, 0.3, COR.texto), linha1 = linha(0.42, 0.22, COR.fraco), linha2 = linha(0.67, 0.22, COR.laranja) }
	if aoTocar then
		q.botao = Ui.botao({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.975, 0.5) }, "", COR.verde, c)
		q.botao.Activated:Connect(aoTocar)
	else
		local trilho = Ui.criar("Frame", { Position = UDim2.fromScale(0.215, 0.44), Size = UDim2.fromScale(largura, 0.13), BackgroundColor3 = COR.linha, BorderSizePixel = 0 }, c)
		Ui.canto(trilho, 8)
		q.barra = Ui.criar("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COR.laranja, BorderSizePixel = 0 }, trilho)
		Ui.canto(q.barra, 8)
		q.linha1.Position, q.linha2.Position = UDim2.fromScale(0.215, 0.62), UDim2.fromScale(0.215, 0.8)
		q.linha1.Size, q.linha2.Size = UDim2.fromScale(largura, 0.17), UDim2.fromScale(largura, 0.15)
		q.linha1.TextColor3, q.linha2.TextColor3 = COR.verde, COR.fraco
		q.titulo.Size = UDim2.fromScale(largura, 0.28)
	end
	return q
end

-- O botão diz o que falta: fama, dinheiro, ou nada mais a comprar.
local function oferta(botao: TextButton, o: { preco: number, fama: number }?, verbo: string?)
	local fama = Progresso.fama(estado.passo)
	if not o then
		botao.Text, botao.BackgroundColor3 = t("up.max"), COR.linha
	elseif not Progresso.liberou(fama, o.fama) then
		botao.Text, botao.BackgroundColor3 = t("build.fame", { n = string.format("%.1f", o.fama) }), COR.linha
	else
		botao.Text = (if verbo then verbo .. "\n" else "") .. Ui.dinheiro(o.preco)
		botao.BackgroundColor3 = if estado.dinheiro >= o.preco then COR.verdeAgua else COR.perigo
	end
end

-- O cartão do segundo funcionário só aparece com a segunda ferramenta no lote.
function Painel.temSegunda(e: any, a: any): boolean
	return e.equipe[a.area] ~= nil or Planta.contar(e.planta, a.item) >= 2
end

local function redesenhar()
	janela.Visible = Painel.aberto ~= nil
	if not Painel.aberto or not estado or not estado.lote then
		return
	end
	for nome, b in abas do
		b.estilo(if nome == Painel.aberto then "azul" else "normal")
		listas[nome].Visible = nome == Painel.aberto
	end
	for _, m in Progresso.MELHORIAS do
		local c, prox = cartoes[m.chave], Progresso.melhoria(estado.niveis, m.chave)
		c.titulo.Text = t("job.level", { item = t(if m.chave == "carnes" then "item.dock" else "item." .. m.item), n = Progresso.nivel(estado.niveis, m.chave) })
		c.linha1.Text = t("up." .. m.item)
		local agora = Progresso.valor(estado.niveis, m.chave)
		c.linha2.Text = if prox then `{agora} → {prox.para}` else tostring(agora)
		oferta(c.botao, prox)
	end
	for _, a in Progresso.TODAS do
		local c, nivel = cartoes[a.area], estado.equipe[a.area]
		local nome = t("team." .. (a.base or a.area)) .. (if a.base then " 2" else "")
		c.quadro.Visible = not a.base or Painel.temSegunda(estado, a)
		c.titulo.Text = if nivel then t("job.level", { item = nome, n = nivel }) else nome
		c.linha1.Text = t("team.does_" .. (a.base or a.area))
		-- quem ainda não trabalha mostra o que já faz no nível 1
		c.linha2.Text = if a.item
			then t("each." .. a.item) .. ": " .. Ui.tempo(Progresso.porUnidade(a.area, nivel or 1))
			else t("team.stats", { v = math.floor((Progresso.rapidez(nivel or 1) - 1) * 100 + 0.5), c = Progresso.carga(nivel or 1) })
		if nivel then
			oferta(c.botao, Progresso.treinar(estado.equipe, a.area))
		else
			oferta(c.botao, Progresso.contratar(estado.equipe, a.area), t("team.hire"))
		end
	end
	local compra = cartoes.bezerros
	compra.quadro.Visible = estado.equipe.cattle ~= nil and Progresso.liberou(Progresso.fama(estado.passo), Progresso.FAMA_BEZERRO)
	compra.titulo.Text = t("team.calves")
	compra.linha1.Text, compra.linha2.Text = t("team.cattle"), ""
	compra.botao.Text = t(if estado.bezerros then "team.on" else "team.off")
	compra.botao.BackgroundColor3 = if estado.bezerros then COR.verdeAgua else COR.linha
	for _, s in { { "strength", estado.forca }, { "agility", estado.agilidade } } do
		local c = cartoes[s[1]]
		local nivel, tem, pede = Progresso.skill(s[2])
		c.titulo.Text = t("skill." .. s[1]) .. "  ·  " .. t("up.level", { n = nivel })
		c.barra.Size = UDim2.fromScale(math.clamp(tem / pede, 0, 1), 1)
		c.linha1.Text = if s[1] == "strength"
			then t("skill.carry", { n = Progresso.carrega(s[2]) })
			else t("skill.walk", { n = math.floor((Progresso.andar(s[2]) / 16 - 1) * 100 + 0.5) })
		c.linha2.Text = t("skill.how_" .. s[1])
	end
end

function Painel.medidas()
	local tela = (janela.Parent :: ScreenGui).AbsoluteSize -- já sem a faixa do Roblox e sem o recorte do celular
	local e = Ui.escala()
	local largura = math.min(tela.X - 24, 780 * e)
	local altura = math.min(tela.Y - 30, 484 * e)
	janela.Size = UDim2.fromOffset(largura, altura)
	local aba = Ui.dedo(50)
	linhaAbas.Size = UDim2.new(1, -aba - 28, 0, aba)
	fechar.Size = UDim2.fromOffset(aba, aba)
	for _, b in abas do
		b.botao.Size = UDim2.new(1 / #ABAS, -6, 1, 0)
	end
	local cada = math.floor((largura - 34) / 2)
	for nome, lista in listas do
		lista.Position = UDim2.fromOffset(10, aba + 30)
		lista.Size = UDim2.new(1, -16, 1, -aba - 38)
		lista.UIGridLayout.CellSize = UDim2.fromOffset(cada, math.max(76, math.floor((if nome == "skills" then 130 else 92) * e)))
	end
	for _, c in cartoes do
		if c.botao then
			c.botao.Size = UDim2.new(0.27, 0, 0, Ui.dedo(60))
		end
	end
end

function Painel.abrir(aba: string?)
	Painel.aberto = if aba == Painel.aberto then nil else aba
	redesenhar()
	Painel.aoMudar()
end

function Painel.atualizar(novo: any)
	estado = novo
	redesenhar()
end

function Painel.iniciar(tela: ScreenGui, comoPedir: RemoteFunction, traduzir: (string, any?) -> string)
	pedir, t = comoPedir, traduzir
	janela = Ui.vidro({ Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), BackgroundTransparency = 0.04, ZIndex = 5, Visible = false, Active = true }, tela)
	Ui.borda(janela, Color3.new(1, 1, 1), 1).Transparency = 0.8
	Ui.toldo(janela)
	linhaAbas = Ui.criar("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 20) }, janela)
	Ui.criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, linhaAbas)
	fechar = Ui.criar("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 20), BackgroundColor3 = COR.cartao, BorderSizePixel = 0 }, janela)
	Ui.canto(fechar, 12)
	Ui.apertavel(fechar)
	Ui.icone("xis", { Position = UDim2.fromScale(0.25, 0.25), Size = UDim2.fromScale(0.5, 0.5) }, fechar)
	fechar.Activated:Connect(function()
		Painel.abrir(nil)
	end)
	for i, nome in ABAS do
		local b = Vidro.botao({ Name = nome, LayoutOrder = i }, 12, function()
			if Painel.aberto ~= nome then
				Painel.abrir(nome)
			end
		end, linhaAbas)
		Vidro.texto({ Text = t("hud." .. nome), Position = UDim2.fromScale(0.06, 0.2), Size = UDim2.fromScale(0.88, 0.6) }, 20, b.face)
		abas[nome] = b
		listas[nome] = Ui.criar("ScrollingFrame", {
			Name = nome, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false,
		}, janela)
		Ui.criar("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, listas[nome])
	end
	for i, m in Progresso.MELHORIAS do
		cartoes[m.chave] = cartao("upgrades", i, m.icone, function()
			comprar("melhorar", m.chave)
		end)
	end
	for i, a in Progresso.TODAS do
		cartoes[a.area] = cartao("team", i, a.icone, function()
			comprar("contratar", a.area)
		end)
	end
	cartoes.bezerros = cartao("team", #Progresso.TODAS + 1, "vaca", function()
		comprar("bezerros", not estado.bezerros)
	end)
	cartoes.strength = cartao("skills", 1, "caixa")
	cartoes.agility = cartao("skills", 2, "sapato")
	Painel.medidas()
end

return Painel
