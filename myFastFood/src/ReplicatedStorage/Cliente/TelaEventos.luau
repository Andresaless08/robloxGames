-- Cardápio que cresce, Hora do Movimento, crítico, desafio da semana e pedido especial.
-- Só mostra e pede. `iniciar` recebe o que Jogo.client descreve em "novidades".
-- São quatro coisas: o aviso curto embaixo da dica, a pergunta da festa (sim ou não), o anúncio de item novo no
-- cardápio, e a janela "Eventos". O que cada cliente leva na bandeja quem desenha é Gente, com Cardapio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasEventos"))
local Cardapio = require(script.Parent:WaitForChild("Cardapio"))

local TelaEventos = {}

local DA_META = { servir = "hamburguer", felizes = "estrela", ganhar = "moeda", movimentos = "megafone", festas = "ficha" }

local function relogio(segundos: number): string
	local s = math.max(0, math.ceil(segundos))
	return string.format("%d:%02d", s // 60, s % 60)
end
-- 12500 vira 12,500
local function milhar(n: number): string
	local s = string.gsub(string.reverse(tostring(math.floor(n))), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(s), "^,", ""))
end

function TelaEventos.iniciar(ctx: any)
	local Ui, Janela, t = ctx.Ui, ctx.Janela, ctx.t
	local COR = Ui.COR

	-- o que o servidor publicou do lote dele, ou nil
	local function eventos(): any
		local e = ctx.cozinha()
		return e and e.eventos
	end
	local function agora(): number
		return workspace:GetServerTimeNow()
	end

	------------------------------------------------------------------ o aviso curto

	local aviso = Ui.vidro({ Name = "EventPill", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, ctx.tela)
	local bordaAviso = Ui.borda(aviso, COR.laranja, 2)
	local figuraAviso = Ui.icone("megafone", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromScale(0.86, 0.86), SizeConstraint = Enum.SizeConstraint.RelativeYY }, aviso)
	local textoAviso = Ui.texto({ Position = UDim2.new(0, 42, 0.16, 0), Size = UDim2.new(1, -54, 0.68, 0) }, aviso)

	local function qualAviso(ev: any): (string?, string?, Color3?)
		local a = agora()
		if ev.mov and a < ev.mov.de then
			return t("rush.soon", { n = math.ceil(ev.mov.de - a) }), "megafone", COR.laranja
		elseif ev.mov then
			return t("rush.now", { t = relogio(ev.mov.ate - a), n = ev.mov.felizes }), "megafone", COR.perigo
		elseif ev.critico then
			return t(if ev.critico.aqui then "critic.here" else "critic.soon"), "lista", COR.laranja
		elseif ev.festa and ev.festa.aqui then
			return t("party.pill", { n = ev.festa.falta, t = relogio(ev.festa.ate - a) }), "ficha", COR.verdeAgua
		end
		return nil
	end

	------------------------------------------------------------------ a pergunta da festa

	local pergunta = Ui.vidro({ Name = "PartyOffer", AnchorPoint = Vector2.new(0.5, 1), Visible = false, Active = true, ZIndex = 4 }, ctx.tela)
	Ui.borda(pergunta, COR.laranja, 2)
	Ui.icone("ficha", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromScale(0.62, 0.62), SizeConstraint = Enum.SizeConstraint.RelativeYY }, pergunta)
	local titulo = Ui.texto({ Text = t("party.name"), TextColor3 = COR.laranja, TextXAlignment = Enum.TextXAlignment.Left }, pergunta)
	local texto = Ui.texto({ TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }, pergunta)
	local respondida: number? = nil -- a hora em que acabava a oferta já respondida: não aparece de novo
	local function responder(sim: boolean)
		local ev = eventos()
		if ev and ev.festa and not ev.festa.aceita then
			respondida = ev.festa.ate
			pergunta.Visible = false
			ctx.pedir("festa", sim)
		end
	end
	local nao = Ui.botao({ AnchorPoint = Vector2.new(1, 0.5) }, t("party.no"), COR.linha, pergunta)
	local sim = Ui.botao({ AnchorPoint = Vector2.new(1, 0.5) }, t("party.yes"), COR.verdeAgua, pergunta)
	nao.Activated:Connect(function()
		responder(false)
	end)
	sim.Activated:Connect(function()
		responder(true)
	end)

	------------------------------------------------------------------ item novo no cardápio

	local anuncio = Ui.criar("TextButton", { Name = "NewDish", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = COR.vidro, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false, ZIndex = 7 }, ctx.tela)
	Ui.canto(anuncio, 14)
	Ui.borda(anuncio, COR.laranja, 2)
	Ui.toldo(anuncio)
	local crescer = Ui.criar("UIScale", {}, anuncio)
	local palco = Ui.criar("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.02, 0.12), Size = UDim2.fromScale(0.34, 0.84) }, anuncio)
	local function linha(y: number, alto: number, cor: Color3): TextLabel
		return Ui.texto({ Position = UDim2.fromScale(0.38, y), Size = UDim2.fromScale(0.58, alto), TextColor3 = cor, TextXAlignment = Enum.TextXAlignment.Left }, anuncio)
	end
	linha(0.19, 0.2, COR.laranja).Text = t("menu.new")
	local nome, preco = linha(0.41, 0.27, COR.texto), linha(0.71, 0.17, COR.verde)
	local fila: { any } = {}
	local mostrando = false
	anuncio.Activated:Connect(function()
		mostrando = false
	end)
	local function valor(fama: number): number
		return Numeros.valorPedido[Progresso.fase(fama)]
	end
	-- no 5.0 o preço já é o maior
	local function sobePreco(q: any): boolean
		return q.fama > 0 and valor(q.fama) > valor(q.fama - 1)
	end
	local function anunciar(q: any)
		palco:ClearAllChildren()
		local modelo = Cardapio.vitrine(q.item, palco):FindFirstChildOfClass("Model") :: Model
		nome.Text = t("menu." .. q.item)
		preco.Text = if sobePreco(q) then t("menu.pays", { n = valor(q.fama) }) else t("menu.pays_same")
		mostrando, crescer.Scale, anuncio.Visible = true, 0.6, true
		TweenService:Create(crescer, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		ctx.som("comprarVaca")
		local fim = os.clock() + 6
		while mostrando and os.clock() < fim and ctx.livre() do
			modelo:PivotTo(modelo:GetPivot() * CFrame.Angles(0, RunService.RenderStepped:Wait() * 1.4, 0))
		end
		mostrando, anuncio.Visible = false, false
		palco:ClearAllChildren()
	end
	ctx.ouvir(function(estado: any, antes: any)
		if not estado.lote or not estado.pronto or not antes or not antes.pronto or estado.passo <= antes.passo then
			return
		end
		for _, q in Regras.CARDAPIO do
			if Progresso.liberou(Progresso.fama(estado.passo), q.fama) and not Progresso.liberou(Progresso.fama(antes.passo), q.fama) then
				table.insert(fila, q)
			end
		end
	end)

	------------------------------------------------------------------ a janela

	local j = Janela.criar("eventos", "events.title")
	local cMov, cSemana = j.cartao(1, "megafone"), j.cartao(2, "coroa")
	local cMetas = {}
	for k = 1, 3 do
		local c = j.cartao(2 + k, "estrela")
		c.linha2.Visible = false
		local trilho = Ui.criar("Frame", { Position = UDim2.fromScale(0.215, 0.72), Size = UDim2.fromScale(0.75, 0.13), BackgroundColor3 = COR.linha, BorderSizePixel = 0 }, c.quadro)
		Ui.canto(trilho, 8)
		c.barra = Ui.criar("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, trilho)
		Ui.canto(c.barra, 8)
		cMetas[k] = c
	end
	local cCritico = j.cartao(6, "lista")
	cMov.titulo.Text, cSemana.titulo.Text, cCritico.titulo.Text = t("rush.name"), t("week.name"), t("critic.name")
	cCritico.linha2.Text = t("critic.how")
	local cMenu = {}
	for k, q in Regras.CARDAPIO do
		local c = j.cartao(6 + k, "hamburguer")
		c.figura.Visible = false
		Cardapio.vitrine(q.item, Ui.criar("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.015, 0.06), Size = UDim2.fromScale(0.19, 0.88) }, c.quadro))
		c.titulo.Text = t("menu." .. q.item)
		cMenu[k] = c
	end

	local function redesenhar()
		local estado = ctx.estado()
		local d = estado and estado.extra and estado.extra.eventos
		if not d then
			return
		end
		local ev, a, fama = eventos(), agora(), estado.fama
		local function comeca(n: number): string
			return t("events.fame", { n = string.format("%.1f", n) })
		end
		local pode = Progresso.liberou(fama, Numeros.eventosFama)
		if not pode then
			cMov.linha1.Text = comeca(Numeros.eventosFama)
		elseif ev and ev.mov then
			cMov.linha1.Text = if a < ev.mov.de then t("rush.soon", { n = math.ceil(ev.mov.de - a) }) else t("rush.now", { t = relogio(ev.mov.ate - a), n = ev.mov.felizes })
		else
			cMov.linha1.Text = if ev and ev.proximo then t("rush.next", { t = relogio(ev.proximo - a) }) else ""
		end
		cMov.linha2.Text = t("rush.best", { n = d.recorde })

		local temDesafio = pode and d.semana >= 0
		local _, fim = Regras.semana(a)
		local falta = math.max(0, fim - a)
		local quando = if falta >= 86400 then t("time.days", { d = falta // 86400, h = falta % 86400 // 3600 }) else string.format("%d:%02d h", falta // 3600, falta % 3600 // 60)
		cSemana.linha1.Text = if not pode then comeca(Numeros.eventosFama) elseif d.pago then t("week.done", { t = quando }) else t("week.left", { t = quando })
		cSemana.linha2.Text = if temDesafio and not d.pago then t("week.prize", { m = milhar(Regras.premio(d.fase)) }) else t("week.trophies", { n = d.trofeus })
		local metas = if temDesafio then Regras.metas(d.semana, d.fase) else {}
		for k, c in cMetas do
			local meta = metas[k]
			c.quadro.Visible = meta ~= nil
			if meta then
				local feito = if d.pago then meta.alvo else math.min(d.feito[meta.tipo], meta.alvo)
				Ui.trocarIcone(c.figura, if feito >= meta.alvo then "check" else DA_META[meta.tipo])
				c.titulo.Text = t("weekgoal." .. meta.tipo, { n = milhar(meta.alvo) })
				c.linha1.Text = `{milhar(feito)} / {milhar(meta.alvo)}`
				c.barra.Size = UDim2.fromScale(feito / meta.alvo, 1)
				c.barra.BackgroundColor3 = if feito >= meta.alvo then COR.verde else COR.laranja
			end
		end

		cCritico.linha1.Text = if Progresso.liberou(fama, Numeros.criticoFama) then t("critic.stamps", { n = d.selos }) else comeca(Numeros.criticoFama)
		for k, q in Regras.CARDAPIO do
			local c, tem = cMenu[k], Progresso.liberou(fama, q.fama)
			c.quadro.BackgroundTransparency = if tem then 0 else 0.45
			c.linha1.Text = if tem then t("menu.have") else t("menu.fame", { n = string.format("%.1f", q.fama) })
			c.linha1.TextColor3 = if tem then COR.verde else COR.fraco
			c.linha2.Text = if not tem and sobePreco(q) then t("menu.then", { n = valor(q.fama) }) else ""
		end
	end
	j.aoAbrir = redesenhar
	ctx.hud.botao("events", "megafone", 50, function()
		Janela.abrir("eventos")
	end)

	------------------------------------------------------------------ medidas e relógio

	local function medidas()
		local e = Ui.escala()
		local alturaDica = math.max(38, math.floor(46 * e)) -- a dica de Jogo.client fica em cima
		local baixo = 8 + alturaDica + 4 -- a linha dos objetivos (TelaAmigos) dá este lugar
		if ctx.tela:GetAttribute("Urgente") then -- o cartão do pedido urgente (TelaVeiculos) não: fica embaixo dele
			baixo += math.max(48, math.floor(62 * e)) + 8
		end
		aviso.Position, aviso.Size = UDim2.new(0.5, 0, 0, baixo), UDim2.fromOffset(math.floor(400 * e), math.max(28, math.floor(36 * e)))
		-- o anúncio fica embaixo do recado do meio; a pergunta, em cima do que se leva na mão
		anuncio.Position, anuncio.Size = UDim2.new(0.5, 0, 0.3, math.floor(28 * e) + 16), UDim2.fromOffset(math.floor(430 * e), math.floor(160 * e))
		local botao = Ui.dedo(50)
		local descer = ctx.tela:FindFirstChild("GetOff") -- no veículo, em cima do botão de descer
		pergunta.Position = UDim2.new(0.5, 0, 1, if descer and descer.Visible then -76 - Ui.dedo(54) - 8 else -math.floor(52 * math.max(e, 0.85)) - 22)
		pergunta.Size = UDim2.fromOffset(math.floor(300 * e) + 2 * botao * 1.4, botao + 18)
		sim.Size, nao.Size = UDim2.fromOffset(botao * 1.4, botao), UDim2.fromOffset(botao * 1.1, botao)
		sim.Position, nao.Position = UDim2.new(1, -9, 0.5, 0), UDim2.new(1, -9 - botao * 1.4 - 8, 0.5, 0)
		local x, livre = 14 + (botao + 18) * 0.62, 30 + botao * 2.5
		titulo.Position, titulo.Size = UDim2.new(0, x, 0.1, 0), UDim2.new(1, -x - livre, 0.28, 0)
		texto.Position, texto.Size = UDim2.new(0, x, 0.4, 0), UDim2.new(1, -x - livre, 0.52, 0)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(medidas)
	ctx.tela:GetAttributeChangedSignal("Urgente"):Connect(medidas)
	medidas()

	task.spawn(function()
		while true do -- os anúncios, um de cada vez, quando a tela está livre
			if #fila > 0 and ctx.livre() then
				anunciar(table.remove(fila, 1))
			end
			task.wait(0.5)
		end
	end)
	local tocou = 0 -- o movimento que já teve o sino
	while true do
		local ev = ctx.livre() and eventos()
		local escrito, icone, cor
		if ev then
			escrito, icone, cor = qualAviso(ev)
		end
		-- na tela baixa do celular não cabem os dois: enquanto há pedido urgente, o aviso só aparece na janela
		aviso.Visible = escrito ~= nil and not (ctx.tela:GetAttribute("Urgente") and workspace.CurrentCamera.ViewportSize.Y < 500)
		ctx.tela:SetAttribute("Evento", aviso.Visible)
		if escrito then
			textoAviso.Text, bordaAviso.Color = escrito, cor
			Ui.trocarIcone(figuraAviso, icone)
		end
		if ev and ev.mov and ev.mov.de ~= tocou and agora() >= ev.mov.de then
			tocou = ev.mov.de
			ctx.som("comprarVaca")
		end
		local festa = ev and ev.festa
		pergunta.Visible = festa and not festa.aceita and festa.ate ~= respondida and agora() < festa.ate or false
		if pergunta.Visible then
			medidas()
			texto.Text = t("party.offer", { n = festa.n, m = milhar(festa.valor) })
		end
		if Janela.aberta == "eventos" then
			redesenhar()
		end
		task.wait(0.25)
	end
end

return TelaEventos
