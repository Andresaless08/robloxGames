-- Os caminhos dos caminhões. O servidor usa para saber quando cada um chega e o
-- aparelho do jogador para desenhar o movimento (Cliente/Caminhoes): os dois
-- fazem a mesma conta, com o relógio do servidor.

local Config = require(script.Parent.Config)

local Rotas = {}

local RUA = 83 -- meio da rua (z)
local ESTRADA = 40 -- meio da estrada de terra (x)
local BAIA = 30 -- onde o caminhão do frigorífico encosta, ao lado da cozinha (x)
local RAIO = 10 -- quanto as curvas são abertas

Rotas.PORTAO_GADO = Vector2.new(56, 114) -- onde o caminhão fica dentro do frigorífico
Rotas.PORTAO_FRIO = Vector2.new(84, 114)

type Perna = { pontos: { Vector2 }, somas: { number }, total: number, re: boolean, duracao: number }
export type Rota = { pernas: { Perna }, duracao: number }

-- Troca cada quina por uma curva suave.
local function arredondar(quinas: { Vector2 }): { Vector2 }
	local pontos = { quinas[1] }
	for i = 2, #quinas - 1 do
		local antes, quina, depois = quinas[i - 1], quinas[i], quinas[i + 1]
		local entra = quina + (antes - quina).Unit * math.min(RAIO, (antes - quina).Magnitude / 2)
		local sai = quina + (depois - quina).Unit * math.min(RAIO, (depois - quina).Magnitude / 2)
		for passo = 0, 8 do
			local t = passo / 8
			table.insert(pontos, entra:Lerp(quina, t):Lerp(quina:Lerp(sai, t), t))
		end
	end
	table.insert(pontos, quinas[#quinas])
	return pontos
end

local function perna(re: boolean, quinas: { Vector2 }): Perna
	local pontos = arredondar(quinas)
	local somas = { 0 }
	for i = 2, #pontos do
		somas[i] = somas[i - 1] + (pontos[i] - pontos[i - 1]).Magnitude
	end
	local total = somas[#somas]
	local velocidade = if re then Config.Caminhoes.velocidadeRe else Config.Caminhoes.velocidade
	-- um pouco a mais para arrancar e frear
	return { pontos = pontos, somas = somas, total = total, re = re, duracao = total / velocidade * 1.2 + 0.4 }
end

-- `fim` é o z em que o caminhão para (depende do tamanho dele). Só importa nas idas
-- e nas voltas que começam desse lugar.
function Rotas.montar(nome: string, fim: number): Rota
	local v = Vector2.new
	local gado, frio = Rotas.PORTAO_GADO, Rotas.PORTAO_FRIO
	local pernas: { Perna }
	if nome == "gadoIda" then
		-- sai do frigorífico, passa da entrada da estrada e sobe de ré até o curral
		pernas = {
			perna(false, { gado, v(gado.X, RUA), v(20, RUA) }),
			perna(true, { v(20, RUA), v(ESTRADA, RUA), v(ESTRADA, fim) }),
		}
	elseif nome == "gadoVolta" then
		pernas = { perna(false, { v(ESTRADA, fim), v(ESTRADA, RUA), v(gado.X, RUA), gado }) }
	elseif nome == "frioIda" then
		pernas = {
			perna(false, { frio, v(frio.X, RUA), v(ESTRADA, RUA), v(ESTRADA, 60), v(BAIA, 40), v(BAIA, fim) }),
		}
	elseif nome == "frioVolta" then
		pernas = {
			perna(true, { v(BAIA, fim), v(BAIA, 40), v(ESTRADA, 60), v(ESTRADA, RUA), v(20, RUA) }),
			perna(false, { v(20, RUA), v(frio.X, RUA), frio }),
		}
	else
		error("Rota desconhecida: " .. nome)
	end
	local duracao = 0
	for _, p in pernas do
		duracao += p.duracao
	end
	return { pernas = pernas, duracao = duracao }
end

local function pontoEm(p: Perna, distancia: number): Vector2
	local d = math.clamp(distancia, 0, p.total)
	for i = 2, #p.somas do
		if d <= p.somas[i] then
			local trecho = p.somas[i] - p.somas[i - 1]
			return p.pontos[i - 1]:Lerp(p.pontos[i], if trecho > 0 then (d - p.somas[i - 1]) / trecho else 1)
		end
	end
	return p.pontos[#p.pontos]
end

-- Onde o caminhão está (no chão) `t` segundos depois de sair. A frente é o LookVector.
function Rotas.posicao(rota: Rota, t: number): CFrame
	local p = rota.pernas[1]
	local resta = math.clamp(t, 0, rota.duracao)
	for _, candidata in rota.pernas do
		p = candidata
		if resta <= candidata.duracao then
			break
		end
		resta -= candidata.duracao
	end
	local parte = math.clamp(resta / p.duracao, 0, 1)
	local d = p.total * parte * parte * (3 - 2 * parte)
	local ponto = pontoEm(p, d)
	-- o rumo olha um pouco antes e um pouco depois, para virar macio
	local direcao = (pontoEm(p, d + 2.5) - pontoEm(p, d - 2.5)).Unit
	if p.re then
		direcao = -direcao
	end
	local onde = Vector3.new(ponto.X, 0, ponto.Y)
	return CFrame.lookAt(onde, onde + Vector3.new(direcao.X, 0, direcao.Y))
end

return Rotas
