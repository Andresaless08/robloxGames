-- O chão dos campos de trigo e milho: comprado é um canteiro lavrado com moldura de madeira;
-- à venda é o terreno vazio, demarcado com estacas e corda. Só visual.

local Canteiros = {}

Canteiros.MARGEM = 1.2 -- faixa sem plantas junto à moldura
Canteiros.ALTURA_DO_SULCO = 0.3 -- onde os pés nascem, acima do chão do lote

local TERRA = Color3.fromRGB(112, 78, 50)
local LEIRA = Color3.fromRGB(91, 61, 39)
local TABUA = Color3.fromRGB(150, 106, 64)
local POSTE = Color3.fromRGB(116, 80, 48)
local BALDIO = Color3.fromRGB(140, 122, 86)
local CORDA = Color3.fromRGB(208, 188, 142)

local function peca(pasta: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, forma: Enum.PartType?): Part
	local parte = Instance.new("Part")
	parte.Anchored = true
	parte.CanCollide = false
	parte.CanTouch = false
	parte.CanQuery = false
	if forma then
		parte.Shape = forma
	end
	parte.Size = tamanho
	parte.CFrame = cf
	parte.Color = cor
	parte.Material = material
	parte.TopSurface = Enum.SurfaceType.Smooth
	parte.BottomSurface = Enum.SurfaceType.Smooth
	parte.Parent = pasta
	return parte
end

-- leiras ao longo do campo, uma por coluna de plantas
local function lavrar(pasta: Instance, topo: CFrame, tamanho: Vector3, colunas: number)
	local largura = tamanho.X - Canteiros.MARGEM * 2
	for coluna = 1, colunas do
		local x = -largura / 2 + largura / colunas * (coluna - 0.5)
		-- cilindro deitado, quase todo enterrado
		peca(
			pasta,
			Vector3.new(tamanho.Z - 0.9, 1.3, 1.3),
			topo * CFrame.new(x, -0.3, 0) * CFrame.Angles(0, math.rad(90), 0),
			LEIRA,
			Enum.Material.Ground,
			Enum.PartType.Cylinder
		)
	end
end

local function moldura(pasta: Instance, topo: CFrame, tamanho: Vector3)
	local x, z = tamanho.X / 2, tamanho.Z / 2
	for _, lado in { -1, 1 } do
		peca(pasta, Vector3.new(tamanho.X + 0.5, 0.8, 0.45), topo * CFrame.new(0, 0.2, lado * z), TABUA, Enum.Material.WoodPlanks)
		peca(pasta, Vector3.new(0.45, 0.8, tamanho.Z - 0.4), topo * CFrame.new(lado * x, 0.2, 0), TABUA, Enum.Material.WoodPlanks)
		for _, outro in { -1, 1 } do
			local canto = topo * CFrame.new(lado * x, 0, outro * z)
			peca(pasta, Vector3.new(0.7, 1.3, 0.7), canto * CFrame.new(0, 0.45, 0), POSTE, Enum.Material.Wood)
			peca(pasta, Vector3.new(0.9, 0.18, 0.9), canto * CFrame.new(0, 1.18, 0), LEIRA, Enum.Material.Wood)
		end
	end
end

local function demarcar(pasta: Instance, topo: CFrame, tamanho: Vector3)
	local x, z = tamanho.X / 2 - 0.3, tamanho.Z / 2 - 0.3
	for _, lado in { -1, 1 } do
		for _, outro in { -1, 0, 1 } do
			peca(pasta, Vector3.new(0.35, 1.6, 0.35), topo * CFrame.new(lado * x, 0.8, outro * z), POSTE, Enum.Material.Wood)
		end
		peca(pasta, Vector3.new(x * 2, 0.12, 0.12), topo * CFrame.new(0, 1.3, lado * z), CORDA, Enum.Material.Fabric)
		peca(pasta, Vector3.new(0.12, 0.12, z * 2), topo * CFrame.new(lado * x, 1.3, 0), CORDA, Enum.Material.Fabric)
	end
end

-- Só refaz quando o lote muda de "à venda" para comprado (ou volta).
function Canteiros.montar(parte: BasePart, comprado: boolean, colunas: number, pasta: Instance)
	parte.Material = Enum.Material.Ground
	parte.Color = if comprado then TERRA else BALDIO

	local atual = pasta:FindFirstChild("Canteiro")
	if atual and atual:GetAttribute("Comprado") == comprado then
		return
	end
	if atual then
		atual:Destroy()
	end

	local canteiro = Instance.new("Folder")
	canteiro.Name = "Canteiro"
	canteiro:SetAttribute("Comprado", comprado)
	local topo = parte.CFrame * CFrame.new(0, parte.Size.Y / 2, 0)
	if comprado then
		lavrar(canteiro, topo, parte.Size, colunas)
		moldura(canteiro, topo, parte.Size)
	else
		demarcar(canteiro, topo, parte.Size)
	end
	canteiro.Parent = pasta
end

return Canteiros
