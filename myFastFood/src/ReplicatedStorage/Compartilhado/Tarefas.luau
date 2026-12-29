-- O que o botão faz em cada lugar do restaurante, conforme o estoque e o que a pessoa leva.
-- Servidor (para conferir) e aparelho (para mostrar o botão) usam a mesma regra. Só contas.
--
-- `e` é a cozinha de um lote (quem muda é Servidor/Cozinha):
--   k         contadores (trigo, farinha, massa crua, massa pronta para o forno, pao...); o que está dentro de cada
--             máquina agora (Tarefas.DENTRO) e a hora em que acaba (o mesmo nome com "Fim");
--             niv = níveis das melhorias; equipe = nível do funcionário de cada área
--   m         pedidos: pede = hambúrgueres que faltam a quem está no caixa; total = a todos da fila
--   f<uid>    campo: t = tipo; u = para cada pé, 0 se está pronto ou a hora em que fica
--   p<uid>    curral: milho no cocho; bois = { k = lugar, comeu = milhos, ate = fim do milho de agora }
--   v<número> boi andando até o frigorífico: p, t, vel (como as cenas do salão)
--   <nome>    o que cada novidade publica (Extras): "entregas", "robos"... sempre uma tabela sem `u` nem `bois`
local Catalogo = require(script.Parent:WaitForChild("Catalogo"))
local Extras = require(script.Parent:WaitForChild("Extras"))
local Numeros = require(script.Parent:WaitForChild("Numeros"))
local Progresso = require(script.Parent:WaitForChild("Progresso"))

local Tarefas = {}

export type Mao = { item: string?, n: number }

Tarefas.COCHO = 20 -- milhos que cabem no cocho
Tarefas.DOCA = { x = 1.8, z = 65.5 } -- onde saem as caixas de carne, no lote
-- o contador do que está sendo feito em cada máquina
Tarefas.DENTRO = { mill = "moe", dough = "sova", oven = "assa", grinder = "moi", fryer = "frita", assembly = "monta" } :: { [string]: string }
-- Quanto há dentro desta máquina agora. O contador soma as duas iguais; o que está na segunda é o mesmo nome com "2".
-- `lugar` = o id, ou o id com "2" (Progresso.lugar).
function Tarefas.dentro(k: any, lugar: string): number
	local base = Progresso.base(lugar)
	local nome = Tarefas.DENTRO[base]
	local segunda = k[nome .. "2"] or 0
	return if base ~= lugar then segunda else k[nome] - segunda
end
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
	servir = { segundos = 0.8, gesto = "balcao" },
} :: { [string]: { segundos: number?, gesto: string, figura: string? } }
for nome, dados in Extras.TAREFAS do
	assert(Tarefas.LISTA[nome] == nil, "tarefa repetida: " .. nome)
	Tarefas.LISTA[nome] = dados
end

-- Lugares fixos, fora da planta: a doca do frigorífico e os das novidades. O `uid` deles é o próprio id.
-- Devolve x, z (no lote) e a altura da etiqueta, ou nil se agora não existe.
function Tarefas.fixo(e, id: string): (number?, number?, number?)
	if id == "dock" then
		return Tarefas.DOCA.x, Tarefas.DOCA.z, 5.5
	end
	local lugar = Extras.LUGARES[id]
	if type(lugar) == "function" then
		lugar = lugar(e)
	end
	if not lugar then
		return nil
	end
	return lugar.x, lugar.z, lugar.alto or 5.4
end
Tarefas.FIXOS = { "dock" }
for id in Extras.LUGARES do
	table.insert(Tarefas.FIXOS, id)
end

-- pés prontos de um campo
function Tarefas.prontos(campo): number
	local n = 0
	for _, quando in campo.u do
		n += if quando == 0 then 1 else 0
	end
	return n
end

-- hambúrgueres pedidos por toda a fila, e por quem está na frente do caixa
function Tarefas.esperam(e): (number, number)
	return e.m.total or 0, e.m.pede or 0
end

-- hambúrgueres que as novidades também querem (o delivery), além dos que a fila pede
function Tarefas.procura(e): number
	local n = 0
	for _, regra in Extras.LISTA do
		n += if regra.procura then regra.procura(e) else 0
	end
	return n
end

-- A tarefa neste lugar, ou nil se não há nada a fazer. `id` é o do Catalogo, ou "dock".
-- Máquina com funcionário é só dele: aos outros resta levar o que ela usa.
function Tarefas.qual(e, id: string, uid: string, mao: Mao, cabe: number): string?
	id = Catalogo.serve(id)
	local k, item = e.k, mao.item
	local lugar = if k.tem[id .. "2"] == uid then id .. "2" else id
	local ocupada = k.equipe[if lugar == "checkout" then "salon" else lugar] ~= nil and Progresso.daMaquina[id] ~= nil
	if Extras.doId[id] then
		return Extras.doId[id].qual(e, id, uid, mao, cabe)
	end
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
		return if not ocupada and k.farinha > 0 and espaco("farinha") then "pegar_farinha" else nil
	elseif id == "dough" then
		if item == "farinha" then
			return "por_farinha"
		end
		-- a massa pronta vai sozinha para o forno; o forneiro aceita mais algumas esperando
		local espera = if Progresso.alguem(k.equipe, "oven") then 10 else Numeros.fornoLote
		return if not ocupada and k.massa > 0 and k.tem.oven and k.pronta < espera then "sovar" else nil
	elseif id == "oven" then
		return if not ocupada and k.assado > 0 then "tirar_pao" else nil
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
		return if not ocupada and k.moida > 0 and k.tem.fridge and Tarefas.dentro(k, lugar) == 0 then "fritar" else nil
	elseif id == "assembly" then
		return if not ocupada and k.pao > 0 and k.fritas > 0 then "montar" else nil
	elseif id == "checkout" then
		local _, pede = Tarefas.esperam(e)
		return if pede > 0 and k.lanches > 0 and not ocupada then "servir" else nil
	end
	return nil
end

-- O próximo passo de quem está sem saber o que fazer: código do texto, e o lugar (id e, às vezes, uid).
-- O que já tem funcionário não vira dica (ajudar continua valendo).
-- `dinheiro` negativo = a visita, que não compra nada. `compra` = o vaqueiro já compra bezerros sozinho; antes disso, quem compra é o jogador.
-- As novidades podem mandar antes (guiaAntes: o urgente) ou quando não sobrou nada a fazer (guiaDepois).
function Tarefas.guia(e, mao: Mao, dinheiro: number, compra: boolean?): (string?, string?, string?)
	for _, ordem in { "guiaAntes", "", "guiaDepois" } do
		if ordem == "" then
			local codigo, id, uid = Tarefas._producao(e, mao, dinheiro, compra)
			if codigo then
				return codigo, id, uid
			end
			continue
		end
		for _, regra in Extras.LISTA do
			if regra[ordem] then
				local codigo, id, uid = regra[ordem](e, mao, dinheiro)
				if codigo then
					return codigo, id, uid
				end
			end
		end
	end
	return nil
end

function Tarefas._producao(e, mao: Mao, dinheiro: number, compra: boolean?): (string?, string?, string?)
	local k = e.k
	local esperam, pede = Tarefas.esperam(e)
	local procura = Tarefas.procura(e)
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
	elseif mao.item == "milho" then
		local melhor, menor = nil, math.huge
		for chave, valor in e do
			-- primeiro onde há bois
			local tem = string.sub(chave, 1, 1) == "p" and valor.milho + (if #valor.bois == 0 then 100 else 0)
			if tem and valor.milho < Tarefas.COCHO and tem < menor then
				melhor, menor = string.sub(chave, 2), tem
			end
		end
		return if melhor then "guide.feed" else nil, "pen", melhor
	end
	if not k.equipe.salon and pede > 0 and k.lanches > 0 then -- ainda sem caixa: o jogador entrega
		if k.lanches >= pede or k.pao == 0 or k.fritas == 0 then
			return "guide.serve", "checkout"
		end
	end
	if k.assado > 0 and not Progresso.alguem(k.equipe, "oven") then
		return "guide.oven", "oven"
	elseif k.lanches < math.max(3, esperam + procura) then -- com o balcão cheio, sobra tempo para repor o estoque
		if k.pao > 0 and k.fritas > 0 and not Progresso.alguem(k.equipe, "assembly") then
			return "guide.assemble", "assembly"
		elseif not Progresso.alguem(k.equipe, "fryer") and k.moida > 0 and k.frita == 0 and k.fritas < 2 then
			return "guide.fry", "fryer"
		end
	end
	-- repor antes de acabar: o boi e as plantas demoram, e quem espera demais não dá fama
	local alvo = math.max(8, esperam + 4) + math.min(20, procura)
	local assados = k.pao + k.assa + k.assado + k.pronta + k.sova
	local paes = assados + k.massa + k.farinha + k.trigo + k.moe
	local carnes = k.fritas + k.frita + k.moida + k.moi + k.cru
	local vazio, comFome, bois = nil, false, 0
	for chave, valor in e do
		if string.sub(chave, 1, 1) == "p" then
			if #valor.bois < Progresso.valor(k.niv, "bois") then
				vazio = vazio or string.sub(chave, 2)
			end
			local quer = 0
			for _, boi in valor.bois do
				bois += 1
				quer += Numeros.milhoPorBoi - boi.comeu - (if boi.ate then 1 else 0)
			end
			comFome = comFome or quer > valor.milho
		end
	end
	local function doPao(): (string?, string?, string?)
		if k.massa > 0 and assados < alvo and Tarefas.qual(e, "dough", "", mao, 1) then
			return "guide.knead", "dough"
		elseif k.farinha > 0 and assados + k.massa < alvo and not Progresso.alguem(k.equipe, "mill") then
			return "guide.flour", "mill"
		elseif paes < alvo and not k.equipe.field then
			local uid = campoPronto("trigo")
			if uid then
				return "guide.wheat", "field_wheat", uid
			end
		end
		return nil
	end
	local function daCarne(): (string?, string?, string?)
		local vaqueiro = k.equipe.cattle ~= nil
		if k.doca > 0 and carnes < alvo and not vaqueiro then
			return "guide.beef", "dock"
		elseif comFome and not vaqueiro and not k.equipe.field then
			local uid = campoPronto("milho")
			if uid then
				return "guide.corn", "field_corn", uid
			end
		end
		-- o primeiro boi, assim que der; os outros, sem gastar tudo o que tem
		local sobra = if bois == 0 then 1 else 3
		if vazio and not (vaqueiro and compra) and carnes + k.doca < 2 * alvo and dinheiro >= (if k.gratis then 0 else sobra * Numeros.precoBezerro) then
			return "guide.calf", "pen", vazio
		end
		return nil
	end
	local primeiro, segundo = doPao, daCarne
	if carnes < paes then
		primeiro, segundo = daCarne, doPao
	end
	local codigo, id, uid = primeiro()
	if not codigo then
		codigo, id, uid = segundo()
	end
	return codigo, id, uid
end

return Tarefas
