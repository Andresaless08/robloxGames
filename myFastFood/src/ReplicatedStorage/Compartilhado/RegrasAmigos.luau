-- Amigo que ajuda no restaurante, e os primeiros 10 minutos. Só contas: servidor e aparelho usam as mesmas.
-- O servidor publica em `e.amigos`:
--   ensino  o passo de agora (PASSOS), ou nil para quem já aprendeu; n = que número ele tem
--   custo   o preço do passo ("mesa" e "contratar"); 0 = já tem no inventário
--   adiou   já podia pagar faz tempo e não quis: a seta volta para a cozinha
--   lugar   { x, z } onde cabe a segunda mesa
--   trava   o que mais segura o restaurante: { tipo, verbo, quem, n } (Servidor/ModuloAmigos)
local Numeros = require(script.Parent:WaitForChild("Numeros"))
local Progresso = require(script.Parent:WaitForChild("Progresso"))

local RegrasAmigos = {
	nome = "amigos", -- a chave no salvamento (d.extra.amigos): nunca mude
	TEXTOS = { -- [código] = { en = , pt = }
		-- os primeiros 10 minutos: o que fazer agora...
		["teach.make"] = { en = "Make a burger at the burger station", pt = "Monte um hambúrguer na mesa de montagem" },
		["teach.wait"] = { en = "A customer is coming! Wait at the checkout", pt = "Vem vindo um cliente! Espere no caixa" },
		["teach.wheat"] = { en = "Let's make buns! Harvest wheat", pt = "Vamos fazer pão! Colha trigo" },
		["teach.milling"] = { en = "The mill is making flour. Wait here", pt = "O moinho está fazendo farinha. Espere aqui" },
		["teach.baking"] = { en = "The buns are baking. Wait here", pt = "O pão está assando. Espere aqui" },
		["teach.calf"] = { en = "Buy a calf at the cattle pen", pt = "Compre um bezerro no curral" },
		["teach.corn"] = { en = "Your calf wants to eat! Harvest corn", pt = "O bezerro quer comer! Colha milho" },
		["teach.table"] = { en = "You can buy a table! Tap Build", pt = "Já dá para comprar a mesa! Toque em Construir" },
		["teach.hire"] = { en = "You can hire someone! Tap Team", pt = "Já dá para contratar! Toque em Equipe" },
		-- ...o nome de cada passo...
		["goal.servir"] = { en = "Serve a customer", pt = "Sirva um cliente" },
		["goal.pao"] = { en = "Make buns", pt = "Faça pão" },
		["goal.mesa"] = { en = "Add a table", pt = "Ponha mais uma mesa" },
		["goal.carne"] = { en = "Make patties", pt = "Faça carne" },
		["goal.contratar"] = { en = "Hire someone", pt = "Contrate alguém" },
		-- ...e o prêmio
		["done.servir"] = { en = "First customer served! +${n}", pt = "Primeiro cliente servido! +${n}" },
		["done.pao"] = { en = "You made buns! +${n}", pt = "Você fez pão! +${n}" },
		["done.mesa"] = { en = "More seats, more money! +${n}", pt = "Mais lugares, mais dinheiro! +${n}" },
		["done.carne"] = { en = "You made patties! +${n}", pt = "Você fez carne! +${n}" },
		["done.contratar"] = { en = "Now you're the boss! +${n}", pt = "Agora você é o chefe! +${n}" },
		-- o que está travando
		["jam.lugar"] = { en = "Not enough seats", pt = "Faltam lugares" },
		["jam.caixa"] = { en = "Slow checkout", pt = "Caixa lento" },
		["jam.pao"] = { en = "Not enough buns", pt = "Falta pão" },
		["jam.carne"] = { en = "Not enough patties", pt = "Falta carne" },
		["jam.montagem"] = { en = "Kitchen is too slow", pt = "A cozinha não dá conta" },
		["fix.contratar"] = { en = "Hire: {quem}", pt = "Contrate: {quem}" },
		["fix.treinar"] = { en = "Level up: {quem}", pt = "Melhore: {quem}" },
		["fix.melhorar"] = { en = "Upgrade: {quem}", pt = "Melhore: {quem}" },
		["fix.mesa"] = { en = "Add a table", pt = "Ponha uma mesa" },
		["fix.fama"] = { en = "More tables at fame {n}", pt = "Mais mesas na fama {n}" },
		-- amigos
		["friend.owner_pays"] = { en = "Only the owner can buy here", pt = "Aqui só o dono pode comprar" },
		["friend.gone"] = { en = "This player left", pt = "Este jogador saiu" },
		["friend.invited"] = { en = "{name} wants your help! Go to their restaurant", pt = "{name} quer sua ajuda! Vá ao restaurante" },
		["friend.helping"] = { en = "{name} is helping you!", pt = "{name} está ajudando você!" },
		["friend.returned"] = { en = "What you carried went back to its restaurant", pt = "O que você levava voltou para o restaurante" },
		["friend.max"] = { en = "You got all of today's bonus! Skills still grow", pt = "Você ganhou todo o bônus de hoje! As habilidades ainda crescem" },
		["friend.at"] = { en = "Helping {name}", pt = "Ajudando {name}" },
		["friend.today"] = { en = "Bonus today: ${n} of ${m}", pt = "Bônus de hoje: ${n} de ${m}" },
		["hud.friends"] = { en = "Friends", pt = "Amigos" },
		["friends.title"] = { en = "Friends can help you", pt = "Amigos podem ajudar" },
		["friends.open"] = { en = "My friends can help", pt = "Meus amigos podem ajudar" },
		["friends.open_how"] = { en = "They work, but can't build or buy", pt = "Trabalham, mas não constroem nem compram" },
		["friends.call"] = { en = "Call a friend to play", pt = "Chame um amigo para jogar" },
		["friends.call_how"] = { en = "They earn a bonus for helping", pt = "Quem ajuda ganha um bônus" },
		["friends.invite"] = { en = "Invite", pt = "Convidar" },
		["friends.stop"] = { en = "Stop", pt = "Parar" },
		["friends.friend"] = { en = "Your friend", pt = "Seu amigo" },
		["friends.player"] = { en = "In this server", pt = "Neste servidor" },
		["friends.can"] = { en = "Can help you", pt = "Pode ajudar você" },
		["friends.here"] = { en = "Helping now", pt = "Ajudando agora" },
	},
	LISTA = {}, -- tarefas do botão, como em Tarefas.LISTA; `figura` = ícone
	LUGARES = {}, -- lugares fixos fora da planta, em medidas do lote
	IDS = {}, -- itens do Catalogo onde quem decide o botão é `qual`, daqui
	ITENS = {}, -- o que mais se leva na mão
}

------------------------------------------------------------------ salvamento

-- A ordem dos primeiros 10 minutos. Os nomes vão para o salvamento: nunca mude.
RegrasAmigos.PASSOS = { "servir", "pao", "mesa", "carne", "contratar" }

-- Do que veio da nuvem (ou nil) para o que o jogo usa. Confere tudo.
function RegrasAmigos.ler(v: any): any
	v = if type(v) == "table" then v else {}
	local function inteiro(n: any, maior: number): number
		return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, maior) else 0
	end
	local feitos = {}
	for _, passo in RegrasAmigos.PASSOS do
		feitos[passo] = if type(v.feitos) == "table" and v.feitos[passo] == true then true else nil
	end
	return {
		comecou = v.comecou == true, -- false: jogador novo, ou salvo antes de existir o ensino (ModuloAmigos.entrou resolve)
		feitos = feitos,
		aberto = v.aberto ~= false, -- os amigos do Roblox podem ajudar
		dia = inteiro(v.dia, 1e6), -- dia (UTC) da última ajuda, e quantos trabalhos já valeram bônus nele
		ajudas = inteiro(v.ajudas, Numeros.ajudaTarefas),
	}
end

-- O passo de agora e o número dele, ou nil se já fez todos. Quem fez fora de ordem não repete.
function RegrasAmigos.passo(feitos: { [string]: boolean }): (string?, number)
	local agora, n = nil, 1
	for _, passo in RegrasAmigos.PASSOS do
		if feitos[passo] then
			n += 1
		else
			agora = agora or passo
		end
	end
	return agora, n
end

------------------------------------------------------------------ bônus de quem ajuda

-- Quanto vale cada trabalho no restaurante de um amigo, pela fama de quem ajuda. No máximo Numeros.ajudaTarefas por dia.
function RegrasAmigos.bonus(fama: number): number
	return math.floor(Numeros.valorPedido[Progresso.fase(fama)] * Numeros.ajudaPorTarefa / 100 + 0.5)
end
-- Só o que faz a comida andar. Colher e pegar não contam: dá para pegar e largar a mesma coisa o dia todo.
RegrasAmigos.VALE = { guardar_trigo = true, por_farinha = true, sovar = true, tirar_pao = true, por_milho = true, moer = true, fritar = true, montar = true, servir = true } :: { [string]: boolean }

------------------------------------------------------------------ a seta dos primeiros 10 minutos

-- um campo deste tipo com alguma planta pronta
local function campoPronto(e: any, tipo: string): string?
	for chave, campo in e do
		if type(campo) == "table" and campo.u and campo.t == tipo and table.find(campo.u, 0) then
			return string.sub(chave, 2)
		end
	end
	return nil
end

-- Entrega a quem está no caixa, se já há o pedido inteiro.
local function entregar(e: any): (string?, string?)
	if (e.m.pede or 0) > 0 and e.k.lanches >= e.m.pede and not e.k.equipe.salon then
		return "guide.serve", "checkout"
	end
	return nil
end

local ENSINA = {}

function ENSINA.servir(e: any): (string?, string?)
	local k = e.k
	local codigo, id = entregar(e)
	if codigo then
		return codigo, id
	elseif k.lanches < math.max(3, e.m.total or 0) and k.pao > 0 and k.fritas > 0 and not Progresso.alguem(k.equipe, "assembly") then
		return "teach.make", "assembly"
	elseif k.lanches >= math.max(1, e.m.pede or 0) then
		return "teach.wait", "checkout"
	end
	return nil
end

-- Uma massa por vez, até a primeira fornada. Enquanto assa, atende.
function ENSINA.pao(e: any): (string?, string?, string?)
	local k = e.k
	if k.assado > 0 and not Progresso.alguem(k.equipe, "oven") then
		return "guide.oven", "oven"
	end
	local codigo, id = entregar(e)
	if codigo then
		return codigo, id
	elseif k.assa + k.pronta > 0 then
		return "teach.baking", "oven"
	elseif k.massa > 0 and k.tem.oven and not Progresso.alguem(k.equipe, "dough") then
		return "guide.knead", "dough"
	elseif k.farinha > 0 and not Progresso.alguem(k.equipe, "mill") then
		return "guide.flour", "mill"
	elseif k.trigo + k.moe > 0 and not Progresso.alguem(k.equipe, "mill") then
		return "teach.milling", "mill"
	end
	local uid = not k.equipe.field and campoPronto(e, "trigo")
	if uid then
		return "teach.wheat", "field_wheat", uid
	end
	return nil
end

-- O bezerro, o milho dele, e a carne dos bois que já estavam no curral.
function ENSINA.carne(e: any, dinheiro: number): (string?, string?, string?)
	local k = e.k
	local codigo, id = entregar(e)
	if codigo then
		return codigo, id
	end
	local vazio, bois, pedem = nil, 0, false
	for chave, curral in e do
		if type(curral) == "table" and curral.bois then
			vazio = vazio or (#curral.bois < Progresso.valor(k.niv, "bois") and string.sub(chave, 2) or nil)
			local quer = 0
			for _, boi in curral.bois do
				bois += 1
				quer += Numeros.milhoPorBoi - boi.comeu - (if boi.ate then 1 else 0)
			end
			pedem = pedem or quer > curral.milho
		end
	end
	if vazio and bois == 0 and dinheiro >= (if k.gratis then 0 else Numeros.precoBezerro) then
		return "teach.calf", "pen", vazio
	end
	local uid = pedem and not k.equipe.field and campoPronto(e, "milho")
	if uid then
		return "teach.corn", "field_corn", uid
	elseif k.doca > 0 then
		return "guide.beef", "dock"
	end
	return nil
end

-- Estes dois se fazem na tela: a seta some do chão e aponta o botão (Cliente/TelaAmigos).
-- Sem o dinheiro, a seta de sempre mostra como ganhar.
function ENSINA.mesa(e: any, dinheiro: number): string?
	return if dinheiro >= e.amigos.custo and not e.amigos.adiou then "teach.table" else nil
end
function ENSINA.contratar(e: any, dinheiro: number): string?
	return if dinheiro >= e.amigos.custo and not e.amigos.adiou then "teach.hire" else nil
end

function RegrasAmigos.guiaAntes(e: any, mao: any, dinheiro: number): (string?, string?, string?)
	local passo = e.amigos and e.amigos.ensino
	if not passo or mao.item then -- com algo na mão, a seta de sempre diz onde pôr
		return nil
	end
	return ENSINA[passo](e, dinheiro)
end

return RegrasAmigos
