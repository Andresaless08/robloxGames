-- A pilha do que se leva nas costas, em jogadores e em funcionários.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Itens = ReplicatedStorage:WaitForChild("Itens")

local Carga = {}

-- quanto cada item sobe na pilha, e quanto inclina para quem olha de trás ver a face
local PASSO = { trigo = 0.5, milho = 0.55, farinha = 0.7, carne = 0.5, lanche = 1 }
local INCLINA = { carne = 35 }
local COLUNA = 7 -- acima disto, começa outra pilha ao lado

function Carga.por(boneco: Model, item: string, n: number)
	local tronco = boneco:FindFirstChild("UpperTorso") or boneco:FindFirstChild("Torso")
	local antiga = boneco:FindFirstChild("Pile")
	local chave = item .. n
	if not tronco or (antiga and antiga:GetAttribute("O")) == chave or (not antiga and n == 0) then
		return
	end
	if antiga then
		antiga:Destroy()
	end
	local molde = Itens:FindFirstChild(item)
	if n == 0 or not molde then
		return
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Pile"
	pasta:SetAttribute("O", chave)
	local colunas = math.ceil(n / COLUNA)
	local largura = molde:GetAttribute("Largura")
	for i = 1, n do
		local coluna, linha = (i - 1) // COLUNA, (i - 1) % COLUNA
		local m = molde:Clone()
		m:ScaleTo(largura / molde.PrimaryPart.Size.X)
		m:PivotTo((tronco :: BasePart).CFrame * CFrame.new((coluna - (colunas - 1) / 2) * largura * 0.9, -0.875 + (PASSO[item] or molde:GetAttribute("Passo") or 0.8) * (linha + 0.5), 1.15) * CFrame.Angles(math.rad(INCLINA[item] or 0), 0, 0))
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
				local solda = Instance.new("WeldConstraint")
				solda.Part0, solda.Part1 = tronco :: BasePart, p
				solda.Parent = p
				p.Anchored = false
			end
		end
		m.Parent = pasta
	end
	pasta.Parent = boneco
end

return Carga
