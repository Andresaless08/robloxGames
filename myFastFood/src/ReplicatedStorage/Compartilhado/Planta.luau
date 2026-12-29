-- A planta de um restaurante: onde está cada parede, piso e objeto, e o que pode ser colocado.
-- Só contas, em medidas do próprio lote (ver Mapa.luau). Servidor e aparelho usam as mesmas regras.
-- Um quadrado da grade (PASSO) é o espaço de um personagem: 4 x 4 studs, como no Vila Feliz.
--   parede: em cima de uma linha. Chave "h:i:j" (comprida em x) ou "v:i:j" (comprida em z).
--     A de 2 quadrados ocupa duas chaves: a primeira guarda o id, e a seguinte, o id com "_" no fim (Catalogo).
--   piso: 1 quadrado. Chave "i:j".
--   objeto: as beiradas caem nas linhas da grade; giro de 90 em 90. A mesa ocupa 5 quadrados, em cruz.
local Catalogo = require(script.Parent:WaitForChild("Catalogo"))
local Mapa = require(script.Parent:WaitForChild("Mapa"))

local Planta = {}

-- cor e detalhe: números de Cores.PALETA; nil é a cor original
export type Objeto = { id: string, x: number, z: number, giro: number, cor: number?, detalhe: number? }
export type Dados = {
	paredes: { [string]: string },
	pisos: { [string]: string },
	objetos: { [string]: Objeto },
	proximo: number,
}

local PASSO = 4 -- o quadrado da grade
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

-- Centro de uma parede: x, z e giro. `id` só importa para a de 2 quadrados.
function Planta.ondeParede(chave: string, id: string?): (number, number, number)
	local eixo, i, j = Planta.lerLinha(chave)
	local meio = if id and Catalogo.porId[id].quadrados == 2 then 1 else 0.5
	if eixo == "h" then
		return -METADE + (i + meio) * PASSO, -METADE + j * PASSO, 0
	end
	return -METADE + i * PASSO, -METADE + (j + meio) * PASSO, 90
end

-- A linha `n` quadrados à frente, ou nil se passar do lote.
local function vizinha(chave: string, n: number): string?
	local eixo, i, j = Planta.lerLinha(chave)
	local outra = if eixo == "h" then `h:{i + n}:{j}` else `v:{i}:{j + n}`
	return if Planta.lerLinha(outra) then outra else nil
end

-- As linhas que a parede `id` ocupa a partir de `chave`; nil se não cabe no lote.
function Planta.linhasDe(chave: string, id: string): { string }?
	if Catalogo.porId[id].quadrados ~= 2 then
		return { chave }
	end
	local outra = vizinha(chave, 1)
	return if outra then { chave, outra } else nil
end

-- A linha onde a parede `id` cai ao apontar para o ponto. `inicio` = a primeira linha, ao arrastar em reta.
function Planta.linhaPara(id: string, x: number, z: number, inicio: string?): string
	local chave = Planta.linhaPerto(x, z)
	if inicio then
		local eixo, i, j = Planta.lerLinha(inicio)
		local qi, qj = Planta.lerQuadrado(Planta.quadradoEm(x, z))
		chave = if eixo == "h" then `h:{qi}:{j}` else `v:{i}:{qj}`
	end
	if Catalogo.porId[id].quadrados ~= 2 then
		return chave
	end
	local eixo, i, j = Planta.lerLinha(chave)
	local deitada = eixo == "h"
	local k = if deitada then i else j
	if inicio then -- de 2 em 2 a partir da primeira, para uma não cair em cima da outra
		local _, i0, j0 = Planta.lerLinha(inicio)
		local k0 = if deitada then i0 else j0
		k = k0 + (k - k0) // 2 * 2
		k = if k > N - 2 then k - 2 else k
	else -- com o ponto no meio dela
		local v = ((if deitada then x else z) + METADE) / PASSO
		k = math.clamp(math.round(v) - 1, 0, N - 2)
	end
	return if deitada then `h:{k}:{j}` else `v:{i}:{k}`
end

-- Tira a parede que passa por esta linha, inteira. Devolve a primeira linha dela e o id.
function Planta.tirarParede(p: Dados, chave: string): (string?, string?)
	local item = Catalogo.porId[p.paredes[chave]]
	if not item then
		return nil
	end
	local primeira = if item.tipo == "metade" then vizinha(chave, -1) else chave
	local id = p.paredes[primeira :: string]
	for _, linha in Planta.linhasDe(primeira :: string, id) or {} do
		p.paredes[linha] = nil
	end
	return primeira, id
end

-- Põe a parede e devolve as que saíram do lugar: { { linha, id } }.
function Planta.porParede(p: Dados, chave: string, id: string): { { string } }
	local saiu = {}
	for n, linha in Planta.linhasDe(chave, id) or {} do
		local velha, qual = Planta.tirarParede(p, linha)
		if velha and qual then
			table.insert(saiu, { velha, qual })
		end
	end
	for n, linha in Planta.linhasDe(chave, id) or {} do
		p.paredes[linha] = if n == 1 then id else id .. "_"
	end
	return saiu
end

function Planta.ondePiso(chave: string): (number, number)
	local i, j = Planta.lerQuadrado(chave)
	return -METADE + (i :: number + 0.5) * PASSO, -METADE + (j + 0.5) * PASSO
end

-- Posição do objeto com as beiradas em cima das linhas da grade. Id que não existe fica sem encaixe.
function Planta.encaixar(id: any, x: number, z: number, giro: number): (number, number, number)
	local g = math.floor(giro / 90 + 0.5) % 4 * 90
	local item = type(id) == "string" and Catalogo.porId[id]
	if item and item.fixo then
		return 0, 0, 0 -- o lugar de verdade é Planta.lugar
	end
	local l, f = item and item.largura or 0, item and item.fundo or 0
	if g % 180 == 90 then
		l, f = f, l
	end
	local function linha(v: number, meio: number): number
		return math.floor((v - meio) / PASSO + 0.5) * PASSO + meio
	end
	return linha(x, l / 2), linha(z, f / 2), g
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

-- O chão que o objeto ocupa de verdade, em retângulos. A mesa é uma cruz: os 4 cantos ficam livres.
function Planta.areas(o: Objeto): { { number } }
	local x1, x2, z1, z2 = Planta.areaObjeto(o)
	local item = Catalogo.porId[o.id]
	if item.fixo then
		return {}
	elseif item.cruz then
		return { { x1, x2, z1 + PASSO, z2 - PASSO }, { x1 + PASSO, x2 - PASSO, z1, z2 } }
	elseif item.pontas and o.giro % 180 == 90 then
		return { { x1, x2, z1, z1 + PASSO }, { x1, x2, z2 - PASSO, z2 } }
	elseif item.pontas then
		return { { x1, x1 + PASSO, z1, z2 }, { x2 - PASSO, x2, z1, z2 } }
	end
	return { { x1, x2, z1, z2 } }
end

-- O ponto do objeto mais perto daqui.
function Planta.maisPerto(o: Objeto, x: number, z: number): (number, number)
	local px, pz, menor = o.x, o.z, math.huge
	for _, q in Planta.areas(o) do
		local a, b = math.clamp(x, q[1], q[2]), math.clamp(z, q[3], q[4])
		local d = (a - x) ^ 2 + (b - z) ^ 2
		if d < menor then
			px, pz, menor = a, b, d
		end
	end
	return px, pz
end

local function areaParede(chave: string): (number, number, number, number)
	local x, z, giro = Planta.ondeParede(chave)
	local l, f = PASSO / 2, ESPESSURA / 2
	if giro == 90 then
		l, f = f, l
	end
	return x - l, x + l, z - f, z + f
end

-- Para os objetos a parede é só a linha: o móvel encosta nela e ocupa o quadrado inteiro.
local LINHA = 0.04
local function linhaDaParede(chave: string): (number, number, number, number)
	local x, z, giro = Planta.ondeParede(chave)
	if giro == 90 then
		return x - LINHA, x + LINHA, z - PASSO / 2, z + PASSO / 2
	end
	return x - PASSO / 2, x + PASSO / 2, z - LINHA, z + LINHA
end

local function encosta(x1, x2, z1, z2, o: Objeto): boolean
	for _, q in Planta.areas(o) do
		if math.min(x2, q[2]) - math.max(x1, q[1]) > FOLGA and math.min(z2, q[4]) - math.max(z1, q[3]) > FOLGA then
			return true
		end
	end
	return false
end

-- Devolve nil se pode, ou o código do texto que explica por quê não.
function Planta.problemaParede(p: Dados, chave: any, id: any): string?
	local item = type(id) == "string" and Catalogo.porId[id]
	if not item or item.tipo ~= "parede" or not Planta.lerLinha(chave) then
		return "build.bad_place"
	end
	local linhas = Planta.linhasDe(chave, id)
	if not linhas then
		return "build.outside"
	elseif p.paredes[chave] == id then
		return "build.already"
	end
	for _, linha in linhas do
		if not p.paredes[linha] then
			local x1, x2, z1, z2 = linhaDaParede(linha)
			for _, o in p.objetos do
				if encosta(x1, x2, z1, z2, o) then
					return "build.object_in_way"
				end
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
	if item.fixo then
		return nil
	end
	local x1, x2, z1, z2 = Planta.areaObjeto(o)
	if x1 < -METADE or x2 > METADE or z1 < -METADE or z2 > METADE then
		return "build.outside"
	end
	for uid, outro in p.objetos do
		if uid ~= ignorar and Catalogo.porId[outro.id].camada == item.camada then
			for _, q in Planta.areas(outro) do
				if encosta(q[1], q[2], q[3], q[4], o) then
					return "build.object_in_way"
				end
			end
		end
	end
	for chave in p.paredes do
		local a1, a2, b1, b2 = linhaDaParede(chave)
		if encosta(a1, a2, b1, b2, o) then
			return "build.wall_in_way"
		end
	end
	return nil
end

-- Objeto que ocupa este ponto.
function Planta.objetoEm(p: Dados, x: number, z: number): string?
	for uid, o in p.objetos do
		for _, q in Planta.areas(o) do
			if x >= q[1] and x <= q[2] and z >= q[3] and z <= q[4] then
				return uid
			end
		end
	end
	return nil
end

-- Quantos há na planta. Contando mesas (ou balcões), os de luxo entram junto.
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
		if o.id == id or Catalogo.serve(o.id) == id then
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

local ALTURA = 14 -- das paredes; a mesma de ferramentas/mapa/moldes.luau (ALT)
Planta.ALTURA = ALTURA

-- Onde o modelo de um objeto fica: x, altura, z, giro, e se está no alto sem telhado para segurar
-- (aí aparece a peça "Support" do molde). Os de lugar fixo não usam o x e o z da planta.
function Planta.lugar(p: Dados, o: Objeto, dentro: { [string]: boolean }?): (number, number, number, number, boolean)
	local item = Catalogo.porId[o.id]
	if item.fixo == "vagas" then
		return 0, 0, -METADE, 0, false
	elseif item.camada == "teto" then
		local x1, x2, z1, z2 = Planta.areaObjeto(o)
		local coberto, cobertos = true, dentro or Planta.dentro(p)
		for x = x1 + PASSO / 2, x2, PASSO do
			for z = z1 + PASSO / 2, z2, PASSO do
				coberto = coberto and cobertos[Planta.quadradoEm(x, z)] == true
			end
		end
		return o.x, 0.25, o.z, o.giro, not coberto
	elseif item.fixo ~= "telhado" then
		return o.x, 0.25, o.z, o.giro, false
	end
	-- no meio do maior quadrado coberto; entre iguais, o mais perto do centro do restaurante
	local lado, cantos = {}, {}
	local melhor, somaI, somaJ, quantos = 0, 0, 0, 0
	local coberto = dentro or Planta.dentro(p)
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			if coberto[`{i}:{j}`] then
				local n = 1 + math.min(lado[`{i - 1}:{j}`] or 0, lado[`{i}:{j - 1}`] or 0, lado[`{i - 1}:{j - 1}`] or 0)
				lado[`{i}:{j}`] = n
				melhor = math.max(melhor, n)
				somaI, somaJ, quantos = somaI + i + 0.5, somaJ + j + 0.5, quantos + 1
				table.insert(cantos, { n, i + 1 - n / 2, j + 1 - n / 2 })
			end
		end
	end
	if melhor == 0 then
		return PASSO * 2 - METADE, ALTURA + 0.6, PASSO * 2 - METADE, 0, true
	end
	local mi, mj, perto = 0, 0, math.huge
	for _, q in cantos do
		local longe = (q[2] - somaI / quantos) ^ 2 + (q[3] - somaJ / quantos) ^ 2
		if q[1] == melhor and longe < perto then
			mi, mj, perto = q[2], q[3], longe
		end
	end
	return mi * PASSO - METADE, ALTURA + 0.6, mj * PASSO - METADE, 0, false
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
		for _, q in if Catalogo.porId[o.id].camada then {} else Planta.areas(o) do
			tapar(q[1], q[2], q[3], q[4])
		end
	end
	return preso
end

-- Objetos aonde ninguém consegue chegar a pé desde a entrada do lote. Os que são só enfeite não contam.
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
		local function chega(x1, x2, z1, z2): boolean
			for a = math.max(0, math.floor(x1 + METADE) - 2), math.min(L - 1, math.ceil(x2 + METADE) + 1) do
				for b = math.max(0, math.floor(z1 + METADE) - 2), math.min(L - 1, math.ceil(z2 + METADE) + 1) do
					if visto[b * L + a + 1] and not Planta.paredeNoMeio(p, a + 0.5 - METADE, b + 0.5 - METADE, x1, x2, z1, z2) then
						return true
					end
				end
			end
			return false
		end
		local aba = Catalogo.porId[o.id].aba
		local da = aba == "extras" or aba == "decor"
		for _, q in if da then {} else Planta.areas(o) do
			da = da or chega(q[1], q[2], q[3], q[4])
		end
		if not da then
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
	end
	for _, q in { { 11, "2" }, { 13, "" }, { 16, "" }, { 17, "2" } } do
		Planta.porParede(p, `h:{q[1]}:{j1}`, `window{q[2]}_brick`)
		Planta.porParede(p, `h:{q[1]}:{j2 + 1}`, `wall{q[2]}_brick`)
	end
	-- a porta dupla da frente fica em x 0, z -52, e a do fundo em x 0, z -28
	Planta.porParede(p, `h:14:{j1}`, "door2_brick")
	Planta.porParede(p, `h:14:{j2 + 1}`, "door2_brick")
	for _, i in { i1, i2 + 1 } do
		for _, q in { { 2, "wall_brick" }, { 3, "window_brick" }, { 4, "wall2_brick" }, { 6, "window_brick" }, { 7, "wall_brick" } } do
			Planta.porParede(p, `v:{i}:{q[1]}`, q[2])
		end
	end
	Planta.por(p, "table", -10, -46, 0)
	for _, z in { -46, -42, -38 } do -- o balcão separa o salão da cozinha
		Planta.por(p, if z == -42 then "checkout" else "counter", 6, z, 90)
	end
	Planta.por(p, "dough", 14, -50, 90)
	Planta.por(p, "oven", 14, -46, 90)
	Planta.por(p, "rack", 14, -42, 90)
	Planta.por(p, "fridge", 14, -30, 90)
	Planta.por(p, "assembly", -12, -30, 0)
	Planta.por(p, "fryer", -14, -38, 270)
	Planta.por(p, "grinder", 6, -30, 0)
	-- fazenda
	for i = 0, 2 do
		Planta.por(p, "field_wheat", -50 + 16 * i, 34, 0)
	end
	for i = 0, 1 do
		Planta.por(p, "field_corn", -50 + 16 * i, 50, 0)
	end
	Planta.por(p, "mill", 50, 14, 0)
	Planta.por(p, "pen", 22, 46, 0)
	Planta.por(p, "pen", 46, 46, 0)
	return p
end

return Planta
