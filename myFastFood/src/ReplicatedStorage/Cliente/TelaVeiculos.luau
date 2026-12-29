-- Carro e bicicleta do jogador, a loja da praça e os pedidos urgentes.
-- Só mostra e pede. `iniciar` recebe o que Jogo.client descreve em "novidades". Dirigir é com Cliente/Dirigir.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasVeiculos"))
local Dirigir = require(script.Parent:WaitForChild("Dirigir"))
local Vidro = require(script.Parent:WaitForChild("Vidro"))

local TelaVeiculos = {}

local CHAO = Vector3.new(1, 0, 1)
local ctx, Ui, COR

local function raiz(): BasePart?
	return ctx.jogador.Character and ctx.jogador.Character:FindFirstChild("HumanoidRootPart")
end
local function tenho(): { [string]: number }
	local e = ctx.estado()
	return e and e.extra and e.extra.veiculos and e.extra.veiculos.tem or {}
end

------------------------------------------------------------------ janela: comprar, pintar, chamar e guardar

local function naLoja(): boolean
	local r = raiz()
	return r ~= nil and ((r.Position - Regras.LOJA) * CHAO).Magnitude <= Regras.PERTO_DA_LOJA - 4
end

local function janela()
	local j = ctx.Janela.criar("veiculos", "vehicles.title", { colunas = 1, alturaCartao = 156, altura = 430 })
	local cartoes = {}
	for ordem, tipo in Regras.TIPOS do
		local id = tipo.id
		local c: any
		c = j.cartao(ordem, "carro", function()
			if tenho()[id] then
				local fora = ctx.jogador:GetAttribute("Veiculo") == id
				if ctx.pedir(if fora then "veiculo_guardar" else "veiculo_chamar", id) and not fora then
					ctx.Janela.fechar()
				end
			elseif not naLoja() then
				ctx.recado("vehicles.go_shop")
			elseif ctx.pedir("veiculo_comprar", id, c.cor) then
				ctx.som("comprarVaca")
			end
		end)
		c.cor, c.pintado = ordem, 0
		c.titulo.Text, c.linha1.Text = ctx.t("vehicles." .. id), ctx.t("vehicles.about_" .. id)
		c.titulo.Position, c.titulo.Size = UDim2.fromScale(0.215, 0.07), UDim2.fromScale(0.47, 0.25)
		c.linha1.Position, c.linha1.Size = UDim2.fromScale(0.215, 0.33), UDim2.fromScale(0.47, 0.17)
		c.linha2.Visible, c.figura.Visible = false, false
		c.foto = Ui.criar("Frame", { BackgroundTransparency = 1, Position = c.figura.Position, Size = c.figura.Size }, c.quadro)
		c.bolas = {}
		for i, cor in Regras.CORES do
			c.bolas[i] = Vidro.bolinha(44, Color3.fromHex(cor.p), function()
				c.cor = i
				if tenho()[id] then
					ctx.pedir("veiculo_pintar", id, i)
				end
				c.desenhar()
			end, c.quadro)
			c.bolas[i].botao.AnchorPoint = Vector2.new(0, 1)
			c.bolas[i].botao.Position = UDim2.new(0.2, (i - 1) * 44, 1, -6)
		end
		function c.desenhar()
			local dele = tenho()[id]
			c.cor = dele or c.cor
			if c.pintado ~= c.cor then
				c.pintado = c.cor
				c.foto:ClearAllChildren()
				local molde = ReplicatedStorage.Moldes["veiculo_" .. id]:Clone()
				for _, p in molde:GetDescendants() do
					local tinta = p:IsA("BasePart") and Regras.CORES[c.cor][p:GetAttribute("Cor")]
					if tinta then
						p.Color = Color3.fromHex(tinta)
					end
				end
				Ui.vitrine(molde, c.foto)
				molde:Destroy()
			end
			for i, b in c.bolas do
				b.marcar(i == c.cor)
			end
			if dele then
				local fora = ctx.jogador:GetAttribute("Veiculo") == id
				c.botao.Text = ctx.t(if fora then "vehicles.put_away" else "vehicles.call")
				c.botao.BackgroundColor3 = if fora then COR.linha else COR.verdeAgua
			elseif naLoja() then
				ctx.Janela.oferta(c.botao, tipo, ctx.t("vehicles.buy"))
			else
				c.botao.Text, c.botao.BackgroundColor3 = ctx.t("vehicles.at_shop") .. "\n" .. Ui.dinheiro(tipo.preco), COR.linha
			end
		end
		cartoes[ordem] = c
	end
	function j.aoAbrir()
		if ctx.estado() then
			for _, c in cartoes do
				c.desenhar()
			end
		end
	end
	local function atualizar()
		if ctx.Janela.aberta == "veiculos" then
			j.aoAbrir()
		end
	end
	ctx.ouvir(atualizar)
	ctx.jogador:GetAttributeChangedSignal("Veiculo"):Connect(atualizar)
	ProximityPromptService.PromptTriggered:Connect(function(convite)
		if convite.Name == "VehicleShop" and ctx.livre() then
			ctx.Janela.abrir("veiculos")
		end
	end)
end

------------------------------------------------------------------ no veículo: descer; e quem pode entrar em cada um

local sentado = false

local function veiculos()
	local descer = Ui.botao({ Name = "GetOff", AnchorPoint = Vector2.new(0.5, 1), Visible = false }, ctx.t("vehicles.leave"), COR.perigo, ctx.tela)
	local function medidas()
		local alto = Ui.dedo(54)
		descer.Size, descer.Position = UDim2.fromOffset(math.max(130, 170 * Ui.escala()), alto), UDim2.new(0.5, 0, 1, -76) -- em cima do que se leva
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(medidas)
	medidas()
	local desde = 0
	local function sair()
		if sentado and os.clock() - desde > 0.7 then
			ctx.pedir("veiculo_sair")
		end
	end
	descer.Activated:Connect(sair)
	UserInputService.InputBegan:Connect(function(entrada, naTela)
		if not naTela and (entrada.KeyCode == Enum.KeyCode.E or entrada.KeyCode == Enum.KeyCode.ButtonX) then
			sair()
		end
	end)
	Dirigir.aoSentar = function(m)
		sentado, desde = m ~= nil, os.clock()
		descer.Visible = sentado
	end
	Dirigir.iniciar(ctx.jogador)

	-- uma seta em cima do meu, até eu entrar nele
	local seta = Ui.criar("BillboardGui", { Name = "MyRide", Size = UDim2.fromOffset(48, 48), StudsOffsetWorldSpace = Vector3.new(0, 6, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false }, ctx.jogador.PlayerGui)
	Ui.criar("UIStroke", { Color = COR.vidro, Thickness = 3 }, Ui.texto({ Text = "▼", Size = UDim2.fromScale(1, 1), TextColor3 = COR.verdeAgua }, seta))
	local pasta = workspace:WaitForChild("Vehicles")
	while true do
		local meu = nil
		for _, m in pasta:GetChildren() do
			local ch = m:FindFirstChild("Chassi")
			local entrar, carona, banco = ch and ch:FindFirstChild("Drive"), ch and ch:FindFirstChild("Ride"), m:FindFirstChild("Volante_Assento")
			local dono = m:GetAttribute("Dono") == ctx.jogador.UserId
			if entrar and banco then
				entrar.Enabled = dono and not sentado and banco.Occupant == nil
				meu = if dono then ch else meu
			end
			if carona then
				local vaga = false
				for i = 1, 3 do
					local b = m:FindFirstChild("Carona" .. i)
					vaga = vaga or (b ~= nil and b.Occupant == nil)
				end
				carona.Enabled = not dono and not sentado and vaga
			end
		end
		local r = raiz()
		seta.Enabled = meu ~= nil and not sentado and r ~= nil and (r.Position - meu.Position).Magnitude > 12 and ctx.livre()
		seta.Adornee = meu
		task.wait(0.2)
	end
end

------------------------------------------------------------------ pedido urgente

-- o que eu levo (até no lote do amigo) ou, sem isso, o do meu restaurante; e de que lote é
local function urgente(): any
	local meu = nil
	local lote = ctx.estado() and ctx.estado().lote
	for n = 1, Mapa.LOTES do
		local e = ctx.cozinha(n)
		local u = e and e.veiculos and e.veiculos.urgente
		if u and u.quem == ctx.jogador.UserId then
			return u
		elseif u and n == lote and not u.quem then
			meu = u
		end
	end
	return meu
end

local function pedidos()
	-- aviso embaixo da dica: o que levar, quanto paga agora, o tempo e o botão VAMOS
	local quadro = Ui.vidro({ Name = "Urgent", AnchorPoint = Vector2.new(0.5, 0), Visible = false }, ctx.tela)
	Ui.borda(quadro, COR.laranja, 2)
	Ui.icone("hamburguer", { Position = UDim2.fromScale(0.015, 0.1), Size = UDim2.fromScale(0.15, 0.7) }, quadro)
	local titulo = Ui.texto({ Position = UDim2.fromScale(0.18, 0.08), Size = UDim2.fromScale(0.54, 0.3), TextColor3 = COR.laranja, TextXAlignment = Enum.TextXAlignment.Left }, quadro)
	local frase = Ui.texto({ Position = UDim2.fromScale(0.18, 0.42), Size = UDim2.fromScale(0.54, 0.36), TextXAlignment = Enum.TextXAlignment.Left }, quadro)
	local valor = Ui.texto({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.98, 0.12), Size = UDim2.fromScale(0.24, 0.62), FontFace = Ui.NUMERO, TextColor3 = COR.verde }, quadro)
	local barra = Ui.criar("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -5), Size = UDim2.new(1, -20, 0, 5), BackgroundColor3 = COR.laranja, BorderSizePixel = 0 }, quadro)
	Ui.canto(barra, 3)
	local vamos = Ui.botao({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 8, 0.5, 0), Visible = false }, ctx.t("urgent.go"), COR.verdeAgua, quadro)
	local pedindo = false
	vamos.Activated:Connect(function()
		if not pedindo then
			pedindo = true
			ctx.pedir("urgente_aceitar")
			pedindo = false
		end
	end)
	local function medidas()
		local e = Ui.escala()
		local alto = math.max(48, math.floor(62 * e))
		quadro.Size = UDim2.fromOffset(math.floor(math.max(250, 340 * e)), alto)
		vamos.Size = UDim2.fromOffset(math.max(80, math.floor(104 * e)), alto)
		-- com o botão VAMOS ao lado, o conjunto fica no meio: no celular ele não encosta no menu
		quadro.Position = UDim2.new(0.5, if vamos.Visible then -(vamos.Size.X.Offset + 8) // 2 else 0, 0, 8 + math.max(38, math.floor(46 * e)) + 8)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(medidas)
	vamos:GetPropertyChangedSignal("Visible"):Connect(medidas)
	medidas()

	-- no destino: um círculo no chão e uma coluna de luz que se vê de longe
	local marca = Instance.new("Model")
	marca.Name = "UrgentGoal"
	marca.WorldPivot = CFrame.identity -- no chão, e não no meio da coluna
	for _, q in { { 0.3, 2 * Regras.MARCA, 0.35 }, { 60, 3, 0.7 } } do
		Ui.criar("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(q[1], q[2], q[2]), CFrame = CFrame.new(0, q[1] / 2 + 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = COR.laranja, Transparency = q[3] }, marca)
	end

	local seta = Ui.criar("BillboardGui", { Name = "UrgentArrow", Size = UDim2.fromOffset(60, 60), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false, Adornee = marca:GetChildren()[1], StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }, ctx.jogador.PlayerGui)
	Ui.criar("UIStroke", { Color = COR.vidro, Thickness = 3 }, Ui.texto({ Text = "▼", Size = UDim2.fromScale(1, 1), TextColor3 = COR.laranja }, seta))

	local segundosDaEtapa, chave = 1, ""
	while true do
		task.wait(0.1)
		local u = urgente()
		quadro.Visible = u ~= nil and ctx.livre()
		ctx.tela:SetAttribute("Urgente", quadro.Visible) -- a linha de TelaAmigos dá o lugar: a tela do celular é baixa
		vamos.Visible = u ~= nil and u.etapa == "oferta"
		if u then
			local agora = workspace:GetServerTimeNow()
			local resta = math.max(0, u.ate - agora)
			local nova = u.etapa .. u.ate
			if nova ~= chave then
				chave, segundosDaEtapa = nova, math.max(1, resta)
				if u.etapa == "oferta" then
					ctx.som("comprarVaca")
				end
			end
			local lote = Regras.DESTINOS[u.destino].lote
			titulo.Text = ctx.t("urgent.title") .. "  " .. math.ceil(resta) .. " s"
			frase.Text = ctx.t(if lote then "urgent.to_lot" else "urgent.to_plaza", { n = u.n, m = lote })
			valor.Text = Ui.dinheiro(Regras.paga(u.n, u.fase, u.caminho, if u.saiu then agora - u.saiu else 0))
			barra.Size = UDim2.new(math.clamp(resta / segundosDaEtapa, 0, 1), -20, 0, 5)
			barra.BackgroundColor3 = if resta < 10 then COR.perigo else COR.laranja
		end
		local leva = u ~= nil and u.etapa == "levar"
		if leva then
			marca:PivotTo(CFrame.new(Regras.DESTINOS[u.destino].onde))
		end
		marca.Parent = if leva then workspace else nil
		seta.Enabled = leva
	end
end

------------------------------------------------------------------

function TelaVeiculos.iniciar(novo: any)
	ctx, Ui, COR = novo, novo.Ui, novo.Ui.COR
	janela()
	local botao = ctx.hud.botao("vehicles", "carro", 20, function()
		ctx.Janela.abrir("veiculos")
	end)
	botao.mostrar(false)
	ctx.ouvir(function(estado, antes)
		botao.mostrar(next(tenho()) ~= nil) -- antes da primeira compra, o caminho é a loja da praça
		for _, tipo in Regras.TIPOS do
			if antes and antes.pronto and estado.pronto and Progresso.liberou(estado.fama, tipo.fama) and not Progresso.liberou(Progresso.fama(antes.passo), tipo.fama) then
				task.delay(2.5, ctx.recado, "vehicles.unlocked", { item = ctx.t("vehicles." .. tipo.id) }, true) -- depois do aviso da fama
			end
		end
	end)
	task.spawn(veiculos)
	task.spawn(pedidos)
end

return TelaVeiculos
