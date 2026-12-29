-- A tela do modo construção, no desenho do Vila Feliz: título no alto, categorias à esquerda, itens embaixo,
-- detalhes e cores à direita, e as ferramentas. Só mostra e chama Construir, que cuida da mira e dos pedidos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Cores = require(Compartilhado:WaitForChild("Cores"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local RegrasObjetos = require(Compartilhado:WaitForChild("RegrasObjetos"))
local Construir = require(script.Parent:WaitForChild("Construir"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Vidro = require(script.Parent:WaitForChild("Vidro"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local C = Vidro.COR
local px = UDim2.fromOffset
local MEIO = Vector2.new(0.5, 0.5)

local TelaObra = {}

local ICONES = { walls = "parede", floors = "piso", tables = "talheres", kitchen = "cozinha", farm = "maca", extras = "estrela", decor = "sofa" }
-- as cores mais usadas ficam à mão; a roda abre todas
local RAPIDAS = { cor = { 6, 11, 7 }, detalhe = { 16, 15, 1 } }

function TelaObra.criar(pai: Instance, t: (string, any?) -> string)
	local tela = Ui.criar("ScreenGui", { Name = "Build", ResetOnSpawn = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, pai)
	local escala = Ui.criar("UIScale", {}, tela)
	local estado: any = nil
	local aba = Catalogo.ABAS[1]
	local compacto = false
	local espaco = 0 -- altura livre para os detalhes

	------------------------------------------------------------------ título
	local titulo = Ui.criar("Frame", { Name = "Title", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0) }, tela)
	local brilho = Vidro.brilho(titulo, 0.35)
	local corpo = Vidro.painel({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.08 }, 26, titulo)
	local bordaTitulo = corpo:FindFirstChildOfClass("UIStroke") :: UIStroke
	bordaTitulo.Color, bordaTitulo.Thickness, bordaTitulo.Transparency = C.brilho, 2, 0.1
	Vidro.icone("martelo", 30, { Position = UDim2.new(0, 33, 0.5, 0) }, corpo)
	Vidro.texto({ Text = t("build.mode"), Position = UDim2.new(0, 60, 0.1, 0), Size = UDim2.new(1, -170, 0.4, 0), TextXAlignment = Enum.TextXAlignment.Left }, 20, corpo)
	local frase = Vidro.texto({ Position = UDim2.new(0, 60, 0.52, 0), Size = UDim2.new(1, -170, 0.32, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.apoio }, 15, corpo)
	Ui.criar("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -104, 0.5, 0), Size = UDim2.new(0, 1, 0.6, 0) }, corpo)
	local sair = Ui.criar("TextButton", { Name = "Exit", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 102, 1, 0) }, corpo)
	Vidro.icone("fechar", 17, { Position = UDim2.new(0, 24, 0.5, 0) }, sair)
	Vidro.texto({ Text = t("build.exit"), Position = UDim2.new(0, 40, 0.2, 0), Size = UDim2.new(1, -50, 0.6, 0), TextXAlignment = Enum.TextXAlignment.Left }, 18, sair)
	Vidro.apertavel(sair)
	sair.Activated:Connect(function()
		Construir.ligar(false)
	end)

	------------------------------------------------------------------ dinheiro
	local moedas = Vidro.painel({ Name = "Money", AnchorPoint = Vector2.new(1, 0) }, 24, tela)
	Ui.icone("moeda", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = px(34, 34) }, moedas)
	local valor = Vidro.texto({ FontFace = Ui.NUMERO, TextColor3 = Ui.COR.verde, Position = UDim2.new(0, 48, 0.14, 0), Size = UDim2.new(1, -60, 0.72, 0) }, 24, moedas)

	------------------------------------------------------------------ categorias
	local coluna = Vidro.painel({ Name = "Categories" }, 20, tela)
	local abas = {}
	local itens: ScrollingFrame -- a fila de cartões, mais abaixo
	for i, nome in Catalogo.ABAS do
		local b = Vidro.botao({ Name = nome }, 14, function()
			aba = nome
			itens.CanvasPosition = Vector2.zero
			if Construir.modo ~= "por" then
				Construir.mudarModo("por")
			elseif Construir.item then
				Construir.pegarItem(Construir.item) -- larga o que estava na mão
			else
				Construir.aoMudar()
			end
		end, coluna)
		abas[nome] = {
			b = b,
			i = i,
			icone = Vidro.icone(ICONES[nome], 26, {}, b.face),
			texto = Vidro.texto({ Text = t("tab." .. nome) }, 15, b.face),
		}
	end

	------------------------------------------------------------------ itens (ou, pintando, todas as cores)
	local fila = Vidro.painel({ Name = "Catalog", AnchorPoint = Vector2.new(0, 1) }, 22, tela)
	local function rolagem(): ScrollingFrame
		local s = Ui.criar("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = C.apoio, ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Position = px(8, 0), Size = UDim2.new(1, -16, 1, 0),
		}, fila)
		Ui.criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, s)
		Ui.criar("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, s)
		return s
	end
	local tintas = rolagem()
	itens = rolagem()

	local cartoes: { [string]: any } = {}
	for i, item in Catalogo.ITENS do
		-- em ordem de fama: o que ainda não liberou fica no fim, apagado
		local b = Vidro.botao({ Name = item.id, LayoutOrder = math.round((item.fama or 0) * 10) * 1000 + i }, 14, function()
			Construir.pegarItem(item.id)
		end, itens)
		local quadro = Ui.criar("Frame", { BackgroundTransparency = 1, Position = px(6, 10), Size = UDim2.new(1, -12, 1, -40) }, b.face)
		local pe = Ui.criar("Frame", { BackgroundColor3 = C.escuro, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 27) }, b.face)
		Ui.canto(pe, 14)
		Vidro.texto({ Text = t("item." .. item.id), Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.8), ZIndex = 3 }, 14, pe)
		local preco = Ui.criar("Frame", { BackgroundColor3 = C.escuro, BackgroundTransparency = 0.2, BorderSizePixel = 0, Position = px(5, 5), Size = px(0, 22), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 4 }, b.face)
		Ui.canto(preco, 11)
		Ui.criar("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, preco)
		local texto = Ui.texto({ FontFace = Ui.NUMERO, TextScaled = false, TextSize = 14, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), ZIndex = 5 }, preco)
		local efeito = item.bonus or item.gorjeta
		local mais = Ui.texto({ Text = if efeito then `+{efeito}%` else "", FontFace = Ui.NUMERO, TextScaled = false, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -29), Size = px(50, 16), ZIndex = 4 }, b.face)
		cartoes[item.id] = { b = b, quadro = quadro, preco = texto, mais = mais, chave = nil :: string? }
	end

	-- Só os cartões que aparecem têm vitrine 3D: a aba pode ter mais de vinte.
	local VAO = 9
	local function vitrines()
		if not tela.Enabled then
			return
		end
		local daAba = {}
		for _, item in Catalogo.ITENS do
			if item.aba == aba then
				table.insert(daAba, item.id)
			end
		end
		table.sort(daAba, function(a, b)
			return cartoes[a].b.botao.LayoutOrder < cartoes[b].b.botao.LayoutOrder
		end)
		for k, id in daAba do
			local c = cartoes[id]
			local largo = (c.b.botao.Size.X.Offset + VAO) * escala.Scale
			local x = (k - 1) * largo - itens.CanvasPosition.X
			local aparece = x > -2 * largo and x < itens.AbsoluteSize.X + largo
			if aparece and not c.vitrine then
				c.vitrine = Ui.vitrine(Moldes[id], c.quadro)
			end
			if c.vitrine then
				c.vitrine.Visible = aparece
				local escolha = Construir.escolha(id)
				local chave = `{escolha.cor}/{escolha.detalhe}`
				if chave ~= c.chave then
					c.chave = chave
					Cores.pintar(c.vitrine, escolha)
				end
				c.vitrine.ImageTransparency = if c.fechado then 0.55 else 0
				c.vitrine.ImageColor3 = if c.fechado then C.apoio else Color3.new(1, 1, 1)
			end
		end
	end
	itens:GetPropertyChangedSignal("CanvasPosition"):Connect(vitrines)

	local function escolherCor(n: number?)
		Construir.escolherCor(n)
	end
	local bolas = {}
	for n = 0, #Cores.PALETA do
		bolas[n] = Vidro.bolinha(66, if n == 0 then nil else Cores.rgb(n), function()
			escolherCor(if n == 0 then nil else n)
		end, tintas)
		bolas[n].botao.LayoutOrder = n
	end

	------------------------------------------------------------------ detalhes
	local detalhes = Vidro.painel({ Name = "Details", AnchorPoint = Vector2.new(1, 0) }, 20, tela)
	local nome = Vidro.texto({ Position = px(14, 8), Size = UDim2.new(1, -100, 0, 24), TextXAlignment = Enum.TextXAlignment.Left }, 19, detalhes)
	local precoGrande = Vidro.texto({ FontFace = Ui.NUMERO, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = px(80, 24), TextXAlignment = Enum.TextXAlignment.Right }, 18, detalhes)
	local descricao = Vidro.texto({ Position = px(14, 32), Size = UDim2.new(1, -28, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.apoio }, 14, detalhes)
	local previa = Ui.criar("Frame", { BackgroundColor3 = C.linha, BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = px(12, 56), Size = UDim2.new(1, -24, 0, 100) }, detalhes)
	Ui.canto(previa, 14)
	local doPrevia: string?, janela: ViewportFrame? = nil, nil
	local partes = {}
	for _, parte in Cores.PARTES do
		local b = Vidro.botao({ Name = parte }, 14, function()
			Construir.escolherParte(parte)
		end, detalhes)
		Vidro.texto({ Text = t("paint." .. parte), Position = UDim2.fromScale(0.06, 0.2), Size = UDim2.fromScale(0.88, 0.6) }, 15, b.face)
		partes[parte] = b
	end
	local linhaCores = Ui.criar("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 44) }, detalhes)
	Ui.criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween }, linhaCores)
	local chaveCores = ""

	-- janelinha com todas as cores
	local LADO = 48
	local paleta = Vidro.painel({ Name = "Palette", AnchorPoint = Vector2.new(1, 0), Size = px(6 * LADO + 24, 3 * LADO + 58), BackgroundTransparency = 0.03, Visible = false, ZIndex = 30 }, 20, tela)
	Vidro.texto({ Text = t("paint.pick"), Position = px(16, 12), Size = UDim2.new(1, -80, 0, 24), TextXAlignment = Enum.TextXAlignment.Left }, 18, paleta)
	local fecharPaleta = Ui.criar("TextButton", { Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = px(48, 48) }, paleta)
	Vidro.icone("fechar", 18, { Position = UDim2.fromScale(0.5, 0.5) }, fecharPaleta)
	fecharPaleta.Activated:Connect(function()
		paleta.Visible = false
	end)
	local todas = {}
	for n = 1, #Cores.PALETA do
		todas[n] = Vidro.bolinha(LADO, Cores.rgb(n), function()
			paleta.Visible = false
			escolherCor(n)
		end, paleta)
		todas[n].botao.Position = px(12 + (n - 1) % 6 * LADO, 48 + (n - 1) // 6 * LADO)
	end

	------------------------------------------------------------------ ferramentas
	local ferramentas = {}
	for i, f in {
		{ "rotate", "girar", function() Construir.girar() end },
		{ "remove", "caixa", function() Construir.mudarModo("tirar") end },
		{ "move", "mover", function() Construir.mudarModo("mover") end },
		{ "paint", "rolo", function() Construir.mudarModo("pintar") end },
	} do
		local b = Vidro.botao({ Name = f[1], AnchorPoint = Vector2.one }, 22, f[3], tela)
		Vidro.icone(f[2], 21, { Position = UDim2.new(0, 26, 0.5, 0) }, b.face)
		Vidro.texto({ Text = t("build." .. f[1]), Position = UDim2.new(0, 42, 0.2, 0), Size = UDim2.new(1, -52, 0.6, 0), TextXAlignment = Enum.TextXAlignment.Left }, 16, b.face)
		ferramentas[f[1]] = { b = b, i = i }
	end
	local grande = Vidro.botao({ Name = "place", AnchorPoint = Vector2.one }, 24, function()
		Construir.confirmar()
	end, tela)
	Vidro.icone("check", 28, { Position = UDim2.new(0.26, 0, 0.5, 0) }, grande.face)
	Vidro.texto({ Text = t("build.place"), Position = UDim2.fromScale(0.38, 0.22), Size = UDim2.fromScale(0.54, 0.56), TextXAlignment = Enum.TextXAlignment.Left }, 22, grande.face)

	------------------------------------------------------------------ medidas
	local function medidas()
		local e = math.max(1, Ui.escala())
		escala.Scale = e
		local L, A = tela.AbsoluteSize.X / e, tela.AbsoluteSize.Y / e
		if L < 50 then
			return
		end
		compacto = A < 500 or L < 860
		local M = if compacto then 6 else 12
		local toque = Construir.noToque()
		local lado, largoAbas = if compacto then 236 else 256, if compacto then 84 else 178
		local alto = if compacto then 104 else 132
		-- esquerda
		local n = #Catalogo.ABAS
		local cada = math.clamp(math.floor((A - 2 * M - 12) / n) - 4, 44, if compacto then 54 else 50)
		coluna.Position, coluna.Size = px(M, M), px(largoAbas, n * (cada + 4) + 8)
		for _, q in abas do
			q.b.botao.Position, q.b.botao.Size = px(6, 6 + (q.i - 1) * (cada + 4)), px(largoAbas - 12, cada)
			if compacto then
				q.icone.Position, q.icone.Size = UDim2.new(0.5, 0, 0, 16), px(22, 22)
				q.texto.Position, q.texto.Size, q.texto.TextXAlignment = UDim2.new(0, 2, 1, -19), UDim2.new(1, -4, 0, 15), Enum.TextXAlignment.Center
			else
				q.icone.Position, q.icone.Size = UDim2.new(0, 26, 0.5, 0), px(26, 26)
				q.texto.Position, q.texto.Size, q.texto.TextXAlignment = UDim2.new(0, 50, 0.2, 0), UDim2.new(1, -58, 0.6, 0), Enum.TextXAlignment.Left
			end
		end
		-- embaixo
		local x = M + largoAbas + 10
		fila.Position, fila.Size = UDim2.new(0, x, 1, -M), UDim2.new(1, -(x + lado + M + 10), 0, alto)
		for _, c in cartoes do
			c.b.botao.Size = px(if compacto then 96 else 118, alto - 16)
		end
		-- alto
		local altoTitulo = if compacto then 46 else 60
		titulo.Size = px(math.min(L - 2 * (math.max(largoAbas, 150) + M + 12), 500), altoTitulo)
		titulo.Position = UDim2.new(0.5, 0, 0, if compacto then 2 else 8)
		moedas.Position, moedas.Size = UDim2.new(1, -M, 0, if compacto then 2 else 8), px(150, 46)
		-- direita, de baixo para cima
		local baixo = M
		grande.botao.Visible = toque
		if toque then
			grande.botao.Position, grande.botao.Size = UDim2.new(1, -M, 1, -M), px(lado, if compacto then 54 else 70)
			baixo += grande.botao.Size.Y.Offset + 8
		end
		local meia = (lado - 8) // 2
		for _, f in ferramentas do
			f.b.botao.Size = px(meia, 44)
			f.b.botao.Position = UDim2.new(1, -(M + (f.i % 2) * (meia + 8)), 1, -(baixo + (f.i - 1) // 2 * 51))
		end
		baixo += 2 * 51
		local topo = if compacto then 54 else 64
		detalhes.Position, detalhes.Size = UDim2.new(1, -M, 0, topo), px(lado, 100)
		paleta.Position = UDim2.new(1, -(M + lado + 10), 0, topo)
		espaco = A - topo - baixo - 4
	end

	------------------------------------------------------------------ redesenhar

	local function precoDe(id: string): (string, Color3, string?)
		local tem = estado.estoque[id] or 0
		if tem > 0 then
			return t("build.owned", { n = tem }), Ui.COR.laranja, nil
		end
		local item = Catalogo.porId[id]
		if item.premio then
			return t("build.max"), Ui.COR.fraco, t("build.prize")
		end
		if not Progresso.liberou(estado.fama, item.fama) then
			local n = string.format("%.1f", item.fama or 0)
			return t("build.fame", { n = n }), Ui.COR.fraco, t("build.need_fame", { n = n })
		end
		local limite = Catalogo.limite(id, estado.fama)
		if limite and Planta.contar(estado.planta, id) >= limite then
			return t("build.max"), Ui.COR.fraco, t("build.limit")
		end
		local preco = Catalogo.preco(id, estado.comprados[id] or 0)
		return if preco == 0 then t("build.free") else Ui.dinheiro(preco), if estado.dinheiro >= preco then Ui.COR.verde else Ui.COR.perigo, nil
	end

	local function medida(id: string): string
		local item = Catalogo.porId[id]
		if item.tipo == "parede" then
			return t("build.wide" .. (item.quadrados or 1))
		end
		if item.fixo then
			return t("build.own_place") .. "  ·  " .. t("build.bonus", { n = item.bonus })
		end
		local a, b = (item.largura or Planta.PASSO) // Planta.PASSO, (item.fundo or Planta.PASSO) // Planta.PASSO
		local texto = if item.cruz then t("build.squares", { n = a + b - 1 })
			elseif a * b == 1 then t("build.size1")
			else t("build.size", { a = a, b = b })
		if item.gorjeta then
			local total, conta = RegrasObjetos.decoracao(estado.planta.objetos)
			return texto .. "  ·  " .. (if conta[id] then t("build.tips_repeat")
				elseif total >= Numeros.decoracaoTeto then t("build.tips_full")
				else t("build.tips", { n = item.gorjeta }))
		end
		return if item.bonus then texto .. "  ·  " .. t("build.bonus", { n = item.bonus }) else texto
	end

	local function desenharDetalhes()
		local pintando = Construir.modo == "pintar"
		local id = Construir.item
		detalhes.Visible = pintando or id ~= nil
		if not detalhes.Visible then
			ferramentas.move.b.botao.Visible, ferramentas.paint.b.botao.Visible = true, true
			paleta.Visible = false
			return
		end
		local molde = id and Moldes[id]
		local temCor = pintando or Cores.aceita(molde, "cor")
		local temDetalhe = pintando or Cores.aceita(molde, "detalhe")
		if not temDetalhe then
			Construir.parte = "cor"
		end
		nome.Text = if id then t("item." .. id) else t("build.paint")
		local preco, cor, porque = "", Ui.COR.verde, nil
		if id then
			preco, cor, porque = precoDe(id)
		else
			preco = t("build.free")
		end
		precoGrande.Text, precoGrande.TextColor3 = preco, cor
		descricao.Text = if id then porque or medida(id) else t("paint.part")
		-- de baixo para cima: cores, principal ou detalhe, e a prévia no que sobrar
		local altoCores = (if temDetalhe then 50 else 0) + (if temCor and id then 48 else 0)
		-- celular: com um item na mão, as cores ocupam o lugar de Mover e Pintar
		local apertado = id ~= nil and 54 + altoCores > espaco
		ferramentas.move.b.botao.Visible, ferramentas.paint.b.botao.Visible = not apertado, not apertado
		local sobra = math.min(espaco + (if apertado then 51 else 0) - 56 - altoCores - 10, 190)
		previa.Visible = id ~= nil and sobra >= 60
		local y = 54
		if previa.Visible then
			previa.Size = UDim2.new(1, -24, 0, sobra)
			y += sobra + 8
			if doPrevia ~= id then
				if janela then
					janela:Destroy()
				end
				doPrevia, janela = id, Ui.vitrine(molde, previa)
			end
			Cores.pintar(janela :: any, Construir.escolha(id :: string))
		end
		local meia = (detalhes.Size.X.Offset - 32) // 2
		for i, parte in Cores.PARTES do
			local b = partes[parte]
			b.botao.Visible = temDetalhe
			b.botao.Position, b.botao.Size = px(12 + (i - 1) * (meia + 8), y), px(meia, 44)
			b.estilo(if Construir.parte == parte then "azul" else "normal")
		end
		y += if temDetalhe then 48 else 0
		linhaCores.Visible = temCor and id ~= nil
		linhaCores.Position = px(8, y)
		detalhes.Size = px(detalhes.Size.X.Offset, y + (if linhaCores.Visible then 50 else 6))

		local atual = Construir.corAtual() or 0
		if linhaCores.Visible then
			local lista = table.clone(RAPIDAS[Construir.parte])
			if atual > 0 and not table.find(lista, atual) then
				lista[#lista] = atual
			end
			local chave = Construir.parte .. table.concat(lista, ",") .. "=" .. atual
			if chave ~= chaveCores then
				chaveCores = chave
				for _, d in linhaCores:GetChildren() do
					if d:IsA("GuiObject") then
						d:Destroy()
					end
				end
				table.insert(lista, 1, 0)
				for i, n in lista do
					local bola = Vidro.bolinha(44, if n == 0 then nil else Cores.rgb(n), function()
						escolherCor(if n == 0 then nil else n)
					end, linhaCores)
					bola.botao.LayoutOrder = i
					bola.marcar(n == atual)
				end
				local roda = Ui.criar("TextButton", { Text = "", BackgroundTransparency = 1, Size = px(44, 44), LayoutOrder = 9 }, linhaCores)
				Vidro.icone("roda", 36, { Position = UDim2.fromScale(0.5, 0.5) }, roda)
				Vidro.apertavel(roda)
				roda.Activated:Connect(function()
					paleta.Visible = not paleta.Visible
				end)
			end
			for n, b in todas do
				b.marcar(n == atual)
			end
		else
			paleta.Visible = false
		end
		if pintando then
			for n, b in bolas do
				b.marcar(n == atual)
			end
		end
	end

	local base, vez = "", 0
	local function dizer(texto: string, cor: Color3)
		frase.Text, frase.TextColor3 = texto, cor
	end

	local api = {}

	-- Um recado no título por alguns segundos; `erro` balança e fica laranja.
	function api.falar(texto: string, erro: boolean)
		vez += 1
		local minha = vez
		dizer(texto, if erro then Color3.fromRGB(255, 176, 120) else C.verde)
		if erro then
			bordaTitulo.Color, brilho.ImageColor3 = Color3.fromRGB(255, 150, 90), Color3.fromRGB(255, 130, 70)
			corpo.Position = px(-7, 0)
			Vidro.animar(corpo, 0.35, { Position = UDim2.new() }, Enum.EasingStyle.Elastic)
		end
		task.delay(2.4, function()
			if vez == minha then
				vez = 0
				bordaTitulo.Color, brilho.ImageColor3 = C.brilho, C.brilho
				dizer(base, C.apoio)
			end
		end)
	end

	-- `aviso` = o que precisa de atenção no restaurante; vale mais que a explicação da ferramenta.
	function api.mostrar(novo: any, aviso: string?)
		estado = novo
		local ligado = Construir.ativo and estado.lote ~= nil
		if ligado and not tela.Enabled then
			medidas()
		end
		tela.Enabled = ligado
		if not ligado then
			paleta.Visible = false
			return
		end
		local modo = Construir.modo
		local toque = Construir.noToque()
		base = if modo == "mover" and Construir.movendo then t(if toque then "build.tip_touch" else "build.tip_mouse")
			elseif modo == "mover" then t("build.pick")
			elseif modo == "tirar" then t("build.pick_remove")
			elseif modo == "pintar" then t("build.pick_paint")
			elseif Construir.item then t(if toque then "build.tip_touch" else "build.tip_mouse")
			elseif aba == "decor" and not aviso then t("build.tips_total", { n = (RegrasObjetos.decoracao(estado.planta.objetos)), m = Numeros.decoracaoTeto })
			else aviso or t("build.tip_pick")
		if vez == 0 then
			dizer(base, if aviso and base == aviso then Color3.fromRGB(255, 176, 120) else C.apoio)
		end
		valor.Text = Ui.dinheiro(estado.dinheiro)
		aba = if Construir.item then Catalogo.porId[Construir.item].aba else aba -- quem abriu já com um item na mão
		for outro, q in abas do
			q.b.estilo(if outro == aba and modo == "por" then "azul" else "normal")
		end
		local pintando = modo == "pintar"
		itens.Visible, tintas.Visible = not pintando, pintando
		for _, item in Catalogo.ITENS do
			local c = cartoes[item.id]
			c.b.botao.Visible = item.aba == aba and (not item.premio or (estado.estoque[item.id] or 0) > 0)
			if item.aba == aba then
				c.fechado = (estado.estoque[item.id] or 0) == 0 and not Progresso.liberou(estado.fama, item.fama)
				c.mais.TextColor3 = if c.fechado then C.apoio else Ui.COR.verde
				c.preco.Text, c.preco.TextColor3 = precoDe(item.id)
				c.b.estilo(if Construir.item == item.id then "azul" else "normal")
			end
		end
		vitrines()
		ferramentas.move.b.estilo(if modo == "mover" then "azul" else "normal")
		ferramentas.paint.b.estilo(if pintando then "azul" else "normal")
		ferramentas.remove.b.estilo(if modo == "tirar" then "vermelho" else "normal")
		grande.estilo(if Construir.temMira() then "azul" else "normal")
		desenharDetalhes()
	end

	tela:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		medidas()
		if tela.Enabled then
			Construir.aoMudar()
		end
	end)
	medidas()
	return api
end

return TelaObra
