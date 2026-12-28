-- Contas do jogo, sem efeitos colaterais.
-- Precisam bater com ferramentas/simulador-economia.js. Se um mudar, mude o outro.

local Config = require(script.Parent.Config)

local Formulas = {}

local function multiplicador(campo: string, jogadores: number, dia: number): number
	local peso = Config.RampaEquipe[dia] or 1
	return 1 + (Config.Equipe[jogadores][campo] - 1) * peso
end

-- Do dia 10 ao `diaTeto` o valor vai de `inicio` a `teto` (curva geométrica); depois fica parado.
local function ateOTeto(inicio: number, teto: number, dia: number, curva: number?): number
	local fim = Config.Pedidos.diaTeto
	if dia <= 10 then
		return inicio
	end
	local andado = (math.min(dia, fim) - 10) / (fim - 10)
	return inicio * (teto / inicio) ^ (andado ^ (curva or 1))
end

function Formulas.pedidos(dia: number, jogadores: number, fama: number): number
	local regra = Config.Pedidos
	local d = math.min(dia, 10)
	local base = ateOTeto(regra.base[d] * multiplicador("pedidos", jogadores, d), regra.teto, dia)
	return math.round(base * (regra.famaBase + fama / 100))
end

-- Sanduíches pedidos no dia e quantos deles o marketing trouxe (esses, se forem embora,
-- não tiram fama). `ritmo` é quanto a equipe vendeu ontem; `marketing`, o nível da equipe.
function Formulas.clientesDoDia(dia: number, jogadores: number, fama: number, ritmo: number, marketing: number?): (number, number)
	local doRitmo = math.round(ritmo * Config.Pedidos.metaDoRitmo)
	local normais = math.max(1, Formulas.pedidos(dia, jogadores, fama), doRitmo)
	local extras = math.round(normais * (Config.Melhorias.marketing[marketing or 0] or 0))
	return normais + extras, extras
end

function Formulas.contas(dia: number, jogadores: number): number
	local regra = Config.Contas
	local d = math.min(dia, 10)
	local base = regra.base[d] * multiplicador("contas", jogadores, d) * (1 + regra.tarde[jogadores] * math.max(0, d - 7))
	return math.round(ateOTeto(base, regra.teto, dia, regra.curva[jogadores]))
end

function Formulas.mudarFama(fama: number, variacao: number): number
	return math.clamp(fama + variacao, 0, Config.Fama.maxima)
end

-- Fama perdida no fim do dia por estar com o caixa negativo.
function Formulas.castigoDaDivida(dinheiro: number): number
	if dinheiro >= 0 then
		return 0
	end
	return math.min(Config.Fama.dividaTeto, math.ceil(-dinheiro / Config.Fama.dividaPasso))
end

function Formulas.paciencia(jogadores: number): number
	if jogadores == 1 then
		return Config.Clientes.paciencia * Config.Clientes.bonusPacienciaSolo
	end
	return Config.Clientes.paciencia
end

function Formulas.pedidoMaximo(dia: number): number
	local maximo = 1
	for _, faixa in Config.Clientes.pedidoMaximo do
		if dia >= faixa.dia then
			maximo = faixa.maximo
		end
	end
	return maximo
end

-- Quantos sanduíches cada pessoa pede neste dia.
function Formulas.pedidoPorPessoa(dia: number): number
	local valor = 1
	for _, faixa in Config.Clientes.pedidoPorPessoa do
		if dia >= faixa.dia then
			valor = faixa.valor
		end
	end
	return valor
end

-- Quantas pessoas formam um pedido de `tamanho` sanduíches, e quanto cada uma leva para comer.
function Formulas.pessoasDoPedido(tamanho: number, dia: number): (number, number)
	local por = Formulas.pedidoPorPessoa(dia)
	local pessoas = math.max(1, math.floor(tamanho / por + 0.5))
	local cada = tamanho / pessoas
	return pessoas, Config.Clientes.tempoComendo + Config.Clientes.comerExtra * math.max(0, math.ceil(cada) - 1)
end

-- Melhorias permanentes: o servidor grava os níveis como atributos "M_nome" no jogador.
function Formulas.nivelDe(jogador: Player, melhoria: string): number
	return jogador:GetAttribute("M_" .. melhoria) or 0
end

-- Melhorias do negócio: vale o maior nível entre quem está na partida.
function Formulas.nivelDaEquipe(melhoria: string): number
	local maior = 0
	for _, jogador in game:GetService("Players"):GetPlayers() do
		maior = math.max(maior, Formulas.nivelDe(jogador, melhoria))
	end
	return maior
end

function Formulas.preco(): number
	return Config.Preco.sanduiche + (Config.Melhorias.preco[Formulas.nivelDaEquipe("preco")] or 0)
end

function Formulas.custoDaMelhoria(melhoria: string, nivel: number): number?
	local doNegocio = melhoria == "marketing" or melhoria == "preco"
	local custos = if doNegocio then Config.Melhorias.custosDoNegocio else Config.Melhorias.custos
	return custos[nivel]
end

-- A classe escolhida no lobby: o servidor grava no atributo "Classe" do jogador.
local function classeDe(jogador: Player?): any
	return jogador and Config.Classes.papeis[jogador:GetAttribute("Classe") or ""]
end

-- Quanto a classe muda o tempo de uma ação (1 = nada; 0.7 = 30% mais rápido).
function Formulas.tempoDaClasse(jogador: Player?, acao: string): number
	local classe = classeDe(jogador)
	return classe and classe.tempo and classe.tempo[acao] or 1
end

-- Sanduíches por clique na mesa de montagem.
function Formulas.porClique(jogador: Player?): number
	local classe = classeDe(jogador)
	return classe and classe.dobro or 1
end

function Formulas.capacidade(jogador: Player, item: string): number
	-- a farinha usa a força do trigo
	local nivel = Formulas.nivelDe(jogador, if item == "farinha" then "trigo" else item)
	local classe = classeDe(jogador)
	local daClasse = classe and classe.carga and classe.carga[item] or 0
	return Config.Carregar.capacidade + (Config.Melhorias.carga[nivel] or 0) + daClasse
end

function Formulas.velocidade(jogador: Player): number
	local nivel = Formulas.nivelDe(jogador, "velocidade")
	local classe = classeDe(jogador)
	local daClasse = classe and classe.velocidade or 0
	return Config.Carregar.velocidade * (1 + (Config.Melhorias.velocidade[nivel] or 0) + daClasse)
end

-- Diária de um funcionário no dia: é mais barata nos primeiros dias, sobe com o nível e com
-- cada contratado a mais na mesma área (`ordem` é o lugar dele nela).
function Formulas.diaria(area: string, dia: number, nivel: number?, ordem: number?): number
	local regras = Config.Funcionarios
	local vez = regras.vezes[math.min(ordem or 1, #regras.vezes)]
	local cheia = regras.areas[area].diaria * vez * regras.niveis[nivel or 1].diaria
	return math.round(cheia * (regras.parteDaDiaria[dia] or 1))
end

function Formulas.emDias(dias: number): string
	return if dias == 1 then "1 dia" else `{dias} dias`
end

-- Fases em que se trabalha e se compra. No fechamento também, menos quando a fama acabou.
function Formulas.podeTrabalhar(fase: string?, fama: number?): boolean
	return fase == "Manha" or fase == "Aberto" or (fase == "Fechamento" and (fama or 0) > 0)
end

return Formulas
