-- Carro e bicicleta do jogador, a loja da praça e os pedidos urgentes.
-- Quem chama cada função é Lotes.server; o que ela recebe está descrito lá, em "novidades".
-- O veículo no mundo (vaga, banco, sumir) é com Garagem; aqui se confere a compra e se conta o pedido urgente.
local Compartilhado = game:GetService("ReplicatedStorage"):WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasVeiculos"))
local Garagem = require(script.Parent:WaitForChild("Garagem"))

local ModuloVeiculos = { nome = "veiculos", PEDIDOS = {}, FAZER = {} }

local PRIMEIRO = 30 -- segundos entre abrir o lote com um veículo (ou comprar o primeiro) e o primeiro pedido
local OFERTA, BUSCAR = 45, 90 -- segundos para aceitar, e depois para pegar no balcão
local MAXIMO = 60 -- studs por segundo: mais rápido que o carro, só trapaceando

local api: any

local function tem(f: any): { [string]: number }
	return f.d.extra.veiculos.tem
end
-- onde a pessoa está, ou nil. Função do módulo para o teste poder trocar.
function ModuloVeiculos.onde(jogador: Player): Vector3?
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	return raiz and (raiz :: BasePart).Position
end

------------------------------------------------------------------ comprar, pintar, chamar

function ModuloVeiculos.PEDIDOS.veiculo_comprar(f: any, id: any, cor: any): (string?, any)
	local tipo = Regras.tipo(id)
	local aqui = ModuloVeiculos.onde(f.jogador)
	if not tipo or tem(f)[id] then
		return "build.bad_place"
	elseif not aqui or ((aqui - Regras.LOJA) * Vector3.new(1, 0, 1)).Magnitude > Regras.PERTO_DA_LOJA then
		return "vehicles.go_shop"
	end
	local problema, valores = api.pagar(f, tipo)
	if problema then
		return problema, valores
	end
	tem(f)[id] = Regras.cor(cor)
	api.recado(f, "vehicles.bought", nil, true)
	return nil
end

-- trocar a cor é de graça, como nos móveis
function ModuloVeiculos.PEDIDOS.veiculo_pintar(f: any, id: any, cor: any): string?
	if not Regras.tipo(id) or not tem(f)[id] then
		return "build.bad_place"
	end
	tem(f)[id] = Regras.cor(cor)
	Garagem.pintar(f.jogador, id, tem(f)[id])
	return nil
end

function ModuloVeiculos.PEDIDOS.veiculo_chamar(f: any, id: any): string?
	if not Regras.tipo(id) or not tem(f)[id] then
		return "vehicles.go_shop"
	end
	local agora = os.clock()
	if agora - (f.x.chamou or -10) < 1.5 then
		return "build.bad_place"
	end
	f.x.chamou = agora
	local problema = Garagem.chamar(f.jogador, id, tem(f)[id])
	if not problema then
		api.recado(f, "vehicles.here", nil, true)
	end
	return problema
end

function ModuloVeiculos.PEDIDOS.veiculo_guardar(f: any): string?
	Garagem.guardar(f.jogador)
	return nil
end
function ModuloVeiculos.PEDIDOS.veiculo_sair(f: any): string?
	Garagem.sair(f.jogador)
	return nil
end

------------------------------------------------------------------ pedido urgente
-- f.x.urgente = o pedido de agora: etapa "oferta" -> "pegar" -> "levar"; f.x.proximoUrgente = quando vem outro.
-- Os hambúrgueres saem do balcão ao pegar; se o pedido não termina, voltam para lá. Ninguém perde nada.
-- Não há `devolver` (Lotes, "novidades") de propósito: este item sai do lote, também na mão do amigo. Quem o traz de
-- volta é `passo`, quando o tempo acaba ou quem levava larga ou sai do jogo, e `fechar`, quando o dono sai.

local function publicar(f: any)
	local u = f.x.urgente
	api.publicar(f, "veiculos", if u then { urgente = {
		etapa = u.etapa, n = u.n, fase = u.fase, destino = u.destino, caminho = u.caminho, ate = u.ate, saiu = u.saiu,
		x = u.x, z = u.z, quem = u.quem and u.quem.jogador.UserId,
	} } else nil)
end

-- onde ficam os hambúrgueres prontos: o primeiro balcão ou, sem balcão, a mesa de montagem
local function balcao(f: any): any
	local o = f.planta.objetos[f.cozinha.e.k.balcoes[1] or ""]
	if not o then
		for _, outro in f.planta.objetos do
			o = if outro.id == "assembly" then outro else o
		end
	end
	return o
end

local function acabar(f: any, agora: number)
	f.x.urgente = nil
	f.x.proximoUrgente = agora + Numeros.urgenteCada * (0.85 + 0.3 * math.random())
	publicar(f)
end

-- Ainda está com quem pegou? (a mesma mão: ele pode ter largado e pegado o pedido de outro restaurante)
local function naMao(u: any): boolean
	return u.quem.mao == u.mao and u.mao.item == "urgente"
end

-- Os hambúrgueres voltam da mão para o balcão.
local function voltar(f: any)
	local u = f.x.urgente
	f.cozinha:devolverLanches(u.n)
	if naMao(u) then
		u.quem.mao = { n = 0 }
		api.mostrarMao(u.quem.jogador, u.quem.mao)
	end
end

local function criar(f: any, agora: number)
	local fase = Progresso.fase(api.fama(f))
	local n = math.min(Numeros.urgenteLanches[fase], Progresso.carrega(f.d.forca))
	local onde = balcao(f)
	if not onde or f.cozinha.e.k.lanches < n then
		return -- espera ter hambúrguer pronto
	end
	local destino
	repeat
		destino = math.random(#Regras.DESTINOS)
	until Regras.DESTINOS[destino].lote ~= f.lote
	f.x.urgente = {
		etapa = "oferta", n = n, fase = fase, destino = destino, ate = agora + OFERTA,
		caminho = Regras.caminho(f.lote, onde.x, onde.z, destino), x = onde.x, z = onde.z,
	}
	publicar(f)
end

function ModuloVeiculos.PEDIDOS.urgente_aceitar(f: any): string?
	local u = f.x.urgente
	if u and u.etapa == "oferta" and f.lote then
		u.etapa, u.ate = "pegar", workspace:GetServerTimeNow() + BUSCAR
		publicar(f)
	end
	return nil
end

-- o amigo que ajuda também pode levar; quem recebe é o dono
function ModuloVeiculos.FAZER.pegar_urgente(f: any, q: any, _uid: string, agora: number): string?
	local u = f.x.urgente
	if not u or u.etapa ~= "pegar" or q.mao.item or Progresso.carrega(q.d.forca) < u.n or f.cozinha.e.k.lanches < u.n then
		return "job.moved"
	end
	f.cozinha:pegarLanches(u.n)
	q.mao = { item = "urgente", n = u.n }
	local _, _, limite = Regras.tempos(u.caminho)
	u.etapa, u.quem, u.mao, u.saiu, u.ate = "levar", q, q.mao, agora, agora + limite
	publicar(f)
	return nil
end

local function entregar(f: any, agora: number)
	local u = f.x.urgente
	local q = u.quem
	q.mao = { n = 0 }
	api.mostrarMao(q.jogador, q.mao)
	acabar(f, agora)
	local ganhou = api.receber(f, Regras.paga(u.n, u.fase, u.caminho, agora - u.saiu), u.n * Numeros.famaXp[u.fase])
	api.recado(f, "urgent.done", { n = ganhou }, true)
	if q ~= f then
		api.recado(q, "urgent.done", { n = ganhou }, true)
	end
end

function ModuloVeiculos.passo(f: any, agora: number)
	local u = f.x.urgente
	if not u then
		if next(tem(f)) then
			f.x.proximoUrgente = f.x.proximoUrgente or agora + PRIMEIRO
			if agora >= f.x.proximoUrgente then
				criar(f, agora)
			end
		end
	elseif u.etapa ~= "levar" then
		if agora > u.ate then
			acabar(f, agora)
		end
	elseif api.fichas[u.quem.jogador] ~= u.quem or not naMao(u) then -- saiu do jogo, ou largou
		voltar(f)
		acabar(f, agora)
		api.recado(f, "urgent.back")
	elseif agora > u.ate then
		voltar(f)
		acabar(f, agora)
		api.recado(f, "urgent.late")
		if u.quem ~= f then
			api.recado(u.quem, "urgent.late")
		end
	else
		local aqui = ModuloVeiculos.onde(u.quem.jogador)
		local falta = aqui and ((aqui - Regras.DESTINOS[u.destino].onde) * Vector3.new(1, 0, 1)).Magnitude
		if falta and falta <= Regras.CHEGOU and agora - u.saiu >= u.caminho / MAXIMO then
			entregar(f, agora)
		end
	end
end

------------------------------------------------------------------ o que Lotes chama

function ModuloVeiculos.iniciar(novo: any)
	api = novo
	Garagem.iniciar(function(jogador, codigo)
		local f = api.fichas[jogador]
		if f then
			api.recado(f, codigo)
		end
	end, function(jogador)
		local f = api.fichas[jogador]
		return f and f.lote
	end)
end

function ModuloVeiculos.saiu(f: any)
	Garagem.guardar(f.jogador)
end

-- o balcão mudou de lugar
function ModuloVeiculos.mudou(f: any)
	local u = f.x.urgente
	local onde = u and u.etapa ~= "levar" and balcao(f)
	if onde and (onde.x ~= u.x or onde.z ~= u.z) then
		u.x, u.z = onde.x, onde.z
		u.caminho = Regras.caminho(f.lote, u.x, u.z, u.destino)
		publicar(f)
	end
end

-- salvando no meio de uma entrega: os hambúrgueres contam como no balcão
function ModuloVeiculos.guardar(f: any, maos: { any })
	local u = f.x.urgente
	if u and u.etapa == "levar" then
		table.insert(maos, { item = "lanche", n = u.n })
	end
end

-- o dono foi embora com o amigo levando: o pedido acabou
function ModuloVeiculos.fechar(f: any)
	local u = f.x.urgente
	if u and u.etapa == "levar" and u.quem ~= f then
		voltar(f)
	end
	f.x.urgente = nil
end

return ModuloVeiculos
