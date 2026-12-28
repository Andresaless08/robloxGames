-- Barra de cima, estoque e o que o jogador está carregando.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Ui = require(script.Parent.Parent.Ui)

local Hud = {}

local NOMES_DE_FASE = { Espera = "Esperando a equipe", Abertura = "Começo", Manha = "Noite", Aberto = "Aberto", Fechamento = "Fechamento", Fim = "Fim" }
local NOMES_DE_ITEM = { trigo = "Trigo", farinha = "Farinha", milho = "Milho", pao = "Pão", carne = "Carne" }
local ICONES_DE_ITEM = { trigo = "trigo", farinha = "farinha", milho = "milho", pao = "pao", carne = "carne" }

-- quadradinhos do estoque: duas colunas; em tela baixa (celular), três, para não chegar no
-- direcional
local ESTOQUE = {
	{ icone = "pao", nome = "Pão" },
	{ icone = "carne", nome = "Carne frita" },
	{ icone = "farinha", nome = "Farinha" },
	{ icone = "geladeira", nome = "Geladeira" },
	{ icone = "hamburguer", nome = "Prontos" },
	{ icone = "lista", nome = "Faltam hoje" },
	{ icone = "bezerro", nome = "Vacas" },
	{ icone = "vaca", nome = "Vaca pronta" },
}
local CASA, VAO = Vector2.new(74, 62), 6
local TELA_BAIXA = 500

local PIPS = 10
local BARRA = Vector2.new(560, 56)

-- A barra de cima fica na faixa do Roblox, no espaço que os botões dele deixam livre.
local function colocarNoTopo(gui: ScreenGui, jogador: Player): Frame
	local faixa = Instance.new("ScreenGui")
	faixa.Name = "Topo"
	faixa.ResetOnSpawn = false
	faixa.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	faixa.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	faixa.Enabled = gui.Enabled
	faixa.Parent = jogador:WaitForChild("PlayerGui")
	-- some junto com o resto da tela (abertura, troca de tela)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		faixa.Enabled = gui.Enabled
	end)
	gui.Destroying:Connect(function()
		faixa:Destroy()
	end)

	local barra = Ui.grupo(faixa, UDim2.fromOffset(BARRA.X, BARRA.Y), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	-- o tamanho aqui depende do espaço livre, não só da altura da tela
	local antiga = barra:FindFirstChildOfClass("UIScale")
	if antiga then
		antiga:Destroy()
	end
	local escala = Instance.new("UIScale")
	escala.Parent = barra

	local function ajustar()
		local livre = GuiService.TopbarInset
		if livre.Width <= 0 then
			return
		end
		local s = math.min(Ui.escala(), (livre.Width - 8) / BARRA.X, (livre.Height - 4) / BARRA.Y)
		escala.Scale = s
		-- no meio da tela; se um botão do Roblox estiver no caminho, encosta ao lado dele
		local meia = BARRA.X * s / 2 + 4
		local x = workspace.CurrentCamera.ViewportSize.X / 2 - livre.Min.X
		barra.Position = UDim2.new(0, math.max(math.min(x, livre.Width - meia), meia), 0.5, 0)
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(ajustar)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
	ajustar()
	return barra
end

function Hud.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer

	-- em cima, três placas: caixa, dia e relógio, fama. A figura sai um pouco para fora.
	local topo = colocarNoTopo(gui, jogador)
	local function placa(x: number, largura: number, icone: string): (Frame, ImageLabel)
		local quadro = Ui.placaDeVidro(topo, UDim2.fromOffset(largura, 42), UDim2.fromOffset(x, 7), 21)
		return quadro, Ui.figura(quadro, icone, 52, UDim2.fromOffset(-6, -5))
	end
	local function escrito(pai: Instance, x: number, y: number, largura: number, altura: number, letra: number): TextLabel
		local rotulo = Ui.texto(pai, "", UDim2.fromOffset(largura, altura), UDim2.fromOffset(x, y), letra)
		rotulo.FontFace = Ui.fontes.numero
		rotulo.TextColor3 = Ui.cores.branco
		rotulo.TextXAlignment = Enum.TextXAlignment.Left
		rotulo.TextWrapped = false
		return rotulo
	end

	local placaCaixa = placa(6, 150, "moeda")
	local dinheiro = escrito(placaCaixa, 54, 0, 90, 42, 26)

	local placaDia, figuraDaFase = placa(180, 200, "lua")
	local dia = escrito(placaDia, 54, 4, 80, 16, 14)
	dia.TextColor3 = Ui.cores.laranja
	local nomeDaFase = escrito(placaDia, 54, 19, 80, 16, 13)
	nomeDaFase.TextColor3 = Ui.cores.fraco
	local relogio = escrito(placaDia, 114, 0, 74, 42, 28)
	relogio.TextXAlignment = Enum.TextXAlignment.Right
	-- o tempo da fase escorrendo
	local trilho = Ui.forma(placaDia, UDim2.fromOffset(130, 3), UDim2.fromOffset(54, 37), Ui.cores.branco, 2)
	trilho.BackgroundTransparency = 0.8
	local tempo = Ui.forma(trilho, UDim2.fromScale(1, 1), UDim2.new(), Ui.cores.laranja, 2)

	local placaFama = placa(404, 150, "fama")
	local fama = escrito(placaFama, 54, 2, 90, 24, 21)
	local fundoFama = Ui.forma(placaFama, UDim2.fromOffset(84, 8), UDim2.fromOffset(54, 27), Ui.cores.branco, 4)
	fundoFama.BackgroundTransparency = 0.8
	local barraFama = Ui.forma(fundoFama, UDim2.fromScale(0, 1), UDim2.new(), Ui.cores.laranja, 4)

	-- estoque: um quadradinho para cada coisa, com a figura e o número
	local estoque = Ui.grupo(gui, UDim2.fromOffset(CASA.X * 2 + VAO, 300), UDim2.fromOffset(8, 8), Vector2.zero)
	local corpo = Ui.forma(estoque, UDim2.new(1, 0, 1, -34), UDim2.fromOffset(0, 34), Ui.cores.vidro)
	corpo.BackgroundTransparency = 1
	local recolher = Instance.new("TextButton")
	recolher.Name = "Recolher"
	recolher.Size = UDim2.new(1, 0, 0, 28)
	recolher.BorderSizePixel = 0
	recolher.BackgroundColor3 = Ui.cores.vidro
	recolher.BackgroundTransparency = 0.25
	recolher.FontFace = Ui.fontes.numero
	recolher.TextSize = 15
	recolher.TextColor3 = Ui.cores.branco
	recolher.Text = "ESTOQUE  –"
	Ui.canto(recolher, 10)
	Ui.borda(recolher, Ui.cores.branco, 1, 0.82)
	recolher.Parent = estoque
	recolher.Activated:Connect(function()
		corpo.Visible = not corpo.Visible
		recolher.Text = if corpo.Visible then "ESTOQUE  –" else "ESTOQUE  +"
	end)

	local casas = {}
	for i, dados in ESTOQUE do
		local casa = Ui.placaDeVidro(corpo, UDim2.fromOffset(CASA.X, CASA.Y), UDim2.new(), 12)
		local figura = Ui.figura(casa, dados.icone, 38, UDim2.fromOffset(3, 4))
		local numero = escrito(casa, 38, 4, CASA.X - 44, 38, 21)
		numero.TextXAlignment = Enum.TextXAlignment.Right
		local nome = Ui.texto(casa, dados.nome, UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 43), 11)
		nome.FontFace = Ui.fontes.forte
		nome.TextColor3 = Ui.cores.fraco
		nome.TextWrapped = false
		casas[i] = { quadro = casa, figura = figura, nome = nome, numero = numero, borda = casa:FindFirstChildOfClass("UIStroke") :: UIStroke }
	end
	Ui.aoMudarTela(function()
		local baixa = workspace.CurrentCamera.ViewportSize.Y < TELA_BAIXA
		local colunas = if baixa then 3 else 2
		estoque.Size = UDim2.fromOffset(colunas * (CASA.X + VAO) - VAO, 300)
		for i, casa in casas do
			casa.quadro.Position = UDim2.fromOffset((i - 1) % colunas * (CASA.X + VAO), (i - 1) // colunas * (CASA.Y + VAO))
			casa.nome.TextSize = if baixa then 13 else 12
		end
	end)
	-- `alerta` pisca em vermelho; sem nada, o quadradinho fica apagado
	local function mostrar(i: number, conteudo: string, vazio: boolean, alerta: boolean?)
		local casa = casas[i]
		casa.numero.Text = conteudo
		casa.numero.TextSize = if #conteudo > 3 then 16 else 21
		casa.figura.ImageTransparency = if vazio then 0.55 else 0
		local aceso = alerta and os.clock() % 1 < 0.6
		casa.numero.TextColor3 = if aceso then Ui.cores.alerta elseif vazio then Ui.cores.fraco else Ui.cores.branco
		casa.borda.Color = if aceso then Ui.cores.alerta else Ui.cores.branco
		casa.borda.Transparency = if aceso then 0 else 0.82
	end

	-- o que está nas mãos
	local carga = Ui.vidro(gui, UDim2.fromOffset(262, 52), UDim2.new(0.5, 0, 1, -56), Vector2.new(0.5, 1), 26)
	local figuraDaCarga = Ui.figura(carga, "carne", 58, UDim2.fromOffset(-4, -5))
	local contaDaCarga = escrito(carga, 62, 4, 90, 26, 23)
	local nomeDaCarga = escrito(carga, 62, 29, 90, 16, 13)
	nomeDaCarga.TextColor3 = Ui.cores.fraco
	local pips = {}
	for i = 1, PIPS do
		pips[i] = Ui.forma(carga, UDim2.fromOffset(8, 22), UDim2.fromOffset(0, 15), Ui.cores.branco, 3)
	end

	-- "+1" e "-2" saindo da barra de fama
	local famaAntiga: number? = nil
	local function mostrarVariacao(variacao: number)
		local x = if variacao > 0 then 446 else 500
		local cor = if variacao > 0 then Color3.fromRGB(140, 232, 120) else Color3.fromRGB(255, 120, 100)
		local texto = if variacao > 0 then `+{variacao}` else `{variacao}`
		local rotulo = Ui.titulo(topo, texto, UDim2.fromOffset(60, 26), UDim2.fromOffset(x, 54), 24, cor)
		local contorno = Instance.new("UIStroke")
		contorno.Thickness = 2
		contorno.Color = Ui.cores.vidro
		contorno.Parent = rotulo
		local tempo = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(rotulo, tempo, { Position = UDim2.fromOffset(x, 78), TextTransparency = 1 }):Play()
		TweenService:Create(contorno, tempo, { Transparency = 1 }):Play()
		Debris:AddItem(rotulo, 1.3)
	end

	local faseAntiga, duracao = "", 1

	return function(estado: Instance)
		local function v(nome: string): any
			return estado:GetAttribute(nome)
		end

		local restante = v("restante") or 0
		local fase = v("fase") or "Manha"
		if fase ~= faseAntiga then
			faseAntiga, duracao = fase, math.max(1, restante)
		end
		duracao = math.max(duracao, restante)
		dia.Text = if fase == "Espera" then "AGUARDE" else `DIA {v("dia") or 1}`
		nomeDaFase.Text = NOMES_DE_FASE[fase] .. (if v("escala") ~= 1 then " >>" else "")
		relogio.Text = string.format("%d:%02d", restante // 60, restante % 60)
		local acabando = fase == "Fechamento" or restante <= 10
		relogio.TextColor3 = if acabando then Ui.cores.alerta else Ui.cores.branco
		tempo.Size = UDim2.fromScale(math.clamp(restante / duracao, 0, 1), 1)
		tempo.BackgroundColor3 = if acabando then Ui.cores.alerta else Ui.cores.laranja
		Ui.trocarFigura(figuraDaFase, if fase == "Aberto" then "sol" else "lua")
		local valor = v("dinheiro") or 0
		dinheiro.Text = `${valor}`
		dinheiro.TextSize = if #dinheiro.Text > 6 then 20 else 26
		dinheiro.TextColor3 = if valor < 0 then Ui.cores.alerta else Ui.cores.verde
		local valorFama = v("fama") or 0
		fama.Text = `{math.round(valorFama)}`
		barraFama.Size = UDim2.fromScale(math.clamp(valorFama / 100, 0, 1), 1)
		barraFama.BackgroundColor3 = if valorFama <= 20 then Ui.cores.alerta else Ui.cores.laranja
		local inteira = math.round(valorFama)
		if famaAntiga and inteira ~= famaAntiga then
			mostrarVariacao(inteira - famaAntiga)
		end
		famaAntiga = inteira

		local json = v("previsao")
		local previsao = if json then HttpService:JSONDecode(json) else nil
		local falta = previsao and previsao.faltaHoje or 0
		local carneFalta = previsao ~= nil and previsao.carneHoje < falta

		local function quanto(i: number, nome: string, alerta: boolean?)
			local n = v(nome) or 0
			mostrar(i, `{n}`, n == 0, alerta)
		end
		quanto(1, "pao")
		quanto(2, "carneFrita", carneFalta)
		quanto(3, "farinha")
		local noCaminhao = v("carneNoCaminhao") or 0
		quanto(4, if noCaminhao > 0 then "carneNoCaminhao" else "carneNaDoca")
		casas[4].nome.Text = if noCaminhao > 0 then "No caminhão" else "Geladeira"
		Ui.trocarFigura(casas[4].figura, if noCaminhao > 0 then "caminhao" else "geladeira")
		quanto(5, "sanduiche")
		mostrar(6, `{falta}`, falta == 0)
		casas[6].nome.Text = if falta > 0 then "Faltam hoje" else "Dia feito"
		mostrar(7, `{v("vacas") or 0}/{v("vagas") or 0}`, (v("vacas") or 0) == 0)
		quanto(8, "vacasProntas")

		local item = jogador:GetAttribute("Item")
		local quantidade = jogador:GetAttribute("Quantidade") or 0
		carga.Visible = quantidade > 0
		if quantidade > 0 then
			local cabe = Formulas.capacidade(jogador, item)
			contaDaCarga.Text = `{quantidade}/{cabe}`
			nomeDaCarga.Text = NOMES_DE_ITEM[item] or ""
			Ui.trocarFigura(figuraDaCarga, ICONES_DE_ITEM[item] or "carne")
			local quantos = math.min(cabe, PIPS)
			local passo = math.min(14, 110 // quantos)
			for i, pip in pips do
				pip.Visible = i <= quantos
				pip.Size = UDim2.fromOffset(passo - 3, 22)
				pip.Position = UDim2.fromOffset(136 + (i - 1) * passo, 15)
				pip.BackgroundColor3 = if i <= quantidade then Ui.cores.laranja else Ui.cores.branco
				pip.BackgroundTransparency = if i <= quantidade then 0 else 0.8
			end
		end
	end
end

return Hud
