-- O relógio do dia: só enfeite, nenhuma regra do jogo depende dele. Não usa nada do Roblox.
local Relogio = {}

Relogio.SEGUNDOS_POR_HORA = 10 -- 12 horas em 2 minutos
Relogio.ANOITECE, Relogio.AMANHECE = 20, 5 -- noite das 8pm às 5am

-- hora (no céu do Roblox o sol nasce às 6 e se põe às 18) para a noite começar e acabar na hora certa
local SOL = { { 0, 0 }, { 5, 5.4 }, { 6.5, 7 }, { 12, 12 }, { 17, 16.6 }, { 19, 17.8 }, { 20, 18.5 }, { 24, 24 } }
-- 0 = dia claro, 1 = noite fechada
local ESCURO = { { 0, 1 }, { 5, 1 }, { 6.5, 0 }, { 18, 0 }, { 20, 1 }, { 24, 1 } }

local function naCurva(pontos: { { number } }, x: number): number
	for i = 2, #pontos do
		local de, ate = pontos[i - 1], pontos[i]
		if x <= ate[1] then
			return de[2] + (ate[2] - de[2]) * (x - de[1]) / (ate[1] - de[1])
		end
	end
	return pontos[#pontos][2]
end

-- `agora`: segundos do servidor, para todos verem a mesma hora. Devolve de 0 a 24.
function Relogio.hora(agora: number): number
	return (agora / Relogio.SEGUNDOS_POR_HORA) % 24
end

function Relogio.noite(hora: number): boolean
	return hora >= Relogio.ANOITECE or hora < Relogio.AMANHECE
end

function Relogio.sol(hora: number): number
	return naCurva(SOL, hora) % 24
end

function Relogio.escuridao(hora: number): number
	return naCurva(ESCURO, hora)
end

-- "01:00am": só a hora cheia, sem os minutos andando
function Relogio.texto(hora: number): string
	local h = math.floor(hora) % 24
	return string.format("%02d:00%s", (h - 1) % 12 + 1, if h < 12 then "am" else "pm")
end

return Relogio
