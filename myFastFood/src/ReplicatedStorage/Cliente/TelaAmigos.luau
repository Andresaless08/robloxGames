-- Amigo que ajuda no restaurante, e os primeiros 10 minutos.
-- Uma linha embaixo da dica diz o passo do ensino, o que está travando ou o bônus de quem ajuda; tocar nela abre o
-- lugar certo. E a seta: nos botões da tela, quando o passo se faz nela, e na beirada, quando o lugar está fora da vista.
-- Só mostra e pede. `iniciar` recebe o que Jogo.client descreve em "novidades".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasAmigos"))
local Construir = require(script.Parent:WaitForChild("Construir"))
local Painel = require(script.Parent:WaitForChild("Painel"))
local Trabalho = require(script.Parent:WaitForChild("Trabalho"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local COR = Ui.COR

local CONTRATAR_PRIMEIRO = "field" -- quem a seta sugere: poupa as caminhadas mais longas, e é o primeiro cartão
local NA_TELA = { mesa = true, contratar = true } -- passos que se fazem nos botões

local TelaAmigos = {}

local ctx: any
local t: (string, any?) -> string

-- o que o servidor publicou do lote do jogador (RegrasAmigos descreve)
local function meu(): any
	local e = ctx.cozinha()
	return e and e.amigos
end
local function podePagar(a: any): boolean
	return NA_TELA[a.ensino] == true and ctx.estado().dinheiro >= a.custo
end

------------------------------------------------------------------ a linha embaixo da dica

local function abrirMesas()
	Construir.ligar(true)
	if Construir.item ~= "table" then
		Construir.pegarItem("table")
	end
end
local function abrirPainel(aba: string)
	if Painel.aberto ~= aba then
		Painel.abrir(aba)
	end
end

-- O que a linha diz agora: selo, texto, quanto da barra está cheio, e o que abre ao tocar.
local function assunto(): (string?, string, number?, (() -> ())?)
	local estado = ctx.estado()
	local visita = estado.visita
	if visita then
		local cada = Regras.bonus(estado.fama)
		local n = math.min(estado.ajudas or 0, Numeros.ajudaTarefas)
		local texto = t("friend.at", { name = visita.nome })
		if estado.ajudas then
			texto = t("friend.today", { n = n * cada, m = Numeros.ajudaTarefas * cada })
		end
		return "♥", texto, n / Numeros.ajudaTarefas, nil
	end
	local a = meu()
	if not a then
		return nil, ""
	elseif a.ensino then
		local texto = t("goal." .. a.ensino)
		if not NA_TELA[a.ensino] then
			return `{a.n}/{#Regras.PASSOS}`, texto
		end
		if a.custo > 0 then
			texto ..= `  {Ui.dinheiro(math.min(estado.dinheiro, a.custo))} / {Ui.dinheiro(a.custo)}`
		end
		return `{a.n}/{#Regras.PASSOS}`, texto, math.min(1, estado.dinheiro / math.max(1, a.custo)), if a.ensino == "mesa"
			then function()
				Construir.ligar(true)
			end
			else function()
				abrirPainel("team")
			end
	elseif a.trava then
		local q = a.trava
		local texto = t("jam." .. q.tipo)
		if q.verbo then
			local quem = if q.verbo == "melhorar" then t(if q.quem == "trigo" then "item.field_wheat" else "item.pen") elseif q.quem then t("team." .. q.quem) else ""
			texto ..= " · " .. t("fix." .. q.verbo, { quem = quem, n = q.n })
		end
		return "!", texto, nil, if q.verbo == "mesa"
			then abrirMesas
			elseif q.verbo == "melhorar" then function()
				abrirPainel("upgrades")
			end
			elseif q.verbo == "contratar" or q.verbo == "treinar" then function()
				abrirPainel("team")
			end
			else nil
	end
	return nil, ""
end

local function criarLinha()
	local dica = ctx.tela:WaitForChild("Hint")
	-- o botão é mais alto que a placa: 44 px para o dedo, sem cobrir a tela
	local toque = Ui.criar("TextButton", { Name = "Goal", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Visible = false }, ctx.tela)
	local placa = Ui.vidro({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ClipsDescendants = true }, toque)
	local barra = Ui.criar("Frame", { BackgroundColor3 = COR.verdeAgua, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, placa)
	Ui.canto(barra, 14)
	local selo = Ui.criar("TextLabel", { FontFace = Ui.NUMERO, TextScaled = true, TextColor3 = COR.vidro, BackgroundColor3 = COR.laranja, BorderSizePixel = 0, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(0, 40, 1, -10) }, placa)
	Ui.canto(selo, 10)
	Ui.criar("UITextSizeConstraint", { MaxTextSize = 18 }, selo)
	local texto = Ui.texto({ Position = UDim2.new(0, 54, 0.17, 0), TextXAlignment = Enum.TextXAlignment.Left }, placa)
	local abre = Ui.texto({ Text = "›", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 20, 0.9, 0), TextColor3 = COR.laranja }, placa)
	local aoTocar: (() -> ())? = nil
	toque.Activated:Connect(function()
		if aoTocar then
			aoTocar()
		end
	end)
	return function()
		local oSelo, dizer, parte, abrir = nil, "", nil, nil
		if ctx.livre() and not ctx.tela:GetAttribute("Urgente") and not ctx.tela:GetAttribute("Evento") then -- o pedido urgente e os eventos usam este lugar
			oSelo, dizer, parte, abrir = assunto()
		end
		toque.Visible = oSelo ~= nil
		aoTocar = abrir
		if not oSelo then
			return
		end
		local alto = math.max(30, math.floor(36 * Ui.escala()))
		toque.Size = UDim2.fromOffset(dica.Size.X.Offset, 44)
		toque.Position = UDim2.new(0.5, 0, 0, (if dica.Visible then dica.Size.Y.Offset + 12 else 8) + (alto - 44) // 2)
		placa.Size = UDim2.new(1, 0, 0, alto)
		selo.Text, texto.Text = oSelo, dizer
		texto.Size = UDim2.new(1, if abrir then -86 else -64, 0.66, 0)
		abre.Visible = abrir ~= nil
		toque.Active = abrir ~= nil
		barra.Size = UDim2.fromScale(parte or 0, 1)
	end
end

------------------------------------------------------------------ que botão a seta aponta

local gui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function aparece(o: Instance?): boolean
	local q = o
	while q and q ~= gui do
		if (q:IsA("GuiObject") and not q.Visible) or (q:IsA("ScreenGui") and not q.Enabled) then
			return false
		end
		q = q.Parent
	end
	return q == gui
end
local function achar(pai: Instance?, nome: string, classe: string): GuiObject?
	for _, d in if pai then pai:GetDescendants() else {} do
		if d.Name == nome and d:IsA(classe) and aparece(d) then
			return d :: GuiObject
		end
	end
	return nil
end

-- O botão, ou o ponto do lote (x, z) onde pôr a mesa.
local function apontar(a: any): (GuiObject?, { number }?)
	if Construir.ativo then
		local obra = gui:FindFirstChild("Build")
		if a.ensino ~= "mesa" or not podePagar(a) then
			return achar(obra, "Exit", "GuiButton") -- entrou sem precisar, ou já pôs a mesa
		elseif Construir.item ~= "table" then
			local catalogo = obra and obra:FindFirstChild("Catalog")
			return achar(catalogo, "table", "GuiButton") or achar(obra, "tables", "GuiButton")
		elseif Construir.temMira() and Construir.noToque() then
			return achar(obra, "place", "GuiButton")
		end
		return nil, a.lugar
	elseif not podePagar(a) then
		return nil
	elseif a.ensino == "contratar" and Painel.aberto then
		local janela = ctx.tela:FindFirstChild("Panel")
		if Painel.aberto ~= "team" then
			return achar(janela, "team", "TextButton")
		end
		local lista = janela and janela:FindFirstChild("team")
		for i, area in Progresso.AREAS do
			for _, cartao in if area.area == CONTRATAR_PRIMEIRO and lista then lista:GetChildren() else {} do
				if cartao:IsA("Frame") and cartao.LayoutOrder == i then
					return cartao:FindFirstChildWhichIsA("TextButton")
				end
			end
		end
		return nil
	elseif a.adiou then
		return nil -- não quis agora: a seta está na cozinha
	end
	return achar(ctx.tela:FindFirstChild("Menu"), if a.ensino == "mesa" then "build" else "team", "GuiButton")
end

-- A placa do lote livre mais perto, para quem ainda não tem um.
local function loteLivre(): Vector3?
	local raiz = ctx.jogador.Character and ctx.jogador.Character:FindFirstChild("HumanoidRootPart")
	local melhor, menor = nil, math.huge
	for n = 1, if raiz then Mapa.LOTES else 0 do
		local ponto = Mapa.lote(n) * Mapa.PLACA
		local longe = (ponto - raiz.Position).Magnitude
		if longe < menor and workspace.Map["Lot" .. n]:FindFirstChild("FreeSign") then
			melhor, menor = ponto, longe
		end
	end
	return melhor
end

------------------------------------------------------------------ as setas

local function criarSetas()
	local tela = Ui.criar("ScreenGui", { Name = "Teach", ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, gui)
	local function desenhar(pai: Instance, props: { [string]: any }): TextLabel
		local s = Ui.texto({ AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = COR.laranja }, pai)
		for nome, valor in props do
			(s :: any)[nome] = valor
		end
		Ui.criar("UIStroke", { Color = COR.vidro, Thickness = 3 }, s)
		return s
	end
	local noBotao = desenhar(tela, { Text = "▼", Size = UDim2.fromOffset(46, 46), Visible = false })
	local beirada = desenhar(tela, { Text = "▶", Size = UDim2.fromOffset(54, 54), Visible = false })
	local ponto = Instance.new("Attachment")
	ponto.Name = "TeachSpot"
	ponto.Parent = workspace.Terrain
	local noChao = Ui.criar("BillboardGui", { Name = "TeachArrow", Size = UDim2.fromOffset(52, 52), Adornee = ponto, AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false }, gui)
	desenhar(noChao, { Text = "▼", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5) })

	local botao: GuiObject? = nil
	RunService.RenderStepped:Connect(function()
		local pulo = math.abs(math.sin(os.clock() * 3.2))
		noBotao.Visible = botao ~= nil and aparece(botao)
		if botao and noBotao.Visible then
			local onde, tamanho = botao.AbsolutePosition - tela.AbsolutePosition, botao.AbsoluteSize
			local meio = onde.X + tamanho.X / 2
			local cabe = onde.Y > 62 -- sem espaço em cima, aponta de baixo para cima
			noBotao.Text = if cabe then "▼" else "▲"
			noBotao.Position = UDim2.fromOffset(meio, if cabe then onde.Y - 18 - pulo * 12 else onde.Y + tamanho.Y + 18 + pulo * 12)
		end
		noChao.StudsOffsetWorldSpace = Vector3.new(0, 1 + pulo * 1.1, 0)
		-- o lugar da seta está fora da vista: mostra para que lado virar
		local alvo = if noChao.Enabled then ponto.WorldPosition else Trabalho.alvo
		local fora = false
		if alvo and not botao and ctx.livre() then
			local camera = workspace.CurrentCamera
			local p = camera.CFrame:PointToObjectSpace(alvo)
			local vista = camera.ViewportSize
			local lado = math.atan(math.tan(math.rad(camera.FieldOfView / 2)) * vista.X / vista.Y)
			local angulo = math.atan2(p.X, -p.Z) -- 0 = bem na frente; positivo = à direita
			fora = math.abs(angulo) > lado
			if fora then
				local direita = angulo > 0
				beirada.Text = if direita then "▶" else "◀"
				beirada.Position = UDim2.new(if direita then 0.76 else 0.24, (if direita then 1 else -1) * pulo * 12, 0.5, 0)
			end
		end
		beirada.Visible = fora
	end)

	return function()
		local estado = ctx.estado()
		local lugar: Vector3? = nil
		botao = nil
		if estado.pronto and not estado.lote and not estado.visita then
			lugar = loteLivre()
			lugar = if lugar then lugar + Vector3.new(0, 6, 0) else nil
		elseif estado.lote and not estado.visita then
			local a = meu()
			if a and a.ensino then
				local onde
				botao, onde = apontar(a)
				lugar = if onde then Mapa.lote(estado.lote) * Vector3.new(onde[1], 3, onde[2]) else nil
			end
		end
		noChao.Enabled = lugar ~= nil
		if lugar then
			ponto.WorldPosition = lugar
		end
	end
end

------------------------------------------------------------------ a janela Amigos

local function criarJanela()
	local janela = ctx.Janela.criar("friends", "friends.title", { colunas = 1 })
	local todos = janela.cartao(1, "chefe", function()
		ctx.pedir("amigos_aberto", not ctx.estado().extra.amigos.aberto)
	end)
	todos.titulo.Text, todos.linha1.Text = t("friends.open"), t("friends.open_how")
	local chamar = janela.cartao(2, "equipe", function()
		pcall(function() -- a janela de convite da própria Roblox
			if SocialService:CanSendGameInviteAsync(ctx.jogador) then
				SocialService:PromptGameInvite(ctx.jogador)
			end
		end)
	end)
	chamar.titulo.Text, chamar.linha1.Text, chamar.botao.Text = t("friends.call"), t("friends.call_how"), t("friends.invite")
	chamar.botao.BackgroundColor3 = COR.verdeAgua

	local cartoes, lista = {}, {} :: { any }
	for i = 1, Mapa.LOTES - 1 do -- os outros jogadores do servidor
		cartoes[i] = janela.cartao(2 + i, "chefe", function()
			local q = lista[i]
			if q then
				ctx.pedir("amigos_pode", q.id, not q.pode)
			end
		end)
	end
	local botao = ctx.hud.botao("friends", "chefe", 10, function()
		ctx.Janela.abrir("friends")
	end)
	local function redesenhar()
		local estado = ctx.estado()
		if not estado or not estado.extra then
			return
		end
		local aberto = estado.extra.amigos.aberto
		todos.botao.Text = t(if aberto then "team.on" else "team.off")
		todos.botao.BackgroundColor3 = if aberto then COR.verdeAgua else COR.linha
		lista = estado.ajudantes or {}
		local ajudando = 0
		for _, q in lista do
			ajudando += if q.aqui then 1 else 0
		end
		botao.selo(ajudando)
		for i, c in cartoes do
			local q = lista[i]
			c.quadro.Visible = q ~= nil
			if q then
				c.titulo.Text = q.nome
				c.linha1.Text = t(if q.amigo then "friends.friend" else "friends.player")
				c.linha2.Text = if q.aqui then t("friends.here") elseif q.pode then t("friends.can") else ""
				c.botao.Text = t(if q.pode then "friends.stop" else "friends.invite")
				c.botao.BackgroundColor3 = if q.pode then COR.linha else COR.verdeAgua
			end
		end
	end
	janela.aoAbrir = function()
		redesenhar()
		task.spawn(ctx.pedir, "amigos_ver")
	end
	ctx.ouvir(redesenhar)
end

------------------------------------------------------------------

function TelaAmigos.iniciar(novo: any)
	ctx = novo
	t = ctx.t
	criarJanela()
	local linha, setas = criarLinha(), criarSetas()
	while true do
		task.wait(0.15)
		if ctx.estado() then
			linha()
			setas()
		end
	end
end

return TelaAmigos
