-- O que o botão faz em cada lugar do restaurante, conforme o estoque e o que a pessoa leva.
-- Servidor (para conferir) e aparelho (para mostrar o botão) usam a mesma regra. Só contas.
--
-- `e` é a cozinha de um lote (quem muda é Servidor/Cozinha):
--   k         contadores e máquinas (niv = níveis das melhorias; equipe = nível do funcionário de cada área)
--   m         mesas: [uid] = quantos esperam, ou -1 se está suja
--   f<uid>    campo: t = tipo; u = para cada pé, 0 se está pronto ou a hora em que fica
--   p<uid>    curral: milho no cocho; bois = { k = lugar, comeu = milhos, ate = fim do milho de agora }
--   v<número> boi andando até o frigorífico: p, t, vel (como as cenas do salão)
local Numeros = require(script.Parent:WaitForChild("Numeros"))
local Progresso = require(script.Parent:WaitForChild("Progresso"))

local Tarefas = {}

export type Mao = { item: string?, n: number }

Tarefas.COCHO = 20 -- milhos que cabem no cocho
Tarefas.DOCA = { x = 1.8, z = 65.5 } -- onde saem as caixas de carne, no lote
Tarefas.ALCANCE = 6 -- studs da borda do lugar até a pessoa
-- onde fica cada boi, em medidas do curral: x, z, giro
Tarefas.LUGARES_BOI = { { -4, 1, 30 }, { 3, -3, 200 }, { 0, 4, 100 }, { -5, -5, 250 }, { 6, 3, 320 }, { -1, -1, 160 }, { 4, 0, 60 }, { -6, 4, 10 } }

-- segundos = quanto demora; quem sai do lugar antes do fim não faz. gesto = Cliente/Gestos.
Tarefas.LISTA = {
	colher_trigo = { segundos = 2, gesto = "colher_trigo" },
	colher_milho = { segundos = 2, gesto = "colher_milho" },
	guardar_trigo = { gesto = "moinho" },
	pegar_farinha = { gesto = "moinho" },
	por_farinha = { gesto = "doca" },
	sovar = { segundos = 1, gesto = "sovar" },
	tirar_pao = { gesto = "forno" },
	por_milho = { gesto = "cocho" },
	comprar_bezerro = { gesto = "vaca" },
	pegar_carne = { gesto = "caminhao" },
	moer = { gesto = "doca" },
	fritar = { gesto = "fritadeira" },
	montar = { segundos = 0.8, gesto = "montar" },
	pegar_lanche = { gesto = "balcao" },
	devolver_lanche = { gesto = "balcao" },
	servir = { gesto = "balcao" },
	limpar = { segundos = 1.2, gesto = "mesa" },
} :: { [string]: { segundos: number?, gesto: string } }

-- pés prontos de um campo
function Tarefas.prontos(campo): number
	local n = 0
	for _, quando in campo.u do
		n += if quando == 0 then 1 else 0
	end
	return n
end

-- quantos clientes esperam na mesa; uma mesa com gente esperando; uma mesa suja
function Tarefas.esperam(e): (number, string?, string?)
	local total, mesa, suja = 0, nil, nil
	for uid, n in e.m do
		if n > 0 then
			total += n
			mesa = mesa or uid
		elseif n == -1 then
			suja = suja or uid
		end
	end
	return total, mesa, suja
end

-- A tarefa neste lugar, ou nil se não há nada a fazer. `id` é o do Catalogo, ou "dock".
function Tarefas.qual(e, id: string, uid: string, mao: Mao, cabe: number): string?
	local k, item = e.k, mao.item
	local function espaco(tipo: string): boolean
		return item == nil or (item == tipo and mao.n < cabe)
	end
	if id == "field_wheat" or id == "field_corn" then
		local campo, tipo = e["f" .. uid], if id == "field_wheat" then "trigo" else "milho"
		return if campo and espaco(tipo) and Tarefas.prontos(campo) > 0 then "colher_" .. tipo else nil
	elseif id == "mill" then
		if item == "trigo" then
			return "guardar_trigo"
		end
		return if k.farinha > 0 and espaco("farinha") then "pegar_farinha" else nil
	elseif id == "dough" then
		if item == "farinha" then
			return "por_farinha"
		end
		-- a massa vai sozinha para o forno, que precisa estar vazio
		return if k.massa > 0 and k.tem.oven and k.assa == 0 and k.assado == 0 then "sovar" else nil
	elseif id == "oven" then
		return if k.assado > 0 and k.tem.rack then "tirar_pao" else nil
	elseif id == "pen" then
		local curral = e["p" .. uid]
		if not curral then
			return nil
		elseif item == "milho" then
			return if curral.milho < Tarefas.COCHO then "por_milho" else nil
		end
		return if #curral.bois < Progresso.valor(k.niv, "bois") then "comprar_bezerro" else nil
	elseif id == "dock" then
		return if k.doca > 0 and espaco("carne") then "pegar_carne" else nil
	elseif id == "grinder" then
		return if item == "carne" then "moer" else nil
	elseif id == "fryer" then
		return if k.moida > 0 and k.tem.fridge and k.frita == 0 then "fritar" else nil
	elseif id == "assembly" then
		-- sem nenhum balcão, os prontos ficam aqui mesmo
		if #k.balcoes == 0 then
			if item == "lanche" then
				return "devolver_lanche"
			elseif item == nil and k.lanches > 0 and Tarefas.esperam(e) > 0 then
				return "pegar_lanche"
			end
		end
		return if k.pao > 0 and k.fritas > 0 then "montar" else nil
	elseif id == "counter" then
		if item == "lanche" then
			return "devolver_lanche"
		end
		return if item == nil and k.lanches > 0 then "pegar_lanche" else nil
	elseif id == "table" then
		local mesa = e.m[uid]
		if mesa == -1 then
			return "limpar"
		end
		return if mesa and item == "lanche" then "servir" else nil
	end
	return nil
end

-- O próximo passo de quem está sem saber o que fazer: código do texto, e o lugar (id e, às vezes, uid).
-- O que já tem funcionário não vira dica (ajudar continua valendo).
function Tarefas.guia(e, mao: Mao, dinheiro: number): (string?, string?, string?)
	local k = e.k
	local esperam, mesa, suja = Tarefas.esperam(e)
	local function campoPronto(tipo: string): string?
		for chave, valor in e do
			if string.sub(chave, 1, 1) == "f" and valor.t == tipo and Tarefas.prontos(valor) > 0 then
				return string.sub(chave, 2)
			end
		end
		return nil
	end
	if mao.item == "trigo" then
		return "guide.mill", "mill"
	elseif mao.item == "farinha" then
		return "guide.dough", "dough"
	elseif mao.item == "carne" then
		return "guide.grinder", "grinder"
	elseif mao.item == "lanche" then
		if not mesa and suja and not k.equipe.salon then
			return "guide.clean", "table", suja -- limpar não ocupa as mãos
		end
		return if mesa then "guide.serve" else nil, "table", mesa
	elseif mao.item == "milho" then
		local melhor, menor = nil, Tarefas.COCHO
		for chave, valor in e do
			if string.sub(chave, 1, 1) == "p" and valor.milho < menor then
				melhor, menor = string.sub(chave, 2), valor.milho
			end
		end
		return if melhor then "guide.feed" else nil, "pen", melhor
	end
	if not k.equipe.salon then -- ainda sem garçom: o jogador serve e limpa
		local daParaMais = k.pao > 0 and k.fritas > 0
		if mesa and k.lanches > 0 and (k.lanches >= math.min(esperam, Numeros.jogCarregaInicial) or not daParaMais) then
			return "guide.take", if k.balcoes[1] then "counter" else "assembly", k.balcoes[1]
		elseif suja then
			return "guide.clean", "table", suja
		end
	end
	if k.equipe.kitchen then
		-- o cozinheiro cuida do forno, da fritadeira e da montagem
	elseif k.assado > 0 then
		return "guide.oven", "oven"
	elseif k.lanches < math.max(3, esperam) then -- com o balcão cheio, sobra tempo para repor o estoque
		if k.pao > 0 and k.fritas > 0 then
			return "guide.assemble", "assembly"
		elseif k.moida > 0 and k.frita == 0 and k.fritas < 2 then
			return "guide.fry", "fryer"
		end
	end
	if k.pao == 0 and k.assa == 0 then
		if k.massa > 0 and not k.equipe.kitchen then
			return "guide.knead", "dough"
		elseif k.equipe.field or k.massa > 0 then
			-- o agricultor cuida do trigo e da farinha
		elseif k.farinha > 0 then
			return "guide.flour", "mill"
		elseif k.trigo == 0 and k.moe == 0 then
			local uid = campoPronto("trigo")
			if uid then
				return "guide.wheat", "field_wheat", uid
			end
		end
	end
	if k.fritas == 0 and k.frita == 0 and k.moida == 0 and k.cru == 0 then
		if k.doca > 0 then
			return if k.equipe.cattle then nil else "guide.beef", "dock"
		elseif k.frig > 0 then
			return nil
		end
		local vazio, comFome, bois = nil, false, 0
		for chave, valor in e do
			if string.sub(chave, 1, 1) == "p" then
				vazio = vazio or string.sub(chave, 2)
				bois += #valor.bois
				for _, boi in valor.bois do
					comFome = comFome or not boi.ate
				end
			end
		end
		if bois == 0 then
			local pode = k.gratis or dinheiro >= Numeros.precoBezerro
			return if vazio and pode then "guide.calf" else nil, "pen", vazio
		elseif comFome and not k.equipe.cattle then
			local uid = campoPronto("milho")
			return if uid then "guide.corn" else nil, "field_corn", uid
		end
	end
	return nil
end

return Tarefas
