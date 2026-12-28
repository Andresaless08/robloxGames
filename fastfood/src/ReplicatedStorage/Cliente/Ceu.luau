-- Dia e noite: o céu acompanha a fase do dia e os lampiões acendem no escuro.
-- Só visual; roda no aparelho de cada jogador.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Ceu = {}

local iniciado = false

local DURACOES = {
	Manha = Config.Partida.duracaoManha,
	Aberto = Config.Partida.duracaoAberto,
	Fechamento = Config.Partida.duracaoFechamento,
	Abertura = Config.Abertura.antes + Config.Abertura.depois,
}
for _, fala in Config.Abertura.falas do
	DURACOES.Abertura += fala.segundos
end

local function naCurva(pontos: { { number } }, passado: number): number
	passado = math.clamp(passado, 0, 1)
	for i = 2, #pontos do
		local de, ate = pontos[i - 1], pontos[i]
		if passado <= ate[1] then
			return de[2] + (ate[2] - de[2]) * (passado - de[1]) / (ate[1] - de[1])
		end
	end
	return pontos[#pontos][2]
end

local function horaDaFase(fase: string, restante: number): number
	if fase == "Aberto" then
		local anoitecer = Config.Partida.anoitecer
		if restante <= anoitecer then
			return naCurva(Config.Ceu.Anoitecer, 1 - restante / anoitecer)
		end
		return naCurva(Config.Ceu.Aberto, 1 - (restante - anoitecer) / (DURACOES.Aberto - anoitecer))
	end
	local pontos = Config.Ceu[fase]
	if not pontos then
		return if fase == "Fim" then Config.Ceu.fim else Config.Ceu.espera
	end
	return naCurva(pontos, 1 - restante / DURACOES[fase])
end

-- 0 = dia claro, 1 = noite
local function escuridao(hora: number): number
	if hora >= 12 then
		return math.clamp((hora - 17.3) / 1.7, 0, 1)
	end
	return math.clamp((7 - hora) / 1.5, 0, 1)
end

local function acender(aceso: boolean)
	for _, vidro in CollectionService:GetTagged("LuzDaNoite") do
		if vidro:IsA("BasePart") then
			vidro.Material = if aceso then Enum.Material.Neon else Enum.Material.SmoothPlastic
			local luz = vidro:FindFirstChildOfClass("PointLight")
			if luz then
				luz.Enabled = aceso
			end
		end
	end
end

function Ceu.iniciar()
	if iniciado then
		return
	end
	iniciado = true

	local estado = ReplicatedStorage:WaitForChild("Estado")
	-- a luz do dia é a que está salva no jogo
	local dia = {
		brilho = Lighting.Brightness,
		ambiente = Lighting.Ambient,
		fora = Lighting.OutdoorAmbient,
		exposicao = Lighting.ExposureCompensation,
	}
	local noite = Config.Ceu.noite
	local hora: number? = nil
	local espera = 0

	RunService.RenderStepped:Connect(function(dt)
		local fase = estado:GetAttribute("fase")
		if not fase then
			return
		end
		local alvo = horaDaFase(fase, estado:GetAttribute("restante") or 0)
		if not hora or fase == "Abertura" then
			hora = alvo
		else
			-- o relógio só anda para a frente (da noite para a manhã passa pela madrugada)
			local falta = (alvo - hora) % 24
			if falta < 23 then
				hora = (hora + falta * math.min(1, dt * 1.5)) % 24
			end
		end

		local agora = hora :: number
		local n = escuridao(agora)
		Lighting.ClockTime = agora
		Lighting.Brightness = dia.brilho + (noite.brilho - dia.brilho) * n
		Lighting.Ambient = dia.ambiente:Lerp(noite.ambiente, n)
		Lighting.OutdoorAmbient = dia.fora:Lerp(noite.fora, n)
		Lighting.ExposureCompensation = dia.exposicao + (noite.exposicao - dia.exposicao) * n

		-- confere de tempos em tempos: peças distantes podem chegar depois
		espera -= dt
		if espera <= 0 then
			espera = 0.3
			acender(n > 0.35)
		end
	end)
end

return Ceu
