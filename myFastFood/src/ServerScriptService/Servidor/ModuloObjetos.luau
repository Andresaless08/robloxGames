-- Objetos entre as famas e decoração que aumenta a gorjeta.
-- Quem chama cada função é Lotes.server; o que ela recebe está descrito lá, em "novidades".
-- Comprar, colocar e guardar são de Lotes, como todo item do Catalogo. Aqui: a gorjeta e a estátua do dono.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RegrasObjetos = require(ReplicatedStorage:WaitForChild("Compartilhado"):WaitForChild("RegrasObjetos"))

local ModuloObjetos = { nome = "objetos" }

function ModuloObjetos.renda(f: any): number
	return (RegrasObjetos.decoracao(f.planta.objetos))
end

------------------------------------------------------------------ estátua do dono

-- O avatar do jogador, todo dourado e com o braço para cima. nil = sem internet: fica a figura do molde.
local function dourado(jogador: Player): Model?
	local Players = game:GetService("Players")
	local ok, m = pcall(function()
		local descricao = Players:GetHumanoidDescriptionFromUserIdAsync(math.max(jogador.UserId, 1)) -- no Studio o número é negativo
		return Players:CreateHumanoidModelFromDescriptionAsync(descricao, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn("Estátua sem avatar: " .. tostring(m))
		return nil
	end
	local ouro = Color3.fromRGB(226, 178, 74)
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") or d:IsA("SurfaceAppearance") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart" -- o resto fica preso nele
			d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, true
			d.Color, d.Material = ouro, Enum.Material.Metal
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		elseif d:IsA("Humanoid") then
			d.DisplayDistanceType, d.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
			d.EvaluateStateMachine, d.RequiresNeck = false, false
		elseif d:IsA("Motor6D") and d.Name == "RightShoulder" then
			d.C0 *= CFrame.Angles(math.rad(165), 0, 0)
		end
	end
	m.Name, m.PrimaryPart = "Owner", m:FindFirstChild("HumanoidRootPart")
	return m
end

local TOPO = 4 -- onde o avatar pisa, no molde owner_statue

-- Põe o avatar em cima do pedestal. Mover ou voltar a colocar refaz o modelo, então confere a cada obra.
local function estatua(f: any)
	local modelo: Model? = nil
	for uid, o in f.planta.objetos do
		if o.id == "owner_statue" then
			modelo = f.obra.modelos["objeto" .. uid]
		end
	end
	if not modelo or modelo:GetAttribute("Dono") then
		return
	end
	modelo:SetAttribute("Dono", f.jogador.UserId)
	local placa = modelo:FindFirstChild("sign.boss", true)
	if placa then
		placa:SetAttribute("name", f.jogador.DisplayName)
		placa:SetAttribute("Texto", "sign.boss_name")
	end
	task.spawn(function()
		f.x.objetos = f.x.objetos or {}
		local meu = f.x.objetos
		meu.avatar = meu.avatar or dourado(f.jogador)
		if not meu.avatar or not modelo.Parent then
			return
		end
		local boneco = meu.avatar:Clone()
		local pes = boneco:FindFirstChildOfClass("Humanoid").HipHeight + boneco.PrimaryPart.Size.Y / 2
		boneco:PivotTo(modelo:GetPivot() * CFrame.new(0, TOPO + pes, 0))
		local reserva = modelo:FindFirstChild("Figure")
		if reserva then
			reserva:Destroy()
		end
		boneco.Parent = modelo
	end)
end

function ModuloObjetos.abrir(f: any)
	estatua(f)
end
function ModuloObjetos.mudou(f: any)
	estatua(f)
end
function ModuloObjetos.saiu(f: any)
	if f.x.objetos and f.x.objetos.avatar then
		f.x.objetos.avatar:Destroy()
	end
	f.x.objetos = nil
end

return ModuloObjetos
