-- Lampiões de ferro do terreno (molde Poste, de ferramentas/montar-moldes). Ficam apagados; quem
-- acende à noite é o aparelho do jogador (Cliente/Ceu), pela etiqueta `LuzDaNoite` no bulbo.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Postes = {}

local LUZ = Color3.fromRGB(255, 158, 66)
local ALTURA_DA_LUZ = 10.5

-- {x, z} no chão do mapa
local LAMPIOES = {
	{ -16, -10 }, -- quintal
	{ 8, -14 },
	{ 48, 22 }, -- onde o caminhão do frigorífico encosta
	{ 49, -10 }, -- curral
	{ 46, -40 }, -- cocho
	{ -30, 74 }, -- calçada
	{ 22, 74 },
	{ 70, 92 }, -- frigorífico, entre os dois portões
	{ -40, 30 }, -- lado do quintal
	{ -64, -70 }, -- campos
	{ -24, -70 },
	{ 6, -60 },
	{ 24, -70 },
	{ 64, -70 },
	{ 70, -31 }, -- pasto
	{ 70, -5 },
	{ 70, 21 },
	{ 70, 47 },
}

local function lampiao(pasta: Instance, molde: Model, chao: Vector3)
	local poste = molde:Clone()
	poste:PivotTo(CFrame.new(chao))

	-- o bulbo no meio da lanterna: é ele que acende à noite (cor de lâmpada, nunca branca)
	local bulbo = Instance.new("Part")
	bulbo.Name = "Vidro"
	bulbo.Shape = Enum.PartType.Ball
	bulbo.Anchored, bulbo.CanCollide, bulbo.CanTouch, bulbo.CanQuery, bulbo.CastShadow = true, false, false, false, false
	bulbo.Material = Enum.Material.SmoothPlastic
	bulbo.Color = LUZ
	bulbo.Size = Vector3.new(0.6, 0.6, 0.6)
	bulbo.CFrame = CFrame.new(chao + Vector3.new(0, ALTURA_DA_LUZ, 0))
	local luz = Instance.new("PointLight")
	luz.Color = LUZ
	luz.Range = 26
	luz.Brightness = 1.1
	luz.Shadows = false
	luz.Enabled = false
	luz.Parent = bulbo
	bulbo.Parent = poste
	CollectionService:AddTag(bulbo, "LuzDaNoite")
	poste.Parent = pasta
end

function Postes.criar(visual: Instance)
	local modelos = ServerStorage:FindFirstChild("Modelos")
	local molde = modelos and modelos:FindFirstChild("Poste")
	if not molde then
		return -- falta rodar ferramentas/montar-moldes
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Lampioes"
	for _, ponto in LAMPIOES do
		lampiao(pasta, molde, Vector3.new(ponto[1], 0, ponto[2]))
	end
	pasta.Parent = visual
end

return Postes
