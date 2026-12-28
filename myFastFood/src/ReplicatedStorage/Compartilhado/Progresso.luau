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

------------------------------------------------------------------ melhorias de campos, gado e máquinas

-- `chave` vai para o salvamento: nunca mude. `item` é o do Catalogo que ela melhora.
Progresso.MELHORIAS = {
	{ chave = "forno", item = "oven", icone = "forno" },
	{ chave = "frita", item = "fryer", icone = "frigideira" },
	{ chave = "moedor", item = "grinder", icone = "moedor" },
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

-- Quanto vale agora: pães por fornada, segundos por carne, trigos por campo...
function Progresso.valor(niveis: Niveis?, chave: string): number
	return Numeros[chave .. "Valores"][Progresso.nivel(niveis, chave)]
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

-- a área vai para o salvamento: nunca mude
Progresso.AREAS = {
	{ area = "salon", icone = "bandeja" },
	{ area = "kitchen", icone = "chefe" },
	{ area = "field", icone = "trigo" },
	{ area = "cattle", icone = "vaca" },
}

function Progresso.contratados(equipe: Niveis): number
	local n = 0
	for _, a in Progresso.AREAS do
		n += if equipe[a.area] then 1 else 0
	end
	return n
end

-- Contratar mais um (qualquer área): preço e fama. Paga uma vez só.
function Progresso.contratar(equipe: Niveis): { preco: number, fama: number }?
	local n = Progresso.contratados(equipe) + 1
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
