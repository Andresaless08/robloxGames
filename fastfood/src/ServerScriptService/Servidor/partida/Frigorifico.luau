-- A fachada do frigorífico, do outro lado da rua. Só visual: o bloco "Frigorifico" do
-- mapa (56 x 18 x 40, centro em 70, 9, 116) marca o lugar e fica invisível.
--
-- O prédio é oco. Os dois portões (x=56 e x=84) são vãos de 12 de largura por 11 de
-- altura, e atrás de cada um há um corredor livre (x ±6 do centro, z 96..130, altura
-- 11) por onde os caminhões entram. Nesse corredor não há nenhuma peça: o fundo é um
-- painel escuro em z 130. A porta de enrolar de cada portão é um Model
-- (`Portao1`, `Portao2`) com a etiqueta `PortaoDoFrigorifico`; só as ripas ficam dentro
-- dele, porque o código do jogo (Cliente/Caminhoes) sobe essas peças e esconde o que
-- passa do topo.

local CollectionService = game:GetService("CollectionService")

local Pecas = require(script.Parent.Pecas)

local Frigorifico = {}

local peca, empe, escrever = Pecas.bloco, Pecas.empe, Pecas.escrever
local rgb = Color3.fromRGB

local PAREDE = rgb(214, 222, 229)
local FRISO = rgb(186, 196, 207)
local AZUL = rgb(46, 92, 138)
local AZUL_ESCURO = rgb(34, 62, 96)
local CONCRETO_CLARO = rgb(176, 176, 178)
local INOX = rgb(188, 194, 202)
local ESCURO = rgb(52, 56, 64)
local ESCURO_FUNDO = rgb(26, 28, 32)
local AMARELO = rgb(240, 190, 50)
local VIDRO = rgb(150, 205, 235)
local CREME = rgb(255, 246, 229)
local MADEIRA = rgb(160, 118, 74)
local CAIXA = rgb(192, 148, 96)

local METAL = Enum.Material.Metal
local CIMENTO = Enum.Material.Concrete
local VIDRO_MAT = Enum.Material.Glass

-- medidas do prédio (o bloco do mapa)
local PORTOES = { 56, 84 }
local VAO_LARGURA = 12
local VAO_ALTURA = 11
local FRENTE = 96 -- plano da fachada (rua fica em -Z)
local FUNDO = 136
local ALTURA = 18

function Frigorifico.montar(mapa: Instance, visual: Instance)
	local cenario = mapa:WaitForChild("Cenario")
	local bloco = cenario:WaitForChild("Frigorifico") :: BasePart
	for _, nome in { "Frigorifico", "PortaoFrigorifico", "TelhadoFrigorifico" } do
		local parte = cenario:FindFirstChild(nome) :: BasePart?
		if parte then
			parte.Transparency = 1
			for _, filho in parte:GetChildren() do
				if filho:IsA("SurfaceGui") then
					filho:Destroy()
				end
			end
		end
	end

	local pasta = Instance.new("Folder")
	pasta.Name = "FrigorificoVisual"
	pasta.Parent = visual

	-- caixa pelos cantos, em coordenadas do mapa (x, y, z)
	local function p(x1: number, x2: number, y1: number, y2: number, z1: number, z2: number, cor: Color3, material: Enum.Material?): Part
		return peca(pasta, Vector3.new(x2 - x1, y2 - y1, z2 - z1), CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), cor, material)
	end

	-- casca: paredes com o plano da fachada em z 96,2..96,8 (o vão dos portões fica aberto)
	local NUCLEO_1, NUCLEO_2 = 96.2, 96.8
	p(42, 50, 0, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- esquerda, até o portão
	p(62, 68, 0, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- meio, até a porta de pessoas
	p(72, 78, 0, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- meio, depois da porta
	p(68, 72, 7, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- em cima da porta de pessoas
	p(90, 98, 0, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- direita
	p(50, 62, VAO_ALTURA, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- verga do portão 1
	p(78, 90, VAO_ALTURA, ALTURA, NUCLEO_1, NUCLEO_2, PAREDE, METAL) -- verga do portão 2

	-- laterais, fundo e teto
	p(42, 42.6, 0, ALTURA, FRENTE, FUNDO, PAREDE, METAL)
	p(97.4, 98, 0, ALTURA, FRENTE, FUNDO, PAREDE, METAL)
	p(42, 98, 0, ALTURA, FUNDO - 0.6, FUNDO, PAREDE, METAL)
	p(42, 98, ALTURA, ALTURA + 0.4, FRENTE, FUNDO, CONCRETO_CLARO, METAL)

	-- chão de dentro (fora dos corredores, que ficam com o chão do terreno)
	p(42, 50, 0, 0.3, NUCLEO_2, FUNDO - 0.6, CONCRETO_CLARO, CIMENTO)
	p(62, 78, 0, 0.3, NUCLEO_2, FUNDO - 0.6, CONCRETO_CLARO, CIMENTO)
	p(90, 98, 0, 0.3, NUCLEO_2, FUNDO - 0.6, CONCRETO_CLARO, CIMENTO)

	------------------------------------------------------------ fachada (plano z 96..96,2)
	local DECOR_1, DECOR_2 = FRENTE, FRENTE + 0.2

	-- faixa azul com a tampa escura por cima
	p(42, 98, 16.2, 17.4, DECOR_1, DECOR_2, AZUL, METAL)
	p(42, 98, 17.4, ALTURA, DECOR_1, DECOR_2, AZUL_ESCURO, METAL)

	-- chapas: frisos verticais (no meio, param acima da letra e da porta)
	for _, x in { 43, 49, 91, 97 } do
		p(x - 0.12, x + 0.12, 0.6, 16.2, DECOR_1, DECOR_2, FRISO, METAL)
	end
	for _, x in { 63, 65, 67, 73, 75, 77 } do
		p(x - 0.12, x + 0.12, 0.6, 12.2, DECOR_1, DECOR_2, FRISO, METAL)
	end

	-- letreiro
	local letreiro = p(60, 80, 12.6, 15.6, DECOR_1, DECOR_2, AZUL_ESCURO, METAL)
	escrever(letreiro, Enum.NormalId.Front, "FRIGORÍFICO", CREME)

	-- porta de pessoas entre os portões
	p(68.3, 71.7, 0, 6.8, NUCLEO_1, NUCLEO_2 - 0.2, AZUL_ESCURO, METAL)
	p(68.9, 71.1, 4.2, 6.2, DECOR_1, NUCLEO_1, VIDRO, VIDRO_MAT)
	p(67.6, 68.3, 0, 7.3, DECOR_1, DECOR_2, FRISO, METAL)
	p(71.7, 72.4, 0, 7.3, DECOR_1, DECOR_2, FRISO, METAL)
	p(67.6, 72.4, 6.8, 7.3, DECOR_1, DECOR_2, FRISO, METAL)
	p(70.8, 71.1, 2.6, 3.4, DECOR_1, DECOR_2, INOX, METAL)

	-- janelas altas dos cantos
	for _, lugar in { { 43.6, 48.4, 44, 48 }, { 91.6, 96.4, 92, 96 } } do
		p(lugar[1], lugar[2], 11.8, 15.2, FRENTE, FRENTE + 0.1, ESCURO, METAL)
		p(lugar[3], lugar[4], 12.2, 14.8, FRENTE + 0.1, DECOR_2, VIDRO, VIDRO_MAT)
	end

	-- portões: moldura, marquise sobre o vão e para-choques dos lados
	for _, centro in PORTOES do
		local esq, dir = centro - VAO_LARGURA / 2, centro + VAO_LARGURA / 2
		p(esq - 0.8, esq, 0, VAO_ALTURA, DECOR_1, DECOR_2, FRISO, METAL)
		p(dir, dir + 0.8, 0, VAO_ALTURA, DECOR_1, DECOR_2, FRISO, METAL)
		p(esq - 0.8, dir + 0.8, VAO_ALTURA, VAO_ALTURA + 0.5, DECOR_1, DECOR_2, AZUL_ESCURO, METAL)
		-- marquise rente à fachada e acima de 11 (o caminhão tem 9 de altura)
		p(esq - 1, dir + 1, VAO_ALTURA + 0.5, VAO_ALTURA + 1.3, FRENTE, DECOR_2, AZUL, METAL)
		p(esq - 2.4, esq - 1.2, 0.8, 1.6, FRENTE - 0.1, DECOR_2, AMARELO, METAL)
		p(dir + 1.2, dir + 2.4, 0.8, 1.6, FRENTE - 0.1, DECOR_2, AMARELO, METAL)
	end

	-- pilaretes na calçada, fora do caminho dos caminhões
	for _, x in { 49, 63, 77.5, 91 } do
		empe(pasta, 0.7, 1.5, CFrame.new(x, 0.75, 94.8), AMARELO, METAL)
		empe(pasta, 0.8, 0.2, CFrame.new(x, 1.6, 94.8), ESCURO, METAL)
	end

	-- paletes com caixas, um de cada lado
	for _, dx in { 0, 49 } do
		p(43 + dx, 46 + dx, 0, 0.3, 92.5, 95.5, MADEIRA, Enum.Material.WoodPlanks)
		p(43.2 + dx, 44.6 + dx, 0.3, 1.5, 92.7, 94.1, CAIXA, Enum.Material.WoodPlanks)
		p(44.7 + dx, 46.1 + dx, 0.3, 1.5, 93.3, 94.8, CAIXA, Enum.Material.WoodPlanks)
		p(43.6 + dx, 45.2 + dx, 1.5, 2.7, 92.9, 94.5, CAIXA, Enum.Material.WoodPlanks)
	end

	------------------------------------------------------------ telhado
	-- máquinas de frio: caixa de inox e ventilador por cima
	for _, x in { 52, 66, 80 } do
		p(x - 2.3, x + 2.3, ALTURA + 0.4, ALTURA + 2.2, 108, 112, INOX, METAL)
		empe(pasta, 2.4, 0.25, CFrame.new(x, ALTURA + 2.3, 110), ESCURO, METAL)
	end
	-- cano do telhado
	peca(pasta, Vector3.new(8, 0.5, 0.5), CFrame.new(62, ALTURA + 0.9, 124), FRISO, METAL)

	------------------------------------------------------------ fundo dos corredores
	-- painéis escuros no fim de cada corredor (z 130), para não ver o terreno lá dentro
	p(50, 62, 0, VAO_ALTURA, 130, 130.4, ESCURO_FUNDO, CIMENTO)
	p(78, 90, 0, VAO_ALTURA, 130, 130.4, ESCURO_FUNDO, CIMENTO)

	------------------------------------------------------------ faixa azul das laterais
	p(41.9, 42.1, 16.2, 17.4, FRENTE, FUNDO, AZUL, METAL)
	p(97.9, 98.1, 16.2, 17.4, FRENTE, FUNDO, AZUL, METAL)

	------------------------------------------------------------ portas de enrolar
	-- cada portão é um Model só com as ripas; o código do jogo sobe e esconde o que passa do vão
	for numero, centro in PORTOES do
		local portao = Instance.new("Model")
		portao.Name = "Portao" .. numero
		for i = 0, 10 do
			peca(portao, Vector3.new(VAO_LARGURA - 0.1, 0.86, 0.12), CFrame.new(centro, 0.43 + i, 95.9), AZUL, METAL)
		end
		portao.Parent = pasta
		CollectionService:AddTag(portao, "PortaoDoFrigorifico")
	end
end

return Frigorifico
