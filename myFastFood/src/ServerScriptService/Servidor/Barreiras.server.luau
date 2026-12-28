-- Carro, moto e bicicleta param no estacionamento; quem está a pé passa.
-- Todo veículo do jogo (modelo ou peça) precisa da etiqueta "Vehicle". As barreiras têm "VehicleWall".
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")

PhysicsService:RegisterCollisionGroup("Vehicles")
PhysicsService:RegisterCollisionGroup("VehicleWall")
for _, grupo in PhysicsService:GetRegisteredCollisionGroups() do
	PhysicsService:CollisionGroupSetCollidable("VehicleWall", grupo.name, grupo.name == "Vehicles")
end

local function cadaUm(etiqueta: string, faz: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(etiqueta):Connect(faz)
	for _, achado in CollectionService:GetTagged(etiqueta) do
		faz(achado)
	end
end

-- a barreira vem desligada no arquivo; só vira sólida depois de estar no grupo certo
cadaUm("VehicleWall", function(barreira)
	if barreira:IsA("BasePart") then
		barreira.CollisionGroup = "VehicleWall"
		barreira.CanCollide = true
	end
end)

local function marcar(peca: Instance)
	if peca:IsA("BasePart") then
		peca.CollisionGroup = "Vehicles"
	end
end
cadaUm("Vehicle", function(veiculo)
	marcar(veiculo)
	for _, peca in veiculo:GetDescendants() do
		marcar(peca)
	end
	veiculo.DescendantAdded:Connect(marcar)
end)
