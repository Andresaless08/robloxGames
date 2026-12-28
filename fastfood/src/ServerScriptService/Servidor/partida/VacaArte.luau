-- Arte da vaca: separa as canelas da malha para as pernas poderem andar.
-- O corte é feito com o jogo rodando porque o Roblox não salva peças cortadas
-- (salvas no lugar, elas viram blocos quadriculados no jogo).

local GeometryService = game:GetService("GeometryService")
local ServerStorage = game:GetService("ServerStorage")

local VacaArte = {}

-- medidas desta malha, em studs, a partir do centro dela
local ENTRE_AS_PATAS = Vector2.new(0.13, 0.45) -- (x, z)
local JOELHOS = {
	PernaFrenteEsq = Vector2.new(-0.37, -1.19),
	PernaFrenteDir = Vector2.new(0.63, -1.19),
	PernaTrasEsq = Vector2.new(-0.47, 2.05),
	PernaTrasDir = Vector2.new(0.79, 2.1),
}
local ALTURA_DO_JOELHO = 1.1
-- o corpo desce um pouco menos que o topo da canela, para não abrir fresta no passo
local FIM_DO_CORPO = 1.02
local FIM_DA_CANELA = 1.2

local OPCOES = { SplitApart = true, CollisionFidelity = Enum.CollisionFidelity.Box }

local function caixa(tamanho: Vector3, cf: CFrame): Part
	local parte = Instance.new("Part")
	parte.Anchored = true
	parte.Size = tamanho
	parte.CFrame = cf
	parte.Color = Color3.new(1, 1, 1)
	return parte
end

-- o corte pode deixar farelos soltos: só o maior pedaço interessa
local function maior(pecas: { any }, nome: string): BasePart
	local melhor: BasePart? = nil
	local volume = -1
	for _, peca in pecas do
		local v = peca.Size.X * peca.Size.Y * peca.Size.Z
		if v > volume then
			melhor, volume = peca, v
		end
	end
	assert(melhor, "corte vazio em " .. nome)
	melhor.Name = nome
	melhor.Anchored = true
	melhor.CanCollide = false
	melhor.CanTouch = false
	melhor.CanQuery = false
	melhor.Massless = true
	return melhor
end

local function cortar(malha: BasePart): { BasePart }
	local chao = -malha.Size.Y / 2
	local function faixa(altura: number, largura: number, comprimento: number, x: number, z: number): Part
		-- começa um pouco abaixo dos cascos para pegar tudo
		local y = chao + (altura - 0.2) / 2
		return caixa(Vector3.new(largura, altura + 0.2, comprimento), malha.CFrame * CFrame.new(x, y, z))
	end

	local semCanelas = faixa(FIM_DO_CORPO, 10, 16, 0, 0)
	local pecas = { maior(GeometryService:SubtractAsync(malha, { semCanelas }, OPCOES), "Corpo") }

	for nome, joelho in JOELHOS do
		local x = ENTRE_AS_PATAS.X + math.sign(joelho.X - ENTRE_AS_PATAS.X) * 2.5
		local z = ENTRE_AS_PATAS.Y + math.sign(joelho.Y - ENTRE_AS_PATAS.Y) * 4
		local quadrante = faixa(FIM_DA_CANELA, 5, 8, x, z)
		local perna = maior(GeometryService:IntersectAsync(malha, { quadrante }, OPCOES), nome)
		local pivo = malha.CFrame * CFrame.new(joelho.X, chao + ALTURA_DO_JOELHO, joelho.Y)
		perna.PivotOffset = perna.CFrame:ToObjectSpace(pivo)
		table.insert(pecas, perna)
	end
	return pecas
end

-- Troca a "Malha" do molde por "Corpo" e quatro pernas. Demora um instante.
-- Devolve true se cortou agora; se der errado, a vaca fica inteira, sem passo.
function VacaArte.cortarPernas(): boolean
	local pasta = ServerStorage:FindFirstChild("Modelos")
	local molde = pasta and pasta:FindFirstChild("Vaca")
	local malha = molde and molde:FindFirstChild("Malha")
	if not molde or not malha or not malha:IsA("BasePart") then
		return false
	end
	local ok, resultado = pcall(cortar, malha)
	if not ok then
		warn("Vaca sem pernas animadas: " .. tostring(resultado))
		return false
	end
	for _, peca in resultado :: { BasePart } do
		peca.Parent = molde
	end
	malha:Destroy()
	return true
end

return VacaArte
