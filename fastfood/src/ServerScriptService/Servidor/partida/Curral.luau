-- O curral de embarque: chão de terra batida, com marcas de pneu, um pouco de palha e
-- pedrinhas, e uma cerquinha de madeira baixa. A entrada fica no canto nordeste (é por
-- ali que as vacas chegam) e o lado sul fica aberto (o caminhão entra de ré pela estrada).
-- O bloco "Doca" do mapa só marca o lugar: aqui ele fica invisível; a etiqueta, o tamanho
-- e a posição continuam valendo para o vaqueiro e a placa. Tudo sem colisão. Só visual.

local Cerca = require(script.Parent.Cerca)
local Pecas = require(script.Parent.Pecas)

local Curral = {}

local TERRA = Color3.fromRGB(132, 100, 68)
local TERRA_CLARA = Color3.fromRGB(150, 116, 80)
local TERRA_ESCURA = Color3.fromRGB(112, 82, 56)
local RASTRO = Color3.fromRGB(88, 62, 42)
local PALHA = Color3.fromRGB(216, 180, 90)
local PEDRA = Color3.fromRGB(146, 142, 134)

-- O bloco Doca tem 10 x 10 studs. As posições são (x, z) a partir do centro: o lote vai
-- de -5 a 5 nos dois eixos. Z negativo é para dentro da fazenda; Z positivo é a estrada.

-- uma peça achatada no chão, com a altura `espessura` e a borda de cima em cima do chão
local function pedaco(pai: Instance, topo: CFrame, x: number, z: number, largura: number, comprimento: number, giro: number, cor: Color3, material: Enum.Material, espessura: number)
	local cf = topo * CFrame.new(x, espessura / 2, z) * CFrame.Angles(0, math.rad(giro), 0)
	return Pecas.bloco(pai, Vector3.new(largura, espessura, comprimento), cf, cor, material)
end

-- terra batida: um miolo, pedaços de borda irregulares e manchas mais escuras
local function terra(pai: Instance, topo: CFrame)
	pedaco(pai, topo, -0.2, 0.6, 8.6, 7.4, 0, TERRA, Enum.Material.Ground, 0.08)
	pedaco(pai, topo, 0.4, 0.1, 7.2, 8.4, 6, TERRA_CLARA, Enum.Material.Ground, 0.07)
	-- bordas: um pouco para dentro do lote, para não ficar linha reta
	pedaco(pai, topo, -4.3, -2, 1.2, 2.2, 15, TERRA_ESCURA, Enum.Material.Ground, 0.07)
	pedaco(pai, topo, -4.5, 2.6, 1, 2.4, -10, TERRA_CLARA, Enum.Material.Ground, 0.07)
	pedaco(pai, topo, -2.6, -4.4, 2.6, 1.2, 8, TERRA_ESCURA, Enum.Material.Ground, 0.07)
	pedaco(pai, topo, 0.4, -4.3, 2, 1.3, -12, TERRA_CLARA, Enum.Material.Ground, 0.07)
	pedaco(pai, topo, 4.3, 0.4, 1.2, 2.6, 5, TERRA_ESCURA, Enum.Material.Ground, 0.07)
	pedaco(pai, topo, -1, 4.4, 3, 1.2, -6, TERRA_ESCURA, Enum.Material.Ground, 0.07)
	-- manchas de barro seco
	pedaco(pai, topo, -2.2, -1.2, 1.6, 1.1, 30, TERRA_ESCURA, Enum.Material.Ground, 0.09)
	pedaco(pai, topo, 2, 1.8, 1.3, 1, -20, TERRA_ESCURA, Enum.Material.Ground, 0.09)
	pedaco(pai, topo, -0.6, 2.6, 0.9, 0.8, 45, TERRA_ESCURA, Enum.Material.Ground, 0.09)
	-- marcas de pneu da carreta, que entra pela estrada (sul) e vai até a rampa
	for _, x in { -2.9, 2.9 } do
		pedaco(pai, topo, x, 0.4, 0.55, 9, 0, RASTRO, Enum.Material.Ground, 0.1)
	end
end

-- um pouco de palha e pedrinhas espalhadas, sem tapar as marcas
local function detalhes(pai: Instance, topo: CFrame)
	local sorteio = Random.new(7)
	for _ = 1, 6 do
		local x, z = sorteio:NextNumber(-4, 4), sorteio:NextNumber(-3.5, 4)
		local giro = sorteio:NextNumber(0, 180)
		local cf = topo * CFrame.new(x, 0.11, z) * CFrame.Angles(0, math.rad(giro), 0)
		Pecas.bloco(pai, Vector3.new(0.5, 0.06, 0.12), cf, PALHA, Enum.Material.Grass)
	end
	for _ = 1, 4 do
		local x, z = sorteio:NextNumber(-4, 4), sorteio:NextNumber(-3.5, 4)
		local cf = topo * CFrame.new(x, 0.12, z) * CFrame.Angles(0, math.rad(sorteio:NextNumber(0, 90)), 0)
		Pecas.bloco(pai, Vector3.new(0.36, 0.24, 0.3), cf, PEDRA, Enum.Material.Slate)
	end
end

local function trecho(pai: Instance, topo: CFrame, a: Vector2, b: Vector2)
	Cerca.trecho(pai, topo, Vector3.new(a.X, 0, a.Y), Vector3.new(b.X, 0, b.Y), 0.75)
end

local function cerca(pai: Instance, topo: CFrame)
	-- norte: vai do canto noroeste até quase o canto nordeste (a entrada fica de x=1 a 5)
	trecho(pai, topo, Vector2.new(-5, -5), Vector2.new(1, -5))
	-- oeste: do canto noroeste até o sul (aberto)
	trecho(pai, topo, Vector2.new(-5, -5), Vector2.new(-5, 5))
	-- leste: começa depois da entrada (z=-2.5) e vai até o sul
	trecho(pai, topo, Vector2.new(5, -2.5), Vector2.new(5, 5))
end

function Curral.preparar(parte: BasePart, visual: Instance)
	parte.Transparency = 1

	local pasta = Instance.new("Folder")
	pasta.Name = "CurralVisual"
	pasta.Parent = visual

	local topo = parte.CFrame * CFrame.new(0, parte.Size.Y / 2, 0)
	terra(pasta, topo)
	detalhes(pasta, topo)
	cerca(pasta, topo)
end

return Curral
