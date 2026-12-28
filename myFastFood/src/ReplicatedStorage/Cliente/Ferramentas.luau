-- Objetos que os bonecos seguram nas mãos durante as ações (colher, levar, despejar).
-- Cada um é um Model montado com peças simples. A peça invisível "Cabo" é o ponto de pega:
-- numa mão, onde a mão segura; em duas mãos, o meio entre as mãos.
-- Orientação: +Y para cima, -Z para a frente do boneco, +X para a direita dele.
-- Copiado do Último Hambúrguer.
-- Uso: local Ferramentas = require(ReplicatedStorage.Cliente.Ferramentas)
--      local modelo = Ferramentas.criar("foice")   -- Model novo, sem Parent; nil se o nome não existir

local Ferramentas = {}

local rgb, v3 = Color3.fromRGB, Vector3.new
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric

-- peça básica: presa, sem colisão, sem sombra e sem peso
local function peca(pai: Instance, nome: string, tam: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if forma then
		p.Shape = forma
	end
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = pai
	return p
end

-- cilindro em pé (eixo Y), centro em `pos`
local function cilindroEmPe(pai: Instance, nome: string, diametro: number, altura: number, pos: Vector3, cor: Color3, material: Enum.Material?): Part
	return peca(pai, nome, v3(altura, diametro, diametro), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, material, Enum.PartType.Cylinder)
end

-- cilindro deitado (eixo X), centro em `pos`
local function cilindroX(pai: Instance, nome: string, diametro: number, comprimento: number, pos: Vector3, cor: Color3, material: Enum.Material?): Part
	return peca(pai, nome, v3(comprimento, diametro, diametro), CFrame.new(pos), cor, material, Enum.PartType.Cylinder)
end

-- cilindro deitado (eixo Z: para a frente ou para trás), centro em `pos`
local function cilindroZ(pai: Instance, nome: string, diametro: number, comprimento: number, pos: Vector3, cor: Color3, material: Enum.Material?): Part
	return peca(pai, nome, v3(comprimento, diametro, diametro), CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0), cor, material, Enum.PartType.Cylinder)
end

-- trecho reto de uma lâmina: vai de `a` até `b`, com a largura e a espessura dadas
local function trecho(pai: Instance, nome: string, a: Vector3, b: Vector3, largura: number, altura: number, cor: Color3, material: Enum.Material?): Part
	return peca(pai, nome, v3(largura, altura, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), cor, material)
end

local MONTAGENS: { [string]: (Model) -> () } = {}

-- 1. foice: cabo de madeira curto, lâmina de metal subindo e curvando para a frente
MONTAGENS.foice = function(m: Model)
	cilindroEmPe(m, "Madeira", 0.3, 1.0, v3(0, 0, 0), rgb(176, 126, 78), MADEIRA)
	cilindroEmPe(m, "Virola", 0.34, 0.14, v3(0, 0.52, 0), rgb(201, 162, 90), METAL)
	peca(m, "Pomo", v3(0.34, 0.34, 0.34), CFrame.new(0, -0.55, 0), rgb(201, 162, 90), METAL, Enum.PartType.Ball)
	local pontos = { v3(0, 0.6, 0), v3(0, 1.0, -0.25), v3(0, 1.3, -0.65), v3(0, 1.4, -1.05), v3(0, 1.2, -1.35) }
	for i = 1, #pontos - 1 do
		trecho(m, "Lamina" .. i, pontos[i], pontos[i + 1], 0.12, 0.3, rgb(198, 204, 210), METAL)
	end
end

-- 2. feixe: feixinho de trigo dourado amarrado, espigas para cima
MONTAGENS.feixe = function(m: Model)
	local palha, espiga = rgb(222, 176, 80), rgb(236, 176, 60)
	for i = 0, 4 do
		local a = math.rad(72 * i)
		local x, z = 0.12 * math.cos(a), 0.12 * math.sin(a)
		cilindroEmPe(m, "Palha" .. i, 0.1, 1.6, v3(x, 0.45, z), palha)
		cilindroEmPe(m, "Espiga" .. i, 0.2, 0.36, v3(x, 1.45, z), espiga)
	end
	cilindroEmPe(m, "Amarra", 0.4, 0.2, v3(0, 0, 0), rgb(139, 90, 43), TECIDO)
end

-- 3. espiga: espiga de milho amarela com a palha verde por baixo
MONTAGENS.espiga = function(m: Model)
	local palha = rgb(96, 170, 70)
	cilindroEmPe(m, "Grao", 0.42, 1.1, v3(0, 0.95, 0), rgb(250, 200, 50))
	cilindroEmPe(m, "Ponta", 0.18, 0.16, v3(0, 1.58, 0), rgb(226, 160, 60))
	cilindroEmPe(m, "Haste", 0.16, 0.2, v3(0, -0.2, 0), palha)
	for i = 0, 5 do
		local cf = CFrame.Angles(0, math.rad(60 * i), 0) * CFrame.new(0, 0.4, -0.24) * CFrame.Angles(math.rad(-8), 0, 0)
		peca(m, "Palha" .. i, v3(0.2, 1.0, 0.05), cf, palha)
	end
end

-- 4. saco: saco de farinha de pano claro, amarrado em cima (duas mãos, no meio)
MONTAGENS.saco = function(m: Model)
	local pano = rgb(255, 246, 229)
	cilindroEmPe(m, "Corpo", 1.36, 1.2, v3(0, 0, 0), pano, TECIDO)
	cilindroEmPe(m, "Fundo", 1.38, 0.08, v3(0, -0.62, 0), rgb(226, 214, 190), TECIDO)
	cilindroEmPe(m, "Franzido", 0.95, 0.16, v3(0, 0.66, 0), pano, TECIDO)
	cilindroEmPe(m, "Gargalo", 0.6, 0.3, v3(0, 0.85, 0), pano, TECIDO)
	cilindroEmPe(m, "Faixa", 1.4, 0.16, v3(0, 0.2, 0), rgb(186, 74, 60), TECIDO)
	cilindroEmPe(m, "Cordao", 0.66, 0.1, v3(0, 0.98, 0), rgb(139, 90, 43), TECIDO)
	peca(m, "Lacre", v3(0.24, 0.24, 0.24), CFrame.new(0.1, 1.08, 0), rgb(139, 90, 43), TECIDO, Enum.PartType.Ball)
	peca(m, "Rotulo", v3(0.5, 0.4, 0.04), CFrame.new(0, -0.2, -0.7), rgb(244, 166, 58), TECIDO)
end

-- 5. pá de padeiro: cabo comprido, prancha à frente (uns 2 studs do Cabo) com 2 pães
MONTAGENS.pa_forno = function(m: Model)
	cilindroZ(m, "Madeira", 0.3, 2.1, v3(0, 0, 0.15), rgb(176, 126, 78), MADEIRA)
	cilindroZ(m, "Virola", 0.36, 0.14, v3(0, 0, -0.98), rgb(201, 162, 90), METAL)
	peca(m, "Prancha", v3(2.0, 0.12, 2.2), CFrame.new(0, 0, -2.0), rgb(202, 156, 104), Enum.Material.WoodPlanks)
	peca(m, "Borda", v3(2.0, 0.2, 0.1), CFrame.new(0, 0, -3.1), rgb(104, 70, 46), MADEIRA)
	for _, x in { -0.5, 0.5 } do
		cilindroEmPe(m, "Pao", 0.9, 0.3, v3(x, 0.21, -2.0), rgb(226, 154, 70))
		cilindroEmPe(m, "Topo", 0.8, 0.12, v3(x, 0.42, -2.0), rgb(244, 190, 100))
	end
end

-- 6. bandeja de pães: bandeja rasa de madeira clara com 3 pães
MONTAGENS.bandeja_paes = function(m: Model)
	cilindroEmPe(m, "Aro", 1.8, 0.12, v3(0, 0, 0), rgb(176, 126, 78), MADEIRA)
	cilindroEmPe(m, "Fundo", 1.56, 0.04, v3(0, 0.08, 0), rgb(202, 156, 104), MADEIRA)
	for _, p in { { -0.36, -0.2 }, { 0.36, -0.2 }, { 0, 0.4 } } do
		cilindroEmPe(m, "Pao", 0.72, 0.36, v3(p[1], 0.28, p[2]), rgb(226, 154, 70))
		cilindroEmPe(m, "Topo", 0.6, 0.1, v3(p[1], 0.51, p[2]), rgb(244, 190, 100))
	end
end

-- 7. balde de milho: balde de latão cheio de espigas amarelas
MONTAGENS.balde_milho = function(m: Model)
	local latao, lataoEscuro = rgb(201, 162, 90), rgb(170, 130, 64)
	cilindroEmPe(m, "Balde", 1.5, 1.1, v3(0, 0, 0), latao, METAL)
	cilindroEmPe(m, "Borda", 1.62, 0.12, v3(0, 0.6, 0), lataoEscuro, METAL)
	cilindroEmPe(m, "Base", 1.56, 0.12, v3(0, -0.56, 0), lataoEscuro, METAL)
	cilindroEmPe(m, "Faixa", 1.53, 0.06, v3(0, 0.25, 0), lataoEscuro, METAL)
	cilindroEmPe(m, "Faixa", 1.53, 0.06, v3(0, -0.25, 0), lataoEscuro, METAL)
	cilindroEmPe(m, "Milho", 1.36, 0.3, v3(0, 0.4, 0), rgb(250, 200, 50))
	for _, e in { { 0.3, 0.1, 20 }, { -0.3, -0.1, 110 }, { 0.05, -0.32, 60 }, { -0.12, 0.3, 160 } } do
		local cf = CFrame.new(e[1], 0.7, e[2]) * CFrame.Angles(0, math.rad(e[3]), 0) * CFrame.Angles(0, 0, math.rad(10))
		peca(m, "Espiga", v3(0.62, 0.3, 0.3), cf, rgb(250, 200, 50), nil, Enum.PartType.Cylinder)
	end
end

-- 8. caixa de carne: caixa branca com faixa vermelha e fenda para a alça
MONTAGENS.caixa_carne = function(m: Model)
	local vinho = rgb(186, 74, 60)
	peca(m, "Corpo", v3(1.6, 0.9, 1.1), CFrame.new(), rgb(255, 246, 229))
	peca(m, "Tampa", v3(1.66, 0.1, 1.16), CFrame.new(0, 0.5, 0), rgb(250, 238, 215))
	peca(m, "FaixaFrente", v3(1.62, 0.2, 0.04), CFrame.new(0, 0, -0.56), vinho)
	peca(m, "FaixaTras", v3(1.62, 0.2, 0.04), CFrame.new(0, 0, 0.56), vinho)
	peca(m, "FaixaEsq", v3(0.04, 0.2, 1.12), CFrame.new(-0.81, 0, 0), vinho)
	peca(m, "FaixaDir", v3(0.04, 0.2, 1.12), CFrame.new(0.81, 0, 0), vinho)
	peca(m, "Fenda", v3(0.6, 0.02, 0.2), CFrame.new(0, 0.56, 0), rgb(48, 44, 42))
end

-- 9. cesto de fritura: alça atrás, cesto de arame à frente, com 2 carnes cruas
MONTAGENS.cesto_carne = function(m: Model)
	local aco, acoEscuro = rgb(198, 204, 210), rgb(128, 134, 142)
	cilindroZ(m, "Alca", 0.22, 1.25, v3(0, 0, -0.125), acoEscuro, METAL)
	local parede = cilindroEmPe(m, "Parede", 1.4, 0.9, v3(0, 0.05, -1.45), acoEscuro, METAL)
	parede.Transparency = 0.55
	cilindroEmPe(m, "Fundo", 1.36, 0.06, v3(0, -0.4, -1.45), acoEscuro, METAL)
	for i = 0, 5 do
		local a = math.rad(60 * i)
		peca(m, "Arame" .. i, v3(0.08, 1.0, 0.08), CFrame.new(0.7 * math.cos(a), 0.05, -1.45 + 0.7 * math.sin(a)), aco, METAL)
	end
	cilindroEmPe(m, "CarneCrua1", 0.6, 0.16, v3(-0.3, -0.29, -1.45), rgb(204, 96, 84))
	cilindroEmPe(m, "CarneCrua2", 0.6, 0.16, v3(0.3, -0.29, -1.45), rgb(204, 96, 84))
end

-- 10. pão: metade de cima de um pão de hambúrguer (cúpula em degraus, com gergelim)
MONTAGENS.pao = function(m: Model)
	local dourado, douradoEscuro = rgb(226, 154, 70), rgb(198, 112, 36)
	cilindroEmPe(m, "Miolo", 1.8, 0.06, v3(0, 0.03, 0), rgb(255, 246, 229))
	cilindroEmPe(m, "Camada1", 1.8, 0.3, v3(0, 0.21, 0), dourado)
	cilindroEmPe(m, "Camada2", 1.7, 0.22, v3(0, 0.47, 0), rgb(214, 132, 52))
	cilindroEmPe(m, "Camada3", 1.45, 0.2, v3(0, 0.68, 0), douradoEscuro)
	cilindroEmPe(m, "Camada4", 1.1, 0.18, v3(0, 0.87, 0), douradoEscuro)
	cilindroEmPe(m, "Topo", 0.6, 0.12, v3(0, 1.02, 0), dourado)
	for i = 0, 3 do
		local a = math.rad(90 * i)
		peca(m, "Gergelim" .. i, v3(0.14, 0.14, 0.14), CFrame.new(0.4 * math.cos(a), 0.99, 0.4 * math.sin(a)), rgb(255, 246, 229), nil, Enum.PartType.Ball)
	end
end

-- 11. carne: disco de carne frita, com a crosta mais escura e as marcas da grelha
MONTAGENS.carne = function(m: Model)
	cilindroEmPe(m, "Crosta", 1.36, 0.2, v3(0, 0.1, 0), rgb(112, 60, 32))
	cilindroEmPe(m, "Miolo", 1.22, 0.12, v3(0, 0.26, 0), rgb(150, 80, 40))
	for i = 0, 2 do
		peca(m, "Marca" .. i, v3(1.1, 0.03, 0.07), CFrame.new(0, 0.33, 0) * CFrame.Angles(0, math.rad(60 * i), 0), rgb(70, 36, 20))
	end
end

-- 12. bandeja de lanche: bandeja vermelha com papel e 1 hambúrguer (pão, carne, pão)
MONTAGENS.bandeja_lanche = function(m: Model)
	local vinho = rgb(186, 74, 60)
	cilindroEmPe(m, "Bandeja", 1.8, 0.12, v3(0, 0, 0), vinho)
	cilindroEmPe(m, "Fundo", 1.56, 0.04, v3(0, 0.08, 0), rgb(150, 55, 45))
	cilindroEmPe(m, "Papel", 1.5, 0.02, v3(0, 0.11, 0), rgb(255, 246, 229), TECIDO)
	cilindroEmPe(m, "PaoBase", 1.0, 0.14, v3(0, 0.19, 0), rgb(194, 118, 46))
	cilindroEmPe(m, "Carne", 0.96, 0.14, v3(0, 0.33, 0), rgb(112, 60, 32))
	cilindroEmPe(m, "PaoCima1", 1.0, 0.12, v3(0, 0.46, 0), rgb(226, 154, 70))
	cilindroEmPe(m, "PaoCima2", 0.88, 0.1, v3(0, 0.57, 0), rgb(214, 132, 52))
	cilindroEmPe(m, "PaoCima3", 0.6, 0.08, v3(0, 0.66, 0), rgb(198, 112, 36))
end

-- 13. pano: pano de limpeza quadrado claro, com barra laranja nas bordas e uma dobra
MONTAGENS.pano = function(m: Model)
	local creme, laranja = rgb(255, 246, 229), rgb(244, 166, 58)
	peca(m, "Tecido", v3(1.2, 0.05, 1.2), CFrame.new(), creme, TECIDO)
	peca(m, "BordaFrente", v3(1.2, 0.06, 0.1), CFrame.new(0, 0, -0.56), laranja, TECIDO)
	peca(m, "BordaTras", v3(1.2, 0.06, 0.1), CFrame.new(0, 0, 0.56), laranja, TECIDO)
	peca(m, "BordaEsq", v3(0.1, 0.06, 1.2), CFrame.new(-0.56, 0, 0), laranja, TECIDO)
	peca(m, "BordaDir", v3(0.1, 0.06, 1.2), CFrame.new(0.56, 0, 0), laranja, TECIDO)
	peca(m, "Dobra", v3(0.8, 0.06, 0.8), CFrame.new(0, 0.05, 0) * CFrame.Angles(0, math.rad(20), 0), rgb(31, 138, 132), TECIDO)
end

-- 14. braçada de trigo: feixes deitados (eixo X), amarrados no meio, espigas numa ponta
MONTAGENS.trigo_bracada = function(m: Model)
	local palha, espiga = rgb(222, 176, 80), rgb(236, 176, 60)
	for i = 0, 4 do
		local a = math.rad(72 * i)
		local y, z = 0.16 * math.cos(a), 0.16 * math.sin(a)
		cilindroX(m, "Palha" .. i, 0.1, 1.8, v3(0, y, z), palha)
		cilindroX(m, "Espiga" .. i, 0.22, 0.4, v3(0.8, y, z), espiga)
	end
	cilindroX(m, "Amarra", 0.44, 0.18, v3(0, 0, 0), rgb(139, 90, 43), TECIDO)
end

-- Monta o objeto pedido. Devolve um Model novo (sem Parent) ou nil se o nome não existir.
function Ferramentas.criar(nome: string): Model?
	local montar = MONTAGENS[nome]
	if not montar then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = nome
	-- o Cabo é o ponto de pega: invisível, sem rotação, no centro da origem do modelo
	local cabo = peca(m, "Cabo", v3(0.2, 0.2, 0.2), CFrame.new(), rgb(255, 255, 255))
	cabo.Transparency = 1
	m.PrimaryPart = cabo
	montar(m)
	return m
end

return Ferramentas
