-- Mostra as placas do cenário só quando o personagem está perto do objeto.
-- (No celular, ver todas de uma vez enchia a tela.)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local TAG = "Placa"
local FOLGA = 2 -- evita a placa piscar quando se está bem no limite

local Placas = {}

-- distância no chão até a beirada da peça (campos e balcão são grandes)
local function distanciaAte(posicao: Vector3, parte: BasePart): number
	local relativa = parte.CFrame:PointToObjectSpace(posicao)
	local x = math.max(0, math.abs(relativa.X) - parte.Size.X / 2)
	local z = math.max(0, math.abs(relativa.Z) - parte.Size.Z / 2)
	return math.sqrt(x * x + z * z)
end

function Placas.iniciar()
	local jogador = Players.LocalPlayer

	local function atualizar(gui: Instance)
		if not gui:IsA("BillboardGui") then
			return
		end
		local parte = gui.Adornee or gui.Parent
		local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not parte or not parte:IsA("BasePart") or not raiz then
			gui.Enabled = false
			return
		end
		local limite = (gui:GetAttribute("Distancia") or Config.Placas.distancia) :: number
		if gui.Enabled then
			limite += FOLGA
		end
		gui.Enabled = distanciaAte(raiz.Position, parte) <= limite

		if gui:GetAttribute("Encolher") then
			-- o tamanho original fica na própria placa (só neste aparelho), para não encolher duas vezes
			local original = gui:GetAttribute("Tamanho") :: UDim2?
			if not original then
				original = gui.Size
				gui:SetAttribute("Tamanho", original)
			end
			local camera = workspace.CurrentCamera
			local escala = math.clamp(camera.ViewportSize.Y / 620, 0.75, 1)
			gui.Size = UDim2.fromOffset(original.X.Offset * escala, original.Y.Offset * escala)
		end
	end

	CollectionService:GetInstanceAddedSignal(TAG):Connect(atualizar)
	task.spawn(function()
		while true do
			for _, gui in CollectionService:GetTagged(TAG) do
				atualizar(gui)
			end
			task.wait(0.15)
		end
	end)
end

return Placas
