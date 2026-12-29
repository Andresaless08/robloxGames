--!native
--!optimize 2
-- Por onde as pessoas andam dentro de um lote, desviando de paredes e móveis.
-- Só contas, em medidas do lote. A grade vem de Planta.grade (quadradinhos de 1 stud).
local Catalogo = require(script.Parent:WaitForChild("Catalogo"))
local Mapa = require(script.Parent:WaitForChild("Mapa"))
local Planta = require(script.Parent:WaitForChild("Planta"))

local Caminho = {}

export type Ponto = { number } -- { x, z }
export type Metas = { [number]: boolean }

local L = Mapa.LOTE
local METADE = L / 2

local function celula(x: number, z: number): number?
	local a, b = math.floor(x + METADE), math.floor(z + METADE)
	return if a >= 0 and a < L and b >= 0 and b < L then b * L + a + 1 else nil
end
Caminho.celula = celula

local function centro(c: number): (number, number)
	return (c - 1) % L + 0.5 - METADE, (c - 1) // L + 0.5 - METADE
end
Caminho.centro = centro

-- Quadradinhos livres em volta de um retângulo, sem parede no meio.
local function emVolta(p: Planta.Dados, preso: { boolean }, x1, x2, z1, z2, alcance: number): Metas
	local metas = {}
	for a = math.max(0, math.floor(x1 + METADE - alcance)), math.min(L - 1, math.ceil(x2 + METADE + alcance) - 1) do
		for b = math.max(0, math.floor(z1 + METADE - alcance)), math.min(L - 1, math.ceil(z2 + METADE + alcance) - 1) do
			local c = b * L + a + 1
			if not preso[c] then
				local x, z = centro(c)
				local dx, dz = x - math.clamp(x, x1, x2), z - math.clamp(z, z1, z2)
				if dx * dx + dz * dz <= alcance * alcance and not Planta.paredeNoMeio(p, x, z, x1, x2, z1, z2) then
					metas[c] = true
				end
			end
		end
	end
	return metas
end

function Caminho.pertoDoObjeto(p: Planta.Dados, preso: { boolean }, uid: string): Metas
	local metas = {}
	for _, q in Planta.areas(p.objetos[uid]) do
		for c in emVolta(p, preso, q[1], q[2], q[3], q[4], 2) do
			metas[c] = true
		end
	end
	return metas
end
-- Onde fica parado quem trabalha neste objeto: do lado de trás (lado 1) ou da frente (-1), no lugar livre mais
-- perto do meio e longe dos `outros` pontos. nil = todo cercado.
function Caminho.posto(p: Planta.Dados, preso: { boolean }, uid: string, lado: number, outros: { { number } }?): { number }?
	local o = p.objetos[uid]
	local a, longe = math.rad(o.giro), lado * (Catalogo.porId[o.id].fundo / 2 + 1.5)
	local x, z = o.x + longe * math.sin(a), o.z + longe * math.cos(a)
	local melhor, menor = nil, math.huge
	for c in Caminho.pertoDoObjeto(p, preso, uid) do
		local cx, cz = centro(c)
		local d = (cx - x) ^ 2 + (cz - z) ^ 2
		for _, q in outros or {} do
			d += if (cx - q[1]) ^ 2 + (cz - q[2]) ^ 2 < 5 then 1000 else 0
		end
		if d < menor then
			melhor, menor = { cx, cz }, d
		end
	end
	return melhor
end
function Caminho.pertoDoPonto(p: Planta.Dados, preso: { boolean }, x: number, z: number, alcance: number): Metas
	return emVolta(p, preso, x, x, z, z, alcance)
end

-- O quadradinho livre mais perto daqui, para quem ficou no lugar de uma parede ou móvel novo.
function Caminho.livre(preso: { boolean }, x: number, z: number): (number, number)
	local c = celula(x, z)
	if not c or not preso[c] then
		return x, z
	end
	local fx, fz, menor = x, z, math.huge
	for dx = -8, 8 do
		for dz = -8, 8 do
			local v = celula(x + dx, z + dz)
			if v and not preso[v] then
				local cx, cz = centro(v)
				local d = (cx - x) ^ 2 + (cz - z) ^ 2
				if d < menor then
					fx, fz, menor = cx, cz, d
				end
			end
		end
	end
	return fx, fz
end

-- A abertura da cerca, na frente do lote.
function Caminho.entrada(preso: { boolean }): Metas
	local metas = {}
	for a = METADE - 9, METADE + 8 do
		if not preso[a + 1] then
			metas[a + 1] = true
		end
	end
	return metas
end

-- Lugar livre da entrada mais perto deste x.
function Caminho.porta(preso: { boolean }, x: number): (number?, number)
	local melhor, distancia = nil, math.huge
	for c in Caminho.entrada(preso) do
		local cx = centro(c)
		if math.abs(cx - x) < distancia then
			melhor, distancia = cx, math.abs(cx - x)
		end
	end
	return melhor, 0.5 - METADE
end

-- Dá para ir em linha reta?
local function reto(preso: { boolean }, x1, z1, x2, z2): boolean
	local passos = math.ceil(math.max(math.abs(x2 - x1), math.abs(z2 - z1)) / 0.4)
	for k = 0, passos do
		local t = k / math.max(passos, 1)
		local c = celula(x1 + (x2 - x1) * t, z1 + (z2 - z1) * t)
		if c == nil or preso[c] then
			return false
		end
	end
	return true
end

-- Anda a partir de `inicios` até achar uma meta, ou até o lote acabar se não houver metas.
-- Devolve de onde se chega a cada quadradinho (0 = início, -1 = não chega), a ordem e a meta achada.
local function explorar(preso: { boolean }, inicios: { number }, metas: Metas?): ({ number }, { number }, number?)
	local veio = table.create(L * L, -1)
	local fila, ponta, n = table.create(1024, 0), 1, 0
	for _, c in inicios do
		veio[c] = 0
		n += 1
		fila[n] = c
	end
	while ponta <= n do
		local c = fila[ponta]
		ponta += 1
		if metas and metas[c] then
			return veio, fila, c
		end
		local a, b = (c - 1) % L, (c - 1) // L
		local oeste, leste = a > 0 and not preso[c - 1], a < L - 1 and not preso[c + 1]
		local norte, sul = b > 0 and not preso[c - L], b < L - 1 and not preso[c + L]
		if norte and veio[c - L] == -1 then veio[c - L] = c; n += 1; fila[n] = c - L end
		if sul and veio[c + L] == -1 then veio[c + L] = c; n += 1; fila[n] = c + L end
		if oeste and veio[c - 1] == -1 then veio[c - 1] = c; n += 1; fila[n] = c - 1 end
		if leste and veio[c + 1] == -1 then veio[c + 1] = c; n += 1; fila[n] = c + 1 end
		-- na diagonal, só sem raspar a quina
		if norte and oeste and veio[c - L - 1] == -1 and not preso[c - L - 1] then veio[c - L - 1] = c; n += 1; fila[n] = c - L - 1 end
		if norte and leste and veio[c - L + 1] == -1 and not preso[c - L + 1] then veio[c - L + 1] = c; n += 1; fila[n] = c - L + 1 end
		if sul and oeste and veio[c + L - 1] == -1 and not preso[c + L - 1] then veio[c + L - 1] = c; n += 1; fila[n] = c + L - 1 end
		if sul and leste and veio[c + L + 1] == -1 and not preso[c + L + 1] then veio[c + L + 1] = c; n += 1; fila[n] = c + L + 1 end
	end
	return veio, fila, nil
end

-- Segue `veio` de `fim` até o início e tira as dobras: vai reto enquanto der. O começo da lista é `fim`.
local PULO, MAIOR_RETA = 5, 45
local function seguir(preso: { boolean }, veio: { number }, fim: number): { Ponto }
	local celulas, n, c = {}, 0, fim
	while c > 0 do
		n += 1
		celulas[n] = c
		c = veio[c]
	end
	local pontos: { Ponto } = { { centro(fim) } }
	local k = 1
	while k < n do
		local ax, az = centro(celulas[k])
		local function enxerga(m: number): boolean
			local x, z = centro(celulas[m])
			return reto(preso, ax, az, x, z)
		end
		-- vizinhos sempre se enxergam; tenta de 5 em 5 e depois acerta de 1 em 1
		local m = k + 1
		while m + PULO <= n and m + PULO - k <= MAIOR_RETA and enxerga(m + PULO) do
			m += PULO
		end
		for _ = 1, PULO do
			if m < n and enxerga(m + 1) then
				m += 1
			else
				break
			end
		end
		table.insert(pontos, { centro(celulas[m]) })
		k = m
	end
	return pontos
end

function Caminho.virar(pontos: { Ponto }): { Ponto }
	local lista = {}
	for k = #pontos, 1, -1 do
		table.insert(lista, pontos[k])
	end
	return lista
end

-- O caminho mais curto até qualquer uma das metas, ou nil. Pode sair de cima de um móvel (uma cadeira).
function Caminho.achar(p: Planta.Dados, preso: { boolean }, x: number, z: number, metas: Metas): { Ponto }?
	if next(metas) == nil then
		return nil
	end
	local inicio = celula(x, z)
	if inicio == nil or preso[inicio] then
		local menor = math.huge
		inicio = nil
		for c in emVolta(p, preso, x, x, z, z, 4.5) do
			local cx, cz = centro(c)
			local d = (cx - x) ^ 2 + (cz - z) ^ 2
			if d < menor then
				inicio, menor = c, d
			end
		end
	end
	if inicio == nil then
		return nil
	end
	local veio, _, fim = explorar(preso, { inicio }, metas)
	if not fim then
		return nil
	end
	local pontos = Caminho.virar(seguir(preso, veio, fim))
	local cx, cz = pontos[1][1], pontos[1][2]
	if math.abs(cx - x) + math.abs(cz - z) > 0.05 then
		table.insert(pontos, 1, { x, z })
	end
	return pontos
end

-- Todos os caminhos da entrada, calculados de uma vez: clientes sempre entram e saem por ela.
export type Arvore = { veio: { number }, ordem: { [number]: number } }
function Caminho.daEntrada(preso: { boolean }): Arvore
	local inicios = {}
	for c in Caminho.entrada(preso) do
		table.insert(inicios, c)
	end
	table.sort(inicios)
	local veio, fila = explorar(preso, inicios, nil)
	local ordem = {}
	for k, c in fila do
		if c > 0 then
			ordem[c] = k
		end
	end
	return { veio = veio, ordem = ordem }
end

-- Da entrada até a meta mais perto dela.
function Caminho.entrar(preso: { boolean }, arvore: Arvore, metas: Metas): { Ponto }?
	local melhor, vez = nil, math.huge
	for c in metas do
		local k = arvore.ordem[c]
		if k and k < vez then
			melhor, vez = c, k
		end
	end
	return if melhor then Caminho.virar(seguir(preso, arvore.veio, melhor)) else nil
end

-- Daqui até a entrada.
function Caminho.sair(p: Planta.Dados, preso: { boolean }, arvore: Arvore, x: number, z: number): { Ponto }?
	local melhor, menor = nil, math.huge
	for c in emVolta(p, preso, x, x, z, z, 4.5) do
		local cx, cz = centro(c)
		local d = (cx - x) ^ 2 + (cz - z) ^ 2
		if d < menor and arvore.ordem[c] then
			melhor, menor = c, d
		end
	end
	if not melhor then
		return nil
	end
	local pontos = seguir(preso, arvore.veio, melhor)
	table.insert(pontos, 1, { x, z })
	return pontos
end

function Caminho.comprimento(pontos: { Ponto }): number
	local soma = 0
	for i = 2, #pontos do
		soma += math.sqrt((pontos[i][1] - pontos[i - 1][1]) ^ 2 + (pontos[i][2] - pontos[i - 1][2]) ^ 2)
	end
	return soma
end

-- Onde está quem percorreu esta distância: x, z, direção (x, z), se ainda anda e o trecho.
function Caminho.em(pontos: { Ponto }, andou: number): (number, number, number, number, boolean, number)
	local resta = math.max(0, andou)
	local dx, dz = 0, 0
	for i = 2, #pontos do
		local a, b = pontos[i - 1], pontos[i]
		local vx, vz = b[1] - a[1], b[2] - a[2]
		local d = math.sqrt(vx * vx + vz * vz)
		if d > 1e-4 then
			dx, dz = vx / d, vz / d
			if resta < d then
				return a[1] + dx * resta, a[2] + dz * resta, dx, dz, true, i
			end
			resta -= d
		end
	end
	local u = pontos[#pontos]
	return u[1], u[2], dx, dz, false, #pontos + 1
end

-- O que falta andar passa por algum lugar que estava livre e agora está tapado?
function Caminho.tapou(antes: { boolean }, agora: { boolean }, pontos: { Ponto }, andou: number): boolean
	local total = Caminho.comprimento(pontos)
	for d = math.clamp(andou, 0, total), total, 0.4 do -- quem já chegou confere onde está
		local x, z = Caminho.em(pontos, d)
		local c = celula(x, z)
		if c and agora[c] and not antes[c] then
			return true
		end
	end
	return false
end

return Caminho
