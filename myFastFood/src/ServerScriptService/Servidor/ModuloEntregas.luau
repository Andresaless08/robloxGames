-- Delivery: pedidos, pacotes, caixas de 10, bicicleta, van e caminhões.
-- Quem chama cada função é Lotes.server; o que ela recebe está descrito lá, em "novidades".
-- `s` é o que se publica em e.entregas (descrito em RegrasEntregas): muda aqui, no lugar, e `sujo` manda contar.
-- As outras novidades podem usar f.x.entregas:embalarSozinho(n, agora) e f.x.entregas.caminhoes.
local Compartilhado = game:GetService("ReplicatedStorage"):WaitForChild("Compartilhado")
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasEntregas"))

local PATIO = 12 -- segundos entre uma manobra e outra: dois veículos grandes não usam o pátio ao mesmo tempo
local COMECO = 10 -- pedidos que já chegam junto com um veículo novo

local ModuloEntregas = { nome = "entregas" }
local api: any

local Entregas = {}
Entregas.__index = Entregas

function ModuloEntregas.iniciar(novo: any)
	api = novo
end

------------------------------------------------------------------ abrir, salvar

function ModuloEntregas.abrir(f: any, agora: number)
	local g = f.d.extra.entregas
	local self = setmetatable({
		f = f, tem = g.tem, antes = agora, novos = 0, patio = 0, sujo = true,
		aberto = false, -- o quadro já está no lote
		caminhoes = 0,
		s = { ped = g.ped, pac = g.pac, lim = 0, v = {} } :: any,
	}, Entregas)
	self:_contarVeiculos()
	for chave, dentro in g.v do
		if self.s.v[chave] then
			self.s.v[chave].n = dentro.n
			if dentro.fora and dentro.n > 0 then -- voltou enquanto a pessoa estava fora: o primeiro passo paga
				self.s.v[chave].s, self.s.v[chave].f = agora, agora
			end
		else
			self.s.pac += dentro.n -- o veículo não está mais aqui; a carga fica
		end
	end
	f.x.entregas = self
	self:_abrirQuadro(false)
end

-- O que está na mão, já embalado, volta para a prateleira.
function ModuloEntregas.guardar(f: any, maos: { any })
	local self = f.x.entregas
	if not self then
		return
	end
	local s = self.s
	local d = { tem = self.tem, ped = s.ped, pac = s.pac, v = {} }
	for chave, v in s.v do
		d.v[chave] = { n = v.n, fora = v.s ~= nil }
	end
	for _, mao in maos do
		d.pac += (Regras.UNIDADES[mao.item or ""] or 0) * mao.n
	end
	f.d.extra.entregas = d
end

-- Um amigo saiu do lote com um pacote: ele volta para a prateleira.
function ModuloEntregas.devolver(f: any, mao: any)
	local self, cada = f.x.entregas, Regras.UNIDADES[mao.item or ""]
	if self and cada then
		self.s.pac += cada * mao.n
		self.sujo = true
		mao.item, mao.n = nil, 0
	end
end

function ModuloEntregas.fechar(f: any)
	f.x.entregas = nil
end

-- O segundo caminhão é comprado na Burger Factory, que guarda isso em d.extra.robos.partes.
function Entregas:_contarVeiculos()
	local robos = self.f.d.extra.robos
	local partes = if type(robos) == "table" then robos.partes else nil
	local segundo = type(partes) == "number" and partes >= 1
	for _, q in Regras.VEICULOS do
		local tem = if q.chave == "truck2" then segundo else self.tem[q.chave] == true
		if tem and not self.s.v[q.chave] then
			self.s.v[q.chave] = { n = 0 }
			self.sujo = true
		end
	end
	self.caminhoes = (if self.s.v.truck then 1 else 0) + (if self.s.v.truck2 then 1 else 0)
	self.porMinuto, self.s.lim = Regras.ritmo(self.s.v, self.f.cozinha.e.robos)
end

-- O quadro aparece com o primeiro veículo, ou na fama que libera a bicicleta.
function Entregas:_abrirQuadro(avisa: boolean)
	if not self.aberto and (next(self.s.v) or Progresso.liberou(api.fama(self.f), Regras.FAMA)) then
		self.aberto, self.sujo = true, true
		if avisa and not next(self.s.v) then
			api.recado(self.f, "delivery.open", nil, true)
		end
	end
end

------------------------------------------------------------------ embalar e carregar

-- Tira até `n` hambúrgueres do balcão para os pedidos do quadro. Devolve quantos deu.
function Entregas:_embalar(n: number): number
	n = self.f.cozinha:pegarLanches(math.min(n, Regras.sobra(self.f.cozinha.e)))
	self.s.ped -= n
	self.sujo = true
	return n
end

-- Da prateleira para os veículos que estão na vaga, os pequenos primeiro.
function Entregas:_encher()
	local s = self.s
	for _, q in Regras.VEICULOS do
		local v = s.v[q.chave]
		if s.pac > 0 and v and not v.s and v.n < q.leva then
			local n = math.min(s.pac, q.leva - v.n)
			v.n += n
			s.pac -= n
			self.sujo = true
		end
	end
end

-- Embala e põe nos veículos, sem ninguém andar: é o que o robô faz.
function Entregas:embalarSozinho(n: number, _agora: number): number
	n = self:_embalar(math.max(0, math.floor(n)))
	self.s.pac += n
	self:_encher()
	return n
end

local function pegar(item: string)
	return function(f: any, quem: any)
		local self, mao = f.x.entregas, quem.mao
		local cabe = Progresso.carrega(quem.d.forca) - mao.n
		local n = if item == "caixa_lanches"
			then self:_embalar(Regras.CAIXA) / Regras.CAIXA
			else self:_embalar(cabe)
		if n > 0 then
			mao.item, mao.n = item, mao.n + n
		end
		return nil
	end
end

local function largar(mao: any, n: number)
	mao.n -= n
	if mao.n == 0 then
		mao.item = nil
	end
end

ModuloEntregas.FAZER = {
	embalar = pegar("pacote"),
	encaixotar = pegar("caixa_lanches"),
	carregar = function(f: any, quem: any, uid: string)
		local self, mao = f.x.entregas, quem.mao
		local chave = string.sub(uid, 10) -- "delivery_van"
		local v, cada = self.s.v[chave], Regras.UNIDADES[mao.item]
		local falta = Regras.porChave[chave].leva - v.n
		-- a última caixa pode não caber inteira: o que sobra dela vai para a prateleira
		local usa = math.min(mao.n, math.ceil(falta / cada))
		local entra = math.min(falta, usa * cada)
		v.n += entra
		self.s.pac += usa * cada - entra
		self.sujo = true
		largar(mao, usa)
		return nil
	end,
	por_prateleira = function(f: any, quem: any)
		local self, mao = f.x.entregas, quem.mao
		self.s.pac += mao.n * Regras.UNIDADES[mao.item]
		self.sujo = true
		largar(mao, mao.n)
		return nil
	end,
}

------------------------------------------------------------------ compras e o botão Mandar

ModuloEntregas.PEDIDOS = {
	entregas_comprar = function(f: any, chave: any): (string?, any?)
		local self = f.lote and f.x.entregas
		local q = type(chave) == "string" and Regras.porChave[chave]
		if not self or not q or not q.preco then
			return "delivery.factory"
		elseif self.tem[chave] then
			return "build.max"
		end
		local problema, valores = api.pagar(f, q)
		if not problema then
			self.tem[chave] = true
			self:_contarVeiculos()
			self.s.ped = math.min(self.s.lim, self.s.ped + COMECO)
			self:_abrirQuadro(false)
		end
		return problema, valores
	end,
	entregas_mandar = function(f: any, chave: any): string?
		local self = f.lote and f.x.entregas
		local v = self and type(chave) == "string" and self.s.v[chave]
		if not v or v.s then
			return "delivery.not_here"
		elseif v.n == 0 then
			return "delivery.empty"
		end
		v.vai = true -- sai assim que o pátio ficar livre
		self.sujo = true
		return nil
	end,
}

------------------------------------------------------------------ o tempo

-- Algum veículo grande manobrando perto da hora `quando`? A bicicleta passa em qualquer lugar.
function Entregas:_patioOcupado(quando: number): boolean
	if math.abs(quando - self.patio) < PATIO then
		return true
	end
	for chave, v in self.s.v do
		if chave ~= "bike" and v.f and math.abs(quando - v.f) < PATIO then
			return true
		end
	end
	return false
end

function Entregas:_sair(q: any, agora: number)
	local v = self.s.v[q.chave]
	local volta = agora + Regras.viagem(q.chave, self.s.v, self.f.cozinha.e.robos)
	if q.chave ~= "bike" then
		if self:_patioOcupado(agora) then
			return
		end
		while self:_patioOcupado(volta) do
			volta += PATIO / 2
		end
		self.patio = agora
	end
	v.s, v.f, v.vai = agora, volta, nil
	self.sujo = true
end

-- Cada entrega vale como um cliente feliz da fase de agora.
function Entregas:_voltar(chave: string)
	local v = self.s.v[chave]
	local n, fase = v.n, Progresso.fase(api.fama(self.f))
	v.n, v.s, v.f = 0, nil, nil
	self.sujo = true
	local valor = api.receber(self.f, n * Numeros.valorPedido[fase], n * Numeros.famaXp[fase])
	api.recado(self.f, "delivery.back", { n = n, v = "$" .. valor }, true)
end

function ModuloEntregas.passo(f: any, agora: number)
	local self = f.x.entregas
	if not self then
		return
	end
	local s = self.s
	local passou = math.clamp(agora - self.antes, 0, 1)
	self.antes = agora
	self:_contarVeiculos()
	self:_abrirQuadro(true)
	if not self.aberto then
		return
	end
	-- pedido parado não pune: com o quadro cheio, só não chega mais
	self.novos += passou * self.porMinuto / 60
	if self.novos >= 1 then
		self.novos -= 1
		if s.ped < s.lim then
			s.ped += 1
			self.sujo = true
		end
	end
	for _, q in Regras.VEICULOS do
		local v = s.v[q.chave]
		if v and v.f and agora >= v.f then
			self:_voltar(q.chave)
		end
	end
	self:_encher()
	for _, q in Regras.VEICULOS do
		local v = s.v[q.chave]
		if v and not v.s and v.n > 0 and (v.vai or v.n >= q.leva) then
			self:_sair(q, agora)
		end
	end
	if self.sujo then
		self.sujo = false
		api.publicar(f, "entregas", s)
	end
end

return ModuloEntregas
