-- Cerca rústica de madeira gasta (moldes CercaPoste e CercaRipa, de ferramentas/montar-moldes).
-- `trecho` serve para o pasto, o curral e a divisa da fazenda.

local ServerStorage = game:GetService("ServerStorage")

local Cerca = {}

local VAO = 4.45 -- distância entre postes para a qual a ripa foi feita
local GIRO = math.rad(40.1) -- a ripa vem na diagonal dentro da malha
local ALTURAS = { 1.05, 2.3 }

-- {x1, x2} da divisa entre a fazenda e o restaurante; os vãos são as passagens
local DIVISA = { { -120, -30 } }
local Z_DA_DIVISA = -8

local sorteio = Random.new(11)

-- De `a` até `b` (no plano do chão de `base`). `escala` diminui a cerca inteira; `solida`
-- impede de passar.
function Cerca.trecho(pai: Instance, base: CFrame, a: Vector3, b: Vector3, escala: number?, solida: boolean?)
	local modelos = ServerStorage:FindFirstChild("Modelos")
	local poste = modelos and modelos:FindFirstChild("CercaPoste") :: BasePart?
	local ripa = modelos and modelos:FindFirstChild("CercaRipa") :: BasePart?
	local comprimento = (b - a).Magnitude
	if not poste or not ripa or comprimento < 0.1 then
		return
	end
	local k = escala or 1
	local vaos = math.max(1, math.round(comprimento / (VAO * k)))
	local vao = comprimento / vaos
	local linha = base * CFrame.lookAt(a, b)

	for i = 0, vaos do
		local p = poste:Clone()
		p.Size = poste.Size * k
		-- cada poste vira para um lado e fica um tico torto, para não parecer carimbo
		p.CFrame = linha
			* CFrame.new(0, p.Size.Y / 2 - 0.1, -vao * i)
			* CFrame.Angles(math.rad(sorteio:NextNumber(-1.5, 1.5)), math.pi / 2 * sorteio:NextInteger(0, 3), math.rad(sorteio:NextNumber(-1.5, 1.5)))
		p.Parent = pai
		if i < vaos then
			for _, altura in ALTURAS do
				local r = ripa:Clone()
				r.Size = ripa.Size * (vao / VAO)
				local lado = if sorteio:NextNumber() < 0.5 then 0 else math.pi
				r.CFrame = linha
					* CFrame.new(0, altura * k, -vao * (i + 0.5))
					* CFrame.Angles(math.rad(sorteio:NextNumber(-1.5, 1.5)), lado + GIRO, 0)
				r.Parent = pai
			end
		end
	end

	if solida then
		local muro = Instance.new("Part")
		muro.Name = "ColisaoCerca"
		muro.Anchored, muro.CanTouch, muro.CanQuery = true, false, false
		muro.Transparency = 1
		muro.Size = Vector3.new(0.5, 3 * k, comprimento)
		muro.CFrame = linha * CFrame.new(0, 1.5 * k, -comprimento / 2)
		muro.Parent = pai
	end
end

function Cerca.criar(visual: Instance)
	local pasta = Instance.new("Folder")
	pasta.Name = "Divisa"
	for _, t in DIVISA do
		Cerca.trecho(pasta, CFrame.identity, Vector3.new(t[1], 0, Z_DA_DIVISA), Vector3.new(t[2], 0, Z_DA_DIVISA), 1, true)
	end
	pasta.Parent = visual
end

return Cerca
