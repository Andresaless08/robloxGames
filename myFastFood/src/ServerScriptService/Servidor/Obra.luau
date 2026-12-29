-- Desenha a planta de um lote no mundo. Copia os modelos de ReplicatedStorage.Moldes e, sozinho,
-- põe o acabamento: vigas nos cantos, telhado, toldos, floreiras, lâmpadas e letreiro.
--   workspace.Restaurants.LotN.Pieces: o que o jogador colocou (atributos Tipo e Chave)
--   .Fixed: acabamento que sempre aparece   .Roof: o que some para quem está dentro ou construindo
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Cores = require(Compartilhado:WaitForChild("Cores"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local cf, v3, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local ALTURA = Planta.ALTURA
local MADEIRA, TELHA, PEDRA, TIJOLO = rgb(104, 70, 46), rgb(78, 70, 66), rgb(176, 170, 158), rgb(102, 52, 44)

local todas = workspace:FindFirstChild("Restaurants") or Instance.new("Folder")
todas.Name = "Restaurants"
todas.Parent = workspace

local Obra = {}
Obra.__index = Obra

local function pasta(pai: Instance, nome: string): Folder
	local f = Instance.new("Folder")
	f.Name = nome
	f.Parent = pai
	return f
end

local function peca(pai: Instance, nome: string, tamanho: Vector3, lugar: CFrame, cor: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored, p.CanTouch = true, false
	p.Size, p.CFrame, p.Color, p.Material = tamanho, lugar, cor, material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

function Obra.nova(numero: number)
	local raiz = pasta(todas, "Lot" .. numero)
	return setmetatable({
		lote = Mapa.lote(numero),
		raiz = raiz,
		pecas = pasta(raiz, "Pieces"),
		modelos = {} :: { [string]: Model },
	}, Obra)
end

function Obra:_copiar(nome: string, pai: Instance, lugar: CFrame, cores: any?): Model
	local m = Moldes[nome]:Clone()
	if cores then
		Cores.pintar(m, cores)
	end
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- chega inteiro ao aparelho, que muda as peças dele
	m:PivotTo(self.lote * lugar)
	m.Parent = pai
	return m
end

function Obra:apagar(tipo: string, chave: string)
	local nome = tipo .. chave
	if self.modelos[nome] then
		self.modelos[nome]:Destroy()
		self.modelos[nome] = nil
	end
end

function Obra:_por(tipo: string, chave: string, id: string, lugar: CFrame, cores: any?)
	self:apagar(tipo, chave)
	local m = self:_copiar(id, self.pecas, lugar, cores)
	m:SetAttribute("Tipo", tipo)
	m:SetAttribute("Chave", chave)
	self.modelos[tipo .. chave] = m
end

function Obra:parede(chave: string, id: string)
	local x, z, giro = Planta.ondeParede(chave, id)
	self:_por("parede", chave, id, cf(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0))
end

function Obra:piso(chave: string, id: string)
	local x, z = Planta.ondePiso(chave)
	self:_por("piso", chave, id, cf(x, 0, z))
end

-- o que fica no alto só mostra o poste ("Support") quando não tem telhado para segurar
local function sustentar(m: Model, solto: boolean)
	for _, d in m:GetChildren() do
		if d.Name == "Support" then
			(d :: BasePart).Transparency = if solto then 0 else 1
		end
	end
end

function Obra:objeto(uid: string, o: Planta.Objeto)
	local x, y, z, giro, solto = Planta.lugar(self.planta, o)
	self:_por("objeto", uid, o.id, cf(x, y, z) * CFrame.Angles(0, math.rad(giro), 0), o)
	sustentar(self.modelos["objeto" .. uid], solto)
end

-- Muda a cor de um objeto que já está no lugar.
function Obra:pintar(uid: string, o: Planta.Objeto)
	Cores.pintar(self.modelos["objeto" .. uid], o)
end

function Obra:tudo(p: Planta.Dados)
	self.planta = p
	for chave, id in p.pisos do
		self:piso(chave, id)
	end
	for chave, id in p.paredes do
		if Catalogo.porId[id].tipo == "parede" then
			self:parede(chave, id)
		end
	end
	for uid, o in p.objetos do
		self:objeto(uid, o)
	end
	self:acabamento(p)
end

function Obra:limpar()
	self.raiz:Destroy()
end

------------------------------------------------------------------ acabamento

-- junta os quadrados de dentro em retângulos, para o telhado ter poucas peças
local function retangulos(dentro: { [string]: boolean })
	local N, usado, lista = Planta.QUADRADOS, {}, {}
	local function livre(i, j)
		local k = `{i}:{j}`
		return dentro[k] and not usado[k]
	end
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			if livre(i, j) then
				local i2, j2 = i, j
				while livre(i2 + 1, j) do
					i2 += 1
				end
				local cabe = true
				while cabe do
					for a = i, i2 do
						cabe = cabe and livre(a, j2 + 1)
					end
					if cabe then
						j2 += 1
					end
				end
				for a = i, i2 do
					for b = j, j2 do
						usado[`{a}:{b}`] = true
					end
				end
				table.insert(lista, { i, i2, j, j2 })
			end
		end
	end
	return lista
end

function Obra:acabamento(p: Planta.Dados)
	local fixo, telhado = Instance.new("Folder"), Instance.new("Folder")
	fixo.Name, telhado.Name = "Fixed", "Roof"
	local PASSO, METADE = Planta.PASSO, Mapa.LOTE / 2
	local dentro = Planta.dentro(p)
	local function noChao(i: number, j: number): CFrame -- cruzamento de duas linhas
		return self.lote * cf(-METADE + i * PASSO, 0, -METADE + j * PASSO)
	end

	-- vigas: onde a parede vira ou termina
	local pontas: { [string]: { h: number, v: number, i: number, j: number } } = {}
	local function ponta(i, j, eixo)
		local k = `{i}:{j}`
		pontas[k] = pontas[k] or { h = 0, v = 0, i = i, j = j }
		pontas[k][eixo] += 1
	end
	local portas = {}
	for chave, id in p.paredes do
		local eixo, i, j = Planta.lerLinha(chave)
		ponta(i, j, eixo)
		if eixo == "h" then
			ponta(i + 1, j, eixo)
		else
			ponta(i, j + 1, eixo)
		end
		-- de um lado é dentro e do outro é fora: fachada
		local antes = dentro[if eixo == "h" then `{i}:{j - 1}` else `{i - 1}:{j}`] == true
		local depois = dentro[`{i}:{j}`] == true
		if antes ~= depois then
			local x, z, giro = Planta.ondeParede(chave)
			local meio = self.lote * cf(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
			peca(telhado, "Parapet", v3(PASSO, 1.6, 1), meio * cf(0, ALTURA + 1.2, 0), TIJOLO, Enum.Material.Brick)
			peca(telhado, "ParapetTop", v3(PASSO, 0.35, 1.5), meio * cf(0, ALTURA + 2.1, 0), PEDRA, Enum.Material.Concrete)
			local vao = Catalogo.porId[id].vao
			if vao then
				-- a frente do enfeite (-Z) aponta para fora
				local paraFora = if eixo == "h" then (if depois then 0 else 180) else (if depois then 90 else -90)
				local lugar = cf(x, 0, z) * CFrame.Angles(0, math.rad(paraFora), 0)
				if vao == "janela" then
					self:_copiar("FlowerBox", fixo, lugar * cf(0, 0, -0.5))
				end
				if paraFora == 0 then
					self:_copiar("Awning", fixo, lugar * cf(0, 12.3, -0.4))
					if vao == "porta" then
						table.insert(portas, { x = x, z = z })
					end
				end
			end
		end
	end
	for _, q in pontas do
		if (q.h > 0 and q.v > 0) or q.h + q.v == 1 then
			local lados, cheios = 0, 0
			for a = -1, 0 do
				for b = -1, 0 do
					lados += 1
					cheios += if dentro[`{q.i + a}:{q.j + b}`] then 1 else 0
				end
			end
			local alto = if cheios > 0 and cheios < lados then ALTURA + 2.4 else ALTURA + 0.1
			peca(fixo, "Beam", v3(1.3, math.min(alto, ALTURA + 0.1), 1.3), noChao(q.i, q.j) * cf(0, (ALTURA + 0.1) / 2, 0), MADEIRA, Enum.Material.Wood)
			if alto > ALTURA + 1 then
				peca(telhado, "BeamTop", v3(1.6, 2.5, 1.6), noChao(q.i, q.j) * cf(0, ALTURA + 1.3, 0), TIJOLO, Enum.Material.Brick)
			end
		end
	end

	-- o que depende do telhado acompanha as paredes
	local ventiladores = {}
	for uid, o in p.objetos do
		local item = Catalogo.porId[o.id]
		if item.fixo == "telhado" or item.camada == "teto" then
			local x, y, z, giro, solto = Planta.lugar(p, o, dentro)
			local m = self.modelos["objeto" .. uid]
			m:PivotTo(self.lote * cf(x, y, z) * CFrame.Angles(0, math.rad(giro), 0))
			sustentar(m, solto)
			if item.camada == "teto" then
				table.insert(ventiladores, { Planta.areaObjeto(o) })
			end
		end
	end
	local function temVentilador(x: number, z: number): boolean
		for _, q in ventiladores do
			if x > q[1] and x < q[2] and z > q[3] and z < q[4] then
				return true
			end
		end
		return false
	end

	-- laje e lâmpadas (o ventilador já tem a dele)
	for _, r in retangulos(dentro) do
		local largura, fundo = (r[2] - r[1] + 1) * PASSO, (r[4] - r[3] + 1) * PASSO
		peca(telhado, "Slab", v3(largura, 0.6, fundo), noChao(r[1], r[3]) * cf(largura / 2, ALTURA + 0.3, fundo / 2), TELHA, Enum.Material.Slate)
		peca(telhado, "Ceiling", v3(largura, 0.08, fundo), noChao(r[1], r[3]) * cf(largura / 2, ALTURA - 0.03, fundo / 2), rgb(244, 236, 220), Enum.Material.SmoothPlastic) -- forro claro
		for a = largura / 2 % 12, largura, 12 do
			for b = fundo / 2 % 12, fundo, 12 do
				if a > 1 and b > 1 and a < largura - 1 and b < fundo - 1 and not temVentilador(r[1] * PASSO - METADE + a, r[3] * PASSO - METADE + b) then
					self:_copiar("Lamp", fixo, self.lote:Inverse() * noChao(r[1], r[3]) * cf(a, 0, b))
				end
			end
		end
	end

	-- letreiro em cima da porta que fica mais perto da rua
	local frente = math.huge
	for _, q in portas do
		frente = math.min(frente, q.z)
	end
	local soma, n = 0, 0
	for _, q in portas do
		if q.z == frente then
			soma += q.x
			n += 1
		end
	end
	if n > 0 then
		self:_copiar("Sign", telhado, cf(soma / n, 0, frente))
	end

	if self.fixo then
		self.fixo:Destroy()
		self.telhado:Destroy()
	end
	self.fixo, self.telhado = fixo, telhado
	fixo.Parent, telhado.Parent = self.raiz, self.raiz
end

return Obra
