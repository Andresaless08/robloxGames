-- Liga tudo na tela do jogador: a tela de jogar (Hud), a de construir (TelaObra), o painel, os avisos, os sons
-- de colocar, e o telhado que some.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Extras = require(Compartilhado:WaitForChild("Extras"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Textos = require(Compartilhado:WaitForChild("Textos"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Construir = require(script.Parent:WaitForChild("Construir"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local TelaObra = require(script.Parent:WaitForChild("TelaObra"))
local Painel = require(script.Parent:WaitForChild("Painel"))
local Detalhe = require(script.Parent:WaitForChild("Detalhe"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Janela = require(script.Parent:WaitForChild("Janela"))
local Sons = require(script.Parent:WaitForChild("Sons"))
local Trabalho = require(script.Parent:WaitForChild("Trabalho"))
local Ceu = require(script.Parent:WaitForChild("Ceu"))

local jogador = Players.LocalPlayer
local idioma = Textos.idiomaDe(LocalizationService.RobloxLocaleId)
local function t(codigo: string, valores: any?): string
	return Textos.t(codigo, idioma, valores)
end
local COR = Ui.COR

local tela = Ui.criar("ScreenGui", { Name = "Game", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, jogador:WaitForChild("PlayerGui"))
local estado: any = nil

local remotos = ReplicatedStorage:WaitForChild("Remotos")
local pedir = remotos:WaitForChild("Pedir") :: RemoteFunction
-- a lista de jogadores do Roblox abriria em cima do menu
task.spawn(function()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
end)

local hud = Hud.criar(tela, t, {
	construir = function()
		Construir.ligar(true)
	end,
	melhorias = function()
		Painel.abrir("upgrades")
	end,
	equipe = function()
		Painel.abrir("team")
	end,
	largar = Trabalho.largar,
	agir = function()
		Trabalho.agir() -- sem o que o toque manda junto: ali vai o lugar
	end,
})
local obra = TelaObra.criar(tela.Parent :: Instance, t)

------------------------------------------------------------------ dica e avisos

local dica = Ui.vidro({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Visible = false }, tela)
local cantoDica = dica:FindFirstChildOfClass("UICorner") :: UICorner
cantoDica.CornerRadius = UDim.new(0, 24)
local selo = Ui.criar("TextLabel", { Text = "!", FontFace = Ui.NUMERO, TextSize = 20, TextColor3 = COR.vidro, BackgroundColor3 = COR.laranja, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(28, 28) }, dica)
Ui.canto(selo, 14)
local textoDica = Ui.texto({ Position = UDim2.new(0, 46, 0.2, 0), Size = UDim2.new(1, -62, 0.6, 0) }, dica)

local recado = Ui.vidro({ Name = "Toast", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Visible = false, ZIndex = 9 }, tela)
local bordaRecado = Ui.borda(recado, COR.perigo, 2)
local textoRecado = Ui.texto({ Position = UDim2.fromScale(0.05, 0.18), Size = UDim2.fromScale(0.9, 0.64) }, recado)
local vez = 0
local function mostrarRecado(codigo: string, valores: any?, cor: Color3)
	if Construir.ativo then
		obra.falar(t(codigo, valores), cor == COR.perigo)
		return
	end
	vez += 1
	local minha = vez
	textoRecado.Text = t(codigo, valores)
	bordaRecado.Color = cor
	-- na tela baixa do celular, desce para não tapar o cartão do pedido urgente
	recado.Position = UDim2.new(0.5, 0, 0.3, if tela:GetAttribute("Urgente") and workspace.CurrentCamera.ViewportSize.Y < 500 then 24 else 0)
	recado.Visible = true
	task.delay(2.2, function()
		if vez == minha then
			recado.Visible = false
		end
	end)
end

local function avisar(codigo: string, valores: any?)
	mostrarRecado(codigo, valores, COR.perigo)
end

-- Subiu a fama ou uma skill: diz o que mudou.
local function novidades(antes: any, novo: any)
	if novo.passo > antes.passo then
		local fama = Progresso.fama(novo.passo)
		local n, codigo, valores = string.format("%.1f", fama), "news.fame", {} :: any
		if Catalogo.limite("table", fama) ~= Catalogo.limite("table", Progresso.fama(antes.passo)) then
			codigo, valores.m = "news.tables", Catalogo.limite("table", fama)
		end
		for _, item in Catalogo.ITENS do
			if item.fama and Progresso.liberou(fama, item.fama) and not Progresso.liberou(Progresso.fama(antes.passo), item.fama) then
				codigo, valores.item, valores.tab = "news.item", t("item." .. item.id), t("tab." .. item.aba)
			end
		end
		valores.n = n
		mostrarRecado(codigo, valores, COR.verdeAgua)
		Sons.tocar(tela, "comprarVaca")
		if Progresso.liberou(fama, Numeros.segundaFama) and not Progresso.liberou(Progresso.fama(antes.passo), Numeros.segundaFama) then
			task.delay(2.6, mostrarRecado, "news.second", nil, COR.verdeAgua) -- depois do aviso da fama
		end
	end
	for _, s in { { "forca", "news.strength" }, { "agilidade", "news.agility" } } do
		local nivel = Progresso.skill(novo[s[1]])
		if nivel > Progresso.skill(antes[s[1]]) then
			mostrarRecado(s[2], { n = nivel }, COR.verdeAgua)
			Sons.tocar(tela, "comprarVaca")
		end
	end
end

------------------------------------------------------------------ redesenhar

local function medidas()
	local e = Ui.escala()
	dica.Size = UDim2.fromOffset(math.floor(440 * e), math.max(38, math.floor(46 * e)))
	recado.Size = UDim2.fromOffset(math.floor(460 * e), math.floor(56 * e))
	Painel.medidas()
	Janela.medidas()
end
Painel.iniciar(tela, pedir, t)
Detalhe.iniciar(tela, t)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(medidas)
tela:GetPropertyChangedSignal("AbsoluteSize"):Connect(medidas) -- muda um instante depois da câmera
medidas()

-- uma janela por vez
local function ocupada(): boolean
	return Painel.aberto ~= nil or Janela.aberta ~= nil
end

local function redesenhar()
	if not estado then
		return
	end
	local ligado = Construir.ativo and estado.lote ~= nil
	Trabalho.pausado = ligado
	Detalhe.pausar(ligado or ocupada())
	hud.mostrar(estado, not ligado and not ocupada(), ligado)

	local visita = estado.visita -- no lote de um amigo, as dicas são de lá
	local presos = if estado.lote and not visita then #estado.presos else 0
	local codigo = if not estado.pronto
		then "save.loading"
		elseif not estado.lote and not visita then "hud.claim_hint"
		elseif presos > 0 then "build.blocked"
		elseif estado.dica and not visita then estado.dica[1]
		elseif not ligado then Trabalho.dica
		else nil
	local texto: string? = nil
	if codigo then
		local falta = estado.dica and estado.dica[2]
		texto = t(codigo, { n = presos, item = if falta then t("item." .. falta) else "" })
	end
	obra.mostrar(estado, texto)
	dica.Visible = texto ~= nil and not ligado and not ocupada()
	if texto then
		textoDica.Text = texto
		selo.BackgroundColor3 = if codigo == "build.blocked" then COR.perigo else COR.laranja
	end
end
Construir.aoMudar = redesenhar
Construir.aoErrar = avisar
Trabalho.aoMudar = redesenhar
Trabalho.aoErrar = avisar
Trabalho.aoMirar = hud.agir
Painel.aoMudar = function()
	if Painel.aberto then
		Janela.fechar()
	end
	redesenhar()
end
Janela.aoMudar = function()
	if Janela.aberta and Painel.aberto then
		Painel.abrir(nil)
	end
	redesenhar()
end
Painel.aoErrar = avisar

-- o som de colocar alguma coisa: pá para campo, martelo para curral, madeira para o resto
local function somDeColocar(antes: any, novo: any)
	if not antes or not antes.planta or not novo.planta or antes.lote ~= novo.lote then
		return
	end
	for uid, o in novo.planta.objetos do
		local velho = antes.planta.objetos[uid]
		if not velho or velho.x ~= o.x or velho.z ~= o.z or velho.giro ~= o.giro or velho.cor ~= o.cor or velho.detalhe ~= o.detalhe then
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

-- B abre e fecha a construção, como no Vila Feliz
UserInputService.InputBegan:Connect(function(entrada, naTela)
	if entrada.KeyCode == Enum.KeyCode.B and not naTela and estado and estado.lote and not ocupada() then
		Construir.ligar(not Construir.ativo)
	end
end)

Construir.iniciar(pedir)
Trabalho.iniciar(pedir, t)

------------------------------------------------------------------ novidades
-- Cada Cliente/Tela<Nome> tem iniciar(ctx). `ctx`:
--   tela (ScreenGui), jogador, t(codigo, valores), idioma, hud (hud.botao), Janela, Ui, som(nome)
--   estado() -> o que o servidor mandou (nil no começo): dinheiro, passo, lote, planta, extra[nome]...
--   ouvir(funcao)   chama a cada mudança, com (estado, antes)
--   cozinha(lote?) -> a tabela `e` do lote (o dele, sem nada); e[nome] é o que o servidor publicou
--   pedir(acao, a, b, c) -> true/false; o erro já aparece na tela
--   recado(codigo, valores, bom)
--   livre() -> nem construindo nem com janela aberta
local ouvintes: { (any, any) -> () } = {}
local cozinhas = Canal.cozinhas()
local function contar(antes: any)
	for _, ouvir in ouvintes do
		task.spawn(ouvir, estado, antes)
	end
end
local ctx = {
	tela = tela, jogador = jogador, t = t, idioma = idioma, hud = hud, Janela = Janela, Ui = Ui,
	som = function(nome: string)
		Sons.tocar(tela, nome)
	end,
	estado = function()
		return estado
	end,
	ouvir = function(funcao: (any, any) -> ())
		table.insert(ouvintes, funcao)
		if estado then
			task.spawn(funcao, estado, nil)
		end
	end,
	cozinha = function(lote: number?)
		local n = lote or (estado and estado.lote)
		return if n then cozinhas[n] else nil
	end,
	pedir = function(acao: string, ...: any): boolean
		local ok, foi, codigo, valores = pcall(pedir.InvokeServer, pedir, acao, ...)
		if ok and not foi and codigo then
			avisar(codigo, valores)
		end
		return ok and foi == true
	end,
	recado = function(codigo: string, valores: any?, bom: boolean?)
		mostrarRecado(codigo, valores, if bom then COR.verdeAgua else COR.perigo)
	end,
	livre = function(): boolean
		return not Construir.ativo and not ocupada()
	end,
}
Janela.iniciar(ctx)
for _, nome in Extras.NOMES do
	local modulo = require(script.Parent:WaitForChild("Tela" .. nome)) :: any
	task.spawn(modulo.iniciar, ctx)
end

;(remotos:WaitForChild("Estado") :: RemoteEvent).OnClientEvent:Connect(function(novo)
	if novo.recado then
		mostrarRecado(novo.recado[1], novo.recado[2] or nil, if novo.recado[3] then COR.verdeAgua else COR.perigo)
		return
	end
	if not novo.tudo and estado then
		-- só uma parte mudou (um cliente pagou)
		local antes = table.clone(estado)
		for nome, valorNovo in novo do
			estado[nome] = valorNovo
		end
		estado.fama = Progresso.fama(estado.passo)
		if estado.pronto then
			novidades(antes, estado)
		end
		redesenhar()
		Painel.atualizar(estado)
		Detalhe.atualizar(estado)
		contar(antes)
		return
	end
	somDeColocar(estado, novo)
	for _, nome in { "visita", "ajudas", "ajudantes" } do -- só vêm quando mudam (ModuloAmigos)
		novo[nome] = estado and estado[nome]
	end
	novo.fama = Progresso.fama(novo.passo)
	local antes = estado
	estado = novo
	Painel.atualizar(novo)
	Detalhe.atualizar(novo)
	Construir.atualizar(novo)
	Trabalho.atualizar(novo)
	redesenhar()
	marcarPresos()
	contar(antes)
end)
task.spawn(function()
	pedir:InvokeServer("estado")
end)

------------------------------------------------------------------ telhado some para quem está dentro ou construindo

local escondidos: { [Instance]: boolean } = {}
while true do
	task.wait(0.2)
	hud.passar(Ceu.hora(), estado and (estado.visita or estado).lote)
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
