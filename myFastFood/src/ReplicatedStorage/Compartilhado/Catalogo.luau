-- Tudo o que se constrói no lote. O `id` vai para o salvamento: nunca mude nem reaproveite.
-- O nome na tela é o texto "item.<id>". O desenho é o modelo de mesmo nome em ReplicatedStorage.Moldes.
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local Catalogo = {}

export type Item = {
	id: string,
	aba: string,
	tipo: string, -- "parede", "piso" ou "objeto"
	preco: number,
	vao: string?, -- em parede: "porta" ou "janela"
	largura: number?, -- em objeto: espaço que ocupa, com a frente para a rua
	fundo: number?,
	limite: number?, -- quantos o jogador pode ter
	fama: number?, -- a partir de qual fama
	bonus: number?, -- quanto aumenta a renda (%) enquanto está no restaurante
}

Catalogo.ABAS = { "walls", "floors", "tables", "kitchen", "farm", "extras" }

Catalogo.ITENS = {
	{ id = "wall_brick", aba = "walls", tipo = "parede", preco = 10 },
	{ id = "window_brick", aba = "walls", tipo = "parede", vao = "janela", preco = 15 },
	{ id = "door_brick", aba = "walls", tipo = "parede", vao = "porta", preco = 20 },
	{ id = "wall_cream", aba = "walls", tipo = "parede", preco = 10 },
	{ id = "window_cream", aba = "walls", tipo = "parede", vao = "janela", preco = 15 },
	{ id = "door_cream", aba = "walls", tipo = "parede", vao = "porta", preco = 20 },

	{ id = "floor_checker", aba = "floors", tipo = "piso", preco = 5 },
	{ id = "floor_wood", aba = "floors", tipo = "piso", preco = 5 },
	{ id = "floor_stone", aba = "floors", tipo = "piso", preco = 5 },

	{ id = "table", aba = "tables", tipo = "objeto", largura = 9, fundo = 9, preco = 0 }, -- preço e limite: ver abaixo

	{ id = "counter", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 2, preco = 30, limite = 12 },
	{ id = "dough", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 3, preco = 0, limite = 1 },
	{ id = "oven", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 3, preco = 0, limite = 1 },
	{ id = "rack", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 2, preco = 0, limite = 1 },
	{ id = "grinder", aba = "kitchen", tipo = "objeto", largura = 3, fundo = 3, preco = 0, limite = 1 },
	{ id = "fridge", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 3, preco = 0, limite = 1 },
	{ id = "fryer", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 3, preco = 0, limite = 1 },
	{ id = "assembly", aba = "kitchen", tipo = "objeto", largura = 5, fundo = 3, preco = 0, limite = 1 },

	{ id = "field_wheat", aba = "farm", tipo = "objeto", largura = 10, fundo = 10, preco = 0, limite = Numeros.trigoCampos },
	{ id = "field_corn", aba = "farm", tipo = "objeto", largura = 10, fundo = 10, preco = 0, limite = Numeros.milhoCampos },
	{ id = "mill", aba = "farm", tipo = "objeto", largura = 9, fundo = 9, preco = 0, limite = 1 },
	{ id = "pen", aba = "farm", tipo = "objeto", largura = 19, fundo = 19, preco = 0, limite = Numeros.currais },
} :: { Item }

-- Objetos entre as famas. O nome em português é o do simulador, que manda no preço, na fama e no bônus.
for _, q in { { "trash_can", "Lixeira", 2, 2 }, { "sidewalk_sign", "Placa na calçada", 3, 2 }, { "cash_register", "Caixa registradora", 2, 2 } } do
	for _, extra in Numeros.extras do
		if extra.nome == q[2] then
			table.insert(Catalogo.ITENS, { id = q[1], aba = "extras", tipo = "objeto", largura = q[3], fundo = q[4], preco = extra.preco, fama = extra.fama, bonus = extra.bonus, limite = 1 })
		end
	end
end

Catalogo.porId = {} :: { [string]: Item }
for _, item in Catalogo.ITENS do
	Catalogo.porId[item.id] = item
end

-- Quantos o jogador pode ter agora (nil = sem limite).
function Catalogo.limite(id: string, fama: number): number?
	if id == "table" then
		local fase = math.clamp(math.floor(fama + 1e-6) + 1, 1, #Numeros.mesasPorFama)
		return Numeros.mesasPorFama[fase]
	end
	return Catalogo.porId[id].limite
end

-- Preço da próxima. `comprados` = quantos já comprou na vida (o que veio de graça não conta).
function Catalogo.preco(id: string, comprados: number): number
	if id == "table" then
		return Numeros.mesasPreco[math.min(comprados + 1, #Numeros.mesasPreco)]
	end
	return Catalogo.porId[id].preco
end

-- Quanto os objetos que estão no restaurante aumentam a renda (%).
function Catalogo.bonus(objetos: { [string]: { id: string } }): number
	local soma = 0
	for _, o in objetos do
		soma += Catalogo.porId[o.id].bonus or 0
	end
	return soma
end

return Catalogo
