-- Os mapas ficam guardados em ServerStorage.Mapas; só o que está em uso vai para o mundo.

local ServerStorage = game:GetService("ServerStorage")

local Mapas = {}

local function guarda(): Instance
	return ServerStorage:WaitForChild("Mapas")
end

function Mapas.carregar(nome: string): Instance
	local mapa = guarda():FindFirstChild(nome) or workspace:FindFirstChild(nome)
	assert(mapa, "Mapa não encontrado: " .. nome .. " (rode os scripts de ferramentas/)")
	mapa.Parent = workspace
	return mapa
end

function Mapas.guardar(mapa: Instance)
	mapa.Parent = guarda()
end

return Mapas
