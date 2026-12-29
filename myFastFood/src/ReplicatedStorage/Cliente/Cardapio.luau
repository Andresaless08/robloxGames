-- O cardápio em 3D: o que cada cliente pediu, na bandeja, na mesa e no balão, e as vitrines da tela.
-- O que cada um pede sai da fama do lote e do nome do boneco (RegrasEventos.escolha): o servidor não manda nada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local RegrasEventos = require(Compartilhado:WaitForChild("RegrasEventos"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local Cardapio = {}

Cardapio.ESCALA = 0.62 -- na mão e na mesa, em relação ao molde

local prontos: { [string]: Model } = {}

-- Um item solto, preso pela peça invisível do centro da base (a PrimaryPart, ancorada).
function Cardapio.novo(item: string): Model
	local m = prontos[item]
	if not m then
		m = Moldes:WaitForChild("menu_" .. item):Clone()
		local base = m.PrimaryPart :: BasePart
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p ~= base then
				p.Anchored, p.Massless = false, true
				local s = Instance.new("Weld")
				s.Part0, s.Part1, s.C0 = base, p, base.CFrame:ToObjectSpace(p.CFrame)
				s.Parent = p
			end
		end
		base.Massless = true
		m:ScaleTo(Cardapio.ESCALA)
		prontos[item] = m
	end
	return m:Clone()
end

-- O mesmo item parado dentro de um pedaço da tela.
function Cardapio.vitrine(item: string, pai: Instance): ViewportFrame
	return Ui.vitrine(Moldes:WaitForChild("menu_" .. item), pai)
end

-- O que o grupo pediu além do hambúrguer comum, sem repetir.
local function novidades(fama: number, uid: string, n: number): { string }
	local lista = {}
	for k = 0, math.min(n, 4) - 1 do
		local lanche, lado = RegrasEventos.escolha(fama, uid, k)
		for _, item in { if lanche ~= "classic" then lanche else false, lado or false } do
			if item and not table.find(lista, item) and #lista < 3 then
				table.insert(lista, item)
			end
		end
	end
	return lista
end

-- A tira em cima do balão do pedido. `b` é o balão de Cliente/Gente (gui e fundo); n = 0 tira.
local LARGO, ALTO, TIRA = 2.6, 1.7, 1
function Cardapio.tira(b: any, fama: number, uid: string, n: number)
	local lista = novidades(fama, uid, n)
	local chave = table.concat(lista, " ")
	if chave == (b.chaveDaTira or "") then
		return
	end
	b.chaveDaTira = chave
	if b.tira then
		b.tira:Destroy()
		b.tira = nil
	end
	local alto = if #lista > 0 then ALTO + TIRA else ALTO
	b.gui.Size, b.gui.StudsOffsetWorldSpace = UDim2.fromScale(LARGO, alto), Vector3.new(0, 2.1 + (alto - ALTO) / 2, 0)
	b.fundo.Position, b.fundo.Size = UDim2.fromScale(0, 1 - ALTO / alto), UDim2.fromScale(1, ALTO / alto)
	if #lista > 0 then
		b.tira = Ui.criar("Frame", { Name = "Menu", Size = UDim2.fromScale(1, TIRA / alto * 0.94), BackgroundColor3 = b.fundo.BackgroundColor3, BorderSizePixel = 0 }, b.gui)
		Ui.criar("UICorner", { CornerRadius = UDim.new(0.3, 0) }, b.tira)
		for i, item in lista do
			local casa = Ui.criar("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + (i - (#lista + 1) / 2) * 0.32, 0.5), Size = UDim2.fromScale(0.36, 0.94) }, b.tira)
			Cardapio.vitrine(item, casa)
		end
	end
end

return Cardapio
