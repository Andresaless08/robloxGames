--!nonstrict
-- Idioma do jogador e tradução dos textos.
-- O texto em português é a chave. `TextosEn` (gerado do CSV) diz o inglês de cada um.
-- Textos com valores que mudam usam `{nome}` na chave e na tradução: "Dia {n}" -> "Day {n}"
-- (a chave vira um padrão; os valores achados entram na tradução, na ordem ou por `{1}`, `{2}`).
-- Sem tradução, devolve o português: nunca fica texto vazio.

local Players = game:GetService("Players")

local EN: { [string]: string } = require(script.Parent.TextosEn)

local Textos = {}

export type Idioma = "pt" | "en"

local exatos: { [string]: string } = {}
local maiusculas: { [string]: string } = {}
local modelos: { { padrao: string, en: string, peso: number } } = {}
local cache: { [string]: string | boolean } = {}

local ACENTOS = {
	["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í",
	["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ü"] = "Ü", ["ç"] = "Ç",
}

local function maius(s: string): string
	local r = string.gsub(s, "\195[\128-\191]", function(c: string)
		return ACENTOS[c] or c
	end)
	return string.upper(r)
end

local function escapar(s: string): string
	return (string.gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

for pt, en in EN do
	if en ~= "" then
		if string.find(pt, "{[^}]*}") then
			local padrao, pos, literal = "^", 1, 0
			while true do
				local a, b = string.find(pt, "{[^}]*}", pos)
				if not a then
					break
				end
				local trecho = string.sub(pt, pos, a - 1)
				literal += #trecho
				-- {n} só aceita número; qualquer outro nome aceita qualquer texto
				local nome = string.sub(pt, a + 1, b - 1)
				padrao ..= escapar(trecho) .. (if nome == "n" then "([%-%+]?%d[%d%.,]*)" else "(.-)")
				pos = b + 1
			end
			local resto = string.sub(pt, pos)
			literal += #resto
			padrao ..= escapar(resto) .. "$"
			table.insert(modelos, { padrao = padrao, en = en, peso = literal })
		else
			exatos[pt] = en
			maiusculas[maius(pt)] = maius(en)
		end
	end
end
-- o mais específico (mais texto fixo) primeiro
table.sort(modelos, function(a, b)
	return a.peso > b.peso
end)

local traduzirTexto: (string, boolean) -> string?

local function montar(en: string, achados: { string }): string
	local seq = 0
	return (string.gsub(en, "{([^}]*)}", function(nome: string)
		local n = tonumber(nome)
		if not n then
			seq += 1
			n = seq
		end
		local valor = achados[n] or ""
		return traduzirTexto(valor, true) or valor -- o que veio no lugar também pode ter tradução
	end))
end

function traduzirTexto(pt: string, completo: boolean): string?
	local achado: string? = exatos[pt] or maiusculas[pt]
	if not achado and string.match(pt, "^%l") then
		-- "milho" vale como "Milho" (e a tradução também começa em minúscula)
		local en = exatos[string.upper(string.sub(pt, 1, 1)) .. string.sub(pt, 2)]
		if en then
			achado = string.lower(string.sub(en, 1, 1)) .. string.sub(en, 2)
		end
	end
	if not achado then
		for _, m in modelos do
			local r = table.pack(string.match(pt, m.padrao))
			if r[1] ~= nil then
				achado = montar(m.en, r)
				break
			end
		end
	end
	-- texto em várias linhas ou com " • ": traduz cada pedaço
	if not achado and completo and (string.find(pt, "\n", 1, true) or string.find(pt, " • ", 1, true)) then
		local partes, algum = {}, false
		local i = 1
		while i <= #pt + 1 do
			local a1, b1 = string.find(pt, "\n", i, true)
			local a2, b2 = string.find(pt, " • ", i, true)
			local a, b = a1, b1
			if a2 and (not a1 or a2 < a1) then
				a, b = a2, b2
			end
			local pedaco = string.sub(pt, i, if a then a - 1 else #pt)
			local en = if pedaco == "" then nil else traduzirTexto(pedaco, false)
			if en then
				algum = true
			end
			table.insert(partes, en or pedaco)
			if a then
				table.insert(partes, string.sub(pt, a, b))
				i = b + 1
			else
				break
			end
		end
		if algum then
			achado = table.concat(partes)
		end
	end
	return achado
end

-- "pt" para contas em português (pt-br, pt-pt); inglês para todo o resto.
-- O atributo "Idioma" do jogador ("pt" ou "en") vale mais, para o botão de trocar na mão.
function Textos.idioma(jogador: Player?): Idioma
	local j = jogador or Players.LocalPlayer
	if not j then
		return "pt"
	end
	local escolhido = j:GetAttribute("Idioma")
	if escolhido == "pt" or escolhido == "en" then
		return escolhido
	end
	local local_ = string.lower(j.LocaleId)
	return if string.sub(local_, 1, 2) == "pt" or local_ == "" then "pt" else "en"
end

-- Devolve o inglês de um texto em português, ou nil se não houver tradução.
function Textos.emIngles(pt: string): string?
	local c = cache[pt]
	if c ~= nil then
		return if c == false then nil else c :: string
	end
	local achado = traduzirTexto(pt, true)
	if #pt <= 200 then
		cache[pt] = if achado then achado else false
	end
	return achado
end

function Textos.traduzir(pt: string, idioma: Idioma): string
	if idioma == "en" then
		return Textos.emIngles(pt) or pt
	end
	return pt
end

function Textos.t(pt: string, valores: { [string]: any }?, jogador: Player?): string
	local texto = Textos.traduzir(pt, Textos.idioma(jogador))
	if valores then
		texto = (string.gsub(texto, "{(%w+)}", function(nome: string)
			local v = valores[nome]
			if v == nil then
				return nil
			end
			return tostring(v)
		end))
	end
	return texto
end

return Textos
