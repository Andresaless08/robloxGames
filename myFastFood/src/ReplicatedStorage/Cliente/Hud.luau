-- A tela de quem está jogando, no desenho do Último Hambúrguer: três placas no alto (dinheiro, relógio e fama),
-- o estoque em quadradinhos, o menu à direita, o que se leva na mão e o botão da ação. Some no modo construção.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Extras = require(Compartilhado:WaitForChild("Extras"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Relogio = require(Compartilhado:WaitForChild("Relogio"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local COR = Ui.COR
local BRANCO = Color3.new(1, 1, 1)

local jogador = Players.LocalPlayer
local cozinhas = Canal.cozinhas()

local Hud = {}

local px = UDim2.fromOffset

-- vidro com um fio de luz na borda
local function placa(nome: string, tamanho: UDim2, lugar: UDim2, raio: number, pai: Instance): Frame
	local f = Ui.criar("Frame", { Name = nome, Size = tamanho, Position = lugar, BackgroundColor3 = COR.vidro, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, pai)
	Ui.canto(f, raio)
	Ui.borda(f, BRANCO, 1).Transparency = 0.82
	return f
end
local function escrito(letra: number, props: { [string]: any }, pai: Instance): TextLabel
	local t = Ui.texto({ FontFace = Ui.NUMERO, TextScaled = false, TextSize = letra, TextXAlignment = Enum.TextXAlignment.Left }, pai)
	for chave, valor in props do
		(t :: any)[chave] = valor
	end
	return t
end
-- grupo que encolhe junto com a tela
local function grupo(nome: string, tamanho: UDim2, ancora: Vector2, pai: Instance): (Frame, UIScale)
	local f = Ui.criar("Frame", { Name = nome, BackgroundTransparency = 1, Size = tamanho, AnchorPoint = ancora }, pai)
	return f, Ui.criar("UIScale", {}, f)
end

function Hud.criar(tela: ScreenGui, t: (string, any?) -> string, acoes: { construir: () -> (), melhorias: () -> (), equipe: () -> (), largar: () -> (), agir: () -> () })
	------------------------------------------------------------------ as três placas, na faixa do alto do Roblox
	local faixa = Ui.criar("ScreenGui", { Name = "Top", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets }, tela.Parent)
	local LARGO, ALTO = 566, 56
	local topo, escalaTopo = grupo("Bar", px(LARGO, ALTO), Vector2.new(0.5, 0.5), faixa)

	local function doAlto(nome: string, x: number, largura: number, icone: string): (Frame, ImageLabel)
		local q = placa(nome, px(largura, 42), px(x, 7), 21, topo)
		return q, Ui.icone(icone, { Size = px(52, 52), Position = px(-6, -5) }, q)
	end
	local caixa = doAlto("Money", 6, 156, "moeda")
	local dinheiro = escrito(26, { Position = px(54, 0), Size = px(94, 42), TextColor3 = COR.verde }, caixa)
	local dia, sol = doAlto("Clock", 194, 176, "sol")
	local lua = Ui.icone("lua", { Size = px(52, 52), Position = px(-6, -5) }, dia)
	local horas = escrito(24, { Position = px(52, 0), Size = px(116, 42), TextXAlignment = Enum.TextXAlignment.Center }, dia)
	local ficha = doAlto("Fame", 402, 158, "estrela")
	local fama = escrito(22, { Position = px(54, 1), Size = px(60, 26) }, ficha)
	local proxima = escrito(13, { Position = px(100, 3), Size = px(46, 24), TextColor3 = COR.fraco, TextXAlignment = Enum.TextXAlignment.Right }, ficha)
	local trilho = Ui.criar("Frame", { Position = px(54, 27), Size = px(92, 8), BackgroundColor3 = BRANCO, BackgroundTransparency = 0.8, BorderSizePixel = 0 }, ficha)
	Ui.canto(trilho, 4)
	local barra = Ui.criar("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COR.laranja, BorderSizePixel = 0 }, trilho)
	Ui.canto(barra, 4)

	-- "+$12" escorrendo da placa
	local function variar(x: number, texto: string, cor: Color3)
		local r = escrito(22, { Text = texto, TextColor3 = cor, Position = px(x, 50), Size = px(130, 24) }, topo)
		local contorno = Ui.criar("UIStroke", { Thickness = 2, Color = COR.vidro }, r)
		local tempo = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(r, tempo, { Position = px(x, 78), TextTransparency = 1 }):Play()
		TweenService:Create(contorno, tempo, { Transparency = 1 }):Play()
		Debris:AddItem(r, 1.4)
	end

	------------------------------------------------------------------ estoque
	local CASA, VAO = Vector2.new(74, 62), 6
	local estoque, escalaEstoque = grupo("Stock", px(200, 300), Vector2.zero, tela)
	estoque.Position = px(8, 8)
	local recolher = Ui.criar("TextButton", { Name = "Toggle", BackgroundColor3 = COR.vidro, BackgroundTransparency = 0.25, BorderSizePixel = 0, FontFace = Ui.NUMERO, TextSize = 15, TextColor3 = BRANCO, AutoButtonColor = true }, estoque)
	Ui.canto(recolher, 10)
	Ui.borda(recolher, BRANCO, 1).Transparency = 0.82
	local corpo = Ui.criar("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, estoque)
	local function tituloDoEstoque()
		recolher.Text = t("hud.stock") .. (if corpo.Visible then "  –" else "  +")
	end
	recolher.Activated:Connect(function()
		corpo.Visible = not corpo.Visible
		tituloDoEstoque()
	end)
	tituloDoEstoque()
	-- o que falta para vender vem primeiro e fica vermelho quando acaba
	local CASAS = {
		{ "hamburguer", "burgers", function(k) return k.lanches end, true },
		{ "pao", "buns", function(k) return k.pao end, true },
		{ "carne", "patties", function(k) return k.fritas + k.frita end, true },
		{ "geladeira", "fridge", function(k) return k.moida + k.moi end },
		{ "farinha", "flour", function(k) return k.farinha + k.massa + k.sova + k.pronta end },
		{ "trigo", "wheat", function(k) return k.trigo + k.moe end },
		{ "caixa_carne", "beef", function(k) return k.doca end },
		{ "bezerro", "cattle" },
	}
	local casas = {}
	for i, q in CASAS do
		local c = placa(q[2], px(CASA.X, CASA.Y), px(0, 0), 12, corpo)
		casas[i] = {
			quadro = c,
			figura = Ui.icone(q[1], { Size = px(38, 38), Position = px(3, 4) }, c),
			numero = escrito(21, { Position = px(38, 4), Size = px(CASA.X - 44, 38), TextXAlignment = Enum.TextXAlignment.Right }, c),
		}
		casas[i].rotulo = Ui.texto({ Text = t("stock." .. q[2]), TextScaled = false, TextSize = 12, TextColor3 = COR.fraco, Position = px(2, 43), Size = UDim2.new(1, -4, 0, 16) }, c)
	end
	local function contar(e: any)
		local bois, vagas = 0, 0
		for _, valor in e do
			if type(valor) == "table" and valor.bois then
				bois += #valor.bois
				vagas += Progresso.valor(e.k.niv, "bois")
			end
		end
		for i, q in CASAS do
			local c = casas[i]
			local n = if q[3] then q[3](e.k) else bois
			local texto = if q[3] then tostring(n) else `{bois}/{vagas}`
			if c.numero.Text ~= texto then
				c.numero.Text = texto
				c.numero.TextSize = if #texto > 4 then 13 elseif #texto > 3 then 15 else 21 -- "16/16" cabe em uma linha
				c.numero.TextColor3 = if n > 0 then BRANCO elseif q[4] then COR.perigo else COR.fraco
				c.figura.ImageTransparency = if n > 0 then 0 else 0.5
			end
		end
	end

	------------------------------------------------------------------ menu, à direita
	local LADO = 76
	local menu, escalaMenu = grupo("Menu", px(LADO, 3 * (LADO + 8)), Vector2.new(1, 0), tela)
	menu.Position = UDim2.new(1, -10, 0, 8)
	-- quadrado de vidro: figura, nome embaixo e um selo no canto
	local function quadrado(nome: string, icone: string?, lugar: UDim2, pai: Instance, aoTocar: () -> ())
		local b = Ui.criar("TextButton", { Name = nome, Text = "", AutoButtonColor = false, Size = px(LADO, LADO), AnchorPoint = Vector2.new(0.5, 0.5), Position = lugar, BackgroundColor3 = COR.vidro, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, pai)
		Ui.canto(b, 16)
		Ui.borda(b, BRANCO, 1).Transparency = 0.82
		Ui.apertavel(b)
		b.Activated:Connect(aoTocar)
		local figura = Ui.icone(icone or "melhoria", { Size = px(47, 47), Position = px((LADO - 47) // 2, 4) }, b)
		local rotulo = Ui.texto({ TextScaled = false, TextSize = 14, FontFace = Ui.NUMERO, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -22) }, b)
		local selo = Ui.criar("TextLabel", { Size = px(26, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 7, 0, -7), BackgroundColor3 = COR.perigo, BorderSizePixel = 0, FontFace = Ui.NUMERO, TextSize = 14, TextColor3 = BRANCO, Visible = false }, b)
		Ui.canto(selo, 11)
		return b, figura, rotulo, selo
	end
	local selos = {}
	for i, q in { { "build", "martelo", acoes.construir }, { "upgrades", "melhoria", acoes.melhorias }, { "team", "equipe", acoes.equipe } } do
		local _, _, rotulo, selo = quadrado(q[1], q[2], px(LADO // 2, LADO // 2 + (i - 1) * (LADO + 8)), menu, q[3])
		rotulo.Text = t("hud." .. q[1])
		selos[q[1]] = selo
	end
	-- botões das novidades, em outra coluna à esquerda, de cima para baixo pela `ordem`
	local daNovidade = {}
	local function arrumar()
		table.sort(daNovidade, function(a, b)
			return a.ordem < b.ordem
		end)
		local linha = 0
		for _, q in daNovidade do
			if q.botao.Visible then
				q.botao.Position = px(-(LADO // 2) - 8 - (linha // 3) * (LADO + 8), LADO // 2 + (linha % 3) * (LADO + 8))
				linha += 1
			end
		end
	end
	local function porSelo(nome: string, n: number)
		selos[nome].Visible = n > 0
		selos[nome].Text = tostring(n)
	end

	------------------------------------------------------------------ o botão da ação: ao lado do pulo no celular, no canto no computador
	local acao, escalaAcao = grupo("Action", px(LADO, LADO), Vector2.one, tela)
	local botaoAcao, figuraAcao, textoAcao, tecla = quadrado("Act", nil, UDim2.fromScale(0.5, 0.5), acao, acoes.agir)
	textoAcao.TextWrapped, textoAcao.TextSize, textoAcao.LineHeight = true, 12, 0.9
	textoAcao.Size, textoAcao.Position = UDim2.new(1, -6, 0, 28), UDim2.new(0, 3, 1, -30)
	figuraAcao.Size, figuraAcao.Position = px(40, 40), px((LADO - 40) // 2, 3)
	-- colorido, para não parecer mais um item do menu
	botaoAcao.BackgroundColor3, botaoAcao.BackgroundTransparency = COR.verdeAgua, 0
	local bordaAcao = botaoAcao:FindFirstChildOfClass("UIStroke") :: UIStroke
	bordaAcao.Transparency, bordaAcao.Thickness = 0, 2
	tecla.Text, tecla.BackgroundColor3, tecla.TextColor3 = "E", COR.laranja, COR.vidro
	botaoAcao.Visible = false

	------------------------------------------------------------------ o que leva na mão, um risquinho para cada item
	local carga, escalaCarga = grupo("Hand", px(330, 52), Vector2.new(0.5, 1), tela)
	carga.Position = UDim2.new(0.5, 0, 1, -12)
	local quadroCarga = placa("Glass", px(262, 52), px(0, 0), 26, carga)
	local desenhos = {}
	for item, nome in { trigo = "trigo", farinha = "farinha", milho = "milho", carne = "carne", lanche = "hamburguer" } do
		desenhos[item] = Ui.icone(nome, { Size = px(58, 58), Position = px(-4, -5), Visible = false }, quadroCarga)
	end
	for item, dados in Extras.ITENS do
		desenhos[item] = Ui.icone(dados.icone, { Size = px(58, 58), Position = px(-4, -5), Visible = false }, quadroCarga)
	end
	local conta = escrito(24, { Position = px(62, 0), Size = px(70, 52) }, quadroCarga)
	local PIPS = 10
	local pips = {}
	for i = 1, PIPS do
		pips[i] = Ui.criar("Frame", { BackgroundColor3 = BRANCO, BorderSizePixel = 0 }, quadroCarga)
		Ui.canto(pips[i], 3)
	end
	local largar = Ui.criar("TextButton", { Name = "Drop", Text = "", AutoButtonColor = false, BackgroundColor3 = COR.vidro, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = px(296, 26), Size = px(52, 52) }, carga)
	Ui.canto(largar, 26)
	Ui.borda(largar, BRANCO, 1).Transparency = 0.82
	Ui.apertavel(largar)
	Ui.icone("xis", { Position = UDim2.fromScale(0.26, 0.26), Size = UDim2.fromScale(0.48, 0.48) }, largar)
	largar.Activated:Connect(acoes.largar)

	------------------------------------------------------------------ medidas
	local function medidas()
		local s = Ui.escala()
		local tamanho = workspace.CurrentCamera.ViewportSize
		escalaEstoque.Scale, escalaMenu.Scale, escalaAcao.Scale, escalaCarga.Scale = s, s, math.max(s * 1.12, 0.8), math.max(s, 0.85)
		-- tela baixa: três colunas, para o estoque não chegar no direcional
		local baixa = tamanho.Y < 500
		local colunas = if baixa then 3 else 2
		local alturaCasa = if baixa then 46 else CASA.Y -- e sem os nomes, que ali ficariam pequenos demais para ler
		local largo = colunas * (CASA.X + VAO) - VAO
		recolher.Size = px(largo, if baixa then 36 else 30)
		corpo.Position = px(0, recolher.Size.Y.Offset + VAO)
		for i, c in casas do
			c.quadro.Position = px((i - 1) % colunas * (CASA.X + VAO), (i - 1) // colunas * (alturaCasa + VAO))
			c.quadro.Size = px(CASA.X, alturaCasa)
			c.rotulo.Visible = not baixa
		end
		if UserInputService.TouchEnabled then
			-- o pulo do Roblox: 70 px a 95 da borda em tela pequena, 120 a 170 na grande
			local pequena = math.min(tamanho.X, tamanho.Y) <= 500
			escalaAcao.Scale = math.max(s * 1.12, 1.1)
			acao.Position = UDim2.new(1, if pequena then -107 else -184, 1, if pequena then -18 else -90)
		else
			acao.Position = UDim2.new(1, -16, 1, -16)
		end
		tecla.Visible = not UserInputService.TouchEnabled
		-- as placas usam o espaço que os botões do Roblox deixam livre
		local livre = GuiService.TopbarInset
		if livre.Width > 0 then
			local e = math.min(math.max(s, 0.75), (livre.Width - 8) / LARGO, (livre.Height - 4) / ALTO)
			escalaTopo.Scale = e
			local meia = LARGO * e / 2 + 4
			topo.Position = UDim2.new(0, math.max(math.min(tamanho.X / 2 - livre.Min.X, livre.Width - meia), meia), 0.5, 0)
		end
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(medidas)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(medidas)
	medidas()

	------------------------------------------------------------------ o que o jogo chama

	local api = {}
	local antes: { dinheiro: number, passo: number }? = nil

	-- `livre`: nem construindo nem com painel aberto
	function api.mostrar(estado: any, livre: boolean, construindo: boolean)
		faixa.Enabled = not construindo
		local temLote = estado.lote ~= nil
		estoque.Visible, menu.Visible, acao.Visible = (temLote or estado.visita) and livre, temLote and livre, livre

		dinheiro.Text = Ui.dinheiro(estado.dinheiro)
		dinheiro.TextSize = if #dinheiro.Text > 8 then 17 elseif #dinheiro.Text > 6 then 21 else 26
		fama.Text = string.format("%.1f", estado.fama)
		local pede = Progresso.pedeFama(estado.passo)
		barra.Size = UDim2.fromScale(if pede then math.clamp(estado.xpFama / pede, 0, 1) else 1, 1)
		proxima.Text = if pede then string.format("→ %.1f", Progresso.fama(estado.passo + 1)) else ""
		if antes and estado.pronto then
			local d = math.floor(estado.dinheiro) - math.floor(antes.dinheiro)
			if d ~= 0 then
				variar(54, (if d > 0 then "+" else "-") .. Ui.dinheiro(math.abs(d)), if d > 0 then COR.verde else COR.perigo)
			end
			if estado.passo > antes.passo then
				variar(452, "+0.1", COR.laranja)
			end
		end
		antes = if estado.pronto then { dinheiro = estado.dinheiro, passo = estado.passo } else nil

		local item, n = jogador:GetAttribute("Item") or "", jogador:GetAttribute("Quantidade") or 0
		carga.Visible = n > 0 and livre
		if n > 0 then
			local cabe = Progresso.carrega(estado.forca)
			conta.Text = `{n}/{cabe}`
			for outro, d in desenhos do
				d.Visible = outro == item
			end
			local quantos = math.min(cabe, PIPS)
			local passo = math.min(14, 112 // quantos)
			for i, pip in pips do
				local cheio = i <= math.ceil(n / cabe * quantos)
				pip.Visible = i <= quantos
				pip.Size, pip.Position = px(passo - 3, 22), px(134 + (i - 1) * passo, 15)
				pip.BackgroundColor3 = if cheio then COR.laranja else BRANCO
				pip.BackgroundTransparency = if cheio then 0 else 0.8
			end
		end

		if not temLote then
			return
		end
		-- quantas compras já cabem no bolso e na fama
		local agora = Progresso.fama(estado.passo)
		local function da(o: any): number
			return if o and Progresso.liberou(agora, o.fama) and estado.dinheiro >= o.preco then 1 else 0
		end
		local melhorias, equipe = 0, 0
		for _, m in Progresso.MELHORIAS do
			melhorias += da(Progresso.melhoria(estado.niveis, m.chave))
		end
		for _, a in Progresso.TODAS do
			equipe += if a.base and not estado.equipe[a.area] and Planta.contar(estado.planta, a.item) < 2 then 0
				else da(if estado.equipe[a.area] then Progresso.treinar(estado.equipe, a.area) else Progresso.contratar(estado.equipe, a.area))
		end
		porSelo("upgrades", melhorias)
		porSelo("team", equipe)
	end

	-- Mais um botão no menu, para uma novidade. Devolve { mostrar(visivel), selo(n), rotulo(texto) }.
	function api.botao(nome: string, icone: string, ordem: number, aoTocar: () -> ())
		local b, _, rotulo, selo = quadrado(nome, icone, px(0, 0), menu, aoTocar)
		rotulo.Text = t("hud." .. nome)
		table.insert(daNovidade, { botao = b, ordem = ordem })
		arrumar()
		return {
			mostrar = function(visivel: boolean)
				if b.Visible ~= visivel then
					b.Visible = visivel
					arrumar()
				end
			end,
			selo = function(n: number)
				selo.Visible, selo.Text = n > 0, tostring(n)
			end,
			rotulo = function(texto: string)
				rotulo.Text = texto
			end,
		}
	end

	-- A ação ao alcance: figura e nome; nil esconde.
	function api.agir(icone: string?, texto: string?)
		botaoAcao.Visible = icone ~= nil
		if icone then
			Ui.trocarIcone(figuraAcao, icone)
			textoAcao.Text = texto or ""
		end
	end

	-- De vez em quando: o relógio e o estoque do lote.
	function api.passar(hora: number, lote: number?)
		horas.Text = Relogio.texto(hora)
		lua.Visible = Relogio.noite(hora)
		sol.Visible = not lua.Visible
		local e = lote and cozinhas[lote]
		if e and e.k and estoque.Visible and corpo.Visible then
			contar(e)
		end
	end

	return api
end

return Hud
