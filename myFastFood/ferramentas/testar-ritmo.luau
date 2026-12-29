-- Confere que a cozinha dá conta do salão e de todos os veículos do delivery que cada fama libera.
-- Quantos hambúrgueres por minuto a equipe recomendada faz em cada fama, com pedidos sem fim, e onde trava.
--   lune run ferramentas/testar-ritmo.luau 4   (a fama; sem número, as três)
local process = require("@lune/process")
local B = require("./teste-base")
local Planta, Numeros, Progresso = B.carregar("Planta"), B.carregar("Numeros"), B.carregar("Progresso")

local MINUTOS, ESPERA = 16, 6
local FAMAS = { 2, 3, 4 }

local function medir(fama)
	local p = Planta.inicial()
	for _, q in { { -42, -10 }, { -26, -10 }, { -42, 6 }, { -26, 6 }, { -42, -26 }, { 30, -10 }, { 46, -10 }, { 30, -26 }, { 46, -26 } } do
		Planta.por(p, "table", q[1], q[2], 0)
	end
	local equipe, niveis = {}, {}
	for _, a in Progresso.AREAS do
		equipe[a.area] = Numeros.funcNivelPorFama[fama + 1]
	end
	for _, m in Progresso.MELHORIAS do
		niveis[m.chave] = 1
		for i, f in Numeros[m.chave .. "Fama"] do
			if f <= fama then
				niveis[m.chave] = i + 1
			end
		end
	end
	local t = 1000
	local r = B.restaurante(p, t, { fama = fama, dinheiro = 1e7, equipe = equipe, niveis = niveis, bezerros = true })
	local k, antes, servidos, soma, vezes, faz = r.c.e.k, 0, 0, {}, 0, {}
	local levou, zero = 0, {}
	for i = 1, MINUTOS * 600 do
		t += 0.1
		r.passo(t)
		levou += r.c:pegarLanches(math.max(0, k.lanches - 10)) -- o delivery leva o que sobra do salão
		if i == ESPERA * 600 then
			antes, servidos, levou = k.feitos, r.s.servidos, 0
		elseif i > ESPERA * 600 and i % 10 == 0 then
			vezes += 1
			for nome, n in k do
				if type(n) == "number" then
					soma[nome] = (soma[nome] or 0) + n
				end
			end
			for _, nome in { "cru", "doca", "moi" } do
				zero[nome] = (zero[nome] or 0) + (if k[nome] == 0 then 1 else 0)
			end
			for chave, v in r.c.e do
				if type(v) == "table" and v.u then
					local pronto = 0
					for _, q in v.u do
						pronto += if q == 0 then 1 else 0
					end
					soma["pronto_" .. v.t] = (soma["pronto_" .. v.t] or 0) + pronto
				elseif type(v) == "table" and v.bois then
					soma.bois = (soma.bois or 0) + #v.bois
					soma.cocho = (soma.cocho or 0) + v.milho
				end
			end
			for area, w in r.t.gente do
				local nome = area .. ":" .. (if w.tarefa then w.tarefa[1] else "PARADO") .. (if w.ate then "*" else "")
				faz[nome] = (faz[nome] or 0) + 1
			end
		end
	end
	local min = MINUTOS - ESPERA
	print(string.format("fama %d (equipe %d): %.1f/min; salão %.1f, sobra p/ delivery %.1f", fama, equipe.oven, (k.feitos - antes) / min, (r.s.servidos - servidos) / min, levou / min))
	local pedem = 0
	for i, n in Numeros.veiculoPedidos do
		pedem += if Numeros.veiculoFama[i] <= fama then n else 0
	end
	B.confere(`fama {fama}: sobra para os veículos`, levou / min >= pedem, `{levou / min} por minuto, eles pedem {pedem}`)
	local lista = {}
	for _, nome in { "pronto_trigo", "trigo", "massa", "pronta", "pao", "pronto_milho", "cocho", "bois", "frig", "doca", "cru", "moida", "fritas", "lanches" } do
		table.insert(lista, string.format("%s %.0f", nome, (soma[nome] or 0) / vezes))
	end
	print("  estoque médio: " .. table.concat(lista, ", "))
	print(string.format("  tempo vazio: doca %.0f%%, carne no moedor %.0f%%, moedor parado %.0f%%", zero.doca / vezes * 100, zero.cru / vezes * 100, zero.moi / vezes * 100))
	local nomes = {}
	for nome in faz do
		table.insert(nomes, nome)
	end
	table.sort(nomes)
	for i, nome in nomes do
		nomes[i] = string.format("%s %.0f%%", nome, faz[nome] / vezes * 100)
	end
	print("  " .. table.concat(nomes, ", "))
end

local qual = tonumber(process.args[1])
for _, fama in FAMAS do
	if not qual or qual == fama then
		medir(fama)
	end
end
B.fim()
