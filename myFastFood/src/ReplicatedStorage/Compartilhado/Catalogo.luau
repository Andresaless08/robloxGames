-- Tudo o que se constrói no lote. O `id` vai para o salvamento: nunca mude nem reaproveite.
-- O nome na tela é o texto "item.<id>". O desenho é o modelo de mesmo nome em ReplicatedStorage.Moldes.
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local Catalogo = {}

export type Item = {
	id: string,
	aba: string,
	tipo: string, -- "parede", "piso" ou "objeto" ("metade" é o 2º quadrado de uma parede de 2)
	preco: number,
	vao: string?, -- em parede: "porta" ou "janela"
	quadrados: number?, -- em parede: 2 na larga (nil = 1)
	cruz: boolean?, -- ocupa só o meio e os 4 lados, sem os cantos
	largura: number?, -- em objeto: espaço que ocupa, com a frente para a rua. Sempre múltiplo de 4 (Planta.PASSO)
	fundo: number?,
	limite: number?, -- quantos o jogador pode ter
	fama: number?, -- a partir de qual fama
	bonus: number?, -- quanto aumenta a renda (%) enquanto está no restaurante
	serve: string?, -- faz o mesmo que este outro item, e conta no limite dele
	segunda: boolean?, -- a primeira vem com o lote; a partir de Numeros.segundaFama dá para comprar mais uma
	premio: boolean?, -- não se compra: só aparece para quem ganhou
	gorjeta: number?, -- decoração: quanto a primeira peça igual aumenta a renda (%); ver RegrasObjetos.decoracao
	camada: string?, -- "chao" (tapete) ou "teto": divide o lugar com os móveis, e as pessoas passam
	pontas: boolean?, -- só os quadrados das duas pontas são ocupados; pelo meio as pessoas passam
	fixo: string?, -- tem um lugar só, fora da grade: "vagas" ou "telhado" (Planta.lugar)
}

Catalogo.ABAS = { "walls", "floors", "tables", "kitchen", "farm", "extras", "decor" }

Catalogo.ITENS = {
	{ id = "wall_brick", aba = "walls", tipo = "parede", preco = 10 },
	{ id = "wall2_brick", aba = "walls", tipo = "parede", quadrados = 2, preco = 20 },
	{ id = "window_brick", aba = "walls", tipo = "parede", vao = "janela", preco = 15 },
	{ id = "window2_brick", aba = "walls", tipo = "parede", vao = "janela", quadrados = 2, preco = 30 },
	{ id = "door_brick", aba = "walls", tipo = "parede", vao = "porta", preco = 20 },
	{ id = "door2_brick", aba = "walls", tipo = "parede", vao = "porta", quadrados = 2, preco = 40 },
	{ id = "wall_cream", aba = "walls", tipo = "parede", preco = 10 },
	{ id = "wall2_cream", aba = "walls", tipo = "parede", quadrados = 2, preco = 20 },
	{ id = "window_cream", aba = "walls", tipo = "parede", vao = "janela", preco = 15 },
	{ id = "window2_cream", aba = "walls", tipo = "parede", vao = "janela", quadrados = 2, preco = 30 },
	{ id = "door_cream", aba = "walls", tipo = "parede", vao = "porta", preco = 20 },
	{ id = "door2_cream", aba = "walls", tipo = "parede", vao = "porta", quadrados = 2, preco = 40 },

	{ id = "floor_checker", aba = "floors", tipo = "piso", preco = 5 },
	{ id = "floor_wood", aba = "floors", tipo = "piso", preco = 5 },
	{ id = "floor_stone", aba = "floors", tipo = "piso", preco = 5 },

	{ id = "table", aba = "tables", tipo = "objeto", largura = 12, fundo = 12, cruz = true, preco = 0 }, -- 5 quadrados; preço e limite: ver abaixo

	{ id = "checkout", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1 }, -- a fila começa na frente dele
	{ id = "counter", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 30, limite = 12 },
	{ id = "dough", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1, segunda = true },
	{ id = "oven", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1, segunda = true },
	{ id = "rack", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1 },
	{ id = "grinder", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1, segunda = true },
	{ id = "fridge", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1 },
	{ id = "fryer", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, limite = 1, segunda = true },
	{ id = "assembly", aba = "kitchen", tipo = "objeto", largura = 8, fundo = 4, preco = 0, limite = 1, segunda = true },

	{ id = "field_wheat", aba = "farm", tipo = "objeto", largura = 12, fundo = 12, preco = 0, limite = Numeros.trigoCampos },
	{ id = "field_corn", aba = "farm", tipo = "objeto", largura = 12, fundo = 12, preco = 0, limite = Numeros.milhoCampos },
	{ id = "mill", aba = "farm", tipo = "objeto", largura = 12, fundo = 12, preco = 0, limite = 1, segunda = true },
	{ id = "pen", aba = "farm", tipo = "objeto", largura = 20, fundo = 20, preco = 0, limite = Numeros.currais },

	-- Burger Factory (RegrasRobos): o carregador vem com o primeiro robô; os móveis, com a última parte
	{ id = "robot_charger", aba = "kitchen", tipo = "objeto", largura = 8, fundo = 4, preco = 0, limite = 1, premio = true },
	{ id = "table_gold", aba = "tables", tipo = "objeto", largura = 12, fundo = 12, cruz = true, preco = 0, serve = "table", premio = true },
	{ id = "counter_gold", aba = "kitchen", tipo = "objeto", largura = 4, fundo = 4, preco = 0, serve = "counter", premio = true },
} :: { Item }

-- Objetos entre as famas. O nome em português é o do simulador, que manda no preço, na fama e no bônus.
-- Cada linha: id, nome no simulador, largura, fundo e o que ele tem de diferente. A ordem é a da fama.
local function doSimulador(lista: { any }, linhas: { any }, aba: string, efeito: string, limite: number)
	for _, q in linhas do
		for _, extra in lista do
			if extra.nome == q[2] then
				local item = { id = q[1], aba = aba, tipo = "objeto", largura = q[3], fundo = q[4], preco = extra.preco, fama = extra.fama, [efeito] = extra.bonus, limite = limite } :: any
				for campo, valor in q[5] or {} do
					item[campo] = valor
				end
				table.insert(Catalogo.ITENS, item)
			end
		end
	end
end
doSimulador(Numeros.extras, {
	{ "trash_can", "Lixeira", 4, 4 },
	{ "sidewalk_sign", "Placa na calçada", 4, 4 },
	{ "cash_register", "Pote de gorjetas", 4, 4 },
	{ "soda_machine", "Máquina de refrigerante", 4, 4 },
	{ "string_lights", "Varal de luzes", 12, 4, { pontas = true } },
	{ "radio", "Rádio com música", 4, 4 },
	{ "patio_umbrella", "Guarda-sóis", 8, 8 },
	{ "potted_plants", "Vasos de planta", 8, 4 },
	{ "ceiling_fan", "Ventilador de teto", 8, 8, { camada = "teto" } },
	{ "ice_cream_machine", "Máquina de sorvete", 4, 4 },
	{ "uniform", "Uniforme novo", 4, 4 },
	{ "neon_sign", "Letreiro de néon", 8, 4 },
	{ "sidewalk_benches", "Bancos na calçada", 12, 4 },
	{ "aquarium", "Aquário", 8, 4 },
	{ "playground", "Parquinho", 12, 12 },
	{ "picture_wall", "Painel de quadros", 8, 4 },
	{ "fountain", "Fonte na entrada", 12, 12 },
	{ "red_carpet", "Tapete vermelho", 8, 12, { camada = "chao" } },
	{ "milkshake_machine", "Máquina de milk-shake", 4, 4 },
	{ "order_screen", "Painel de pedidos", 8, 4 },
	{ "garden", "Jardim", 12, 12 },
	{ "arcade", "Fliperama", 4, 4 },
	{ "big_screen", "Telão", 12, 4 },
	{ "parking_roof", "Cobertura das vagas", 4, 4, { fixo = "vagas" } },
	{ "giant_burger", "Hambúrguer gigante no telhado", 4, 4, { fixo = "telhado" } },
	{ "fireworks", "Fogos na entrada", 4, 4 },
	{ "owner_statue", "Estátua do dono", 8, 8 },
}, "extras", "bonus", 1)
-- decoração: dá para ter várias iguais, mas só a primeira aumenta a gorjeta
doSimulador(Numeros.decoracao, {
	{ "decor_plant", "Planta verde", 4, 4 },
	{ "decor_rug_striped", "Tapete listrado", 8, 8, { camada = "chao" } },
	{ "decor_flower_box", "Jardineira de flores", 4, 4 },
	{ "decor_bush", "Arbusto florido", 4, 4 },
	{ "decor_flower_pot", "Vaso de flores", 4, 4 },
	{ "decor_floor_lamp", "Abajur de pé", 4, 4 },
	{ "decor_easel", "Quadro no cavalete", 4, 4 },
	{ "decor_rug_modern", "Tapete moderno", 8, 8, { camada = "chao" } },
	{ "decor_side_table", "Mesinha com abajur", 4, 4 },
	{ "decor_divider", "Divisória", 8, 4 },
	{ "decor_palm", "Palmeira", 4, 4 },
	{ "decor_bookshelf", "Estante de livros", 4, 4 },
	{ "decor_sofa", "Sofá", 8, 4 },
	{ "decor_rug_round", "Tapete redondo", 8, 8, { camada = "chao" } },
	{ "decor_mirror", "Espelho", 4, 4 },
	{ "decor_flower_arch", "Arco de flores", 12, 4, { pontas = true } },
}, "decor", "gorjeta", 6)

Catalogo.porId = {} :: { [string]: Item }
for _, item in Catalogo.ITENS do
	Catalogo.porId[item.id] = item
	if item.quadrados == 2 then
		local metade = item.id .. "_"
		Catalogo.porId[metade] = { id = metade, aba = "", tipo = "metade", vao = item.vao, preco = 0 }
	end
end

-- O item comum que faz o mesmo que este: a mesa de luxo serve de "table". Lugar fixo ("dock"...) é ele mesmo.
function Catalogo.serve(id: string): string
	return Catalogo.porId[id] and Catalogo.porId[id].serve or id
end

-- Quantos o jogador pode ter agora (nil = sem limite). Os de luxo contam junto com os comuns.
function Catalogo.limite(id: string, fama: number): number?
	id = Catalogo.serve(id)
	if id == "table" then
		local fase = math.clamp(math.floor(fama + 1e-6) + 1, 1, #Numeros.mesasPorFama)
		return Numeros.mesasPorFama[fase]
	end
	local item = Catalogo.porId[id]
	return if item.segunda and fama + 1e-6 >= Numeros.segundaFama then item.limite + 1 else item.limite
end

-- Preço da próxima. `comprados` = quantos já comprou na vida (o que veio de graça não conta).
function Catalogo.preco(id: string, comprados: number): number
	if id == "table" then
		return Numeros.mesasPreco[math.min(comprados + 1, #Numeros.mesasPreco)]
	end
	return if Catalogo.porId[id].segunda then Numeros.maquinaPreco else Catalogo.porId[id].preco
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
