-- Tocar numa máquina, campo ou curral abre um cartão: o tempo de agora, o tempo com a melhoria, o preço e o botão.
-- Nas máquinas, quem melhora é o funcionário: o cartão contrata e sobe o nível dele.
-- Só mostra e pede; preço, fama e nível quem confere é o servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Painel = require(script.Parent:WaitForChild("Painel"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local COR = Ui.COR

local jogador = Players.LocalPlayer
local ALCANCE = 45 -- do personagem até o que foi tocado

local Detalhe = {}
Detalhe.pausado = false -- construindo ou com o painel aberto

local estado: any = nil
local t: (string, any?) -> string
local janela: Frame
local escala: UIScale
local partes: any = {}
local aberta: string? = nil -- a chave da melhoria, ou a área de um funcionário
local alvo: Model? = nil

local luz = Instance.new("Highlight")
luz.FillTransparency, luz.OutlineColor, luz.FillColor, luz.DepthMode = 0.85, COR.laranja, COR.laranja, Enum.HighlightDepthMode.Occluded
luz.Enabled = false

-- O que dá para melhorar debaixo do dedo ou do mouse: o modelo e a chave.
local function tocado(r: Ray): (Model?, string?)
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz or not estado or not estado.lote then
		return nil
	end
	local chaves, lista = {}, {}
	local obra = workspace.Restaurants:FindFirstChild("Lot" .. estado.lote)
	for _, m in if obra then obra.Pieces:GetChildren() else {} do
		if m:GetAttribute("Tipo") == "objeto" then
			local o = estado.planta.objetos[m:GetAttribute("Chave")]
			chaves[m] = o and (Progresso.doItem[o.id] or (if o.id == "checkout" then "salon" elseif Progresso.daMaquina[o.id] then Progresso.lugar(estado.planta.objetos, m:GetAttribute("Chave")) else nil)) or ""
			table.insert(lista, m)
		end
	end
	local frigorifico = workspace.Map["Lot" .. estado.lote]:FindFirstChild("MeatPlant", true)
	if frigorifico then
		chaves[frigorifico] = "carnes"
		table.insert(lista, frigorifico)
	end
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = lista
	local achado = workspace:Raycast(r.Origin, r.Direction * 200, filtro)
	if not achado or (achado.Position - raiz.Position).Magnitude > ALCANCE then
		return nil
	end
	local m: Instance? = achado.Instance
	while m and not chaves[m] do
		m = m.Parent
	end
	if m and chaves[m] ~= "" then
		return m :: Model, chaves[m]
	end
	return nil
end

-- O botão: preço, "libera na fama", ou nível máximo.
local function pintarBotao(oferta: { preco: number, fama: number }?, texto: string)
	local botao = partes.botao
	botao.Active = oferta ~= nil
	if not oferta then
		botao.Text, botao.BackgroundColor3 = t("up.top"), COR.linha
	elseif not Progresso.liberou(Progresso.fama(estado.passo), oferta.fama) then
		botao.Text, botao.BackgroundColor3 = t("up.wait", { n = string.format("%.1f", oferta.fama) }), COR.linha
	else
		botao.Text = t(texto, { p = Ui.dinheiro(oferta.preco) })
		botao.BackgroundColor3 = if estado.dinheiro >= oferta.preco then COR.verdeAgua else COR.perigo
	end
end

local function daEquipe(a: any)
	local nivel = estado.equipe[a.area]
	local oferta = if nivel then Progresso.treinar(estado.equipe, a.area) else Progresso.contratar(estado.equipe, a.area)
	Ui.trocarIcone(partes.icone, a.icone)
	local numero = if a.base then " 2" else ""
	partes.titulo.Text = t("item." .. a.item) .. numero
	partes.linha.Text = if nivel then t("job.level", { item = t("team." .. (a.base or a.area)) .. numero, n = nivel }) else t("team.nobody")
	partes.que.Text = t("each." .. a.item)
	local sozinha = Progresso.SEM_NINGUEM[a.item]
	partes.agora.Text = if nivel then Ui.tempo(Progresso.porUnidade(a.area, nivel)) elseif sozinha then Ui.tempo(sozinha) else t("up.you")
	partes.depois.Text = if oferta then Ui.tempo(Progresso.porUnidade(a.area, (nivel or 0) + 1)) else t("up.max")
	partes.depois.TextColor3 = if oferta then COR.verde else COR.laranja
	partes.rotuloDepois.Text = t(if not oferta then "up.top" elseif nivel then "up.after" else "up.hired")
	pintarBotao(oferta, if nivel then "up.do" else "up.hire")
end

local function redesenhar()
	janela.Visible = aberta ~= nil
	if not aberta then
		return
	end
	for _, a in Progresso.TODAS do
		if a.item and a.area == aberta then
			daEquipe(a)
			return
		end
	end
	local item, icone
	for _, m in Progresso.MELHORIAS do
		if m.chave == aberta then
			item, icone = m.item, m.icone
		end
	end
	local nivel, prox = Progresso.nivel(estado.niveis, aberta), Progresso.melhoria(estado.niveis, aberta)
	Ui.trocarIcone(partes.icone, icone)
	partes.titulo.Text = t("job.level", { item = t("item." .. item), n = nivel })
	partes.linha.Text = t("up." .. item) .. ": " .. (if prox then `{prox.de} → {prox.para}` else tostring(Progresso.valor(estado.niveis, aberta)))
	partes.que.Text = t("each." .. item)
	partes.agora.Text = Ui.tempo(Progresso.segundos(aberta, nivel))
	partes.depois.Text = if prox then Ui.tempo(Progresso.segundos(aberta, nivel + 1)) else t("up.max")
	partes.depois.TextColor3 = if prox then COR.verde else COR.laranja
	partes.rotuloDepois.Text = t(if prox then "up.after" else "up.top")
	pintarBotao(prox, "up.do")
end

function Detalhe.abrir(chave: string?, modelo: Model?)
	aberta, alvo = chave, modelo
	luz.Adornee, luz.Enabled = modelo, modelo ~= nil
	redesenhar()
end

function Detalhe.atualizar(novo: any)
	estado = novo
	if aberta then
		if not estado.lote then
			Detalhe.abrir(nil)
		else
			redesenhar()
		end
	end
end

function Detalhe.pausar(sim: boolean)
	Detalhe.pausado = sim
	if sim and aberta then
		Detalhe.abrir(nil)
	end
end

local function medidas()
	local tela = (janela.Parent :: ScreenGui).AbsoluteSize
	escala.Scale = math.min(math.max(Ui.escala(), 0.85), (tela.Y - 24) / 300)
end

local function tocar(r: Ray)
	if Detalhe.pausado or not estado then
		return
	end
	local modelo, chave = tocado(r)
	if chave == aberta and modelo == alvo then
		chave, modelo = nil, nil -- tocar de novo fecha
	end
	if chave or aberta then
		Detalhe.abrir(chave, modelo)
	end
end

function Detalhe.iniciar(tela: ScreenGui, traduzir: (string, any?) -> string)
	t = traduzir
	luz.Parent = tela
	janela = Ui.vidro({ Name = "Detail", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(430, 276), BackgroundTransparency = 0.04, ZIndex = 6, Visible = false, Active = true }, tela)
	escala = Ui.criar("UIScale", {}, janela)
	Ui.borda(janela, Color3.new(1, 1, 1), 1).Transparency = 0.8
	Ui.toldo(janela)
	partes.icone = Ui.icone("forno", { Position = UDim2.fromOffset(16, 24), Size = UDim2.fromOffset(62, 62) }, janela)
	local function linha(x: number, y: number, l: number, a: number, cor: Color3, pai: Instance): TextLabel
		return Ui.texto({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(l, a), TextColor3 = cor, TextXAlignment = Enum.TextXAlignment.Left }, pai)
	end
	partes.titulo = linha(90, 26, 272, 30, COR.texto, janela)
	partes.linha = linha(90, 60, 272, 20, COR.fraco, janela)
	local fechar = Ui.criar("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(395, 45), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = COR.cartao, BorderSizePixel = 0 }, janela)
	Ui.canto(fechar, 12)
	Ui.apertavel(fechar)
	Ui.icone("xis", { Position = UDim2.fromScale(0.25, 0.25), Size = UDim2.fromScale(0.5, 0.5) }, fechar)
	fechar.Activated:Connect(function()
		Detalhe.abrir(nil)
	end)
	partes.que = Ui.texto({ Position = UDim2.fromOffset(16, 96), Size = UDim2.fromOffset(398, 20), TextColor3 = COR.fraco }, janela)
	local function caixa(x: number): (TextLabel, TextLabel)
		local c = Ui.criar("Frame", { Position = UDim2.fromOffset(x, 122), Size = UDim2.fromOffset(180, 72), BackgroundColor3 = COR.cartao, BorderSizePixel = 0 }, janela)
		Ui.canto(c, 12)
		local rotulo = Ui.texto({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 18), TextColor3 = COR.fraco }, c)
		return rotulo, Ui.texto({ FontFace = Ui.NUMERO, Position = UDim2.fromOffset(6, 27), Size = UDim2.new(1, -12, 0, 36) }, c)
	end
	local rotuloAgora
	rotuloAgora, partes.agora = caixa(16)
	rotuloAgora.Text = t("up.now")
	partes.rotuloDepois, partes.depois = caixa(234)
	Ui.texto({ Text = "→", Position = UDim2.fromOffset(199, 140), Size = UDim2.fromOffset(32, 36), TextColor3 = COR.laranja }, janela)
	partes.botao = Ui.botao({ Name = "Upgrade", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(215, 234), Size = UDim2.fromOffset(398, 56) }, "", COR.verdeAgua, janela)
	partes.botao.Activated:Connect(function()
		local daMelhoria = false
		for _, m in Progresso.MELHORIAS do
			daMelhoria = daMelhoria or m.chave == aberta
		end
		if aberta then
			Painel.comprar(if daMelhoria then "melhorar" else "contratar", aberta)
		end
	end)
	tela:GetPropertyChangedSignal("AbsoluteSize"):Connect(medidas)
	medidas()

	UserInputService.InputBegan:Connect(function(entrada, naTela)
		if not naTela and entrada.UserInputType == Enum.UserInputType.MouseButton1 then
			local m = UserInputService:GetMouseLocation()
			tocar(workspace.CurrentCamera:ViewportPointToRay(m.X, m.Y))
		end
	end)
	UserInputService.TouchTap:Connect(function(toques, naTela)
		if not naTela then
			tocar(workspace.CurrentCamera:ScreenPointToRay(toques[1].X, toques[1].Y))
		end
	end)
	-- o mouse em cima acende o que dá para melhorar; andar para longe fecha o cartão
	task.spawn(function()
		while true do
			task.wait(0.1)
			local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if aberta then
				if alvo and raiz and (alvo:GetPivot().Position - raiz.Position).Magnitude > ALCANCE + 20 then
					Detalhe.abrir(nil)
				end
			elseif not Detalhe.pausado and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
				local m = UserInputService:GetMouseLocation()
				local modelo = tocado(workspace.CurrentCamera:ViewportPointToRay(m.X, m.Y))
				luz.Adornee, luz.Enabled = modelo, modelo ~= nil
			else
				luz.Enabled = false
			end
		end
	end)
end

return Detalhe
