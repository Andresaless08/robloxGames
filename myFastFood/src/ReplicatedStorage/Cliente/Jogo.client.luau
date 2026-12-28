-- A tela do jogador: dinheiro, relógio, o que leva na mão, botão Construir, barra de construção, avisos, e o
-- telhado que some.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Textos = require(Compartilhado:WaitForChild("Textos"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Construir = require(script.Parent:WaitForChild("Construir"))
local Sons = require(script.Parent:WaitForChild("Sons"))
local Trabalho = require(script.Parent:WaitForChild("Trabalho"))
local Ceu = require(script.Parent:WaitForChild("Ceu"))
local Relogio = require(Compartilhado:WaitForChild("Relogio"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local jogador = Players.LocalPlayer
local idioma = Textos.idiomaDe(LocalizationService.RobloxLocaleId)
local function t(codigo: string, valores: any?): string
	return Textos.t(codigo, idioma, valores)
end
local COR = Ui.COR

local tela = Ui.criar("ScreenGui", { Name = "Game", ResetOnSpawn = false, DisplayOrder = 5 }, jogador:WaitForChild("PlayerGui"))
local estado: any = nil
local aba = "walls"

------------------------------------------------------------------ peças fixas da tela

local carteira = Ui.vidro({ Name = "Money", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8) }, tela)
local moeda = Ui.icone("moeda", { Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(0, 8, 0.5, -17) }, carteira)
local valor = Ui.texto({ Position = UDim2.new(0, 48, 0.12, 0), Size = UDim2.new(1, -60, 0.76, 0), TextXAlignment = Enum.TextXAlignment.Left }, carteira)

-- relógio do dia, ao lado do dinheiro
local relogio = Ui.vidro({ Name = "Clock" }, tela)
local lugarDoAstro = { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(0, 10, 0.5, -14) }
local sol, lua = Ui.sol(lugarDoAstro, relogio), Ui.lua(lugarDoAstro, relogio)
local horas = Ui.texto({ Position = UDim2.new(0, 44, 0.16, 0), Size = UDim2.new(1, -54, 0.68, 0) }, relogio)
local function acertarRelogio()
	local hora = Ceu.hora()
	horas.Text = Relogio.texto(hora)
	lua.Visible = Relogio.noite(hora)
	sol.Visible = not lua.Visible
end

-- o que leva na mão, e o xis para largar
local ICONE_DO_ITEM = { trigo = "trigo", farinha = "farinha", milho = "milho", carne = "carne", lanche = "hamburguer" }
local naMao = Ui.vidro({ Name = "Hand", AnchorPoint = Vector2.new(0.5, 1), Visible = false }, tela)
local desenhos = {}
for item, nome in ICONE_DO_ITEM do
	desenhos[item] = Ui.icone(nome, { Position = UDim2.fromScale(0.05, 0.1), Size = UDim2.fromScale(0.3, 0.8), Visible = false }, naMao)
end
local quantos = Ui.texto({ Position = UDim2.fromScale(0.36, 0.16), Size = UDim2.fromScale(0.3, 0.68) }, naMao)
local largar = Ui.criar("ImageButton", { Name = "Drop", BackgroundColor3 = COR.cartao, BorderSizePixel = 0, Position = UDim2.fromScale(0.7, 0), Size = UDim2.fromScale(0.3, 1) }, naMao)
Ui.canto(largar, 14)
Ui.icone("xis", { Position = UDim2.fromScale(0.25, 0.25), Size = UDim2.fromScale(0.5, 0.5) }, largar)
largar.Activated:Connect(function()
	Trabalho.largar()
end)

local dica = Ui.vidro({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, tela)
local textoDica = Ui.texto({ Position = UDim2.fromScale(0.04, 0.15), Size = UDim2.fromScale(0.92, 0.7) }, dica)

local recado = Ui.vidro({ Name = "Toast", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), BackgroundColor3 = COR.perigo, Visible = false }, tela)
local textoRecado = Ui.texto({ Position = UDim2.fromScale(0.05, 0.15), Size = UDim2.fromScale(0.9, 0.7) }, recado)
local vez = 0
local function avisar(codigo: string, valores: any?)
	vez += 1
	local minha = vez
	textoRecado.Text = t(codigo, valores)
	recado.Visible = true
	task.delay(2.2, function()
		if vez == minha then
			recado.Visible = false
		end
	end)
end

local abrir = Ui.botao({ Name = "Build", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Visible = false }, t("hud.build"), COR.verdeAgua, tela)
abrir.Activated:Connect(function()
	Construir.ligar(true)
end)

------------------------------------------------------------------ barra de construção

local barra = Ui.vidro({ Name = "BuildBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Visible = false }, tela)
local linhaAbas = Ui.criar("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 6) }, barra)
Ui.criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, linhaAbas)
local lista = Ui.criar("ScrollingFrame", {
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X,
	AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
}, barra)
Ui.criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
Ui.criar("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3) }, lista)

local coluna = Ui.criar("Frame", { Name = "Tools", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Visible = false }, tela)
Ui.criar("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, coluna)
local ferramentas = {}
for i, f in {
	{ "place", COR.verde, function() Construir.confirmar() end },
	{ "rotate", COR.cartao, function() Construir.girar() end },
	{ "move", COR.cartao, function() Construir.mudarModo("mover") end },
	{ "remove", COR.cartao, function() Construir.mudarModo("tirar") end },
	{ "done", COR.verdeAgua, function() Construir.ligar(false) end },
} do
	local b = Ui.botao({ LayoutOrder = i }, t("build." .. f[1]), f[2], coluna)
	b.Activated:Connect(f[3])
	ferramentas[f[1]] = b
end

local abas = {}
for i, nome in Catalogo.ABAS do
	local b = Ui.botao({ LayoutOrder = i }, t("tab." .. nome), COR.cartao, linhaAbas)
	b.Activated:Connect(function()
		aba = nome
		Construir.aoMudar()
	end)
	abas[nome] = b
end

local cartoes: { [string]: any } = {}
for i, item in Catalogo.ITENS do
	local b = Ui.criar("TextButton", { Name = item.id, LayoutOrder = i, Text = "", BackgroundColor3 = COR.cartao, BorderSizePixel = 0 }, lista)
	Ui.canto(b, 12)
	local borda = Ui.borda(b, COR.linha, 1)
	local quadro = Ui.criar("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.08, 0.03), Size = UDim2.fromScale(0.84, 0.52) }, b)
	Ui.texto({ Text = t("item." .. item.id), Position = UDim2.fromScale(0.05, 0.56), Size = UDim2.fromScale(0.9, 0.2) }, b)
	local preco = Ui.texto({ Position = UDim2.fromScale(0.05, 0.77), Size = UDim2.fromScale(0.9, 0.2), TextColor3 = COR.verde }, b)
	b.Activated:Connect(function()
		Construir.pegarItem(item.id)
	end)
	cartoes[item.id] = { botao = b, borda = borda, quadro = quadro, preco = preco, pode = true }
end

local function precoDoCartao(id: string): (string, Color3, boolean)
	local tem = estado.estoque[id] or 0
	if tem > 0 then
		return t("build.owned", { n = tem }), COR.laranja, true
	end
	local limite = Catalogo.limite(id, estado.fama)
	if limite and Planta.contar(estado.planta, id) >= limite then
		return t("build.max"), COR.fraco, false
	end
	local preco = Catalogo.preco(id, estado.comprados[id] or 0)
	return if preco == 0 then t("build.free") else Ui.dinheiro(preco), if estado.dinheiro >= preco then COR.verde else COR.perigo, estado.dinheiro >= preco
end

------------------------------------------------------------------ redesenhar

local function medidas()
	local e = Ui.escala()
	carteira.Size = UDim2.fromOffset(math.floor(190 * e), math.max(40, math.floor(48 * e)))
	relogio.Position = UDim2.new(0.5, math.floor(95 * e) + 8, 0, 8)
	relogio.Size = UDim2.fromOffset(math.max(124, math.floor(152 * e)), carteira.Size.Y.Offset)
	dica.Position = UDim2.new(0.5, 0, 0, math.max(40, math.floor(48 * e)) + 16)
	dica.Size = UDim2.fromOffset(math.floor(520 * e), math.floor(48 * e))
	recado.Size = UDim2.fromOffset(math.floor(460 * e), math.floor(56 * e))
	abrir.Size = UDim2.fromOffset(Ui.dedo(130), Ui.dedo(64))
	naMao.Size = UDim2.fromOffset(Ui.dedo(56) * 3, Ui.dedo(56))
	naMao.Position = UDim2.new(0.5, 0, 1, -10)
	local alturaAba, cartao = Ui.dedo(44), math.floor(112 * e)
	local altura = alturaAba + cartao + 26
	barra.Size = UDim2.new(0.74, 0, 0, altura)
	linhaAbas.Size = UDim2.new(1, -16, 0, alturaAba)
	lista.Position = UDim2.fromOffset(8, alturaAba + 10)
	lista.Size = UDim2.new(1, -16, 0, cartao + 12)
	for _, b in abas do
		b.Size = UDim2.new(1 / #Catalogo.ABAS, -6, 1, 0)
	end
	for _, c in cartoes do
		c.botao.Size = UDim2.fromOffset(cartao, cartao)
	end
	coluna.Position = UDim2.new(1, -8, 1, -8)
	coluna.Size = UDim2.new(0, Ui.dedo(120), 0, 5 * (Ui.dedo(48) + 6))
	for _, b in ferramentas do
		b.Size = UDim2.new(1, 0, 0, Ui.dedo(48))
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(medidas)
medidas()

local function redesenhar()
	if not estado then
		return
	end
	local ligado = Construir.ativo and estado.lote ~= nil
	valor.Text = Ui.dinheiro(estado.dinheiro)
	abrir.Visible = estado.lote ~= nil and not ligado
	barra.Visible, coluna.Visible = ligado, ligado
	Trabalho.pausado = ligado
	local item, n = jogador:GetAttribute("Item") or "", jogador:GetAttribute("Quantidade") or 0
	naMao.Visible = n > 0 and not ligado
	quantos.Text = `{n}/{Numeros.jogCarregaInicial}`
	for outro, d in desenhos do
		d.Visible = outro == item
	end

	local presos = if estado.lote then #estado.presos else 0
	local codigo = if not estado.lote
		then "hud.claim_hint"
		elseif ligado and Construir.modo == "mover" and not Construir.movendo then "build.pick"
		elseif ligado and Construir.modo == "tirar" then "build.pick_remove"
		elseif presos > 0 then "build.blocked"
		elseif estado.dica then estado.dica[1]
		elseif not ligado then Trabalho.dica
		else nil
	dica.Visible = codigo ~= nil
	if codigo then
		local falta = estado.dica and estado.dica[2]
		textoDica.Text = t(codigo, { n = presos, item = if falta then t("item." .. falta) else "" })
		dica.BackgroundColor3 = if codigo == "build.blocked" then COR.perigo else COR.vidro
	end
	if not ligado then
		return
	end

	ferramentas.place.Visible = Construir.noToque() and Construir.temMira()
	ferramentas.rotate.Visible = Construir.movendo ~= nil or (Construir.item ~= nil and Catalogo.porId[Construir.item].tipo == "objeto")
	ferramentas.move.BackgroundColor3 = if Construir.modo == "mover" then COR.laranja else COR.cartao
	ferramentas.remove.BackgroundColor3 = if Construir.modo == "tirar" then COR.laranja else COR.cartao
	for nome, b in abas do
		b.BackgroundColor3 = if nome == aba then COR.laranja else COR.cartao
	end
	for _, item in Catalogo.ITENS do
		local c = cartoes[item.id]
		c.botao.Visible = item.aba == aba
		if item.aba == aba then
			if not c.vitrine then
				c.vitrine = Ui.vitrine(Moldes[item.id], c.quadro)
			end
			local texto, cor = precoDoCartao(item.id)
			c.preco.Text, c.preco.TextColor3 = texto, cor
			local escolhido = Construir.item == item.id
			c.borda.Color = if escolhido then COR.laranja else COR.linha
			c.borda.Thickness = if escolhido then 3 else 1
		end
	end
end
Construir.aoMudar = redesenhar
Construir.aoErrar = avisar
Trabalho.aoMudar = redesenhar
Trabalho.aoErrar = avisar

-- o som de colocar alguma coisa: pá para campo, martelo para curral, madeira para o resto
local function somDeColocar(antes: any, novo: any)
	if not antes or not antes.planta or not novo.planta or antes.lote ~= novo.lote then
		return
	end
	for uid, o in novo.planta.objetos do
		local velho = antes.planta.objetos[uid]
		if not velho or velho.x ~= o.x or velho.z ~= o.z or velho.giro ~= o.giro then
			Sons.tocar(tela, if string.sub(o.id, 1, 5) == "field" then "campo" elseif o.id == "pen" then "cerca" else "movel")
			return
		end
	end
end

------------------------------------------------------------------ marca vermelha no que ficou sem caminho

local marcas: { [string]: BillboardGui } = {}
local function marcarPresos()
	local agora = {}
	local raiz = estado.lote and workspace:WaitForChild("Restaurants"):FindFirstChild("Lot" .. estado.lote)
	if raiz then
		for _, m in raiz.Pieces:GetChildren() do
			local uid = m:GetAttribute("Chave")
			if m:GetAttribute("Tipo") == "objeto" and table.find(estado.presos, uid) then
				agora[uid] = true
				local marca = marcas[uid] or Ui.criar("BillboardGui", { Size = UDim2.fromOffset(44, 44), StudsOffsetWorldSpace = Vector3.new(0, 7, 0), AlwaysOnTop = true, ResetOnSpawn = false }, jogador.PlayerGui)
				if not marcas[uid] then
					local bola = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = COR.perigo }, marca)
					Ui.canto(bola, 22)
					Ui.texto({ Text = "!", Size = UDim2.fromScale(1, 1) }, bola)
					marcas[uid] = marca
				end
				marca.Adornee = m.PrimaryPart
			end
		end
	end
	for uid, marca in marcas do
		if not agora[uid] then
			marca:Destroy()
			marcas[uid] = nil
		end
	end
end

------------------------------------------------------------------ ligar ao servidor

local remotos = ReplicatedStorage:WaitForChild("Remotos")
local pedir = remotos:WaitForChild("Pedir") :: RemoteFunction
Construir.iniciar(pedir)
Trabalho.iniciar(pedir, t)
;(remotos:WaitForChild("Estado") :: RemoteEvent).OnClientEvent:Connect(function(novo)
	if not novo.planta and estado then
		-- só uma parte mudou (um cliente pagou)
		for nome, valorNovo in novo do
			estado[nome] = valorNovo
		end
		redesenhar()
		return
	end
	somDeColocar(estado, novo)
	estado = novo
	Construir.atualizar(novo)
	Trabalho.atualizar(novo)
	redesenhar()
	marcarPresos()
end)
task.spawn(function()
	pedir:InvokeServer("estado")
end)

------------------------------------------------------------------ telhado some para quem está dentro ou construindo

local escondidos: { [Instance]: boolean } = {}
while true do
	task.wait(0.2)
	acertarRelogio()
	local todas = workspace:FindFirstChild("Restaurants")
	local cabeca = jogador.Character and jogador.Character:FindFirstChild("Head")
	for _, raiz in if todas then todas:GetChildren() else {} do
		local telhado = raiz:FindFirstChild("Roof")
		if telhado then
			local some = Construir.ativo and estado ~= nil and raiz.Name == "Lot" .. tostring(estado.lote)
			if not some and cabeca then
				local filtro = RaycastParams.new()
				filtro.FilterType = Enum.RaycastFilterType.Include
				filtro.FilterDescendantsInstances = { telhado }
				some = workspace:Raycast(cabeca.Position, Vector3.new(0, 20, 0), filtro) ~= nil
			end
			if some or escondidos[telhado] then
				for _, d in telhado:GetDescendants() do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = if some then 1 else 0
					elseif d:IsA("SurfaceGui") or d:IsA("Light") then
						d.Enabled = not some
					end
				end
				escondidos[telhado] = if some then true else nil
			end
		end
	end
end
