-- O cocho das vacas (um por pasto): de madeira, com pés cruzados, e o milho em grão aparece
-- dentro. O bloco recebido fica invisível, só para o botão, a placa e a colisão.

local Cocho = {}

local TABUA = Color3.fromRGB(156, 110, 68)
local ESCURA = Color3.fromRGB(104, 72, 46)
local FORRO = Color3.fromRGB(122, 86, 55)
local GRAO = Color3.fromRGB(236, 184, 42)
local GRAOS = { Color3.fromRGB(255, 212, 66), Color3.fromRGB(243, 190, 40), Color3.fromRGB(226, 160, 30) }

-- Três níveis de milho em grão: pouco (até 2), médio (3) e cheio (4 ou mais).
-- parte do comprimento coberta, altura, largura, grãos soltos por cima e altura da cumeeira
local NIVEIS = {
	{ ate = 2, cobre = 0.4, altura = 0.12, largura = 1.9, graos = 30, cume = 0.08 },
	{ ate = 3, cobre = 0.7, altura = 0.22, largura = 2.25, graos = 80, cume = 0.14 },
	{ ate = math.huge, cobre = 1, altura = 0.42, largura = 2.45, graos = 170, cume = 0.32 },
}

export type Cocho = {
	pasta: Folder,
	fundo: CFrame, -- em cima do forro
	comprido: number,
	monte: Folder?,
	nivel: number,
}

local function peca(tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, pai: Instance, classe: string?): BasePart
	local parte = Instance.new(classe or "Part") :: BasePart
	parte.Anchored = true
	parte.CanCollide = false
	parte.CanTouch = false
	parte.CanQuery = false
	parte.Size = tamanho
	parte.CFrame = cf
	parte.Color = cor
	parte.Material = material
	if parte:IsA("Part") then
		parte.TopSurface = Enum.SurfaceType.Smooth
		parte.BottomSurface = Enum.SurfaceType.Smooth
	end
	parte.Parent = pai
	return parte
end

function Cocho.criar(parte: BasePart, visual: Instance): Cocho
	parte.Transparency = 1
	local pasta = Instance.new("Folder")
	pasta.Name = "CochoVisual"
	pasta.Parent = visual

	local chao = parte.CFrame * CFrame.new(0, -parte.Size.Y / 2, 0)
	local comprimento = parte.Size.X - 0.4

	-- fundo e laterais abertas em V
	peca(Vector3.new(comprimento, 0.25, 2), chao * CFrame.new(0, 1.05, 0), ESCURA, Enum.Material.WoodPlanks, pasta)
	for _, lado in { -1, 1 } do
		local parede = chao * CFrame.new(0, 1.6, lado * 1.33) * CFrame.Angles(lado * math.rad(28), 0, 0)
		peca(Vector3.new(comprimento, 1.25, 0.24), parede, TABUA, Enum.Material.WoodPlanks, pasta)
		peca(Vector3.new(comprimento + 0.2, 0.2, 0.38), parede * CFrame.new(0, 0.66, 0), ESCURA, Enum.Material.Wood, pasta)
		-- tampas das pontas
		peca(Vector3.new(0.32, 1.35, 3), chao * CFrame.new(lado * comprimento / 2, 1.6, 0), ESCURA, Enum.Material.WoodPlanks, pasta)
	end

	-- pés em X
	for _, x in { -comprimento / 2 + 0.7, 0, comprimento / 2 - 0.7 } do
		for _, lado in { -1, 1 } do
			local perna = chao * CFrame.new(x + lado * 0.1, 0.6, 0) * CFrame.Angles(lado * math.rad(48), 0, 0)
			peca(Vector3.new(0.22, 1.75, 0.3), perna, ESCURA, Enum.Material.Wood, pasta)
		end
	end

	-- forro de madeira: vazio, o cocho não pode parecer que tem milho
	peca(Vector3.new(comprimento - 0.5, 0.16, 1.8), chao * CFrame.new(0, 1.55, 0), FORRO, Enum.Material.WoodPlanks, pasta)
	return {
		pasta = pasta,
		fundo = chao * CFrame.new(0, 1.63, 0),
		comprido = comprimento - 0.34,
		monte = nil,
		nivel = 0,
	}
end

-- Uma camada granulada (mais alta no meio quando está cheio) com grãos soltos por cima.
local function encher(cocho: Cocho, nivel: typeof(NIVEIS[1]))
	local fundo, comprido = cocho.fundo, cocho.comprido
	local folha = Instance.new("Folder")
	folha.Name = "Milho"
	folha.Parent = cocho.pasta
	cocho.monte = folha

	local altura, largura, cume = nivel.altura, nivel.largura, nivel.cume
	local faixa = comprido * nivel.cobre -- com pouco milho, o fundo aparece nas pontas
	peca(Vector3.new(faixa, altura, largura), fundo * CFrame.new(0, altura / 2, 0), GRAO, Enum.Material.Pebble, folha)
	if cume > 0 then
		for _, giro in { 0, math.pi } do
			local meia = largura / 2
			local lugar = fundo * CFrame.Angles(0, giro, 0) * CFrame.new(0, altura + cume / 2, -meia / 2)
			peca(Vector3.new(faixa, cume, meia), lugar, GRAO, Enum.Material.Pebble, folha, "WedgePart")
		end
	end

	local sorteio = Random.new(11)
	for i = 1, nivel.graos do
		-- alguns grãos escapam um pouco além do monte
		local ponta = math.min(faixa / 2 + 0.5, comprido / 2 - 0.15)
		local x = sorteio:NextNumber(-ponta, ponta)
		local z = sorteio:NextNumber(-largura / 2 + 0.12, largura / 2 - 0.12)
		local y = if math.abs(x) > faixa / 2 then 0 else altura + cume * (1 - math.abs(z) / (largura / 2))
		local giro = CFrame.Angles(sorteio:NextNumber(-0.6, 0.6), sorteio:NextNumber(0, 6.3), sorteio:NextNumber(-0.6, 0.6))
		local grao = peca(Vector3.new(0.2, 0.13, 0.16), fundo * CFrame.new(x, y + 0.03, z) * giro, GRAOS[i % #GRAOS + 1], Enum.Material.SmoothPlastic, folha)
		grao.CastShadow = false
	end
end

function Cocho.mostrar(cocho: Cocho, quantidade: number)
	local nivel = 0
	if quantidade > 0 then
		for i, dados in NIVEIS do
			if quantidade <= dados.ate then
				nivel = i
				break
			end
		end
	end
	if nivel == cocho.nivel then
		return
	end
	cocho.nivel = nivel
	if cocho.monte then
		cocho.monte:Destroy()
		cocho.monte = nil
	end
	if nivel > 0 then
		encher(cocho, NIVEIS[nivel])
	end
end

return Cocho
