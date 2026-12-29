-- Burger Factory: a janela com as cinco partes e as baterias, os avisos e o conserto dos três parafusos.
-- Só mostra e pede. `iniciar` recebe o que Jogo.client descreve em "novidades". Quem desenha os robôs é Robos.
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasRobos"))
local Robos = require(script.Parent:WaitForChild("Robos"))

local TelaRobos = {}
local ESPERA = Regras.CONSERTO + 0.3 -- segundos, no mínimo, com o joguinho aberto: o servidor confere

------------------------------------------------------------------ conserto: apertar os três parafusos

local function criarConserto(ctx: any)
	local t, Ui, Janela = ctx.t, ctx.Ui, ctx.Janela
	local COR = Ui.COR
	local janela = Janela.criar("robotfix", "robots.fixing", { largura = 560, altura = 330 })
	janela.lista.Visible = false
	local mesa = Ui.criar("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.04, 0.27), Size = UDim2.fromScale(0.92, 0.55) }, janela.quadro)
	Ui.texto({ Text = t("robots.tap"), Position = UDim2.fromScale(0.1, 0.84), Size = UDim2.fromScale(0.8, 0.1), TextColor3 = COR.fraco }, janela.quadro)

	local parafusos = {}
	local comecou, lote, robo, acabou = 0, 0, 0, true
	local function acabar()
		acabou = true
		task.wait(math.max(0, ESPERA - (os.clock() - comecou)))
		if Janela.aberta == "robotfix" then
			ctx.pedir("robos_conserto") -- se saiu de perto, o aviso aparece e é só apertar o botão de novo
			if Janela.aberta == "robotfix" then
				Janela.fechar()
			end
		end
	end
	local function apertar(p: any)
		if acabou or p.voltas >= Regras.VOLTAS then
			return
		end
		p.voltas += 1
		p.cabeca.Rotation = p.voltas * 67
		p.barra.Size = UDim2.fromScale(p.voltas / Regras.VOLTAS, 1)
		local falta = false
		if p.voltas == Regras.VOLTAS then
			p.botao.BackgroundColor3 = COR.verdeAgua
			ctx.som("cerca")
		end
		for _, q in parafusos do
			falta = falta or q.voltas < Regras.VOLTAS
		end
		if not falta then
			acabar()
		end
	end
	for i = 1, Regras.PARAFUSOS do
		local botao = Ui.criar("TextButton", { Name = "Screw" .. i, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale((i - 0.5) / Regras.PARAFUSOS, 0), Size = UDim2.fromScale(0.8, 0.8), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = COR.linha, BorderSizePixel = 0 }, mesa)
		Ui.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, botao)
		Ui.borda(botao, COR.laranja, 4)
		Ui.apertavel(botao)
		local cabeca = Ui.criar("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, botao)
		for _, tamanho in { UDim2.fromScale(0.6, 0.15), UDim2.fromScale(0.15, 0.6) } do -- a fenda em cruz
			local risco = Ui.criar("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = tamanho, BackgroundColor3 = COR.vidro, BorderSizePixel = 0 }, cabeca)
			Ui.canto(risco, 4)
		end
		local trilho = Ui.criar("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale((i - 0.5) / Regras.PARAFUSOS, 1), Size = UDim2.fromScale(0.24, 0.1), BackgroundColor3 = COR.cartao, BorderSizePixel = 0 }, mesa)
		Ui.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, trilho)
		local barra = Ui.criar("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COR.verde, BorderSizePixel = 0 }, trilho)
		Ui.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, barra)
		local p = { botao = botao, cabeca = cabeca, barra = barra, voltas = 0 }
		parafusos[i] = p
		botao.Activated:Connect(function()
			apertar(p)
		end)
	end

	-- teclado e controle apertam o primeiro que falta; enquanto a janela está aberta, a tecla não faz mais nada
	local function tecla(_: string, situacao: Enum.UserInputState): Enum.ContextActionResult
		if situacao == Enum.UserInputState.Begin then
			for _, p in parafusos do
				if p.voltas < Regras.VOLTAS then
					apertar(p)
					break
				end
			end
		end
		return Enum.ContextActionResult.Sink
	end

	local function abrir(k: number)
		comecou, acabou, robo = os.clock(), false, k
		local estado = ctx.estado()
		lote = (estado.visita or estado).lote
		for _, p in parafusos do
			p.voltas, p.cabeca.Rotation = 0, 0
			p.barra.Size, p.botao.BackgroundColor3 = UDim2.fromScale(0, 1), COR.linha
		end
		if Janela.aberta ~= "robotfix" then
			Janela.abrir("robotfix")
		end
		ContextActionService:BindActionAtPriority("RobotFix", tecla, false, 3000, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonX)
		task.spawn(function() -- fechou, ou alguém consertou antes
			while Janela.aberta == "robotfix" do
				local e = ctx.cozinha(lote)
				local r = e and e.robos and e.robos.r[robo]
				if not acabou and (not r or r.estado ~= "parado") then
					Janela.fechar()
				end
				task.wait(0.1)
			end
			acabou = true
			ContextActionService:UnbindAction("RobotFix")
		end)
	end

	local ultimo: any = nil
	ctx.ouvir(function(estado: any)
		local novo = estado.conserto
		if novo and novo ~= ultimo then
			ultimo = novo
			if acabou or Janela.aberta ~= "robotfix" then
				abrir(novo.k)
			end
		end
	end)
end

------------------------------------------------------------------ a janela

function TelaRobos.iniciar(ctx: any)
	local t, Ui, Janela = ctx.t, ctx.Ui, ctx.Janela
	local COR = Ui.COR
	Robos.iniciar(t)
	criarConserto(ctx)

	local janela = Janela.criar("robots", "robots.title", { alturaCartao = 104 })
	local botao = ctx.hud.botao("robots", "estrela", 60, function()
		Janela.abrir("robots")
	end)
	botao.mostrar(false)
	local desenhar

	local function meu(): any
		local e = ctx.cozinha()
		return e and e.robos
	end
	local function nome(parte: number): string
		return t("robots.part" .. parte)
	end

	local cartoes = {}
	for i in Regras.PARTES do
		local c = janela.cartao(i, "estrela", function()
			if ctx.pedir("robos_comprar", i) then
				ctx.som("comprarVaca")
				if i == #Regras.PARTES then
					ctx.recado("robots.prize", nil, true)
				else
					ctx.recado("robots.bought", { name = nome(i) }, true)
				end
				desenhar()
				if i == 2 then -- o primeiro robô traz o carregador
					task.wait(2.5)
					ctx.recado("robots.charger", nil, true)
				end
			end
		end)
		c.figura.Image = ""
		c.titulo.Text, c.linha1.Text = nome(i), t("robots.does" .. i)
		task.spawn(function()
			local molde = if i == 1 then "delivery_truck" else "robot_" .. Regras.ROBOS[i - 1].nome
			c.vitrine = Ui.vitrine(ReplicatedStorage:WaitForChild("Moldes"):WaitForChild(molde), c.figura)
		end)
		cartoes[i] = c
	end
	local baterias = janela.cartao(#Regras.PARTES + 1, "melhoria", function()
		if ctx.pedir("robos_bateria") then
			ctx.som("comprarVaca")
			ctx.recado("robots.better", nil, true)
			desenhar()
		end
	end)
	baterias.titulo.Text = t("robots.battery")

	local function cartao(i: number, salvo: any, robos: any)
		local c = cartoes[i]
		local tem = i <= salvo.partes
		c.botao.Visible = not tem
		if c.vitrine then -- o que ainda não tem aparece apagado
			c.vitrine.ImageTransparency = if tem then 0 else 0.5
		end
		if tem then
			local r = robos and robos.r[i - 1]
			c.linha2.Text = if not r then t("robots.owned") elseif r.estado == "parado" then t("robots." .. r.tipo) else t("robots." .. r.estado)
			c.linha2.TextColor3 = if not r or r.estado == "ok" then COR.verde elseif r.estado == "fraco" then COR.laranja else COR.perigo
			return
		end
		Janela.oferta(c.botao, Regras.PARTES[i])
		c.linha2.Text = ""
		if i > salvo.partes + 1 then
			c.linha2.Text, c.linha2.TextColor3 = t("robots.before"), COR.fraco
			c.botao.BackgroundColor3 = COR.linha
		end
	end

	-- avisos: só do próprio restaurante, e só quando muda
	local antes: { [number]: string } = {}
	local function avisar(robos: any)
		for k = 1, #Regras.ROBOS do
			local r = robos and robos.r[k]
			local novo = r and r.estado
			if novo and antes[k] and novo ~= antes[k] then
				local quem = { name = nome(k + 1) }
				if novo == "fraco" then
					ctx.recado("robots.low", quem)
				elseif novo == "parado" then
					ctx.recado(if r.tipo == "defeito" then "robots.stop_broken" else "robots.stop_battery", quem)
					ctx.som("cerca")
				else
					ctx.recado("robots.back", quem, true)
				end
			end
			antes[k] = novo
		end
	end

	function desenhar()
		local estado, robos = ctx.estado(), meu()
		local salvo = estado and estado.extra and estado.extra.robos
		local abre = salvo ~= nil and estado.lote ~= nil and (salvo.partes > 0 or Progresso.liberou(estado.fama, Regras.APARECE))
		botao.mostrar(abre)
		avisar(robos)
		if not abre then
			if Janela.aberta == "robots" then
				Janela.fechar()
			end
			return
		end
		local parte, melhor = Regras.proximaParte(salvo.partes), if salvo.partes >= 2 then Regras.proximaBateria(salvo.bateria) else nil
		local compras = 0
		for _, o in { parte or false, melhor or false } :: { any } do
			compras += if o and Progresso.liberou(estado.fama, o.fama) and estado.dinheiro >= o.preco then 1 else 0
		end
		botao.selo(compras)
		if Janela.aberta ~= "robots" then
			return
		end
		for i in Regras.PARTES do
			cartao(i, salvo, robos)
		end
		local a, b = Regras.dura(salvo.bateria)
		if melhor then
			local c, d = Regras.dura(salvo.bateria + 1)
			baterias.linha1.Text = t("robots.upgrade", { a = a / 60, b = b / 60, c = c / 60, d = d / 60 })
			Janela.oferta(baterias.botao, melhor)
		else
			baterias.linha1.Text = t("robots.lasts", { a = a / 60, b = b / 60 })
		end
		baterias.botao.Visible = melhor ~= nil
		-- sem carregador no lote os robôs ainda voltam, mas só com corda
		baterias.linha2.Text = if salvo.partes < 2 then t("robots.need_robot") elseif robos and not robos.carregador then t("robots.no_charger") else ""
	end
	janela.aoAbrir = function()
		task.defer(desenhar)
	end
	ctx.ouvir(desenhar)
	while true do
		task.wait(0.5)
		desenhar()
	end
end

return TelaRobos
