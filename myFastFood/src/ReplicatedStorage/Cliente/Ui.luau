-- Peças de tela no estilo do Último Hambúrguer: vidro escuro, cantos redondos e ícones coloridos.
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
local FORTE = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)

-- ícones desenhados para o Último Hambúrguer: folhas de 6 colunas, 128 px cada
local ICONES = {
	moeda = { "rbxassetid://103583027082096", 2, 0 },
	pao = { "rbxassetid://103583027082096", 4, 0 },
	farinha = { "rbxassetid://103583027082096", 5, 0 },
	carne = { "rbxassetid://103583027082096", 0, 1 },
	hamburguer = { "rbxassetid://103583027082096", 1, 1 },
	trigo = { "rbxassetid://92019499739140", 0, 0 },
	milho = { "rbxassetid://92019499739140", 1, 0 },
	mesa = { "rbxassetid://92019499739140", 3, 0 },
	seta = { "rbxassetid://92019499739140", 4, 0 },
	xis = { "rbxassetid://92019499739140", 2, 1 },
	check = { "rbxassetid://92019499739140", 1, 1 },
}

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

function Ui.texto(props: { [string]: any }, pai: Instance?): TextLabel
	local t = Ui.criar("TextLabel", { BackgroundTransparency = 1, FontFace = FORTE, TextColor3 = Ui.COR.texto, TextScaled = true })
	for nome, valor in props do
		t[nome] = valor
	end
	t.Parent = pai
	return t
end

function Ui.icone(nome: string, props: { [string]: any }, pai: Instance?): ImageLabel
	local q = ICONES[nome]
	local i = Ui.criar("ImageLabel", {
		BackgroundTransparency = 1,
		Image = q[1],
		ImageRectSize = Vector2.new(128, 128),
		ImageRectOffset = Vector2.new(q[2], q[3]) * 128,
		ScaleType = Enum.ScaleType.Fit,
	})
	for chave, valor in props do
		i[chave] = valor
	end
	i.Parent = pai
	return i
end

-- sol e lua do relógio, desenhados aqui: as folhas de ícones não têm
function Ui.sol(props: { [string]: any }, pai: Instance?): Frame
	local f = Ui.criar("Frame", { BackgroundTransparency = 1 })
	for nome, valor in props do
		f[nome] = valor
	end
	local meio, centro = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	for i = 0, 3 do -- cada barra faz dois raios
		local raio = Ui.criar("Frame", { AnchorPoint = meio, Position = centro, Size = UDim2.fromScale(0.12, 1), Rotation = i * 45, BackgroundColor3 = Ui.COR.laranja, BorderSizePixel = 0 }, f)
		Ui.canto(raio, 4)
	end
	for _, d in { { 0.72, Ui.COR.vidro }, { 0.56, Color3.fromHex("#FFC94D") } } do
		local bola = Ui.criar("Frame", { AnchorPoint = meio, Position = centro, Size = UDim2.fromScale(d[1], d[1]), BackgroundColor3 = d[2], BorderSizePixel = 0 }, f)
		Ui.canto(bola, 40)
	end
	f.Parent = pai
	return f
end
function Ui.lua(props: { [string]: any }, pai: Instance?): Frame
	local f = Ui.criar("Frame", { BackgroundTransparency = 1 })
	for nome, valor in props do
		f[nome] = valor
	end
	local bola = Ui.criar("Frame", { Position = UDim2.fromScale(0.08, 0.08), Size = UDim2.fromScale(0.84, 0.84), BackgroundColor3 = Color3.fromHex("#FFF0B8"), BorderSizePixel = 0 }, f)
	Ui.canto(bola, 40)
	-- a mordida que faz a lua crescente
	local sombra = Ui.criar("Frame", { Position = UDim2.fromScale(0.36, -0.02), Size = UDim2.fromScale(0.72, 0.72), BackgroundColor3 = Ui.COR.vidro, BorderSizePixel = 0 }, f)
	Ui.canto(sombra, 40)
	f.Parent = pai
	return f
end

function Ui.botao(props: { [string]: any }, texto: string, cor: Color3, pai: Instance?): TextButton
	local b = Ui.criar("TextButton", { BackgroundColor3 = cor, AutoButtonColor = true, BorderSizePixel = 0, FontFace = FORTE, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, Text = texto })
	for nome, valor in props do
		b[nome] = valor
	end
	Ui.canto(b, 12)
	Ui.criar("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
	Ui.criar("UITextSizeConstraint", { MaxTextSize = 22 }, b)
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
		Ambient = Color3.fromRGB(190, 184, 176),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = Vector3.new(1, -1.4, 1.2),
	}, pai)
	local m = molde:Clone()
	m.PrimaryPart = nil
	local base = m:FindFirstChild("Base")
	if base then
		base:Destroy()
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
