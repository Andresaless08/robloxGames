-- Moldes de malha em ServerStorage.Modelos: Poste (lampião), CercaPoste, CercaRipa, CasaMoinho
-- e SacoFarinha. Uso: rodar no Studio, no modo de edição. Idempotente.
-- O lampião (9370852107) e a cerca (10197029989) são modelos grátis da loja, sem scripts; a casa
-- e o saco foram gerados por IA no Studio.

local AssetService = game:GetService("AssetService")
local Modelos = game:GetService("ServerStorage").Modelos
local v3, rgb = Vector3.new, Color3.fromRGB

local function malha(nome: string, id: string, textura: string?, tamanho: Vector3): MeshPart
	local p = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. id), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	p.Name = nome
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size = tamanho
	p.Material = Enum.Material.SmoothPlastic
	if textura then
		p.TextureID = "rbxassetid://" .. textura
	end
	return p
end

local function guardar(molde: Instance)
	local velho = Modelos:FindFirstChild(molde.Name)
	if velho then
		velho:Destroy()
	end
	molde.Parent = Modelos
end

-- tom de madeira quente por cima da textura cinza
local function tingir(p: MeshPart, textura: string, cor: Color3)
	local s = Instance.new("SurfaceAppearance")
	s.ColorMapContent = Content.fromUri("rbxassetid://" .. textura)
	s.Color = cor
	s.Parent = p
end

local MADEIRA = "10196966704"
local TOM = rgb(214, 172, 128)
local poste = malha("CercaPoste", "10196966523", MADEIRA, v3(0.713, 3.164, 0.757))
tingir(poste, MADEIRA, TOM)
guardar(poste)
local ripa = malha("CercaRipa", "10196991804", MADEIRA, v3(3.134, 1.13, 3.6))
tingir(ripa, MADEIRA, TOM)
guardar(ripa)

guardar(malha("CasaMoinho", "106072690071171", "85180004086504", v3(7.825, 11, 8.051) * 0.92))
guardar(malha("SacoFarinha", "78734416275157", "89332652393751", v3(1, 1.076, 0.728)))

-- lampião de ferro: 12 de altura, origem no chão
local E = 0.65
local lampiao = Instance.new("Model")
lampiao.Name = "Poste"
local FERRO = rgb(44, 46, 50)
for _, d in {
	{ "Haste", "9370602624", v3(2.034, 15.47, 2.154), 7.735, FERRO, Enum.Material.Metal, 0 },
	{ "Topo", "9370602719", v3(2.281, 3.107, 2.08), 17.005, FERRO, Enum.Material.Metal, 0 },
	{ "Lanterna", "9370602846", v3(1.782, 1.549, 1.755), 16.235, rgb(255, 214, 160), Enum.Material.Glass, 0.55 },
} do
	local p = malha(d[1], d[2], nil, d[3] * E)
	p.CFrame = CFrame.new(0, d[4] * E, 0)
	p.Color, p.Material, p.Transparency = d[5], d[6], d[7]
	p.CastShadow = d[7] == 0
	p.Parent = lampiao
end
lampiao.WorldPivot = CFrame.identity
guardar(lampiao)

return "moldes prontos"
