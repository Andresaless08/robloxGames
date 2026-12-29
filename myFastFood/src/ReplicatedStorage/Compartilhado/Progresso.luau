-- Fama, melhorias, funcionários e skills: quanto custa, o que libera e o que muda. Só contas.
-- Servidor e aparelho usam as mesmas regras; os números vêm do simulador (Numeros).
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local Progresso = {}
local QUASE = 1e-6

export type Niveis = { [string]: number }

------------------------------------------------------------------ fama

local PASSOS = math.floor((5 - Numeros.famaInicial) * 10 + 0.5) -- quantos 0.1 até a fama 5.0

-- `passo` = quantos 0.1 já subiu. É ele que vai para o salvamento: 0.1 + 0.1 + 0.1 não dá 0.3 no computador.
function Progresso.fama(passo: number): number
	return (math.floor(Numeros.famaInicial * 10 + 0.5) + passo) / 10
end

-- XP para o próximo 0.1, ou nil na fama 5.0.
function Progresso.pedeFama(passo: number): number?
	return if passo >= PASSOS then nil else math.floor(Numeros.famaPrimeiro * (1 + Numeros.famaAumento / 100) ^ passo + 0.5)
end

-- A fama nunca diminui.
function Progresso.somarFama(passo: number, xp: number, ganhou: number): (number, number)
	xp += math.max(0, ganhou)
	local pede = Progresso.pedeFama(passo)
	while pede and xp >= pede do
		xp -= pede
		passo += 1
		pede = Progresso.pedeFama(passo)
	end
	return passo, if pede then xp else 0
end

-- Fama 0.1 a 0.9 = 1, 1.0 a 1.9 = 2, e assim até 5.
function Progresso.fase(fama: number): number
	return math.clamp(math.floor(fama + QUASE) + 1, 1, 5)
end

function Progresso.liberou(fama: number, precisa: number?): boolean
	return fama + QUASE >= (precisa or 0)
end

------------------------------------------------------------------ melhorias de campos, gado e frigorífico

-- `chave` vai para o salvamento: nunca mude ("forno", "frita" e "moedor" já foram usadas). `item` é o do
-- Catalogo que ela melhora. As máquinas não têm nível: quem evolui é o funcionário delas.
Progresso.MELHORIAS = {
	{ chave = "trigo", item = "field_wheat", icone = "trigo" },
	{ chave = "milho", item = "field_corn", icone = "milho" },
	{ chave = "bois", item = "pen", icone = "vaca" },
	{ chave = "carnes", item = "dock", icone = "carne" },
}
Progresso.doItem = {} :: { [string]: string }
for _, m in Progresso.MELHORIAS do
	Progresso.doItem[m.item] = m.chave
end

function Progresso.nivel(niveis: Niveis?, chave: string): number
	return math.clamp(niveis and niveis[chave] or 1, 1, #Numeros[chave .. "Valores"])
end

-- Quanto vale agora: trigos por campo, bois por curral, carnes por boi...
function Progresso.valor(niveis: Niveis?, chave: string): number
	return Numeros[chave .. "Valores"][Progresso.nivel(niveis, chave)]
end

-- Segundos para sair uma unidade (um trigo, um boi...) neste nível.
Progresso.FRIGORIFICO = 8 -- segundos por boi
function Progresso.segundos(chave: string, nivel: number): number
	local rodada = { trigo = Numeros.segundosCrescer, milho = Numeros.segundosCrescer, bois = Numeros.segundosBoi, carnes = Progresso.FRIGORIFICO }
	return rodada[chave] / Numeros[chave .. "Valores"][nivel]
end

-- O próximo nível, ou nil se já é o último.
function Progresso.melhoria(niveis: Niveis, chave: string): { preco: number, fama: number, de: number, para: number }?
	local n, valores = Progresso.nivel(niveis, chave), Numeros[chave .. "Valores"]
	if n >= #valores then
		return nil
	end
	return { preco = Numeros[chave .. "Precos"][n], fama = Numeros[chave .. "Fama"][n], de = valores[n], para = valores[n + 1] }
end

------------------------------------------------------------------ funcionários: um por área

-- A área vai para o salvamento: nunca mude ("kitchen" já foi usada). `item` = a máquina em que ele fica
-- parado, e que ninguém mais usa; sem `item`, anda pelo lote.
Progresso.AREAS = {
	{ area = "field", icone = "trigo" },
	{ area = "cattle", icone = "vaca" },
	{ area = "mill", item = "mill", icone = "moinho" },
	{ area = "dough", item = "dough", icone = "rolo" },
	{ area = "oven", item = "oven", icone = "forno" },
	{ area = "grinder", item = "grinder", icone = "moedor" },
	{ area = "fryer", item = "fryer", icone = "frigideira" },
	{ area = "assembly", item = "assembly", icone = "hamburguer" },
	{ area = "salon", item = "checkout", icone = "bandeja" },
}
Progresso.daMaquina = {} :: { [string]: string } -- item -> área de quem trabalha nele
for _, a in Progresso.AREAS do
	if a.item then
		Progresso.daMaquina[a.item] = a.area
	end
end

-- A segunda ferramenta igual tem o seu próprio funcionário: a área é a do item com "2" no fim ("oven2"), e também vai
-- para o salvamento. O caixa é um só. `base` = a área da primeira.
Progresso.TODAS = table.clone(Progresso.AREAS) :: { any }
for _, a in Progresso.AREAS do
	if a.item and a.area ~= "salon" then
		table.insert(Progresso.TODAS, { area = a.area .. "2", item = a.item, icone = a.icone, base = a.area })
	end
end
function Progresso.base(area: string): string
	return (string.gsub(area, "2$", ""))
end
-- Alguém trabalha numa das duas?
function Progresso.alguem(equipe: Niveis, area: string): boolean
	return equipe[area] ~= nil or equipe[area .. "2"] ~= nil
end
-- "oven" ou, se este é o segundo forno do lote, "oven2". O segundo é o que foi posto por último.
function Progresso.lugar(objetos: { [string]: any }, uid: string): string
	local id = objetos[uid].id
	if Progresso.daMaquina[id] and id ~= "checkout" then
		for outro, o in objetos do
			if o.id == id and tonumber(outro) < tonumber(uid) then
				return id .. "2"
			end
		end
	end
	return id
end

-- a posição de cada uma em Numeros.postoFator; o caixa tem conta própria (Progresso.atender)
Progresso.POSTOS = { mill = 1, dough = 2, oven = 3, grinder = 4, fryer = 5, assembly = 6 } :: { [string]: number }
for _, a in Progresso.TODAS do
	Progresso.POSTOS[a.area] = Progresso.POSTOS[a.base or a.area]
end
local JUNTOS = { 2, 2, 4, 4, 6, 8, 8, 12, 12, 16 } -- quantos faz de uma vez em cada nível, no forno e na fritadeira
local UM_POR_VEZ = { grinder = true, assembly = true }

-- Segundos do funcionário para cada unidade, e quantas ele faz de uma vez.
function Progresso.posto(area: string, nivel: number): number
	return Numeros.postoSegundos[math.clamp(nivel, 1, #Numeros.postoSegundos)] * Numeros.postoFator[Progresso.POSTOS[area]]
end
function Progresso.juntos(area: string, nivel: number): number
	local n = JUNTOS[math.clamp(nivel, 1, #JUNTOS)]
	return if UM_POR_VEZ[Progresso.base(area)] then math.ceil(n / 4) else n
end

-- Segundos por unidade sem funcionário, só nas máquinas que contam tempo sozinhas.
Progresso.SEM_NINGUEM = { oven = Numeros.segundosForno / Numeros.fornoLote, grinder = Numeros.moedorSegundos, fryer = Numeros.segundosFritar / Numeros.fritaLote } :: { [string]: number }

-- A máquina ganha peças novas (Level2 a Level4 no molde) conforme o nível de quem trabalha nela.
function Progresso.aparencia(nivel: number?): number
	return if not nivel or nivel < 4 then 1 elseif nivel < 7 then 2 elseif nivel < 10 then 3 else 4
end

function Progresso.contratados(equipe: Niveis): number
	local n = 0
	for _, a in Progresso.TODAS do
		n += if equipe[a.area] then 1 else 0
	end
	return n
end

-- Contratar mais um: preço e fama. Paga uma vez só. O primeiro de cada ferramenta tem sempre o mesmo preço; o segundo
-- da mesma ferramenta custa mais [Dono]. Sem `area`, é o primeiro de uma ferramenta qualquer.
function Progresso.contratar(equipe: Niveis, area: string?): { preco: number, fama: number }?
	if area and Progresso.alguem(equipe, Progresso.base(area)) then
		return { preco = Numeros.segundoPreco, fama = Numeros.segundaFama }
	end
	local n = 1
	for _, a in Progresso.AREAS do
		n += if Progresso.alguem(equipe, a.area) then 1 else 0
	end
	return if Numeros.contratarPreco[n] then { preco = Numeros.contratarPreco[n], fama = Numeros.contratarFama[n] } else nil
end

-- Subir o nível de quem já trabalha, ou nil no nível máximo.
function Progresso.treinar(equipe: Niveis, area: string): { preco: number, fama: number, para: number }?
	local n = equipe[area]
	if not n or not Numeros.funcPrecos[n] then
		return nil
	end
	for fase, maximo in Numeros.funcNivelPorFama do
		if maximo > n then
			return { preco = Numeros.funcPrecos[n], fama = fase - 1, para = n + 1 }
		end
	end
	return nil
end

function Progresso.carga(nivel: number): number
	return Numeros.funcCarrega[math.clamp(nivel, 1, #Numeros.funcCarrega)]
end
function Progresso.rapidez(nivel: number): number
	return 1 + Numeros.funcVelocidade / 100 * (nivel - 1)
end

-- Segundos do caixa para entregar um pedido de `n` hambúrgueres.
Progresso.PEDIDO = 2.5 -- pessoas por grupo, em média
function Progresso.atender(nivel: number, n: number): number
	return (Numeros.caixaPedido + Numeros.caixaLanche * n) / Progresso.rapidez(nivel)
end

-- O tempo que o cartão mostra de quem fica numa máquina: cada unidade ou, no caixa, cada pedido.
function Progresso.porUnidade(area: string, nivel: number): number
	return if Progresso.POSTOS[area] then Progresso.posto(area, nivel) else Progresso.atender(nivel, Progresso.PEDIDO)
end

-- O funcionário do Gado compra bezerros sozinho a partir desta fama, e nunca deixa menos que isto no caixa.
Progresso.FAMA_BEZERRO, Progresso.RESERVA = Numeros.comprarBoiFama, 100

------------------------------------------------------------------ skills do personagem

Progresso.XP_POR_ITEM = 8 -- Strength: cada item entregue
Progresso.XP_POR_STUD = 1 -- Agility: cada stud andado entre um trabalho e outro
Progresso.STUDS_MAXIMO = 60 -- por trabalho: passear longe não conta

-- XP somado na vida -> nível, XP dentro do nível e quanto o nível pede.
function Progresso.skill(xp: number): (number, number, number)
	local nivel, pede = 1, Numeros.xpPrimeiroNivel
	while nivel < Numeros.nivelMaximo and xp >= pede do
		xp -= pede
		pede *= 1 + Numeros.xpAumento / 100
		nivel += 1
	end
	return nivel, if nivel == Numeros.nivelMaximo then pede else xp, pede
end

function Progresso.carrega(xpForca: number): number
	return Numeros.jogCarregaInicial + (Progresso.skill(xpForca) - 1) // Numeros.forcaNiveisPorItem
end
function Progresso.andar(xpAgilidade: number): number
	return 16 * (1 + Numeros.agilidadePorNivel / 100 * (Progresso.skill(xpAgilidade) - 1))
end

return Progresso
