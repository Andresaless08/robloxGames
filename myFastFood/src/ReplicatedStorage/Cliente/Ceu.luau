-- Dia e noite: move o sol e acende os lampiões no escuro. Copiado do Último Hambúrguer.
-- Só visual; roda no aparelho de cada jogador, com a hora do servidor.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Relogio = require(ReplicatedStorage:WaitForChild("Compartilhado"):WaitForChild("Relogio"))

local Ceu = {}

-- como fica a luz com a noite fechada; a do dia é a que está salva no jogo
local NOITE = { brilho = 2.4, ambiente = Color3.fromRGB(125, 128, 165), fora = Color3.fromRGB(145, 155, 200), exposicao = 0.25 }

function Ceu.hora(): number
	return Relogio.hora(workspace:GetServerTimeNow())
end

local function acender(aceso: boolean)
	for _, vidro in CollectionService:GetTagged("NightLight") do
		vidro.Material = if aceso then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local luz = vidro:FindFirstChildOfClass("PointLight")
		if luz then
			luz.Enabled = aceso
		end
	end
end

function Ceu.iniciar()
	local dia = { brilho = Lighting.Brightness, ambiente = Lighting.Ambient, fora = Lighting.OutdoorAmbient, exposicao = Lighting.ExposureCompensation }
	local espera = 0
	RunService.RenderStepped:Connect(function(dt)
		local hora = Ceu.hora()
		local n = Relogio.escuridao(hora)
		Lighting.ClockTime = Relogio.sol(hora)
		Lighting.Brightness = dia.brilho + (NOITE.brilho - dia.brilho) * n
		Lighting.Ambient = dia.ambiente:Lerp(NOITE.ambiente, n)
		Lighting.OutdoorAmbient = dia.fora:Lerp(NOITE.fora, n)
		Lighting.ExposureCompensation = dia.exposicao + (NOITE.exposicao - dia.exposicao) * n
		-- confere de tempos em tempos: peças distantes podem chegar depois
		espera -= dt
		if espera <= 0 then
			espera = 0.4
			acender(n > 0.35)
		end
	end)
end

return Ceu
