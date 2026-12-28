-- A forma do telhado, feita sozinha a partir dos quadrados de 4x4 que a criança cobriu (cliente e servidor usam a mesma conta).
-- Funciona em casa quadrada, comprida, em L, T ou U. O jeito do telhado vale para a casa toda e cabe num texto curto,
-- guardado no atributo "Jeito" da pasta da casa: modelo|altura|telha|cor|beiral|lado (ex.: "casinha|2|telha|5|1|0").
--   cor e beiral: número da paleta (0 = cor natural); lado: 0 a 3 (para onde o Moderno sobe; ímpar vira a Casinha de lado).
-- Como a conta é feita: a casa vira uma malha de 2 studs; cada quadradinho sabe a altura dos seus 4 cantos (em degraus inteiros);
-- depois tudo o que dá é juntado em poucas cunhas grandes.
local Catalogo = require(game:GetService("ReplicatedStorage"):WaitForChild("CatalogoMoveis"))
local Forma = {}
local U = 2 -- malha (studs); a beirada passa U da parede
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

Forma.MODELOS = {
	{ id = "classico", nome = "Clássico", desc = "Cai para os quatro lados" },
	{ id = "casinha", nome = "Casinha", desc = "Com a ponta na frente", vira = true },
	{ id = "moderno", nome = "Moderno", desc = "Cai para um lado só", vira = true },
	{ id = "reto", nome = "Reto", desc = "Plano, com mureta", plano = true },
	{ id = "castelo", nome = "Castelo", desc = "Com dentes de castelo", plano = true },
}
Forma.ALTURAS = { "Baixo", "Médio", "Alto" }
Forma.TELHAS = {
	{ id = "telha", nome = "Telha", material = Enum.Material.RoofShingles, cor = rgb(214, 92, 84) },
	{ id = "barro", nome = "Barro", material = Enum.Material.ClayRoofTiles, cor = rgb(226, 128, 88) },
	{ id = "madeira", nome = "Madeira", material = Enum.Material.WoodPlanks, cor = rgb(186, 132, 82) },
}
local MODELO, TELHA = {}, {}
for _, m in ipairs(Forma.MODELOS) do MODELO[m.id] = m end
for _, t in ipairs(Forma.TELHAS) do TELHA[t.id] = t end
Forma.modelo, Forma.telha = MODELO, TELHA

-- quanto sobe por stud e a altura máxima, em cada altura (Baixo, Médio, Alto)
local SOBE = { classico = { 0.32, 0.55, 0.85 }, casinha = { 0.4, 0.65, 1 }, moderno = { 0.12, 0.22, 0.36 } }
local TETO = { classico = { 6, 10, 15 }, casinha = { 6.5, 10, 15 }, moderno = { 4, 7, 11 } }
local MURETA = { reto = { 0.4, 1.4, 2.8 }, castelo = { 0.9, 1.8, 3 } }

-- texto -> tabela sempre válida (o que vier errado vira o padrão)
function Forma.ler(s)
	local j = { m = "classico", a = 2, t = "telha", c = 0, b = 0, d = 0 }
	if type(s) ~= "string" or #s > 60 then return j end
	local p = s:split("|")
	local function cor(v) v = tonumber(v) return v and Catalogo.corValida(v) and v or 0 end
	if MODELO[p[1]] then j.m = p[1] end
	local a, d = tonumber(p[2]), tonumber(p[6])
	if a == 1 or a == 2 or a == 3 then j.a = a end
	if p[3] and TELHA[p[3]] then j.t = p[3] end
	j.c, j.b = cor(p[4]), cor(p[5])
	if d == 0 or d == 1 or d == 2 or d == 3 then j.d = d end
	return j
end
function Forma.escrever(j) return table.concat({ j.m, j.a, j.t, j.c, j.b, j.d }, "|") end
function Forma.limpar(s) return Forma.escrever(Forma.ler(s)) end
-- casa de antes desta versão: o tipo pago diz como era
function Forma.padrao(tipo) return tipo == "Simples" and "classico|2|madeira|0|0|0" or "classico|2|telha|0|0|0" end
-- a casa girou meia volta (rua do outro lado)
function Forma.meiaVolta(s)
	local j = Forma.ler(s)
	j.d = (j.d + 2) % 4
	return Forma.escrever(j)
end

function Forma.corTelhado(j)
	if j.c > 0 then return Catalogo.cor(j.c) end
	return MODELO[j.m].plano and rgb(222, 214, 200) or TELHA[j.t].cor
end
function Forma.corBeiral(j)
	if j.b > 0 then return Catalogo.cor(j.b) end
	return j.m == "castelo" and rgb(206, 204, 216) or rgb(252, 250, 245)
end

local function ch(i, k) return i * 4096 + k end

-- op: quadrados = { { x =, z = } } (canto menor de cada 4x4), y = alto da parede, jeito = texto ou tabela, pai,
--     beirada = false quando os quadrados já passam da parede; fantasma = { cor, transp } (prévia: não segura nem é tocada)
-- Devolve: quantas peças e a altura do ponto mais alto.
function Forma.montar(op)
	local quadrados, pai = op.quadrados, op.pai
	if #quadrados == 0 then return 0, op.y end
	local j = type(op.jeito) == "table" and op.jeito or Forma.ler(op.jeito)
	local plano = MODELO[j.m].plano
	local cor, corB = Forma.corTelhado(j), Forma.corBeiral(j)
	local material = plano and Enum.Material.SmoothPlastic or TELHA[j.t].material
	local corOitao = j.b > 0 and corB:Lerp(Color3.new(1, 1, 1), 0.3) or rgb(250, 240, 222)
	local quantas, HP = 0, math.pi / 2
	local function por(p, nome, c, m, sombra)
		p.Name, p.Anchored = nome, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if op.fantasma then
			p.Color, p.Transparency, p.Material = op.fantasma.cor, op.fantasma.transp, Enum.Material.SmoothPlastic
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		else
			p.Color, p.Material, p.CanTouch, p.CastShadow = c, m or Enum.Material.SmoothPlastic, false, sombra == true
		end
		if nome ~= "Vidro" then p:SetAttribute("Cor", nome == "Agua" and "primaria" or "secundaria") end -- a prévia do Pintar usa
		if nome == "Oitao" then p:SetAttribute("Tom", 0.3) end
		p.Parent = pai
		quantas += 1
		return p
	end

	-- 1) malha: casa = quadradinhos cobertos; dentro = com a beirada em volta
	local ox, oz = quadrados[1].x, quadrados[1].z
	local casa, dentro = {}, {}
	local i0, i1, k0, k1 = math.huge, -math.huge, math.huge, -math.huge
	local b = op.beirada == false and 0 or 1
	for _, q in ipairs(quadrados) do
		local a, c = math.round((q.x - ox) / U), math.round((q.z - oz) / U)
		for i = a - b, a + 1 + b do for k = c - b, c + 1 + b do
			dentro[ch(i, k)] = true
			i0, i1, k0, k1 = math.min(i0, i), math.max(i1, i), math.min(k0, k), math.max(k1, k)
		end end
		for i = a, a + 1 do for k = c, c + 1 do casa[ch(i, k)] = true end end
	end

	-- lados de fora: fn(ini, fim, linha, eixo, fora) para cada trecho reto da borda
	local function bordas(fn)
		for _, s in ipairs({ -1, 1 }) do
			for k = k0, k1 do
				local ini
				for i = i0, i1 + 1 do
					local borda = dentro[ch(i, k)] and not dentro[ch(i, k + s)]
					if borda and not ini then ini = i end
					if ini and not borda then fn(ini, i, k + (s > 0 and 1 or 0), "x", s) ini = nil end
				end
			end
			for i = i0, i1 do
				local ini
				for k = k0, k1 + 1 do
					local borda = dentro[ch(i, k)] and not dentro[ch(i + s, k)]
					if borda and not ini then ini = k end
					if ini and not borda then fn(ini, k, i + (s > 0 and 1 or 0), "z", s) ini = nil end
				end
			end
		end
	end
	-- peça comprida encostada na borda: u0 a u1 (malha), y do centro, alto, grosso, quanto passa para fora
	local function regua(nome, u0, u1, linha, eixo, s, y, alto, grosso, fora, sobra, c, m)
		local p = Instance.new("Part")
		local comp, meio, l = (u1 - u0) * U + sobra, (u0 + u1) / 2 * U, linha * U + s * (fora - grosso / 2)
		p.Size = eixo == "x" and Vector3.new(comp, alto, grosso) or Vector3.new(grosso, alto, comp)
		p.CFrame = eixo == "x" and CFrame.new(ox + meio, y, oz + l) or CFrame.new(ox + l, y, oz + meio)
		return por(p, nome, c, m)
	end

	-- ===== Reto e Castelo =====
	if plano then
		local feito = {}
		for i = i0, i1 do for k = k0, k1 do
			if dentro[ch(i, k)] and not feito[ch(i, k)] then
				local li, lk = 1, 1
				local function livre(a, c) return dentro[ch(a, c)] and not feito[ch(a, c)] end
				while livre(i, k + lk) do lk += 1 end
				while true do
					local cheia = true
					for c = k, k + lk - 1 do if not livre(i + li, c) then cheia = false break end end
					if not cheia then break end
					li += 1
				end
				for a = i, i + li - 1 do for c = k, k + lk - 1 do feito[ch(a, c)] = true end end
				local p = Instance.new("Part")
				p.Size = Vector3.new(li * U, 0.6, lk * U)
				p.CFrame = CFrame.new(ox + (i + li / 2) * U, op.y + 0.3, oz + (k + lk / 2) * U)
				por(p, "Agua", cor, material, true)
			end
		end end
		local m = MURETA[j.m][j.a]
		local alto = op.y + 0.6 + m
		bordas(function(u0, u1, linha, eixo, s)
			regua("Beirada", u0, u1, linha, eixo, s, op.y - 0.25 + (m + 0.85) / 2, m + 0.85, 0.8, 0.12, 0.24, corB)
			if j.m == "reto" then
				if m > 1 then regua("Beirada", u0, u1, linha, eixo, s, alto + 0.14, 0.28, 1.2, 0.3, 0.6, corB:Lerp(Color3.new(1, 1, 1), 0.35)) end
				return
			end
			local comp = (u1 - u0) * U
			local n = math.max(2, math.floor(comp / 4 + 0.5) + 1) -- dentes: um em cada ponta, o resto dividido por igual
			for x = 1, n do
				local meio = 1 + (comp - 2) * (x - 1) / (n - 1) -- em studs, a partir da ponta
				regua("Beirada", u0 + (meio - 1) / U, u0 + (meio + 1) / U, linha, eixo, s, alto + 0.7, 1.4, 0.8, 0.12, 0.2, corB)
			end
		end)
		return quantas, alto + (j.m == "castelo" and 1.4 or 0.3)
	end

	-- 2) altura dos 4 cantos de cada quadradinho (em degraus): A = (i, k), B = (i+1, k), C = (i, k+1), D = (i+1, k+1)
	local A, B, C, D = {}, {}, {}, {}
	local maior = 1
	if j.m == "classico" then -- sobe conforme se afasta da beirada
		local niv = {}
		for i = i0, i1 do for k = k0, k1 do
			if dentro[ch(i, k)] then niv[ch(i, k)] = 1 + math.min(niv[ch(i - 1, k)] or 0, niv[ch(i - 1, k - 1)] or 0, niv[ch(i - 1, k + 1)] or 0, niv[ch(i, k - 1)] or 0) end
		end end
		for i = i1, i0, -1 do for k = k1, k0, -1 do
			local c = ch(i, k)
			if dentro[c] then niv[c] = math.min(niv[c], 1 + math.min(niv[ch(i + 1, k)] or 0, niv[ch(i + 1, k + 1)] or 0, niv[ch(i + 1, k - 1)] or 0, niv[ch(i, k + 1)] or 0)) end
		end end
		local function alt(i, k) return math.min(niv[ch(i - 1, k - 1)] or 0, niv[ch(i, k - 1)] or 0, niv[ch(i - 1, k)] or 0, niv[ch(i, k)] or 0) end
		for i = i0, i1 do for k = k0, k1 do
			local c = ch(i, k)
			if dentro[c] then A[c], B[c], C[c], D[c] = alt(i, k), alt(i + 1, k), alt(i, k + 1), alt(i + 1, k + 1) end
		end end
	elseif j.m == "moderno" then -- um plano só
		local function f(i, k) return j.d == 0 and k1 + 1 - k or j.d == 1 and i - i0 or j.d == 2 and k - k0 or i1 + 1 - i end
		for i = i0, i1 do for k = k0, k1 do
			local c = ch(i, k)
			if dentro[c] then A[c], B[c], C[c], D[c] = f(i, k), f(i + 1, k), f(i, k + 1), f(i + 1, k + 1) end
		end end
	else -- casinha: cada parte comprida da casa ganha a sua cumeeira; onde se encontram, vale a mais alta
		local function cheia(x0, x1, k) for i = x0, x1 do if not casa[ch(i, k)] then return false end end return true end
		for za = k0, k1 do
			local coluna = {}
			for i = i0, i1 do coluna[i] = true end
			for zb = za, k1 do
				local x0
				for i = i0, i1 + 1 do
					coluna[i] = coluna[i] and casa[ch(i, zb)] or false
					if coluna[i] and not x0 then x0 = i end
					if x0 and not coluna[i] then
						local xb = i - 1
						if not cheia(x0, xb, za - 1) and not cheia(x0, xb, zb + 1) then -- retângulo que não dá para aumentar
							local r0, r1, s0, s1 = x0 - b, xb + 1 + b, za - b, zb + 1 + b
							local deFrente = s1 - s0 >= r1 - r0 -- cumeeira no comprido; quadrada: ponta para a frente
							if j.d % 2 == 1 then deFrente = not deFrente end
							local function f(p, q) return deFrente and math.min(p - r0, r1 - p) or not deFrente and math.min(q - s0, s1 - q) or 0 end
							for p = r0, r1 - 1 do for q = s0, s1 - 1 do
								local c = ch(p, q)
								A[c], B[c] = math.max(A[c] or 0, f(p, q)), math.max(B[c] or 0, f(p + 1, q))
								C[c], D[c] = math.max(C[c] or 0, f(p, q + 1)), math.max(D[c] or 0, f(p + 1, q + 1))
							end end
						end
						x0 = nil
					end
				end
			end
		end
	end
	for c in pairs(dentro) do maior = math.max(maior, A[c], B[c], C[c], D[c]) end
	local passo = math.min(SOBE[j.m][j.a] * U, TETO[j.m][j.a] / maior) -- casa grande: mais deitado, nunca alto demais
	local base = op.y + math.clamp(0.62 - passo, -1, -0.05) -- em cima da parede passa um pouco dela (a coluna da quina não fura)

	-- 3) peças: junta tudo o que dá em cunhas grandes
	local feito = {}
	local function peca(classe, giro, i, k, li, lk, h, n)
		local p = Instance.new(classe)
		local deLado = math.abs(math.sin(giro)) > 0.5
		local x, z = li * U, lk * U
		p.Size = Vector3.new(deLado and z or x, math.max(n * passo, 0.2), deLado and x or z)
		p.CFrame = CFrame.new(ox + (i + li / 2) * U, base + h * passo + p.Size.Y / 2 - (n == 0 and 0.2 or 0), oz + (k + lk / 2) * U) * CFrame.Angles(0, giro, 0)
		return por(p, "Agua", cor, material, true)
	end
	local function marca(i, k, li, lk) for a = i, i + li - 1 do for c = k, k + lk - 1 do feito[ch(a, c)] = true end end end
	-- os quadradinhos de a0..a1 x c0..c1 (contados a partir de i, k) seguem a função f nos cantos?
	local function segue(i, k, a0, a1, c0, c1, f)
		for a = a0, a1 do for e = c0, c1 do
			local c = ch(i + a, k + e)
			if not dentro[c] or feito[c] or A[c] ~= f(a, e) or B[c] ~= f(a + 1, e) or C[c] ~= f(a, e + 1) or D[c] ~= f(a + 1, e + 1) then return false end
		end end
		return true
	end
	local GIRO_QUINA = { ["1,-1"] = 0, ["-1,-1"] = HP, ["-1,1"] = math.pi, ["1,1"] = -HP } -- a peça tem o alto em (+x, -z)
	local LADOS = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
	local porAltura = {}
	for i = i0, i1 do for k = k0, k1 do
		local c = ch(i, k)
		if dentro[c] then
			local h = math.min(A[c], B[c], C[c], D[c])
			porAltura[h] = porAltura[h] or {}
			table.insert(porAltura[h], { i, k })
		end
	end end
	-- quinas (para fora) e vales (para dentro): cada bloco cresce a partir do canto baixo, o maior possível
	for h = 0, maior do
		for _, q in ipairs(porAltura[h] or {}) do
			local i, k = q[1], q[2]
			for _, s in ipairs(LADOS) do
				for _, junta in ipairs({ math.min, math.max }) do
					if feito[ch(i, k)] then break end
					-- u, v = passos a partir do canto baixo, para o lado que sobe
					local function serve(u, v) -- o quadradinho (u, v) do bloco
						local a, e = s[1] > 0 and i + u or i - u, s[2] > 0 and k + v or k - v
						local c = ch(a, e)
						if not dentro[c] or feito[c] then return false end
						local function f(x, y) return h + junta(s[1] > 0 and x - i or i + 1 - x, s[2] > 0 and y - k or k + 1 - y) end
						return A[c] == f(a, e) and B[c] == f(a + 1, e) and C[c] == f(a, e + 1) and D[c] == f(a + 1, e + 1)
					end
					local n = 0
					while true do
						local ok = true
						for x = 0, n do if not serve(n, x) or not serve(x, n) then ok = false break end end
						if not ok then break end
						n += 1
					end
					if n > 0 then
						local a, e = s[1] > 0 and i or i - n + 1, s[2] > 0 and k or k - n + 1
						if junta == math.min then
							peca("CornerWedgePart", GIRO_QUINA[s[1] .. "," .. s[2]], a, e, n, n, h, n)
						else
							peca("WedgePart", s[1] > 0 and HP or -HP, a, e, n, n, h, n)
							peca("WedgePart", s[2] > 0 and 0 or math.pi, a, e, n, n, h, n)
						end
						marca(a, e, n, n)
					end
				end
			end
		end
	end
	-- rampas e topos retos. A cunha sobe para +Z; girada: 0 = +Z, pi = -Z, HP = +X, -HP = -X
	local RAMPA = { { 0, 0, 1 }, { math.pi, 0, -1 }, { HP, 1, 0 }, { -HP, -1, 0 } }
	for i = i0, i1 do for k = k0, k1 do
		local c0 = ch(i, k)
		if dentro[c0] and not feito[c0] then
			local h0 = A[c0]
			for _, r in ipairs(RAMPA) do
				local function f(a, e) return h0 + r[2] * a + r[3] * e end
				if segue(i, k, 0, 0, 0, 0, f) then
					local li, lk = 1, 1
					local function paraI() while segue(i, k, li, li, 0, lk - 1, f) do li += 1 end end
					local function paraK() while segue(i, k, 0, li - 1, lk, lk, f) do lk += 1 end end
					if r[2] ~= 0 then paraI() paraK() else paraK() paraI() end
					local n = r[2] ~= 0 and li or lk
					peca("WedgePart", r[1], i, k, li, lk, (r[2] < 0 or r[3] < 0) and h0 - n or h0, n)
					marca(i, k, li, lk)
					break
				end
			end
			if not feito[c0] then -- reto (ou, se nada servir, um bloquinho na altura mais baixa)
				local function f() return h0 end
				local li, lk = 1, 1
				if segue(i, k, 0, 0, 0, 0, f) then
					while segue(i, k, li, li, 0, 0, f) do li += 1 end
					while segue(i, k, 0, li - 1, lk, lk, f) do lk += 1 end
				else h0 = math.min(A[c0], B[c0], C[c0], D[c0]) end
				peca("Part", 0, i, k, li, lk, h0, 0)
				marca(i, k, li, lk)
			end
		end
	end end

	-- 4) lados em pé (o triângulo da Casinha, os lados do Moderno), com ripa na inclinação e janelinha redonda
	-- cada linha da malha: trechos { u, n, a, sobe } = começa em u, n quadradinhos, altura a, sobe (-1, 0 ou 1) por quadradinho
	local function linhaEmPe(u0, u1, pega, linha, eixo, s)
		local trechos, t = {}, nil
		for u = u0, u1 do
			local a, e, solto = pega(u) -- altura nas duas pontas; solto = do lado de fora da casa
			if a and t and t.solto == solto and t.sobe == e - a and t.a + t.n * t.sobe == a then t.n += 1
			else
				t = a and { u = u, n = 1, a = a, sobe = e - a, solto = solto } or nil
				if t then table.insert(trechos, t) end
			end
		end
		local function lugar(u, y, fora) -- ponto do mundo na linha
			local l = linha * U + s * fora
			return eixo == "x" and Vector3.new(ox + u * U, y, oz + l) or Vector3.new(ox + l, y, oz + u * U)
		end
		for x, r in ipairs(trechos) do
			local fim = r.a + r.n * r.sobe
			local baixo, alto = math.min(r.a, fim), math.max(r.a, fim)
			if baixo > 0 then regua("Oitao", r.u, r.u + r.n, linha, eixo, s, base + baixo * passo / 2 - 0.05, baixo * passo, 0.2, 0.1, 0, corOitao) end
			if alto > baixo then
				local w = Instance.new("WedgePart")
				w.Size = Vector3.new(0.2, (alto - baixo) * passo, r.n * U) -- fininho: a ripa cobre o alto dele; 0,05 mais baixo para nunca ficar no plano das telhas (senão as cores se misturam)
				local giro = eixo == "x" and (r.sobe > 0 and HP or -HP) or (r.sobe > 0 and 0 or math.pi)
				w.CFrame = CFrame.new(lugar(r.u + r.n / 2, base + (baixo + alto) / 2 * passo - 0.05, 0)) * CFrame.Angles(0, giro, 0)
				por(w, "Oitao", corOitao)
			end
			do -- a ripa vai também nos degraus de dentro, onde uma parte do telhado é mais alta que a outra
				local de, ate = lugar(r.u, base + r.a * passo, 0.12), lugar(r.u + r.n, base + fim * passo, 0.12)
				local ripa = Instance.new("Part")
				ripa.Size = Vector3.new(0.5, 0.6, (ate - de).Magnitude + 0.35)
				ripa.CFrame = CFrame.lookAt((de + ate) / 2 + Vector3.new(0, 0.08, 0), ate + Vector3.new(0, 0.08, 0))
				por(ripa, "Beirada", corB)
				local v = trechos[x + 1]
				if r.solto and v and r.sobe == 1 and v.sobe == -1 and v.u == r.u + r.n and r.a == 0 and fim * passo >= 3.2 then -- janelinha do sótão
					local raio = math.clamp(fim * passo * 0.17, 0.6, 1.4)
					for e, d in ipairs({ { raio * 2 + 0.6, 0.5, corB }, { raio * 2, 0.62, rgb(150, 212, 246) } }) do
						local disco = Instance.new("Part")
						disco.Shape = Enum.PartType.Cylinder
						disco.Size = Vector3.new(d[2], d[1], d[1])
						disco.CFrame = CFrame.new(lugar(v.u, base + fim * passo * 0.42, 0)) * CFrame.Angles(0, eixo == "x" and HP or 0, 0)
						por(disco, e == 1 and "Beirada" or "Vidro", d[3])
					end
				end
			end
		end
	end
	if j.m ~= "classico" then
		for k = k0, k1 do
			linhaEmPe(i0, i1 + 1, function(i)
				local c, v = ch(i, k), ch(i, k - 1)
				if dentro[c] and (A[c] > (C[v] or 0) or B[c] > (D[v] or 0)) then return A[c], B[c], not dentro[v] end
			end, k, "x", -1)
			linhaEmPe(i0, i1 + 1, function(i)
				local c, v = ch(i, k), ch(i, k + 1)
				if dentro[c] and (C[c] > (A[v] or 0) or D[c] > (B[v] or 0)) then return C[c], D[c], not dentro[v] end
			end, k + 1, "x", 1)
		end
		for i = i0, i1 do
			linhaEmPe(k0, k1 + 1, function(k)
				local c, v = ch(i, k), ch(i - 1, k)
				if dentro[c] and (A[c] > (B[v] or 0) or C[c] > (D[v] or 0)) then return A[c], C[c], not dentro[v] end
			end, i, "z", -1)
			linhaEmPe(k0, k1 + 1, function(k)
				local c, v = ch(i, k), ch(i + 1, k)
				if dentro[c] and (B[c] > (A[v] or 0) or D[c] > (C[v] or 0)) then return B[c], D[c], not dentro[v] end
			end, i + 1, "z", 1)
		end
	end

	-- 5) o beiral: uma tábua em cada lado reto
	bordas(function(u0, u1, linha, eixo, s) regua("Beirada", u0, u1, linha, eixo, s, base - 0.12, 0.62, 0.35, 0.2, 0.4, corB) end)
	return quantas, base + maior * passo
end

-- casinha de amostra para os cartões: paredes baixas e o telhado em cima
function Forma.amostra(jeito)
	local m, q = Instance.new("Model"), {}
	for x = -8, 4, 4 do for z = -8, 4, 4 do table.insert(q, { x = x, z = z }) end end
	local function p(tam, pos, c)
		local x = Instance.new("Part")
		x.Size, x.Position, x.Color, x.Anchored, x.Material, x.Parent = tam, pos, c, true, Enum.Material.SmoothPlastic, m
	end
	p(Vector3.new(16, 7, 16), Vector3.new(0, 3.5, 0), rgb(255, 238, 206))
	p(Vector3.new(3.4, 5, 0.4), Vector3.new(0, 2.5, -8.1), rgb(92, 158, 214))
	for _, x in ipairs({ -5, 5 }) do p(Vector3.new(2.8, 2.8, 0.4), Vector3.new(x, 3.6, -8.1), rgb(160, 218, 250)) end
	Forma.montar({ quadrados = q, y = 7, jeito = jeito, pai = m })
	return m
end

return Forma
