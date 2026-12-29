-- O que vai para o salvamento de um jogador, e como ler de volta. Só contas: quem fala com a nuvem é Perfil.
-- Tudo é conferido na volta: item que não existe mais vai para o inventário, número estragado vira o do começo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Cores = require(Compartilhado:WaitForChild("Cores"))
local Extras = require(Compartilhado:WaitForChild("Extras"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))

local Salvo = {}

Salvo.VERSAO = 2 -- 1 = antes de haver um funcionário por máquina (porMaquina)

export type Dados = {
	dinheiro: number,
	ganho: number, -- tudo o que já ganhou na vida, contando o que gastou
	passo: number, -- quantos 0.1 de fama já subiu (Progresso.fama)
	xpFama: number,
	niveis: { [string]: number },
	equipe: { [string]: number }, -- [área] = nível
	forca: number, -- XP das skills
	agilidade: number,
	bezerros: boolean, -- o funcionário do gado compra bezerros sozinho
	estoque: { [string]: number },
	comprados: { [string]: number },
	planta: Planta.Dados?, -- nil = ainda não pegou um lote
	cozinha: any?, -- Cozinha:guardar
	extra: { [string]: any }, -- [nome da novidade] = o que ela guarda (Regras<Nome>.ler)
}

local function numero(v: any, padrao: number, maior: number?): number
	return if type(v) == "number" and v == v then math.clamp(v, 0, maior or 1e12) else padrao
end
local function tabela(v: any): any
	return if type(v) == "table" then v else {}
end
local function contagem(v: any): { [string]: number }
	local lista = {}
	for id, n in tabela(v) do
		if type(id) == "string" then
			lista[id] = math.floor(numero(n, 0, 1e6))
		end
	end
	return lista
end

-- Põe o objeto na grade. O que foi salvo antes da grade procura o encaixe livre mais perto.
local TENTAR = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function encaixar(p: Planta.Dados, o: Planta.Objeto): boolean
	if not (Planta.numeroBom(o.x) and Planta.numeroBom(o.z) and Planta.numeroBom(o.giro)) then
		return false
	end
	local x, z, giro = Planta.encaixar(o.id, o.x, o.z, o.giro)
	o.giro = giro
	for _, q in TENTAR do
		o.x, o.z = x + q[1] * Planta.PASSO, z + q[2] * Planta.PASSO
		if not Planta.problemaObjeto(p, o) then
			return true
		end
	end
	return false
end

local function lerPlanta(v: any, estoque: { [string]: number }): Planta.Dados?
	if type(v) ~= "table" or type(v.objetos) ~= "table" then
		return nil
	end
	local p = Planta.nova()
	local function sobra(id: any)
		if type(id) == "string" then
			estoque[id] = (estoque[id] or 0) + 1
		end
	end
	for chave, id in tabela(v.paredes) do
		local item = type(id) == "string" and Catalogo.porId[id]
		if item and item.tipo == "metade" then
			continue -- volta junto com a primeira
		end
		local cabe = not Planta.problemaParede(p, chave, id)
		for _, linha in if cabe then Planta.linhasDe(chave, id) :: { string } else {} do
			cabe = cabe and p.paredes[linha] == nil
		end
		if cabe then
			Planta.porParede(p, chave, id)
		else
			sobra(id)
		end
	end
	for chave, id in tabela(v.pisos) do
		if Planta.problemaPiso(p, chave, id) then
			sobra(id)
		else
			p.pisos[chave] = id
		end
	end
	local maior = 0
	for uid, o in v.objetos do
		local n = tonumber(uid)
		if type(o) == "table" and n and uid == tostring(n) then
			local novo = { id = o.id, x = o.x, z = o.z, giro = o.giro, cor = Cores.valida(o.cor), detalhe = Cores.valida(o.detalhe) }
			if not encaixar(p, novo) then
				sobra(o.id)
			else
				p.objetos[uid] = novo
				maior = math.max(maior, n)
			end
		end
	end
	p.proximo = math.max(maior + 1, math.floor(numero(v.proximo, 1)))
	-- salvo antes de existir o caixa: ele entra no lugar de um balcão, que vai para o inventário
	if Planta.contar(p, "checkout") == 0 and (estoque.checkout or 0) == 0 then
		local balcao = nil
		for uid, o in p.objetos do
			if o.id == "counter" and (not balcao or tonumber(uid) < tonumber(balcao)) then
				balcao = uid
			end
		end
		if balcao then
			p.objetos[balcao].id = "checkout"
			sobra("counter")
		end
	end
	return p
end

-- Salvo antes de haver um funcionário por máquina: o cozinheiro vira os quatro da cozinha, quem levava a farinha
-- ganha o do moinho, e cada nível comprado de forno, moedor ou fritadeira vira o funcionário que rende o mesmo.
local ANTIGOS = { forno = "oven", moedor = "grinder", frita = "fryer" }
local RENDE = { 0, 4, 7, 9, 10 } -- nível da máquina -> nível do funcionário
local function porMaquina(equipe: any, niveis: any, para: { [string]: number })
	local function ao(area: string, nivel: any)
		local n = math.min(math.floor(numero(nivel, 0)), #Numeros.funcCarrega)
		if n >= 1 then
			para[area] = math.max(para[area] or 0, n)
		end
	end
	ao("mill", equipe.field)
	for _, area in { "dough", "oven", "fryer", "assembly" } do
		ao(area, equipe.kitchen)
	end
	for chave, area in ANTIGOS do
		ao(area, RENDE[math.floor(numero(niveis[chave], 1, #RENDE))])
	end
end

-- Do que veio da nuvem (ou nil, na primeira vez) para o que o jogo usa.
function Salvo.ler(v: any): Dados
	v = tabela(v)
	local d: Dados = {
		dinheiro = numero(v.dinheiro, Numeros.dinheiroInicial),
		ganho = numero(v.ganho, 0),
		passo = 0,
		xpFama = 0,
		niveis = {},
		equipe = {},
		forca = numero(v.forca, 0),
		agilidade = numero(v.agilidade, 0),
		bezerros = v.bezerros ~= false,
		estoque = contagem(v.estoque),
		comprados = contagem(v.comprados),
		planta = nil,
		cozinha = if type(v.cozinha) == "table" then v.cozinha else nil,
		extra = {},
	}
	for _, regra in Extras.LISTA do
		local ok, lido = pcall(regra.ler, tabela(v.extra)[regra.nome])
		d.extra[regra.nome] = if ok then lido else regra.ler(nil)
	end
	-- somar de novo respeita o máximo e a conta de agora
	d.passo, d.xpFama = Progresso.somarFama(math.floor(numero(v.passo, 0, 49)), 0, numero(v.xpFama, 0))
	for _, m in Progresso.MELHORIAS do
		local n = tabela(v.niveis)[m.chave]
		if type(n) == "number" then
			d.niveis[m.chave] = Progresso.nivel({ [m.chave] = math.floor(numero(n, 1)) }, m.chave)
		end
	end
	for _, a in Progresso.TODAS do
		local n = tabela(v.equipe)[a.area]
		if type(n) == "number" then
			d.equipe[a.area] = math.clamp(math.floor(numero(n, 1)), 1, #Numeros.funcCarrega)
		end
	end
	if numero(v.v, 1) < 2 then
		porMaquina(tabela(v.equipe), tabela(v.niveis), d.equipe)
	end
	d.planta = lerPlanta(v.planta, d.estoque)
	return d
end

-- Uma cópia separada, pronta para a nuvem: o jogo continua mudando a original enquanto grava.
function Salvo.copiar(d: Dados): any
	local function copia(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local nova = {}
		for chave, valor in v do
			nova[chave] = copia(valor)
		end
		return nova
	end
	return {
		v = Salvo.VERSAO,
		dinheiro = d.dinheiro,
		ganho = d.ganho,
		passo = d.passo,
		xpFama = d.xpFama,
		niveis = copia(d.niveis),
		equipe = copia(d.equipe),
		forca = math.floor(d.forca),
		agilidade = math.floor(d.agilidade),
		bezerros = d.bezerros,
		estoque = copia(d.estoque),
		comprados = copia(d.comprados),
		planta = copia(d.planta),
		cozinha = copia(d.cozinha),
		extra = copia(d.extra),
	}
end

return Salvo
