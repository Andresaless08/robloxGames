-- Cardápio que cresce, Hora do Movimento, crítico, desafio da semana e pedido especial.
-- Quem chama cada função é Lotes.server; o que ela recebe está descrito lá, em "novidades".
-- Um acontecimento por vez: o movimento volta a cada 8 min; no intervalo cabem o pedido especial (um sim, um
-- não) e o crítico (raro). Ninguém perde nada por ir mal: só deixa de ganhar o extra.
-- O cardápio não precisa do servidor: sai da fama do lote (RegrasEventos.CARDAPIO).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasEventos"))
local RegrasAmigos = require(Compartilhado:WaitForChild("RegrasAmigos"))

local AVISO = 15 -- segundos entre o aviso e o acontecimento
local ESPERA = 60 -- mínimo entre poder ter eventos e o primeiro movimento, e entre o crítico e o movimento
local PARADA, ADIA = 30, 120 -- sem vender nada há tanto tempo, o movimento espera a cozinha voltar, até o segundo número
local INTERVALO = 30 -- do fim de um movimento à oferta da festa
local PRIMEIRO = 300 -- o primeiro movimento depois de abrir o lote
local CALMA = 45 -- depois do movimento, quem ainda chega na fila cheia também tem mais paciência
local OFERTA = 40 -- para dizer sim ou não ao pedido especial
local PRESSA = 90 -- faltando isto, a seta manda entregar à festa antes de tudo
local DESISTE = 120 -- o crítico não achou lugar: volta outra hora
local FRENTE, VEL = -Mapa.LOTE / 2, 10

local ModuloEventos = { nome = "eventos", PEDIDOS = {}, FAZER = {} }
local api: any

function ModuloEventos.iniciar(novo: any)
	api = novo
end

local function publicar(f: any)
	local x = f.x.eventos
	local mov, critico, festa = x.mov, x.critico, x.festa
	api.publicar(f, "eventos", {
		proximo = if x.pode then x.proximo else nil,
		mov = mov and { de = mov.de, ate = mov.ate, felizes = mov.felizes },
		critico = critico and { de = critico.de, aqui = critico.grupo ~= nil },
		festa = festa and table.clone(festa),
	})
end

function ModuloEventos.abrir(f: any, agora: number)
	local s = f.salao
	f.x.eventos = { proximo = agora + PRIMEIRO, vez = 0, antes = agora, vendeu = agora, servidos = s.servidos, felizes = s.felizes, ganho = f.d.ganho, manda = agora }
	publicar(f)
end

function ModuloEventos.fechar(f: any)
	if f.x.eventos.festa then
		f.salao.mundo.emitir("festa", nil)
	end
	f.x.eventos = nil
end

-- O que a festa já recebeu ainda não foi pago: no salvamento, volta para o balcão.
function ModuloEventos.guardar(f: any, maos: { any })
	local festa = f.x.eventos and f.x.eventos.festa
	if festa then
		table.insert(maos, { item = "lanche", n = festa.n - festa.falta })
	end
end

------------------------------------------------------------------ desafio da semana

local function somar(f: any, tipo: string, n: number)
	if n > 0 then
		f.d.extra.eventos.feito[tipo] += n
		f.x.eventos.mudouDesafio = true
	end
end

local function desafio(f: any, agora: number)
	local x, d = f.x.eventos, f.d.extra.eventos
	local semana = Regras.semana(agora)
	-- semana nova. Uma muito à frente é número estragado; a de trás é só o relógio de outro servidor
	if (semana > d.semana or d.semana > semana + 1) and Progresso.liberou(api.fama(f), Numeros.eventosFama) then
		d.semana, d.fase, d.pago = semana, Progresso.fase(api.fama(f)), false
		for tipo in d.feito do
			d.feito[tipo] = 0
		end
		x.mudouDesafio = true
	end
	local s = f.salao
	x.vendeu = if s.servidos > x.servidos then agora else x.vendeu
	if d.semana >= 0 and not d.pago then
		somar(f, "servir", s.servidos - x.servidos)
		somar(f, "felizes", s.felizes - x.felizes)
		somar(f, "ganhar", f.d.ganho - x.ganho)
	end
	x.servidos, x.felizes, x.ganho = s.servidos, s.felizes, f.d.ganho
	if d.semana >= 0 and not d.pago and x.mudouDesafio then
		local falta = false
		for _, meta in Regras.metas(d.semana, d.fase) do
			falta = falta or d.feito[meta.tipo] < meta.alvo
		end
		if not falta then
			d.pago = true -- antes de pagar: só sai uma vez
			d.trofeus += 1
			x.manda = agora
			api.recado(f, "week.won", { m = api.receber(f, Regras.premio(d.fase), 0, true) }, true)
		end
	end
	if x.mudouDesafio and agora >= x.manda then -- só para o dono, e sem mandar a cada cliente
		x.mudouDesafio, x.manda = nil, agora + 5
		api.mandar(f, { extra = f.d.extra })
	end
end

------------------------------------------------------------------ Hora do Movimento

local function movimento(f: any, agora: number)
	local x, s, mov = f.x.eventos, f.salao, f.x.eventos.mov
	if not mov.comecou then
		if agora < mov.de then
			return
		end
		mov.comecou, mov.contados, mov.servidos = true, s.felizes, s.servidos
		s.movimento, s.paciencia = Numeros.movimentoGente, Numeros.movimentoPaciencia
		s.chegada = agora
	end
	if s.felizes - mov.contados ~= mov.felizes then
		mov.felizes = s.felizes - mov.contados
		publicar(f)
	end
	if agora < mov.ate then
		return
	end
	s.movimento, x.mov, x.calma = nil, nil, agora + CALMA
	x.proximo, x.vez = mov.de + Numeros.movimentoACada, x.vez + 1
	x.festaEm = if x.vez % 2 == 0 then agora + INTERVALO else nil
	local d = f.d.extra.eventos
	d.recorde = math.max(d.recorde, mov.felizes)
	local servidos = s.servidos - mov.servidos
	somar(f, "movimentos", math.min(servidos, 1))
	if servidos > 0 then
		-- gorjeta inteira de quem saiu feliz, metade dos outros
		local gorjeta = math.max(1, (servidos + mov.felizes) / 2 * s:valor() * Numeros.movimentoGorjeta / 100)
		local xp = math.ceil(mov.felizes * s:xp("feliz") * Numeros.movimentoFama / 100)
		api.recado(f, "rush.over", { s = servidos, n = mov.felizes, m = api.receber(f, gorjeta, xp, true) }, true)
	else
		api.recado(f, "rush.over_none", nil, true)
	end
	publicar(f)
end

------------------------------------------------------------------ crítico

local function sortearCritico(d: any)
	local a, b = Numeros.criticoMinutos[1], Numeros.criticoMinutos[2]
	d.critico = (a + (b - a) * math.random()) * 60
end

local function critico(f: any, agora: number)
	local x, d, c = f.x.eventos, f.d.extra.eventos, f.x.eventos.critico
	if agora < c.de then
		return
	end
	if not c.grupo then
		c.grupo = f.salao:chegar(agora, { "critic" })
		if c.grupo then
			publicar(f)
		elseif agora > c.de + DESISTE then
			x.critico, d.critico = nil, 300
			publicar(f)
		end
		return
	end
	local humor = c.grupo.pessoas[1].humor
	if not humor and c.grupo.estado ~= "saindo" then
		return
	end
	x.critico = nil
	sortearCritico(d)
	if humor == "feliz" then
		d.selos += 1
		x.mudouDesafio = true
		local xp = Numeros.criticoClientes[Progresso.fase(api.fama(f))] * f.salao:xp("feliz")
		api.receber(f, 0, xp, true)
		api.recado(f, "critic.happy", { n = xp }, true)
	else
		api.recado(f, "critic.sad", nil, true)
	end
	publicar(f)
end

------------------------------------------------------------------ pedido especial: a festa de aniversário

-- Anda até a calçada e espera ali, ou volta para a praça.
local CHEGA = { { 13.1, FRENTE - 114 }, { 13.1, FRENTE - 46 }, { 1, FRENTE - 29 }, { 1, FRENTE - 4.1 }, { Regras.FESTA.x, Regras.FESTA.z } }
local function andar(f: any, agora: number, pontos: { { number } }): number
	f.salao.mundo.emitir("festa", { v = "party", p = pontos, t = agora, vel = VEL, olhar = { 6, FRENTE - 20 } })
	return agora + Caminho.comprimento(pontos) / VEL
end
local function esperar(f: any, festa: any, agora: number)
	f.salao.mundo.emitir("festa", {
		v = "party", p = { { Regras.FESTA.x, Regras.FESTA.z } }, t = agora, vel = VEL, olhar = { 6, FRENTE - 20 },
		balao = "pedido", n = festa.falta, espera = { festa.ate - Numeros.festaTempo, Numeros.festaTempo + 5, Numeros.festaTempo + 5 }, -- nunca fica triste
	})
end

local function acabarFesta(f: any, agora: number)
	local x, festa = f.x.eventos, f.x.eventos.festa
	x.festa = nil
	local n = festa.n - festa.falta
	if not festa.aceita then
		publicar(f)
		return
	end
	-- cada hambúrguer entregue vale o de sempre; a festa inteira, um pouco mais
	local valor, xp = n * f.salao:valor(), n * f.salao:xp("feliz")
	if festa.falta == 0 then
		valor, xp = festa.valor, xp * Numeros.festaFama / 100
	end
	local ganhou = if n > 0 then api.receber(f, valor, xp) else 0
	if festa.falta == 0 then
		somar(f, "festas", 1)
		somar(f, "servir", n)
		somar(f, "felizes", n)
	end
	api.recado(f, if festa.falta == 0 then "party.done" elseif n > 0 then "party.some" else "party.none", { n = n, m = ganhou }, true)
	x.saida = andar(f, agora, Caminho.virar(CHEGA))
	publicar(f)
end

local function festejar(f: any, agora: number)
	local x, festa = f.x.eventos, f.x.eventos.festa
	if festa.chega and agora >= festa.chega then
		festa.chega, festa.aqui = nil, true
		festa.ate = agora + Numeros.festaTempo
		esperar(f, festa, agora)
		publicar(f)
	elseif not festa.chega and agora >= festa.ate then
		acabarFesta(f, agora)
	elseif festa.aqui and not festa.pressa and agora >= festa.ate - PRESSA then
		festa.pressa = true
		publicar(f)
	end
end

-- O dono responde à oferta.
function ModuloEventos.PEDIDOS.festa(f: any, aceita: any): string?
	local x = f.x.eventos
	local festa = x and x.festa
	if not festa or festa.aceita then
		return "party.gone"
	end
	if aceita == true then
		festa.aceita = true
		festa.chega = andar(f, x.antes, CHEGA)
		publicar(f)
	else
		acabarFesta(f, x.antes)
	end
	return nil
end

-- O botão: leva do balcão para a festa o que a pessoa consegue carregar.
function ModuloEventos.FAZER.entregar_festa(f: any, quem: any, _uid: string, agora: number): string?
	local festa = f.x.eventos and f.x.eventos.festa
	if not festa or not festa.aqui then
		return "party.gone"
	end
	festa.falta -= f.cozinha:pegarLanches(math.min(festa.falta, Progresso.carrega(quem.d.forca)))
	if festa.falta == 0 then
		acabarFesta(f, agora)
	else
		esperar(f, festa, agora)
		publicar(f)
	end
	return nil
end

------------------------------------------------------------------ o relógio dos acontecimentos

-- Ainda nos primeiros 10 minutos? Quem não quis terminar o ensino não fica sem eventos: na fama do crítico, já sabe jogar.
local function ensinando(f: any, fama: number): boolean
	local amigos = f.d.extra.amigos
	return amigos ~= nil and RegrasAmigos.passo(amigos.feitos) ~= nil and not Progresso.liberou(fama, Numeros.criticoFama)
end

local function agenda(f: any, agora: number, passou: number)
	local x, d, fama = f.x.eventos, f.d.extra.eventos, api.fama(f)
	-- com o salão sem funcionar, ou no meio do ensino, nada começa
	local pode = Progresso.liberou(fama, Numeros.eventosFama) and f.salao:dica() == nil and not ensinando(f, fama)
	if not pode then
		x.proximo = math.max(x.proximo, agora + ESPERA)
	end
	if pode ~= x.pode then
		x.pode = pode
		publicar(f)
	end
	if not pode then
		return
	end
	local vemCritico = Progresso.liberou(fama, Numeros.criticoFama)
	d.critico = math.max(0, d.critico - (if vemCritico then passou else 0))
	local folga = x.proximo - agora - AVISO -- até o aviso do próximo movimento
	if folga <= 0 and (agora - x.vendeu < PARADA or folga < -ADIA) then
		x.mov = { de = agora + AVISO, ate = agora + AVISO + Numeros.movimentoDura, felizes = 0 }
		publicar(f)
	elseif x.festaEm and agora >= x.festaEm then
		x.festaEm = nil
		if folga > OFERTA + Numeros.festaTempo then
			local n = Numeros.festaLanches[Progresso.fase(fama)]
			x.festa = { n = n, falta = n, valor = math.floor(n * f.salao:valor() * (1 + Numeros.festaBonus / 100) + 0.5), ate = agora + OFERTA }
			publicar(f)
		end
	elseif vemCritico and d.critico <= 0 and not x.festaEm and folga > ESPERA then
		x.critico = { de = agora + AVISO }
		publicar(f)
	end
end

function ModuloEventos.passo(f: any, agora: number)
	local x = f.x.eventos
	local passou = math.clamp(agora - x.antes, 0, 1)
	x.antes = agora
	if x.calma and agora >= x.calma then
		f.salao.paciencia, x.calma = nil, nil
	end
	if x.saida and agora >= x.saida and not (x.festa and x.festa.aceita) then
		x.saida = nil
		f.salao.mundo.emitir("festa", nil)
	end
	if x.mov then
		movimento(f, agora)
	elseif x.critico then
		critico(f, agora)
	elseif x.festa then
		festejar(f, agora)
	else
		agenda(f, agora, passou)
	end
	desafio(f, agora)
end

return ModuloEventos
