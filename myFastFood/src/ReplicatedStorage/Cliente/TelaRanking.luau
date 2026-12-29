-- Escreve os dois quadros do ranking na praça: o geral e o da semana, este na faixa de fama de quem olha.
-- Os dados vêm prontos do servidor, em atributos de Remotos.Ranking (ModuloRanking).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regras = require(ReplicatedStorage:WaitForChild("Compartilhado"):WaitForChild("RegrasRanking"))

local TelaRanking = {}

local FUNDO, FAIXA = Color3.fromRGB(22, 70, 68), Color3.fromRGB(30, 88, 85)
local CREME = Color3.fromRGB(255, 246, 229)
local MEDALHAS = { Color3.fromRGB(255, 208, 74), Color3.fromRGB(214, 220, 228), Color3.fromRGB(226, 154, 98) }
local TOPO, LINHA = 0.1, 0.9 / (Regras.LINHAS + 1) -- a última linha é a de quem olha, quando não está entre os 10

function TelaRanking.iniciar(ctx: any)
	local Ui, COR = ctx.Ui, ctx.Ui.COR
	local dados = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("Ranking")
	local hall = workspace:WaitForChild("Map"):WaitForChild("Plaza"):WaitForChild("Ranking")
	local eu = ctx.jogador.UserId
	local telas = {}

	local function criarTela(quadro: BasePart, tipo: string)
		local gui = Ui.criar("SurfaceGui", { Name = "Ranking", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0.2, Adornee = quadro, ResetOnSpawn = false }, ctx.jogador.PlayerGui)
		local fundo = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = FUNDO, BorderSizePixel = 0 }, gui)
		local tela: any = { tipo = tipo, linhas = {} }
		tela.cabeca = Ui.texto({ Position = UDim2.fromScale(0.04, 0.015), Size = UDim2.fromScale(0.92, 0.07), TextColor3 = MEDALHAS[1] }, fundo)
		tela.vazio = Ui.texto({ Position = UDim2.fromScale(0.08, 0.4), Size = UDim2.fromScale(0.84, 0.12), Text = ctx.t("ranking.empty"), TextColor3 = CREME }, fundo)
		for i = 1, Regras.LINHAS + 1 do
			local f = Ui.criar("Frame", { Position = UDim2.fromScale(0.02, TOPO + (i - 1) * LINHA), Size = UDim2.fromScale(0.96, LINHA * 0.92), BackgroundColor3 = FAIXA, BorderSizePixel = 0, Visible = false }, fundo)
			Ui.canto(f, 8)
			tela.linhas[i] = {
				quadro = f,
				lugar = Ui.texto({ Position = UDim2.fromScale(0.01, 0.08), Size = UDim2.fromScale(0.13, 0.84), FontFace = Ui.NUMERO }, f),
				nome = Ui.texto({ Position = UDim2.fromScale(0.16, 0.1), Size = UDim2.fromScale(0.52, 0.8), TextXAlignment = Enum.TextXAlignment.Left }, f),
				valor = Ui.texto({ Position = UDim2.fromScale(0.69, 0.1), Size = UDim2.fromScale(0.29, 0.8), FontFace = Ui.NUMERO, TextXAlignment = Enum.TextXAlignment.Right }, f),
			}
		end
		table.insert(telas, tela)
	end

	local function escrever(l: any, lugar: number?, nome: string, valor: number, sou: boolean)
		local cor = if sou then COR.vidro else lugar and MEDALHAS[lugar] or CREME
		l.quadro.Visible = true
		l.quadro.BackgroundColor3 = if sou then COR.laranja else FAIXA
		l.lugar.Text, l.nome.Text, l.valor.Text = if lugar then tostring(lugar) else "–", nome, Regras.dinheiro(valor)
		l.lugar.TextColor3, l.nome.TextColor3, l.valor.TextColor3 = cor, cor, cor
	end

	local function mostrar(tela: any)
		local estado = ctx.estado()
		local faixa = Regras.faixa(estado and estado.fama or 0)
		tela.cabeca.Text = if tela.tipo == "vida" then ctx.t("ranking.life") else ctx.t("ranking.fame", { a = faixa .. ".0", b = if faixa == Regras.FAIXAS - 1 then "5.0" else faixa .. ".9" })
		local texto = dados:GetAttribute(if tela.tipo == "vida" then "vida" else "semana" .. faixa)
		local lista = if texto then HttpService:JSONDecode(texto) else { linhas = {}, voce = {} }
		tela.vazio.Visible = #lista.linhas == 0
		local apareci = false
		for i = 1, Regras.LINHAS do
			local q = lista.linhas[i]
			if q then
				apareci = apareci or q.id == eu
				escrever(tela.linhas[i], i, q.nome, q.valor, q.id == eu)
			else
				tela.linhas[i].quadro.Visible = false
			end
		end
		local minha, ultima = lista.voce[tostring(eu)], tela.linhas[Regras.LINHAS + 1]
		ultima.quadro.Visible = false
		if minha and not apareci then -- a nuvem conta até o 100º; depois disso, sem o número
			escrever(ultima, if minha.lugar < 100 then minha.lugar else nil, ctx.t("ranking.you"), minha.valor, true)
		end
	end

	-- o quadro chega vazio do mapa: a letra é de cada aparelho, no idioma e na faixa de quem olha
	local function achar(quadro: Instance)
		if quadro.Name == "RankingBoard" and quadro:IsA("BasePart") then
			criarTela(quadro, quadro:GetAttribute("Tipo"))
			mostrar(telas[#telas])
		end
	end
	for _, quadro in hall:GetChildren() do
		achar(quadro)
	end
	hall.ChildAdded:Connect(achar)
	local function todas()
		for _, tela in telas do
			mostrar(tela)
		end
	end
	dados.AttributeChanged:Connect(todas)
	local faixa = -1
	ctx.ouvir(function(estado)
		if Regras.faixa(estado.fama) ~= faixa then
			faixa = Regras.faixa(estado.fama)
			todas()
		end
	end)
end

return TelaRanking
