-- A planta de um restaurante: onde está cada parede, piso e objeto, e o que pode ser colocado.
-- Só contas, em medidas do próprio lote (ver Mapa.luau). Servidor e aparelho usam as mesmas regras.
--   parede: em cima de uma linha da grade de 4. Chave "h:i:j" (comprida em x) ou "v:i:j" (comprida em z).
--   piso: um quadrado de 4 x 4. Chave "i:j".
--   objeto: posição de 1 em 1, giro de 90 em 90.
local Catalogo = require(script.Parent:WaitForChild("Catalogo"))
local Mapa = require(script.Parent:WaitForChild("Mapa"))

local Planta = {}

export type Objeto = { id: string, x: number, z: number, giro: number }
export type Dados = {
	paredes: { [string]: string },
	pisos: { [string]: string },
	objetos: { [string]: Objeto },
	proximo: number,
}

local PASSO = 4
local METADE = Mapa.LOTE / 2
local N = Mapa.LOTE / PASSO -- quadrados de cada lado
local ESPESSURA = 0.8
local FOLGA = 0.05

Planta.PASSO, Planta.QUADRADOS = PASSO, N

function Planta.nova(): Dados
	return { paredes = {}, pisos = {}, objetos = {}, proximo = 1 }
end

------------------------------------------------------------------ grade

local function numeroBom(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1e6
end
Planta.numeroBom = numeroBom

-- Linha da grade mais perto do ponto.
function Planta.linhaPerto(x: number, z: number): string
	local a, b = (x + METADE) / PASSO, (z + METADE) / PASSO
	local i, j = math.clamp(math.floor(a), 0, N - 1), math.clamp(math.floor(b), 0, N - 1)
	local u, v = a - i, b - j
	local menor = math.min(u, 1 - u, v, 1 - v)
	if menor == v then
		return `h:{i}:{j}`
	elseif menor == 1 - v then
		return `h:{i}:{j + 1}`
	elseif menor == u then
		return `v:{i}:{j}`
	end
	return `v:{i + 1}:{j}`
end

function Planta.quadradoEm(x: number, z: number): string
	local i = math.clamp((x + METADE) // PASSO, 0, N - 1)
	local j = math.clamp((z + METADE) // PASSO, 0, N - 1)
	return `{i}:{j}`
end

function Planta.lerLinha(chave: any): (string?, number, number)
	if type(chave) ~= "string" then
		return nil, 0, 0
	end
	local eixo, a, b = string.match(chave, "^([hv]):(%d%d?):(%d%d?)$")
	local i, j = tonumber(a), tonumber(b)
	if not eixo or not i or not j then
		return nil, 0, 0
	end
	if i > (if eixo == "h" then N - 1 else N) or j > (if eixo == "h" then N else N - 1) then
		return nil, 0, 0
	end
	-- "h:01:2" e "h:1:2" seriam a mesma parede com dois nomes
	if chave ~= `{eixo}:{i}:{j}` then
		return nil, 0, 0
	end
	return eixo, i, j
end

function Planta.lerQuadrado(chave: any): (number?, number)
	if type(chave) ~= "string" then
		return nil, 0
	end
	local a, b = string.match(chave, "^(%d%d?):(%d%d?)$")
	local i, j = tonumber(a), tonumber(b)
	if not i or not j or i >= N or j >= N or chave ~= `{i}:{j}` then
		return nil, 0
	end
	return i, j
end

-- Centro de uma parede: x, z e giro.
function Planta.ondeParede(chave: string): (number, number, number)
	local eixo, i, j = Planta.lerLinha(chave)
	if eixo == "h" then
		return -METADE + (i + 0.5) * PASSO, -METADE + j * PASSO, 0
	end
	return -METADE + i * PASSO, -METADE + (j + 0.5) * PASSO, 90
end

function Planta.ondePiso(chave: string): (number, number)
	local i, j = Planta.lerQuadrado(chave)
	return -METADE + (i :: number + 0.5) * PASSO, -METADE + (j + 0.5) * PASSO
end

-- Posição do objeto já encaixada na grade de 1.
function Planta.encaixar(x: number, z: number, giro: number): (number, number, number)
	return math.floor(x + 0.5), math.floor(z + 0.5), math.floor(giro / 90 + 0.5) % 4 * 90
end

------------------------------------------------------------------ o que pode ficar onde

-- Retângulo no chão: x1, x2, z1, z2.
function Planta.areaObjeto(o: Objeto): (number, number, number, number)
	local item = Catalogo.porId[o.id]
	local l, f = item.largura :: number / 2, item.fundo :: number / 2
	if o.giro % 180 == 90 then
		l, f = f, l
	end
	return o.x - l, o.x + l, o.z - f, o.z + f
end

local function areaParede(chave: string): (number, number, number, number)
	local x, z, giro = Planta.ondeParede(chave)
	local l, f = PASSO / 2, ESPESSURA / 2
	if giro == 90 then
		l, f = f, l
	end
	return x - l, x + l, z - f, z + f
end

local function encosta(a1, a2, b1, b2, c1, c2, d1, d2): boolean
	return math.min(a2, c2) - math.max(a1, c1) > FOLGA and math.min(b2, d2) - math.max(b1, d1) > FOLGA
end

-- Devolve nil se pode, ou o código do texto que explica por quê não.
function Planta.problemaParede(p: Dados, chave: any, id: any): string?
	local item = type(id) == "string" and Catalogo.porId[id]
	if not item or item.tipo ~= "parede" or not Planta.lerLinha(chave) then
		return "build.bad_place"
	end
	if p.paredes[chave] == id then
		return "build.already"
	end
	if not p.paredes[chave] then
		local x1, x2, z1, z2 = areaParede(chave)
		for _, o in p.objetos do
			if encosta(x1, x2, z1, z2, Planta.areaObjeto(o)) then
				return "build.object_in_way"
			end
		end
	end
	return nil
end

function Planta.problemaPiso(p: Dados, chave: any, id: any): string?
	local item = type(id) == "string" and Catalogo.porId[id]
	if not item or item.tipo ~= "piso" or not Planta.lerQuadrado(chave) then
		return "build.bad_place"
	end
	return if p.pisos[chave] == id then "build.already" else nil
end

-- `ignorar` = o próprio objeto, quando está sendo movido.
function Planta.problemaObjeto(p: Dados, o: Objeto, ignorar: string?): string?
	local item = type(o.id) == "string" and Catalogo.porId[o.id]
	if not item or item.tipo ~= "objeto" or not (numeroBom(o.x) and numeroBom(o.z) and numeroBom(o.giro)) then
		return "build.bad_place"
	end
	local x1, x2, z1, z2 = Planta.areaObjeto(o)
	if x1 < -METADE or x2 > METADE or z1 < -METADE or z2 > METADE then
		return "build.outside"
	end
	for uid, outro in p.objetos do
		if uid ~= ignorar and encosta(x1, x2, z1, z2, Planta.areaObjeto(outro)) then
			return "build.object_in_way"
		end
	end
	for chave in p.paredes do
		if encosta(x1, x2, z1, z2, areaParede(chave)) then
			return "build.wall_in_way"
		end
	end
	return nil
end

-- Objeto que ocupa este ponto.
function Planta.objetoEm(p: Dados, x: number, z: number): string?
	for uid, o in p.objetos do
		local x1, x2, z1, z2 = Planta.areaObjeto(o)
		if x >= x1 and x <= x2 and z >= z1 and z <= z2 then
			return uid
		end
	end
	return nil
end

function Planta.contar(p: Dados, id: string): number
	local n = 0
	for _, lista in { p.paredes, p.pisos } do
		for _, outro in lista do
			if outro == id then
				n += 1
			end
		end
	end
	for _, o in p.objetos do
		if o.id == id then
			n += 1
		end
	end
	return n
end

------------------------------------------------------------------ dentro e fora

-- Quadrados cercados por paredes (é onde nasce o telhado): dentro["i:j"] = true.
function Planta.dentro(p: Dados): { [string]: boolean }
	-- anda de fora para dentro; a borda do lote (-1 e N) também é fora
	local fora, fila = { ["-1:-1"] = true }, { { -1, -1 } }
	local ponta = 1
	while fila[ponta] do
		local i, j = fila[ponta][1], fila[ponta][2]
		ponta += 1
		for _, v in {
			{ i + 1, j, `v:{i + 1}:{j}` },
			{ i - 1, j, `v:{i}:{j}` },
			{ i, j + 1, `h:{i}:{j + 1}` },
			{ i, j - 1, `h:{i}:{j}` },
		} do
			local a, b, linha = v[1], v[2], v[3]
			local chave = `{a}:{b}`
			if a >= -1 and a <= N and b >= -1 and b <= N and not fora[chave] and not p.paredes[linha] then
				fora[chave] = true
				table.insert(fila, { a, b })
			end
		end
	end
	local dentro = {}
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			if not fora[`{i}:{j}`] then
				dentro[`{i}:{j}`] = true
			end
		end
	end
	return dentro
end

-- Tem parede entre o ponto e o objeto? (porta não conta)
function Planta.paredeNoMeio(p: Dados, x: number, z: number, x1: number, x2: number, z1: number, z2: number): boolean
	local dx, dz = math.clamp(x, x1, x2) - x, math.clamp(z, z1, z2) - z
	local passos = math.ceil(math.max(math.abs(dx), math.abs(dz)) / 0.25)
	for k = 0, passos do
		local a, b = (x + dx * k / math.max(passos, 1) + METADE) / PASSO, (z + dz * k / math.max(passos, 1) + METADE) / PASSO
		local i, j = math.round(a), math.round(b)
		local v = math.abs(a - i) * PASSO < 0.3 and p.paredes[`v:{i}:{b // 1}`]
		local h = math.abs(b - j) * PASSO < 0.3 and p.paredes[`h:{a // 1}:{j}`]
		if (v and Catalogo.porId[v].vao ~= "porta") or (h and Catalogo.porId[h].vao ~= "porta") then
			return true
		end
	end
	return false
end

-- Onde não dá para pisar, em quadradinhos de 1 stud: preso[b * LOTE + a + 1].
function Planta.grade(p: Dados): { boolean }
	local L = Mapa.LOTE
	local CORPO = 0.9 -- meia largura de quem anda
	local preso = table.create(L * L, false)
	local function tapar(x1, x2, z1, z2)
		for a = math.max(0, math.ceil(x1 - CORPO + METADE - 0.5)), math.min(L - 1, math.floor(x2 + CORPO + METADE - 0.5)) do
			for b = math.max(0, math.ceil(z1 - CORPO + METADE - 0.5)), math.min(L - 1, math.floor(z2 + CORPO + METADE - 0.5)) do
				preso[b * L + a + 1] = true
			end
		end
	end
	for chave, id in p.paredes do
		if Catalogo.porId[id].vao ~= "porta" then
			tapar(areaParede(chave))
		end
	end
	for _, o in p.objetos do
		tapar(Planta.areaObjeto(o))
	end
	return preso
end

-- Objetos aonde ninguém consegue chegar a pé desde a entrada do lote.
function Planta.semCaminho(p: Dados, pronta: { boolean }?): { string }
	local L = Mapa.LOTE
	local preso = pronta or Planta.grade(p)
	local visto, fila = {}, {}
	for a = METADE - 9, METADE + 8 do -- a abertura da cerca, na frente
		if not preso[a + 1] then
			visto[a + 1] = true
			table.insert(fila, a + 1)
		end
	end
	local ponta = 1
	while fila[ponta] do
		local c = fila[ponta]
		ponta += 1
		local a = (c - 1) % L
		for _, q in { if a > 0 then c - 1 else 0, if a < L - 1 then c + 1 else 0, c - L, c + L } do
			if q >= 1 and q <= L * L and not visto[q] and not preso[q] then
				visto[q] = true
				table.insert(fila, q)
			end
		end
	end
	local lista = {}
	for uid, o in p.objetos do
		local x1, x2, z1, z2 = Planta.areaObjeto(o)
		local function chega(): boolean
			for a = math.max(0, math.floor(x1 + METADE) - 2), math.min(L - 1, math.ceil(x2 + METADE) + 1) do
				for b = math.max(0, math.floor(z1 + METADE) - 2), math.min(L - 1, math.ceil(z2 + METADE) + 1) do
					if visto[b * L + a + 1] and not Planta.paredeNoMeio(p, a + 0.5 - METADE, b + 0.5 - METADE, x1, x2, z1, z2) then
						return true
					end
				end
			end
			return false
		end
		if not chega() then
			table.insert(lista, uid)
		end
	end
	table.sort(lista)
	return lista
end

------------------------------------------------------------------ o começo do jogo

function Planta.por(p: Dados, id: string, x: number, z: number, giro: number): string
	local uid = tostring(p.proximo)
	p.proximo += 1
	p.objetos[uid] = { id = id, x = x, z = z, giro = giro }
	return uid
end

-- Lanchonete de 32 x 24 na frente, com 1 mesa e as máquinas pequenas; fazenda no fundo.
function Planta.inicial(): Dados
	local p = Planta.nova()
	local i1, i2, j1, j2 = 11, 18, 2, 7 -- quadrados de dentro
	for i = i1, i2 do
		for j = j1, j2 do
			p.pisos[`{i}:{j}`] = "floor_checker"
		end
		local porta = i == 14 or i == 15
		p.paredes[`h:{i}:{j1}`] = if porta then "door_brick" else "window_brick"
		p.paredes[`h:{i}:{j2 + 1}`] = if porta then "door_brick" else "wall_brick"
	end
	for j = j1, j2 do
		local id = if j % 3 == 0 then "window_brick" else "wall_brick"
		p.paredes[`v:{i1}:{j}`], p.paredes[`v:{i2 + 1}:{j}`] = id, id
	end
	-- a porta da frente fica em x 0, z -52; o balcão separa o salão da cozinha
	Planta.por(p, "table", -10, -45, 0)
	for _, z in { -45, -41, -37 } do
		Planta.por(p, "counter", 5, z, 90)
	end
	for i, id in { "dough", "oven", "rack" } do
		Planta.por(p, id, if id == "rack" then 14 else 13, -52 + i * 5 + 1, 90)
	end
	Planta.por(p, "fridge", 13, -31, 90)
	Planta.por(p, "assembly", -12, -30, 0)
	Planta.por(p, "fryer", -13, -35, 270)
	Planta.por(p, "grinder", 6, -31, 0)
	-- fazenda
	for i = 0, 2 do
		Planta.por(p, "field_wheat", -50 + 13 * i, 32, 0)
	end
	for i = 0, 1 do
		Planta.por(p, "field_corn", -50 + 13 * i, 48, 0)
	end
	Planta.por(p, "mill", 48, 12, 0)
	Planta.por(p, "pen", 25, 45, 0)
	Planta.por(p, "pen", 47, 45, 0)
	return p
end

return Planta
