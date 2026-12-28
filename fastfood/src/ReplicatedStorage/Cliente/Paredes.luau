-- Parede que fica entre a câmera e o personagem vira transparente, só neste aparelho.
-- As peças têm a etiqueta `ParedeSome` e dizem onde estão: `Eixo` ("X", "Y" ou "Z"),
-- `Plano` (posição nesse eixo) e, nas paredes, o começo e o fim (`De`, `Ate`).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Paredes = {}

local ALTURA = 17 -- a linha de visão passa por cima das paredes daqui para cima
local FOLGA = 3 -- sobra nas pontas, para a parede sumir um pouco antes
local AFASTADA = 20 -- sem isto a câmera, já encostada na parede, não a faria sumir
local SUMIDA = 0.94
local DE_CIMA = 0.75 -- vigas e luminárias continuam dando para ver

local iniciado = false

-- a linha da cabeça até a câmera atravessa esta parede?
local function atravessa(cabeca: Vector3, camera: Vector3, eixo: string, plano: number, de: number, ate: number): boolean
	if eixo == "Y" then
		return cabeca.Y < plano and camera.Y > plano
	end
	local a = if eixo == "X" then cabeca.X else cabeca.Z
	local b = if eixo == "X" then camera.X else camera.Z
	if (a - plano) * (b - plano) >= 0 then
		return false
	end
	local ponto = cabeca:Lerp(camera, (plano - a) / (b - a))
	local aoLongo = if eixo == "X" then ponto.Z else ponto.X
	return ponto.Y < ALTURA and aoLongo > de - FOLGA and aoLongo < ate + FOLGA
end

local function mudar(parte: BasePart, quanto: number)
	if parte.LocalTransparencyModifier == quanto then
		return
	end
	parte.LocalTransparencyModifier = quanto
	for _, filho in parte:GetChildren() do
		if filho:IsA("SurfaceGui") then
			filho.Enabled = quanto == 0
		end
	end
end

function Paredes.iniciar()
	if iniciado then
		return
	end
	iniciado = true

	local jogador = Players.LocalPlayer

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local personagem = jogador.Character
		local cabeca = personagem and personagem:FindFirstChild("Head") :: BasePart?
		if not cabeca then
			return
		end
		local origem = cabeca.Position
		local distancia = (camera.CFrame.Position - origem).Magnitude
		local alvo = origem - camera.CFrame.LookVector * math.max(distancia, AFASTADA)

		local jaVisto: { [string]: number } = {}
		for _, parte in CollectionService:GetTagged("ParedeSome") do
			if not parte:IsA("BasePart") then
				continue
			end
			local eixo = parte:GetAttribute("Eixo")
			local plano = parte:GetAttribute("Plano")
			local de = parte:GetAttribute("De")
			local ate = parte:GetAttribute("Ate")
			local chave = `{eixo}{plano}:{de}:{ate}`
			local quanto = jaVisto[chave]
			if not quanto then
				local some = atravessa(origem, alvo, eixo, plano, de, ate)
				quanto = if not some then 0 elseif eixo == "Y" then DE_CIMA else SUMIDA
				jaVisto[chave] = quanto
			end
			mudar(parte, quanto)
		end
	end)
end

return Paredes
