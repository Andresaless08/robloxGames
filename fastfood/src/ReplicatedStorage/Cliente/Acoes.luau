-- Os botões de ação na tela: cada botão do mapa (ProximityPrompt) ao alcance do boneco vira um
-- quadrado de vidro no canto direito, em cima do pulo, com o ícone da ação. O mapa não desenha
-- mais nada. É só o que o jogador vê e aperta; quem decide se a ação vale é o servidor.
-- Segurar o quadrado segura o botão (comprar no lugar, despejar milho). No teclado, a tecla E
-- aperta o de cima.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)

local Acoes = {}

local MAXIMO = 2 -- quadrados ao mesmo tempo
local LADO = 76
local VAO = 8

-- ícone de cada ação (nome da folha de ícones de Ui)
local POR_ACAO = {
	vaca = "vaca",
	cocho = "cocho",
	caminhao = "caixa_carne",
	doca = "caixa_carne",
	moedor = "moedor",
	massa = "rolo",
	forno = "forno",
	fritadeira = "frigideira",
	montar = "hamburguer",
	balcao = "bandeja",
	mesa = "vassoura",
	refri = "copo",
	comprarLote = "etiqueta",
}

-- peças da cozinha de brincar do lobby, que não têm "Acao"
local POR_NOME = {
	Treino_geladeira = "geladeira",
	Treino_moedor = "moedor",
	Treino_fritadeira = "frigideira",
	Treino_mesa = "hamburguer",
	Treino_trigo = "trigo",
	Treino_moinho = "farinha",
	Treino_massa = "rolo",
	Treino_forno = "forno",
	Treino_balcao = "bandeja",
	Treino_refri = "maquina",
	Treino_lixeira = "lixeira",
}

local function iconeDe(prompt: ProximityPrompt): string
	local parte = prompt.Parent
	local acao = prompt:GetAttribute("Acao")
	if acao == "colher" then
		return if parte and parte:GetAttribute("Tipo") == "milho" then "milho" else "trigo"
	elseif acao == "moinho" then
		return if (Players.LocalPlayer:GetAttribute("Item") or "") == "trigo" then "moinho" else "farinha"
	end
	return POR_ACAO[acao] or (parte and POR_NOME[parte.Name]) or "seta"
end

-- Põe o botão do mapa em modo "desenhado por mim": sem o balão do Roblox e sem esconder os outros.
function Acoes.preparar(prompt: ProximityPrompt)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		prompt.Style = Enum.ProximityPromptStyle.Custom
	end
	if prompt.Exclusivity ~= Enum.ProximityPromptExclusivity.AlwaysShow then
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	end
end

type Quadrado = {
	botao: GuiButton,
	grupo: Frame,
	figura: ImageLabel,
	rotulo: TextLabel,
	barra: Frame,
	prompt: ProximityPrompt?,
	segurando: boolean,
}

function Acoes.iniciar(gui: ScreenGui): () -> ()
	local jogador = Players.LocalPlayer
	local ligados: { [ProximityPrompt]: boolean } = {}
	local conexoes: { RBXScriptConnection } = {}

	table.insert(
		conexoes,
		ProximityPromptService.PromptShown:Connect(function(prompt)
			ligados[prompt] = true
		end)
	)
	table.insert(
		conexoes,
		ProximityPromptService.PromptHidden:Connect(function(prompt)
			ligados[prompt] = nil
		end)
	)

	-- em cima do pulo do celular; no computador, no canto
	local grupo = Ui.grupo(gui, UDim2.fromOffset(LADO, MAXIMO * (LADO + VAO)), UDim2.new(1, -16, 1, -16), Vector2.one)
	grupo.Name = "Acoes"
	local function posicionar()
		local s = Ui.escala()
		if UserInputService.TouchEnabled then
			grupo.Position = UDim2.new(1, -math.floor(88 - LADO * s / 2), 1, -98)
		else
			grupo.Position = UDim2.new(1, -16, 1, -16)
		end
	end
	posicionar()
	table.insert(conexoes, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(posicionar))

	local quadrados: { Quadrado } = {}
	for i = 1, MAXIMO do
		local y = -(i - 1) * (LADO + VAO)
		local botao = Ui.botaoDeVidro(grupo, "seta", "", LADO, UDim2.new(0, 0, 1, y - LADO), function() end)
		botao.Visible = false
		local figura = botao:FindFirstChildOfClass("ImageLabel") :: ImageLabel
		local rotulo = botao:FindFirstChildOfClass("TextLabel") :: TextLabel
		-- nome da ação em até duas linhas, embaixo do ícone
		rotulo.TextScaled = false
		rotulo.TextWrapped = true
		rotulo.TextSize = 12
		rotulo.LineHeight = 0.9
		rotulo.Size = UDim2.new(1, -6, 0, 28)
		rotulo.Position = UDim2.new(0, 3, 1, -30)
		figura.Size = UDim2.fromOffset(38, 38)
		figura.Position = UDim2.fromOffset((LADO - 38) // 2, 3)
		-- anel de segurar: a faixa embaixo enche enquanto se segura
		local barra = Ui.forma(botao, UDim2.new(0, 0, 0, 4), UDim2.new(0, 8, 1, -6), Ui.cores.laranja, 2)
		barra.Visible = false
		quadrados[i] = {
			botao = botao,
			grupo = grupo,
			figura = figura,
			rotulo = rotulo,
			barra = barra,
			prompt = nil,
			segurando = false,
		}
	end

	local function apertar(q: Quadrado)
		local prompt = q.prompt
		if not prompt or q.segurando then
			return
		end
		q.segurando = true
		prompt:InputHoldBegin()
		if prompt.HoldDuration > 0 then
			q.barra.Visible = true
			q.barra.Size = UDim2.new(0, 0, 0, 4)
			TweenService:Create(
				q.barra,
				TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
				{ Size = UDim2.new(1, -16, 0, 4) }
			):Play()
		end
	end
	local function soltar(q: Quadrado)
		if not q.segurando then
			return
		end
		q.segurando = false
		q.barra.Visible = false
		if q.prompt then
			q.prompt:InputHoldEnd()
		end
	end
	for _, q in quadrados do
		q.botao.MouseButton1Down:Connect(function()
			apertar(q)
		end)
		q.botao.MouseButton1Up:Connect(function()
			soltar(q)
		end)
		q.botao.MouseLeave:Connect(function()
			soltar(q)
		end)
	end

	table.insert(
		conexoes,
		UserInputService.InputBegan:Connect(function(entrada, usado)
			if not usado and (entrada.KeyCode == Enum.KeyCode.E or entrada.KeyCode == Enum.KeyCode.ButtonX) then
				apertar(quadrados[1])
			end
		end)
	)
	table.insert(
		conexoes,
		UserInputService.InputEnded:Connect(function(entrada)
			if entrada.KeyCode == Enum.KeyCode.E or entrada.KeyCode == Enum.KeyCode.ButtonX then
				soltar(quadrados[1])
			end
		end)
	)

	table.insert(
		conexoes,
		RunService.Heartbeat:Connect(function()
			local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local janela = Ui.janela ~= nil
			-- os mais perto primeiro
			local lista: { { prompt: ProximityPrompt, distancia: number } } = {}
			if raiz and not janela then
				for prompt in ligados do
					local parte = prompt.Parent
					if prompt.Enabled and parte and parte:IsA("BasePart") then
						local ponto = parte:GetClosestPointOnSurface(raiz.Position)
						table.insert(lista, { prompt = prompt, distancia = (ponto - raiz.Position).Magnitude })
					end
				end
				table.sort(lista, function(a, b)
					return a.distancia < b.distancia
				end)
			end
			for i, q in quadrados do
				local escolhido = lista[i] and lista[i].prompt
				if escolhido ~= q.prompt then
					soltar(q)
					q.prompt = escolhido
				end
				q.botao.Visible = escolhido ~= nil
				if escolhido then
					Ui.trocarFigura(q.figura, iconeDe(escolhido))
					q.rotulo.Text = (string.gsub((string.gsub(escolhido.ActionText, "^Segure: ", "")), "^Hold: ", ""))
				end
			end
		end)
	)

	return function()
		for _, q in quadrados do
			soltar(q)
		end
		for _, c in conexoes do
			c:Disconnect()
		end
		grupo:Destroy()
	end
end

return Acoes
