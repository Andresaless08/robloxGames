-- O que cada jogador leva nas costas. Um tipo de item por vez.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Modelos = require(script.Parent.Modelos)

-- Itens com peça própria: nome em ServerStorage.Modelos e largura nas costas.
-- passo = quanto cada item sobe na pilha (sem passo, usa a altura dele).
-- inclinar = graus para trás, para quem olha de trás ver a face do item.
local ARTE: { [string]: { nome: string, largura: number, passo: number?, inclinar: number } } = {
	pao = { nome = "Pao", largura = 1.3, inclinar = 0 },
	farinha = { nome = "Farinha", largura = 1.3, passo = 0.7, inclinar = 0 },
	carne = { nome = "Carne", largura = 1.8, passo = 0.5, inclinar = 35 },
	-- mesmo tamanho do que está plantado (ver Plantas)
	trigo = { nome = "Trigo", largura = 2.2, passo = 0.5, inclinar = 0 },
	milho = { nome = "Milho", largura = 1.25, passo = 0.55, inclinar = 0 },
	hamburguer = { nome = "Hamburguer", largura = 1.6, inclinar = 0 }, -- só na cozinha de treino
}
local BASE_DA_PILHA = -0.875 -- altura do fundo da pilha em relação ao tronco

local Carregar = {}

Carregar.NOMES = { trigo = "trigo", farinha = "farinha", milho = "milho", pao = "pão", carne = "carne" }

local CORES = {
	trigo = Color3.fromRGB(232, 193, 90),
	farinha = Color3.fromRGB(238, 232, 218),
	milho = Color3.fromRGB(150, 190, 60),
	pao = Color3.fromRGB(200, 140, 80),
	carne = Color3.fromRGB(180, 80, 80),
}

local cargas: { [Player]: { item: string, qtd: number } } = {}

-- Solda a peça nas costas sem pesar nem atrapalhar o personagem.
local function prender(tronco: BasePart, peca: BasePart)
	peca.Anchored = false
	peca.CanCollide = false
	peca.CanQuery = false
	peca.CanTouch = false
	peca.Massless = true
	local solda = Instance.new("WeldConstraint")
	solda.Part0 = tronco
	solda.Part1 = peca
	solda.Parent = peca
end

-- Desenha a pilha nas costas de um personagem (jogador ou funcionário).
function Carregar.empilhar(personagem: Model, item: string?, quantos: number)
	local antiga = personagem:FindFirstChild("Pilha")
	if antiga then
		antiga:Destroy()
	end

	local tronco = (personagem:FindFirstChild("UpperTorso") or personagem:FindFirstChild("Torso")) :: BasePart?
	if not item or not tronco then
		return
	end

	local pilha = Instance.new("Folder")
	pilha.Name = "Pilha"
	local arte = ARTE[item]
	for i = 1, quantos do
		local modelo = if arte then Modelos.criar(arte.nome, arte.largura) else nil
		if arte and modelo then
			local passo = arte.passo or (modelo.PrimaryPart :: BasePart).Size.Y * 0.95
			local lugar = CFrame.new(0, BASE_DA_PILHA + passo * (i - 0.5), 1.15)
			modelo:PivotTo(tronco.CFrame * lugar * CFrame.Angles(math.rad(arte.inclinar), 0, 0))
			for _, parte in modelo:GetDescendants() do
				if parte:IsA("BasePart") then
					prender(tronco, parte)
				end
			end
			modelo.Parent = pilha
		else
			local caixa = Instance.new("Part")
			caixa.Size = Vector3.new(1.6, 0.55, 1)
			caixa.Color = CORES[item]
			caixa.Material = Enum.Material.SmoothPlastic
			caixa.CFrame = tronco.CFrame * CFrame.new(0, -0.6 + 0.6 * (i - 1), 1.1)
			prender(tronco, caixa)
			caixa.Parent = pilha
		end
	end
	pilha.Parent = personagem
end

local function desenhar(jogador: Player)
	local personagem = jogador.Character
	if personagem then
		local carga = cargas[jogador]
		Carregar.empilhar(personagem, carga and carga.item, carga and carga.qtd or 0)
	end
end

local function atualizar(jogador: Player)
	local carga = cargas[jogador]
	jogador:SetAttribute("Item", carga and carga.item or "")
	jogador:SetAttribute("Quantidade", carga and carga.qtd or 0)
	desenhar(jogador)
end

function Carregar.de(jogador: Player): (string?, number)
	local carga = cargas[jogador]
	if carga then
		return carga.item, carga.qtd
	end
	return nil, 0
end

function Carregar.espaco(jogador: Player, item: string): number
	local atual, qtd = Carregar.de(jogador)
	if atual and atual ~= item then
		return 0
	end
	return math.max(0, Formulas.capacidade(jogador, item) - qtd)
end

function Carregar.adicionar(jogador: Player, item: string, quantidade: number)
	local carga = cargas[jogador]
	if not carga then
		carga = { item = item, qtd = 0 }
		cargas[jogador] = carga
	end
	carga.qtd += quantidade
	atualizar(jogador)
end

function Carregar.retirar(jogador: Player): (string?, number)
	local item, qtd = Carregar.de(jogador)
	cargas[jogador] = nil
	atualizar(jogador)
	return item, qtd
end

-- Usa uma parte do que se leva.
function Carregar.gastar(jogador: Player, quantidade: number)
	local carga = cargas[jogador]
	if not carga then
		return
	end
	carga.qtd -= quantidade
	if carga.qtd <= 0 then
		cargas[jogador] = nil
	end
	atualizar(jogador)
end

function Carregar.total(item: string): number
	local soma = 0
	for _, carga in cargas do
		if carga.item == item then
			soma += carga.qtd
		end
	end
	return soma
end

function Carregar.redesenhar(jogador: Player)
	desenhar(jogador)
end

return Carregar
