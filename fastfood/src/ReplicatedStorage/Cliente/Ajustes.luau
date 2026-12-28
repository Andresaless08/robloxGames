--!nonstrict
-- O que se escolhe na engrenagem, aplicado neste aparelho: volume dos sons, qualidade dos
-- gráficos e idioma. O que a pessoa escolheu fica no perfil dela (servidor); aqui só se aplica.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Textos = require(ReplicatedStorage.Compartilhado.Textos)

local Ajustes = {}

local jogador = Players.LocalPlayer
local grupoDeSons: SoundGroup? = nil
local original = nil -- como o mapa era antes de qualquer ajuste
local aEnviar = 0

------------------------------------------------------------------ O que está valendo

function Ajustes.som(): number
	local v = jogador:GetAttribute("AjusteSom")
	return if type(v) == "number" then math.clamp(v, 0, Config.Ajustes.niveisDeSom) else Config.Ajustes.niveisDeSom
end

-- Sem escolha, celular começa em "média" (mais leve) e computador em "alta".
function Ajustes.qualidade(): string
	local v = jogador:GetAttribute("AjusteQualidade")
	if table.find(Config.Ajustes.qualidades, v) then
		return v
	end
	return if UserInputService.TouchEnabled then "media" else "alta"
end

function Ajustes.idioma(): string
	return Textos.idioma(jogador)
end

------------------------------------------------------------------ Aplicar

local function aplicarSom()
	if grupoDeSons then
		grupoDeSons.Volume = Ajustes.som() / Config.Ajustes.niveisDeSom
	end
end

local function guardarOriginal()
	if original then
		return
	end
	original = { sombras = Lighting.GlobalShadows, efeitos = {} }
	for _, efeito in Lighting:GetChildren() do
		if efeito:IsA("PostEffect") then
			original.efeitos[efeito] = efeito.Enabled
		end
	end
end

-- alta = como foi feito; média = sem raios de sol nem profundidade de campo; baixa = sem sombras nem efeitos.
-- (O capim do terreno não pode ser mexido por scripts do jogo.)
local function aplicarQualidade()
	guardarOriginal()
	local q = Ajustes.qualidade()
	Lighting.GlobalShadows = if q == "baixa" then false else original.sombras
	for efeito, ligado in original.efeitos do
		if efeito.Parent then
			efeito.Enabled = if q == "alta" then ligado elseif q == "media" then ligado and efeito:IsA("BloomEffect") else false
		end
	end
end

local function ligarSom(d: Instance)
	if d:IsA("Sound") and grupoDeSons and d.SoundGroup ~= grupoDeSons then
		d.SoundGroup = grupoDeSons
	end
end

------------------------------------------------------------------ Mudar (a engrenagem chama)

-- Manda ao servidor, que grava no perfil, depois de uns instantes sem mexer.
local function enviar()
	aEnviar += 1
	local vez = aEnviar
	task.delay(0.6, function()
		if vez == aEnviar then
			Remotos.pegar("Ajustes"):FireServer({
				som = Ajustes.som(),
				qualidade = Ajustes.qualidade(),
				idioma = jogador:GetAttribute("Idioma"), -- vazio = o do Roblox
			})
		end
	end)
end

function Ajustes.mudarSom(nivel: number)
	jogador:SetAttribute("AjusteSom", math.clamp(nivel, 0, Config.Ajustes.niveisDeSom))
	enviar()
end

function Ajustes.mudarQualidade(q: string)
	jogador:SetAttribute("AjusteQualidade", q)
	enviar()
end

function Ajustes.mudarIdioma(idioma: string)
	jogador:SetAttribute("Idioma", idioma) -- Traducao percebe e troca os textos na hora
	enviar()
end

------------------------------------------------------------------ Início

function Ajustes.iniciar()
	local grupo = Instance.new("SoundGroup")
	grupo.Name = "Efeitos"
	grupo.Parent = SoundService
	grupoDeSons = grupo
	for _, d in workspace:GetDescendants() do
		ligarSom(d)
	end
	workspace.DescendantAdded:Connect(ligarSom)

	jogador:GetAttributeChangedSignal("AjusteSom"):Connect(aplicarSom)
	jogador:GetAttributeChangedSignal("AjusteQualidade"):Connect(aplicarQualidade)
	aplicarSom()
	aplicarQualidade()
end

return Ajustes
