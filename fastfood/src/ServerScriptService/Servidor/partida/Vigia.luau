-- O boneco é controlado pelo aparelho do jogador, então o servidor confere se ele andou
-- mais do que as pernas permitem (teletransporte, velocidade alterada). Quem passa do
-- limite fica uns segundos sem os botões; se repetir, a partida não conta no ranking.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)

local Vigia = {}

local INTERVALO = 0.25 -- segundos entre uma olhada e outra

type Rastro = {
	personagem: Model,
	posicao: Vector3,
	hora: number,
	saldo: number, -- quantos studs ainda pode andar
}

local rastros: { [Player]: Rastro } = {}
local livres: { [Player]: number } = {} -- o servidor mudou o boneco de lugar: até quando não julgar
local parados: { [Player]: number } = {} -- até quando os botões ficam sem efeito
local flagras: { [Player]: { number } } = {}
local suspeita = false
local acumulado = 0

local function flagrar(jogador: Player, andou: number, passou: number, agora: number)
	local regras = Config.Vigia
	parados[jogador] = agora + regras.bloqueio

	local lista = flagras[jogador] or {}
	flagras[jogador] = lista
	table.insert(lista, agora)
	while lista[1] and agora - lista[1] > regras.janela do
		table.remove(lista, 1)
	end

	warn(`[Vigia] {jogador.Name} andou {math.round(andou)} studs em {math.round(passou * 100) / 100} s`)
	if #lista >= regras.avisos and not suspeita then
		suspeita = true
		Remotos.avisar(nil, "Movimento impossível detectado. Esta partida não conta mais para o ranking.")
	else
		Remotos.avisar(jogador, "Movimento estranho: seus botões param por alguns segundos.")
	end
end

-- Atualiza o rastro e diz se o jogador pode usar os botões agora.
function Vigia.conferir(jogador: Player): boolean
	local regras = Config.Vigia
	if not regras.ligado then
		return true
	end
	local personagem = jogador.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not personagem or not raiz then
		return true -- sem boneco, a conferência de distância já recusa
	end

	local agora = os.clock()
	-- a velocidade é a que o servidor deu; o que o aparelho mudar não conta
	local velocidade = Formulas.velocidade(jogador)
	local cheio = velocidade * regras.folga
	local rastro = rastros[jogador]
	if not rastro or rastro.personagem ~= personagem then
		rastros[jogador] = { personagem = personagem, posicao = raiz.Position, hora = agora, saldo = cheio }
		return agora >= (parados[jogador] or 0)
	end

	local passou = agora - rastro.hora
	local passo = raiz.Position - rastro.posicao
	local andou = Vector3.new(passo.X, 0, passo.Z).Magnitude -- queda não conta
	rastro.posicao = raiz.Position
	rastro.hora = agora

	if agora < (livres[jogador] or 0) or passou > 1 then -- passou > 1: o servidor engasgou
		rastro.saldo = cheio
	else
		rastro.saldo = math.min(cheio, rastro.saldo + velocidade * regras.margem * passou) - andou
		if rastro.saldo < 0 then
			rastro.saldo = cheio
			flagrar(jogador, andou, passou, agora)
		end
	end
	return agora >= (parados[jogador] or 0)
end

-- Chamar quando o próprio servidor muda o boneco de lugar.
function Vigia.liberar(jogador: Player)
	livres[jogador] = os.clock() + Config.Vigia.carencia
end

function Vigia.valeNoRanking(): boolean
	return not suspeita
end

-- Partida nova.
function Vigia.reiniciar()
	suspeita = false
	table.clear(flagras)
	table.clear(parados)
end

function Vigia.atualizar(dt: number)
	acumulado += dt
	if acumulado < INTERVALO then
		return
	end
	acumulado = 0
	for _, jogador in Players:GetPlayers() do
		Vigia.conferir(jogador)
	end
end

Players.PlayerRemoving:Connect(function(jogador)
	rastros[jogador] = nil
	livres[jogador] = nil
	parados[jogador] = nil
	flagras[jogador] = nil
end)

return Vigia
