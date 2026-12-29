-- Peças de tela no estilo do Último Hambúrguer: vidro escuro, cantos redondos e ícones coloridos.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = {}

Ui.COR = {
	vidro = Color3.fromHex("#12171D"),
	cartao = Color3.fromHex("#2B3640"),
	linha = Color3.fromHex("#4B5865"),
	texto = Color3.fromHex("#F2F5F8"),
	fraco = Color3.fromHex("#AEB9C4"),
	verdeAgua = Color3.fromHex("#1F8A84"),
	laranja = Color3.fromHex("#F4A63A"),
	verde = Color3.fromHex("#5BD66B"),
	perigo = Color3.fromHex("#E4573D"),
}
Ui.NUMERO = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
local FORTE = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)

-- ícones desenhados para o Último Hambúrguer: folhas de 6 colunas, 128 px cada
local ICONES = {
	lua = { "rbxassetid://103583027082096", 0, 0 },
	sol = { "rbxassetid://103583027082096", 1, 0 },
	moeda = { "rbxassetid://103583027082096", 2, 0 },
	estrela = { "rbxassetid://103583027082096", 3, 0 },
	vaca = { "rbxassetid://103583027082096", 3, 1 },
	pao = { "rbxassetid://103583027082096", 4, 0 },
	farinha = { "rbxassetid://103583027082096", 5, 0 },
	carne = { "rbxassetid://103583027082096", 0, 1 },
	hamburguer = { "rbxassetid://103583027082096", 1, 1 },
	bezerro = { "rbxassetid://103583027082096", 4, 1 },
	trigo = { "rbxassetid://92019499739140", 0, 0 },
	milho = { "rbxassetid://92019499739140", 1, 0 },
	mesa = { "rbxassetid://92019499739140", 3, 0 },
	seta = { "rbxassetid://92019499739140", 4, 0 },
	xis = { "rbxassetid://92019499739140", 2, 1 },
	check = { "rbxassetid://92019499739140", 1, 1 },
	equipe = { "rbxassetid://92019499739140", 0, 1 },
	sapato = { "rbxassetid://92019499739140", 3, 1 },
	megafone = { "rbxassetid://92019499739140", 4, 1 },
	ficha = { "rbxassetid://92019499739140", 5, 0 },
	coroa = { "rbxassetid://92019499739140", 5, 2 },
	lista = { "rbxassetid://103583027082096", 2, 1 },
	bandeja = { "rbxassetid://92019499739140", 1, 2 },
	chefe = { "rbxassetid://92019499739140", 2, 2 },
	frigideira = { "rbxassetid://92019499739140", 4, 2 },
	moedor = { "rbxassetid://92019499739140", 3, 3 },
	forno = { "rbxassetid://92019499739140", 4, 3 },
	melhoria = { "rbxassetid://70789013473361", 0, 0 },
	caixa = { "rbxassetid://70789013473361", 4, 0 },
	caixa_carne = { "rbxassetid://70789013473361", 4, 0 },
	geladeira = { "rbxassetid://70789013473361", 5, 0 },
	moinho = { "rbxassetid://70789013473361", 0, 1 },
	cocho = { "rbxassetid://70789013473361", 1, 1 },
	vassoura = { "rbxassetid://92019499739140", 0, 2 },
	rolo = { "rbxassetid://92019499739140", 2, 3 },
	martelo = { "rbxassetid://124405295908928" }, -- imagem inteira, do Vila Feliz
	carro = { "rbxassetid://131885712310950", 0, 0 }, -- folha dos veículos do Vila Feliz
}

-- segundos escritos: "2.5 s", "4 min 10 s"
function Ui.tempo(s: number): string
	if s >= 60 then
		local resto = math.round(s % 60)
		return `{s // 60} min` .. (if resto > 0 then ` {resto} s` else "")
	end
	local redondo = math.round(s * 10) / 10
	return (if redondo % 1 == 0 then string.format("%d", redondo) else string.format("%.1f", redondo)) .. " s"
end

-- celular deitado encolhe, mas nenhum botão fica com menos de 44
function Ui.escala(): number
	return math.clamp(workspace.CurrentCamera.ViewportSize.Y / 620, 0.7, 1.15)
end
function Ui.dedo(tamanho: number): number
	return math.max(44, math.floor(tamanho * Ui.escala()))
end

function Ui.criar(classe: string, props: { [string]: any }, pai: Instance?): any
	local o = Instance.new(classe)
	for nome, valor in props do
		(o :: any)[nome] = valor
	end
	o.Parent = pai
	return o
end

function Ui.canto(o: Instance, raio: number)
	Ui.criar("UICorner", { CornerRadius = UDim.new(0, raio) }, o)
end

function Ui.borda(o: Instance, cor: Color3, grossura: number): UIStroke
	return Ui.criar("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = cor, Thickness = grossura }, o)
end

function Ui.vidro(props: { [string]: any }, pai: Instance?): Frame
	local f = Ui.criar("Frame", { BackgroundColor3 = Ui.COR.vidro, BackgroundTransparency = 0.12, BorderSizePixel = 0 })
	for nome, valor in props do
		f[nome] = valor
	end
	Ui.canto(f, 14)
	f.Parent = pai
	return f
end

-- Toldo listrado de lanchonete no alto de um painel, como no Último Hambúrguer.
function Ui.toldo(painel: GuiObject): CanvasGroup
	local faixa = Ui.criar("CanvasGroup", { Name = "Awning", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -12), Size = UDim2.new(1, 14, 0, 24), BackgroundColor3 = Color3.fromHex("#FFF6E5"), BorderSizePixel = 0 }, painel)
	Ui.canto(faixa, 10)
	local LISTRAS = 25
	for i = 0, LISTRAS - 1, 2 do
		Ui.criar("Frame", { Position = UDim2.fromScale(i / LISTRAS, 0), Size = UDim2.fromScale(1 / LISTRAS, 1), BackgroundColor3 = Ui.COR.perigo, BorderSizePixel = 0 }, faixa)
	end
	Ui.criar("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.85, 0.85, 0.85)) }, faixa)
	return faixa
end

function Ui.texto(props: { [string]: any }, pai: Instance?): TextLabel
	local t = Ui.criar("TextLabel", { BackgroundTransparency = 1, FontFace = FORTE, TextColor3 = Ui.COR.texto, TextScaled = true })
	for nome, valor in props do
		t[nome] = valor
	end
	t.Parent = pai
	return t
end

function Ui.trocarIcone(i: ImageLabel, nome: string)
	local q = ICONES[nome]
	i.Image = q[1]
	i.ImageRectSize = if q[2] then Vector2.new(128, 128) else Vector2.zero
	i.ImageRectOffset = if q[2] then Vector2.new(q[2], q[3]) * 128 else Vector2.zero
end

-- Cresce um pouco com o mouse em cima e afunda ao apertar.
function Ui.apertavel(b: GuiButton)
	local escala = Ui.criar("UIScale", {}, b)
	local mouse = false
	local function ir(valor: number)
		TweenService:Create(escala, TweenInfo.new(0.12), { Scale = valor }):Play()
	end
	b.MouseEnter:Connect(function()
		mouse = UserInputService.MouseEnabled
		ir(if mouse then 1.04 else 1)
	end)
	b.MouseLeave:Connect(function()
		mouse = false
		ir(1)
	end)
	b.MouseButton1Down:Connect(function()
		ir(0.95)
	end)
	b.MouseButton1Up:Connect(function()
		ir(if mouse then 1.04 else 1)
	end)
end

function Ui.icone(nome: string, props: { [string]: any }, pai: Instance?): ImageLabel
	local i = Ui.criar("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	Ui.trocarIcone(i, nome)
	for chave, valor in props do
		i[chave] = valor
	end
	i.Parent = pai
	return i
end

function Ui.botao(props: { [string]: any }, texto: string, cor: Color3, pai: Instance?): TextButton
	local b = Ui.criar("TextButton", { BackgroundColor3 = cor, AutoButtonColor = true, BorderSizePixel = 0, FontFace = FORTE, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, Text = texto })
	for nome, valor in props do
		b[nome] = valor
	end
	Ui.canto(b, 12)
	Ui.criar("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
	Ui.criar("UITextSizeConstraint", { MaxTextSize = 22 }, b)
	Ui.borda(b, Color3.new(1, 1, 1), 1).Transparency = 0.75
	Ui.apertavel(b)
	b.Parent = pai
	return b
end

function Ui.dinheiro(valor: number): string
	local s = tostring(math.floor(valor))
	local n
	repeat
		s, n = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
	until n == 0
	return "$" .. s
end

-- O modelo de verdade dentro do cartão.
function Ui.vitrine(molde: Model, pai: Instance)
	local janela = Ui.criar("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(235, 230, 222),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(1, -1.4, 1.2),
	}, pai)
	local m = molde:Clone()
	m.PrimaryPart = nil
	local base = m:FindFirstChild("Base")
	if base then
		base:Destroy()
	end
	for _, d in m:GetChildren() do -- na loja, o aparelho aparece novo e sem a chaminé, que o deixaria pequeno
		if d.Name == "Chimney" or d.Name == "Support" or string.match(d.Name, "^Level%d$") then
			d:Destroy()
		end
	end
	m.Parent = janela
	local meio, tamanho = m:GetBoundingBox()
	local camera = Ui.criar("Camera", { FieldOfView = 30 }, janela)
	local longe = tamanho.Magnitude / 2 / math.tan(math.rad(15)) * 0.92
	camera.CFrame = CFrame.lookAt(meio.Position + Vector3.new(-0.6, 0.55, -1).Unit * longe, meio.Position)
	janela.CurrentCamera = camera
	return janela
end

return Ui
