-- Ranking da praça: geral (dinheiro ganho na vida) e da semana, por faixa de fama. Só contas: servidor e aparelho usam as mesmas.
local RegrasRanking = {
	nome = "ranking", -- a chave no salvamento (d.extra.ranking): nunca mude
	IDS = {},
	TEXTOS = {
		["ranking.fame"] = { en = "FAME {a} TO {b}", pt = "FAMA {a} A {b}" },
		["ranking.life"] = { en = "ALL THE MONEY YOU EVER MADE", pt = "TODO O DINHEIRO QUE VOCÊ JÁ GANHOU" },
		["ranking.empty"] = { en = "Nobody yet. Be the first!", pt = "Ninguém ainda. Seja o primeiro!" },
		["ranking.you"] = { en = "You", pt = "Você" },
	},
}

RegrasRanking.LINHAS = 10
RegrasRanking.FAIXAS = 5 -- fama 0, 1, 2, 3 e 4 ou mais

-- Do que veio da nuvem (ou nil): a semana contada, quanto já tinha ganho quando ela começou, e a faixa onde gravou.
function RegrasRanking.ler(v: any): any
	v = if type(v) == "table" then v else {}
	local function numero(x: any): number
		return if type(x) == "number" and x == x then math.floor(math.clamp(x, 0, 1e12)) else 0
	end
	return { semana = numero(v.semana), base = numero(v.base), faixa = math.min(numero(v.faixa), RegrasRanking.FAIXAS - 1) }
end

-- Semanas desde 5 de janeiro de 1970, uma segunda-feira: cada uma começa na segunda, 00:00 UTC.
function RegrasRanking.semana(agora: number): number
	return (math.floor(agora) - 4 * 86400) // (7 * 86400)
end

-- Virou a semana (ou nunca contou): começa do zero a partir do que já tem.
function RegrasRanking.virar(r: any, ganho: number, agora: number)
	local semana = RegrasRanking.semana(agora)
	if r.semana ~= semana then
		r.semana, r.base = semana, math.floor(ganho)
	end
end
function RegrasRanking.daSemana(r: any, ganho: number): number
	return math.max(0, math.floor(ganho - r.base))
end

function RegrasRanking.faixa(fama: number): number
	return math.clamp(math.floor(fama + 1e-6), 0, RegrasRanking.FAIXAS - 1)
end

-- Junta o que veio da nuvem com quem está no servidor, que é mais novo, do maior para o menor.
-- `nuvem` e `aqui`: { { id, valor } }. `sair` = ids que mudaram de faixa e não contam mais aqui.
function RegrasRanking.juntar(nuvem: { any }, aqui: { any }, sair: { [number]: boolean }?): { any }
	local lista, visto = {}, {}
	for _, fonte in { aqui, nuvem } do
		for _, q in fonte do
			if not visto[q.id] and q.valor > 0 and not (fonte == nuvem and sair and sair[q.id]) then
				visto[q.id] = true
				table.insert(lista, { id = q.id, valor = q.valor })
			end
		end
	end
	table.sort(lista, function(a, b)
		return if a.valor ~= b.valor then a.valor > b.valor else a.id < b.id
	end)
	return lista
end

-- "$950", "$12,340", "$1.25M": cabe na linha e se lê de longe
function RegrasRanking.dinheiro(v: number): string
	v = math.floor(v)
	for _, q in { { 1e9, "B" }, { 1e6, "M" } } do
		if v >= q[1] then
			return string.format("$%.2f%s", math.floor(v / q[1] * 100) / 100, q[2])
		end
	end
	return "$" .. (tostring(v):reverse():gsub("(%d%d%d)(%d)", "%1,%2"):reverse())
end

return RegrasRanking
