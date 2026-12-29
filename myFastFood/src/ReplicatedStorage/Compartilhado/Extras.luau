-- As novidades que se encaixam no jogo (amigos, entregas, veículos, ranking, objetos, eventos e robôs).
-- Cada uma tem três partes: Compartilhado/Regras<Nome> (só contas, servidor e aparelho), Servidor/Modulo<Nome>
-- (decide) e Cliente/Tela<Nome> (mostra). Aqui se juntam as regras; quem chama os módulos é Lotes e Jogo.
-- Uma Regras nunca pede Extras, Tarefas nem Textos: daria uma volta sem fim.
local Extras = {}

-- A ordem é a da seta (guiaAntes): a festa espera pouco, então vem antes de embalar para o delivery
Extras.NOMES = { "Amigos", "Eventos", "Entregas", "Veiculos", "Ranking", "Objetos", "Robos" }
Extras.LISTA = {} :: { any }
Extras.TAREFAS = {} :: { [string]: any } -- as de todas, para Tarefas.LISTA
Extras.LUGARES = {} :: { [string]: any } -- lugares fixos fora da planta: { x, z, alto } ou função(e) que devolve isso
Extras.ITENS = {} :: { [string]: any } -- o que mais se leva na mão: { icone }
Extras.TEXTOS = {} :: { [string]: any }
Extras.doId = {} :: { [string]: any } -- id de lugar fixo ou do Catalogo -> a regra que diz o que se faz ali

local function juntar(para: any, de: any?, regra: any?)
	for chave, valor in de or {} do
		assert(para[chave] == nil, "repetido em Extras: " .. chave)
		para[chave] = regra or valor
	end
end
for _, nome in Extras.NOMES do
	local regra = require(script.Parent:WaitForChild("Regras" .. nome))
	table.insert(Extras.LISTA, regra)
	juntar(Extras.TAREFAS, regra.LISTA)
	juntar(Extras.LUGARES, regra.LUGARES)
	juntar(Extras.ITENS, regra.ITENS)
	juntar(Extras.TEXTOS, regra.TEXTOS)
	juntar(Extras.doId, regra.LUGARES, regra)
	for _, id in regra.IDS or {} do
		juntar(Extras.doId, { [id] = true }, regra)
	end
end

return Extras
