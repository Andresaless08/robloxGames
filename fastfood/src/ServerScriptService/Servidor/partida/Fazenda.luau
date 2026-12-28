-- Terrenos, colheita, gado, cocho, curral e câmara fria (os caminhões são do Transporte).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Estado = require(script.Parent.Estado)
local Carregar = require(script.Parent.Carregar)
local Rotulos = require(script.Parent.Rotulos)
local Modelos = require(script.Parent.Modelos)
local VacaArte = require(script.Parent.VacaArte)
local Plantas = require(script.Parent.Plantas)
local Canteiros = require(script.Parent.Canteiros)
local Pasto = require(script.Parent.Pasto)
local Cocho = require(script.Parent.Cocho)
local Curral = require(script.Parent.Curral)
local Transporte = require(script.Parent.Transporte)
local Sons = require(script.Parent.Sons)

local Fazenda = {}

type Lote = {
	tipo: string,
	parte: BasePart,
	indice: number,
	nivel: number,
	disponivel: number,
	visual: Folder,
	plantas: { Plantas.Planta },
	nivelPlantado: number?,
	encomenda: number, -- pasto comprado com o restaurante aberto, que chega amanhã
	-- só nos pastos: cada um tem o seu cocho
	cocho: BasePart?,
	arteDoCocho: Cocho.Cocho?,
	porcoes: number,
	placaDeVacas: BasePart?, -- onde se compra bezerro para este pasto
	vagasNaPlaca: TextLabel?,
	crescendo: { { quantos: number, falta: number } }, -- levas de trigo ou milho a caminho
}

type Vaca = {
	lote: Lote,
	vaga: number,
	crescido: number, -- segundos que já cresceu
	energia: number, -- segundos de crescimento que a última refeição ainda paga
	servida: boolean?, -- há milho para ela depois das mais crescidas do mesmo pasto
	mostrado: number, -- o que a placa mostra, para só redesenhar quando muda
	modelo: Model,
	corpo: BasePart, -- invisível quando há arte: guarda o botão, a placa e a posição
	arte: Model?,
	pernas: { Perna },
	passo: number,
	balanco: number,
	-- indo para o caminhão (depois de escolhida)
	escolhida: boolean,
	caminho: { Vector3 }, -- pontos que ainda faltam, na altura do `corpo`
	vagaNoCaminhao: number?, -- a subida já começou
}

type Perna = {
	parte: BasePart,
	parada: CFrame, -- joelho em relação à arte
	sentido: number,
}

local TAGS = { trigo = "LoteTrigo", milho = "LoteMilho", pasto = "LotePasto" }
local NOMES = { trigo = "Trigo", milho = "Milho", pasto = "Pasto" }

-- medidas da arte da vaca adulta (só visual)
local VACA_LARGURA = 2.4
local VACA_ALTURA = 4.2
local CENTRO_DO_CORPO = 1.4 -- altura do `corpo` acima do chão
local PERNAS = { PernaFrenteEsq = 1, PernaTrasDir = 1, PernaFrenteDir = -1, PernaTrasEsq = -1 } -- andam em diagonal
local ANGULO_DO_PASSO = math.rad(26)
local COMPRIMENTO_DO_PASSO = 2.4 -- studs andados a cada ciclo, na vaca adulta

local PARA_CRESCER = Config.Gado.segundosParaCrescer
local POR_REFEICAO = PARA_CRESCER / Config.Gado.refeicoes
local POR_BOCADO = Config.Gado.segundosPorBocado
-- o cocho é contado em porções: cada milho vira várias
local PORCOES = math.floor(POR_REFEICAO / POR_BOCADO + 0.5)
local FOLGA = 0.01 -- soma de frações de segundo não fecha exata

local lotes: { [string]: { Lote } } = { trigo = {}, milho = {}, pasto = {} }
local vacas: { Vaca } = {}
local sorteio = Random.new()
local proximoMuu = Config.Muu.minimo -- segundos até a próxima vaca mugir

local function mugir(corpo: BasePart)
	Sons.tocar(corpo, "vaca", sorteio:NextNumber(0.9, 1.1))
end
local pastaVisual: Folder
local doca: BasePart -- curral de embarque
local docaCarne: BasePart -- câmara fria, onde se guardam as caixas

local function bloco(pai: Instance, tamanho: Vector3, cf: CFrame, cor: Color3): Part
	local parte = Instance.new("Part")
	parte.Anchored = true
	parte.CanCollide = false
	parte.CanTouch = false
	parte.CanQuery = false
	parte.Material = Enum.Material.SmoothPlastic
	parte.Size = tamanho
	parte.CFrame = cf
	parte.Color = cor
	parte.Parent = pai
	return parte
end

local function marcado(tag: string): BasePart
	local peca = CollectionService:GetTagged(tag)[1]
	assert(peca, "Falta no mapa uma peça com a tag " .. tag)
	return peca :: BasePart
end

local function topo(parte: BasePart): CFrame
	return parte.CFrame * CFrame.new(0, parte.Size.Y / 2, 0)
end

local function pronta(vaca: Vaca): boolean
	return vaca.crescido >= PARA_CRESCER - FOLGA
end

-- quantas refeições já viraram crescimento: é o que muda o tamanho do bezerro
local function estagio(vaca: Vaca): number
	return math.floor((vaca.crescido + FOLGA) / POR_REFEICAO)
end

local function escalaDe(vaca: Vaca): number
	return 0.6 + 0.4 * math.min(estagio(vaca), Config.Gado.refeicoes) / Config.Gado.refeicoes
end

------------------------------------------------------------------ Terrenos

-- Acerta o campo: replanta quando o lote muda de nível; os colhidos viram muda.
local function desenharPlantas(lote: Lote)
	local tipo = lote.tipo
	if lote.nivelPlantado ~= lote.nivel then
		for _, planta in lote.plantas do
			Plantas.remover(planta)
		end
		lote.nivelPlantado = lote.nivel
		local unidades = lote.nivel * Config.Terrenos[tipo].rendePorNivel
		lote.plantas = if unidades > 0 then Plantas.semear(tipo, unidades, lote.parte, lote.visual) else {}
		for _, planta in lote.plantas do
			Plantas.brotar(planta)
		end
	end
	local plantas = lote.plantas

	local maduras = 0
	for _, planta in plantas do
		if planta.madura then
			maduras += 1
		end
	end
	for i = #plantas, 1, -1 do
		if maduras <= lote.disponivel then
			break
		end
		if plantas[i].madura then
			Plantas.colher(tipo, plantas[i])
			maduras -= 1
		end
	end
	-- amadurecem primeiro as colhidas há mais tempo
	local verdes = {}
	for _, planta in plantas do
		if not planta.madura then
			table.insert(verdes, planta)
		end
	end
	table.sort(verdes, function(a, b)
		return a.idade > b.idade
	end)
	for _, planta in verdes do
		if maduras >= lote.disponivel then
			break
		end
		Plantas.amadurecer(tipo, planta)
		maduras += 1
	end
end

local function vagasOcupadas(lote: Lote): number
	local total = 0
	for _, vaca in vacas do
		if vaca.lote == lote then
			total += 1
		end
	end
	return total
end

-- Os botões no próprio lugar: comprar o terreno à venda e, na placa do pasto, o bezerro.
local function atualizarOfertas(lote: Lote)
	local dados = Config.Terrenos[lote.tipo]
	if lote.tipo == "pasto" then
		local vagas = lote.nivel * dados.rendePorNivel
		local placa = lote.placaDeVacas
		if placa then
			local tem = vagasOcupadas(lote)
			placa:SetAttribute("Oferta", tem < vagas);
			(lote.vagasNaPlaca :: TextLabel).Text = if tem < vagas then `{tem}/{vagas}` else "CHEIO"
		end
	end
	lote.parte:SetAttribute("Oferta", lote.nivel + lote.encomenda < dados.niveisPorLote)
end

-- Quanto a próxima leva do campo já cresceu, de 0 a 99.
local function porcentagem(lote: Lote): number?
	local menor
	for _, leva in lote.crescendo do
		menor = math.min(menor or leva.falta, leva.falta)
	end
	if not menor then
		return nil
	end
	return math.clamp(math.floor((1 - menor / Config.Terrenos[lote.tipo].segundosParaCrescer) * 100), 0, 99)
end

local function rotularLote(lote: Lote)
	local dados = Config.Terrenos[lote.tipo]
	local texto
	local chegando = lote.encomenda
	if lote.nivel == 0 then
		texto = if chegando > 0
			then `{NOMES[lote.tipo]} comprado!\nchega amanhã`
			else `{NOMES[lote.tipo]}\nà venda ${dados.custo}`
	else
		if lote.tipo == "pasto" then
			texto = `Pasto\n{vagasOcupadas(lote)}/{lote.nivel * dados.rendePorNivel} vacas`
		else
			local destino = if lote.tipo == "trigo" then "leve ao DEPÓSITO" else "leve ao COCHO"
			local pct = if lote.disponivel <= 0 then porcentagem(lote) else nil
			texto = if pct
				then `{NOMES[lote.tipo]} crescendo\n{pct}%`
				else `{NOMES[lote.tipo]}: {lote.disponivel}\n{destino}`
		end
	end
	Rotulos.placa(lote.parte, texto, { largura = 130, altura = 40, subir = 4 })
end

local function desenharLote(lote: Lote)
	if lote.tipo == "pasto" then
		Pasto.montar(lote.parte, lote.nivel > 0, lote.visual)
		-- o cocho vem junto com o pasto
		local cocho = lote.cocho :: BasePart
		if lote.nivel > 0 and not lote.arteDoCocho then
			lote.arteDoCocho = Cocho.criar(cocho, lote.visual)
		elseif lote.nivel == 0 and lote.arteDoCocho then
			lote.arteDoCocho.pasta:Destroy()
			lote.arteDoCocho = nil
			-- sem cocho não há placa (rotularEstacoes a cria de novo na compra)
			local placa = cocho:FindFirstChild("Placa")
			if placa then
				placa:Destroy()
			end
		end
		if lote.nivel > 0 and not lote.placaDeVacas then
			-- o bezerro se compra aqui (segurando o botão) ou na Loja
			local placa, vagas = Pasto.placaDeVacas(lote.parte, lote.visual, Config.Gado.custoBezerro)
			lote.placaDeVacas, lote.vagasNaPlaca = placa, vagas
			placa:SetAttribute("Compra", "bezerro")
			local comprar = Rotulos.prompt(placa, "comprarLote", "Comprar", 9, Config.Compras.segurar)
			comprar.Name = "ComprarAqui"
			comprar.ActionText = `Segure: comprar bezerro (${Config.Gado.custoBezerro})`
		elseif lote.nivel == 0 and lote.placaDeVacas then
			(lote.placaDeVacas.Parent :: Instance):Destroy()
			lote.placaDeVacas, lote.vagasNaPlaca = nil, nil
		end
		cocho.CanCollide = lote.nivel > 0
		cocho:SetAttribute("Comprado", lote.nivel > 0)
	else
		desenharPlantas(lote)
		Canteiros.montar(lote.parte, lote.nivel > 0, Plantas.COLUNAS[lote.tipo], lote.visual)
	end
	rotularLote(lote)
	-- o botão de colher aparece conforme estes atributos (Cliente/Interacao)
	lote.parte:SetAttribute("Disponivel", if lote.nivel > 0 then lote.disponivel else 0)
	atualizarOfertas(lote)
end

local function atualizarNiveis()
	for tipo, lista in lotes do
		local soma = 0
		for _, lote in lista do
			soma += lote.nivel
		end
		Estado.v["nivel" .. NOMES[tipo]] = soma
		Estado.v["maxNivel" .. NOMES[tipo]] = #lista * Config.Terrenos[tipo].niveisPorLote
	end
	Estado.v.vagas = Estado.v.nivelPasto * Config.Terrenos.pasto.rendePorNivel
end

local function niveisEncomendados(tipo: string): number
	local soma = 0
	for _, lote in lotes[tipo] do
		soma += lote.encomenda
	end
	return soma
end

local function publicarEncomendas()
	Estado.v.encomendaTrigo = niveisEncomendados("trigo")
	Estado.v.encomendaMilho = niveisEncomendados("milho")
	Estado.v.encomendaPasto = niveisEncomendados("pasto")
end

local function limparEncomendas()
	for _, lista in lotes do
		for _, lote in lista do
			lote.encomenda = 0
		end
	end
	publicarEncomendas()
end

------------------------------------------------------------------ Gado

local function posicaoDaVaga(lote: Lote, vaga: number): CFrame
	local coluna = (vaga - 1) % 4
	local linha = math.floor((vaga - 1) / 4)
	-- 4 colunas por 3 fileiras: 12 vacas, o que cabe de frente para o cocho
	return topo(lote.parte) * CFrame.new(-6.75 + coluna * 4.5, CENTRO_DO_CORPO, -3.6 + linha * 5.2)
end

local function contarVacas()
	local prontas = 0
	for _, vaca in vacas do
		if pronta(vaca) and not vaca.escolhida then
			prontas += 1
		end
	end
	Estado.v.vacas = #vacas
	Estado.v.vacasProntas = prontas
	for _, lote in lotes.pasto do
		atualizarOfertas(lote)
		rotularLote(lote)
	end
end

local function semComida(vaca: Vaca): boolean
	return vaca.energia <= 0 and not vaca.servida
end

-- porções que a vaca ainda precisa tirar do cocho para ficar pronta
local function porcoesQueFaltam(vaca: Vaca): number
	return math.max(0, math.ceil((PARA_CRESCER - vaca.crescido - vaca.energia - FOLGA) / POR_BOCADO))
end

-- quem está crescendo (num pasto ou em todos), a mais crescida primeiro
local function crescendo(lote: Lote?): { Vaca }
	local lista = {}
	for _, vaca in vacas do
		if not pronta(vaca) and (not lote or vaca.lote == lote) then
			table.insert(lista, vaca)
		end
	end
	table.sort(lista, function(a, b)
		if a.crescido ~= b.crescido then
			return a.crescido > b.crescido
		end
		return a.vaga < b.vaga
	end)
	return lista
end

-- o número que a placa de quem está crescendo mostra: a porcentagem e se está com fome
local function marca(vaca: Vaca): number
	return math.floor(vaca.crescido / PARA_CRESCER * 100) * 2 + (if semComida(vaca) then 1 else 0)
end

local function rotularVaca(vaca: Vaca)
	local texto
	if vaca.escolhida then
		texto = "esperando o caminhão"
	elseif pronta(vaca) then
		texto = "PRONTA!"
	else
		local pct = math.floor(vaca.crescido / PARA_CRESCER * 100)
		texto = if semComida(vaca) then `{pct}% com fome` else `{pct}%`
	end
	vaca.mostrado = marca(vaca)
	local escala = escalaDe(vaca)
	local subir = if vaca.arte then VACA_ALTURA * escala - CENTRO_DO_CORPO + 0.8 else 2.6
	local largura = if vaca.escolhida then 140 else 100
	Rotulos.placa(vaca.corpo, texto, { largura = largura, altura = 22, subir = subir, distancia = Config.Placas.vaca })
	vaca.corpo:SetAttribute("Pronta", pronta(vaca) and not vaca.escolhida)
end

local function montarVaca(vaca: Vaca, cf: CFrame)
	-- o bezerro cresce de tamanho a cada refeição aproveitada
	local escala = escalaDe(vaca)
	local modelo = Instance.new("Model")
	modelo.Name = "Vaca"
	local corpo = bloco(modelo, Vector3.new(2, 1.8, 3.2) * escala, cf, Color3.fromRGB(250, 250, 245))
	modelo.PrimaryPart = corpo

	local arte = Modelos.criar("Vaca", VACA_LARGURA * escala)
	vaca.arte = arte
	vaca.pernas = {}
	vaca.passo = 0
	vaca.balanco = 0
	if arte then
		corpo.Transparency = 1
		arte:PivotTo(cf * CFrame.new(0, -CENTRO_DO_CORPO, 0))
		for nome, sentido in PERNAS do
			local parte = arte:FindFirstChild(nome) :: BasePart?
			if parte then
				local parada = arte:GetPivot():ToObjectSpace(parte:GetPivot())
				table.insert(vaca.pernas, { parte = parte, parada = parada, sentido = sentido })
			end
		end
		arte.Parent = modelo
	else
		bloco(modelo, Vector3.new(1.3, 1.3, 1.2) * escala, cf * CFrame.new(0, 0.7 * escala, -2 * escala), Color3.fromRGB(250, 250, 245))
		bloco(modelo, Vector3.new(2.05, 0.8, 1.2) * escala, cf * CFrame.new(0, 0.3 * escala, 0.3 * escala), Color3.fromRGB(70, 55, 50))
		bloco(modelo, Vector3.new(1.35, 0.5, 0.3) * escala, cf * CFrame.new(0, 0.35 * escala, -2.7 * escala), Color3.fromRGB(240, 170, 170))
	end

	vaca.modelo = modelo
	vaca.corpo = corpo
	Rotulos.prompt(corpo, "vaca", "Mandar pro caminhão", 7, 0)
	rotularVaca(vaca)
	modelo.Parent = pastaVisual
end

-- Mexe as pernas conforme o quanto a vaca andou; parada, elas voltam ao lugar.
local function animarPernas(vaca: Vaca, andou: number, dt: number)
	local arte = vaca.arte
	if not arte then
		return
	end
	local andando = dt > 0 and andou / dt > 1
	if not andando and vaca.balanco == 0 then
		return
	end
	local escala = escalaDe(vaca)
	vaca.passo += andou / (COMPRIMENTO_DO_PASSO * escala) * 2 * math.pi
	vaca.balanco += ((if andando then 1 else 0) - vaca.balanco) * math.min(1, dt * 8)
	if not andando and vaca.balanco < 0.02 then
		vaca.balanco = 0
	end
	local angulo = math.sin(vaca.passo) * ANGULO_DO_PASSO * vaca.balanco
	local base = arte:GetPivot()
	for _, perna in vaca.pernas do
		perna.parte:PivotTo(base * perna.parada * CFrame.Angles(angulo * perna.sentido, 0, 0))
	end
end

local function redesenharVaca(vaca: Vaca)
	local cf = vaca.corpo.CFrame
	vaca.modelo:Destroy()
	montarVaca(vaca, cf)
end

-- `parte` é a placa do pasto escolhido no mapa; sem ele, o primeiro com vaga.
local function vagaLivre(parte: BasePart?): (Lote?, number)
	for _, lote in lotes.pasto do
		if parte and lote.placaDeVacas ~= parte then
			continue
		end
		local ocupadas = {}
		for _, vaca in vacas do
			if vaca.lote == lote then
				ocupadas[vaca.vaga] = true
			end
		end
		for vaga = 1, lote.nivel * Config.Terrenos.pasto.rendePorNivel do
			if not ocupadas[vaga] then
				return lote, vaga
			end
		end
	end
	return nil, 0
end

local function criarVaca(refeicoes: number, parte: BasePart?): boolean
	local lote, vaga = vagaLivre(parte)
	if not lote then
		return false
	end
	local vaca = { lote = lote, vaga = vaga, crescido = refeicoes * POR_REFEICAO, energia = 0, mostrado = 0 } :: any
	vaca.escolhida, vaca.caminho = false, {}
	table.insert(vacas, vaca)
	montarVaca(vaca, posicaoDaVaga(lote, vaga))
	contarVacas()
	return true
end

------------------------------------------------------------------ Ciclo

local function rotularCocho(lote: Lote)
	local precisa = 0
	for _, vaca in crescendo(lote) do
		precisa += porcoesQueFaltam(vaca)
	end
	local tem = math.ceil(lote.porcoes / PORCOES)
	local falta = math.ceil(math.max(0, precisa - lote.porcoes) / PORCOES)
	local segunda = if falta > 0 then `faltam {falta} para as vacas` else "dá para todas as vacas"
	Rotulos.placa(lote.cocho :: BasePart, `COCHO: {tem} de milho\n{segunda}`, { largura = 200, subir = 4 })
end

local function rotularEstacoes()
	local total = 0
	for _, lote in lotes.pasto do
		total += lote.porcoes
		if lote.arteDoCocho then
			Cocho.mostrar(lote.arteDoCocho, math.ceil(lote.porcoes / PORCOES))
			rotularCocho(lote)
		end
	end
	Estado.v.milhoNoCocho = total
	local chegando = if Estado.v.carneChegando > 0 then ` (+{Estado.v.carneChegando} a caminho)` else ""
	Rotulos.placa(doca, `CURRAL DE EMBARQUE\no caminhão busca as vacas aqui`, { largura = 230, subir = 7 })
	Rotulos.placa(docaCarne, `GELADEIRA: {Estado.v.carneNaDoca} carnes moídas{chegando}\no moedor enche, a fritadeira usa`, { largura = 250, subir = 9 })
end

function Fazenda.preparar(visual: Folder)
	pastaVisual = visual
	-- mapas antigos tinham um cocho só, fora dos pastos
	for _, antigo in CollectionService:GetTagged("Cocho") do
		antigo:Destroy()
	end
	for tipo, tag in TAGS do
		local partes = CollectionService:GetTagged(tag)
		table.sort(partes, function(a, b)
			return a:GetAttribute("Indice") < b:GetAttribute("Indice")
		end)
		for _, parte in partes do
			local pasta = Instance.new("Folder")
			pasta.Name = parte.Name
			pasta.Parent = pastaVisual
			local lote: Lote = {
				tipo = tipo,
				parte = parte :: BasePart,
				indice = parte:GetAttribute("Indice") :: number,
				nivel = 0,
				disponivel = 0,
				visual = pasta,
				plantas = {},
				encomenda = 0,
				crescendo = {},
				porcoes = 0,
			}
			lote.parte:SetAttribute("Compra", tipo)
			-- vale de fora do terreno também: metade do lado (a medida é do centro) mais uns passos
			local comprar = Rotulos.prompt(lote.parte, "comprarLote", "Comprar", lote.parte.Size.X / 2 + 6, Config.Compras.segurar)
			comprar.Name = "ComprarAqui"
			local nome = if tipo == "pasto" then "pasto" else `campo de {tipo}`
			comprar.ActionText = `Segure: comprar {nome} (${Config.Terrenos[tipo].custo})`
			if tipo ~= "pasto" then
				lote.parte:SetAttribute("Tipo", tipo)
				Rotulos.prompt(lote.parte, "colher", "Colher", 10, 0) -- quem demora é o gesto
			else
				-- o cocho fica dentro do pasto, no lado norte, de frente para as vacas
				local cocho = bloco(pastaVisual, Vector3.new(12, 2, 3), topo(lote.parte) * CFrame.new(0, 1, -8.2), Color3.new(1, 1, 1))
				cocho.Name = "Cocho" .. lote.indice
				cocho.Transparency = 1
				cocho.CanQuery = true
				CollectionService:AddTag(cocho, "Cocho")
				Rotulos.prompt(cocho, "cocho", "Segure: despejar milho", 10, 1)
				lote.cocho = cocho
			end
			table.insert(lotes[tipo], lote)
		end
	end

	doca = marcado("Doca")
	Curral.preparar(doca, visual)
	docaCarne = marcado("DocaCarne")
	Transporte.preparar(visual)

	-- em segundo plano; vacas criadas antes do corte são refeitas
	task.spawn(function()
		if VacaArte.cortarPernas() then
			for _, vaca in vacas do
				redesenharVaca(vaca)
			end
		end
	end)
end

function Fazenda.reiniciar()
	for _, vaca in vacas do
		vaca.modelo:Destroy()
	end
	table.clear(vacas)
	Transporte.reiniciar()

	Estado.v.milhoNoCocho = 0
	for _, lote in lotes.pasto do
		lote.porcoes = 0
	end
	Estado.v.carneNaDoca = 0
	limparEncomendas()

	for tipo, lista in lotes do
		for i, lote in lista do
			lote.nivel = if i <= Config.Terrenos[tipo].nivelInicial then 1 else 0
			-- os campos do começo já vêm prontos para colher
			lote.disponivel = if tipo ~= "pasto" then lote.nivel * Config.Terrenos[tipo].rendePorNivel else 0
			table.clear(lote.crescendo)
			desenharLote(lote)
		end
	end
	atualizarNiveis()
	for _, refeicoes in Config.Gado.iniciais do
		criarVaca(refeicoes)
	end
	contarVacas()
end

-- Põe no lugar o que foi comprado com o restaurante aberto.
local function receberEncomendas()
	for tipo, lista in lotes do
		for _, lote in lista do
			local niveis = lote.encomenda
			lote.encomenda = 0
			for _ = 1, niveis do
				Fazenda.comprarNivel(tipo, false, lote.parte)
			end
		end
	end
	limparEncomendas()
end

function Fazenda.novaManha()
	receberEncomendas()
end

-- Quantas vacas estão paradas por falta de milho.
function Fazenda.fimDoDia(): number
	local comFome = 0
	for _, vaca in vacas do
		if not pronta(vaca) and semComida(vaca) then
			comFome += 1
		end
	end
	return comFome
end

-- Só para o comando de teste "pular dia": uma refeição de crescimento e os campos cheios.
function Fazenda.passarUmDia()
	for _, vaca in vacas do
		if not pronta(vaca) then
			vaca.crescido = math.min(PARA_CRESCER, vaca.crescido + POR_REFEICAO)
			redesenharVaca(vaca)
		end
	end
	for _, lista in lotes do
		for _, lote in lista do
			for _, leva in lote.crescendo do
				lote.disponivel += leva.quantos
			end
			table.clear(lote.crescendo)
			desenharLote(lote)
		end
	end
	contarVacas()
end

-- Vacas que estarão prontas daqui a `dias` dias (uma refeição cada), se comerem sempre.
function Fazenda.vacasProntasEm(dias: number): number
	local soma = 0
	for _, vaca in vacas do
		if vaca.crescido + dias * POR_REFEICAO >= PARA_CRESCER - FOLGA then
			soma += 1
		end
	end
	return soma
end

------------------------------------------------------------------ Ações

-- O que saiu do campo começa a crescer de novo.
local function replantar(lote: Lote, quantos: number)
	table.insert(lote.crescendo, { quantos = quantos, falta = Config.Terrenos[lote.tipo].segundosParaCrescer })
end

function Fazenda.colher(jogador: Player, parte: BasePart)
	for _, lista in lotes do
		for _, lote in lista do
			if lote.parte == parte and lote.tipo ~= "pasto" then
				if lote.disponivel <= 0 then
					return
				end
				local espaco = Carregar.espaco(jogador, lote.tipo)
				if espaco <= 0 then
					local item = Carregar.de(jogador)
					Remotos.avisar(jogador, `Mãos cheias! Entregue o {Carregar.NOMES[item]} primeiro.`)
					return
				end
				local quantidade = math.min(espaco, lote.disponivel)
				lote.disponivel -= quantidade
				replantar(lote, quantidade)
				Carregar.adicionar(jogador, lote.tipo, quantidade)
				desenharLote(lote)
				return
			end
		end
	end
end

-- Para onde vai o milho sem dono: o cocho com vaca e menos milho.
local function cochoQuePrecisa(): Lote?
	local melhor: Lote? = nil
	local menor = math.huge
	for _, lote in lotes.pasto do
		if lote.nivel <= 0 then
			continue
		end
		-- pasto vazio só depois de todos os que têm vaca
		local peso = lote.porcoes + (if vagasOcupadas(lote) > 0 then 0 else 1e9)
		if peso < menor then
			melhor, menor = lote, peso
		end
	end
	return melhor
end

local function loteDoCocho(parte: BasePart?): Lote?
	for _, lote in lotes.pasto do
		if lote.cocho == parte and lote.nivel > 0 then
			return lote
		end
	end
	return nil
end

-- Sem um cocho escolhido (quem saiu, ajudante dispensado), vai para o que mais precisa.
function Fazenda.porNoCocho(milhos: number, parte: BasePart?)
	local lote = loteDoCocho(parte) or cochoQuePrecisa()
	if lote then
		lote.porcoes += milhos * PORCOES
		Estado.v.milhoNoCocho += milhos * PORCOES
	end
end

-- Para o agricultor: só as vacas que vão fazer falta, as mais crescidas primeiro. Devolve o
-- cocho a encher agora, quantos milhos faltam nele e quantos faltam ao todo.
function Fazenda.milhoQueFalta(): (BasePart?, number, number)
	local porVaca = Config.Gado.carnePorVaca
	local prontas = 0
	for _, vaca in vacas do
		if pronta(vaca) then
			prontas += 1
		end
	end
	local quantas = math.ceil(math.max(0, (Estado.v.carnePrecisa or 0) - prontas * porVaca) / porVaca)

	local porLote: { [Lote]: number } = {}
	local ordem: { Lote } = {}
	for i, vaca in crescendo() do
		if i > quantas then
			break
		end
		if not porLote[vaca.lote] then
			porLote[vaca.lote] = -vaca.lote.porcoes
			table.insert(ordem, vaca.lote)
		end
		porLote[vaca.lote] += porcoesQueFaltam(vaca)
	end

	local cocho: BasePart?, agora, total = nil, 0, 0
	for _, lote in ordem do
		local milhos = math.ceil(math.max(0, porLote[lote]) / PORCOES)
		total += milhos
		if milhos > 0 and not cocho then
			cocho, agora = lote.cocho, milhos
		end
	end
	return cocho, agora, total
end

function Fazenda.primeiroCocho(): BasePart
	return lotes.pasto[1].cocho :: BasePart
end

-- Despeja um milho do que a pessoa leva. Devolve false quando não há o que fazer.
function Fazenda.despejar(jogador: Player, parte: BasePart): boolean
	local item = Carregar.de(jogador)
	if item ~= "milho" or not loteDoCocho(parte) then
		return false
	end
	Carregar.gastar(jogador, 1)
	Fazenda.porNoCocho(1, parte)
	return true
end

-- Um botão só na câmara fria: quem chega com carne guarda; os outros pegam.
function Fazenda.pegarCarne(jogador: Player)
	if Carregar.de(jogador) == "carne" then
		local _, guardada = Carregar.retirar(jogador)
		Estado.v.carneNaDoca += guardada
		return
	end
	if Estado.v.carneNaDoca <= 0 then
		Remotos.avisar(jogador, "A câmara fria está vazia. Mande uma vaca pronta pro caminhão.")
		return
	end
	local espaco = Carregar.espaco(jogador, "carne")
	if espaco <= 0 then
		Remotos.avisar(jogador, "Mãos cheias!")
		return
	end
	local quantidade = math.min(espaco, Estado.v.carneNaDoca)
	Estado.v.carneNaDoca -= quantidade
	Carregar.adicionar(jogador, "carne", quantidade)
end

-- Escolher a vaca chama o caminhão: ela vai sozinha até o curral e espera.
function Fazenda.escolher(_: Player, corpo: BasePart)
	for _, vaca in vacas do
		if vaca.corpo == corpo then
			if vaca.escolhida or not pronta(vaca) then
				return
			end
			vaca.escolhida = true
			mugir(corpo)
			-- sai do pasto pela esquerda e para num canto do curral
			local y = corpo.Position.Y
			local lote = vaca.lote.parte
			local saida = lote.Position.X - lote.Size.X / 2 - 3
			local canto = doca.Position
				+ Vector3.new(sorteio:NextNumber(1, 4.5), 0, sorteio:NextNumber(-5, -2.5))
			vaca.caminho = {
				Vector3.new(saida, y, corpo.Position.Z),
				Vector3.new(doca.Position.X + 12, y, doca.Position.Z - 4),
				Vector3.new(canto.X, y, canto.Z),
			}
			rotularVaca(vaca)
			contarVacas()
			return
		end
	end
end

-- O lote que recebe a compra: o escolhido no mapa ou, pela loja, o primeiro com espaço.
local function loteParaComprar(tipo: string, parte: BasePart?): Lote?
	for _, lote in lotes[tipo] do
		if (not parte or lote.parte == parte) and lote.nivel + lote.encomenda < Config.Terrenos[tipo].niveisPorLote then
			return lote
		end
	end
	return nil
end

-- Devolve (ok, mensagem). O dinheiro é conferido por quem chama.
function Fazenda.podeComprarNivel(tipo: string, parte: BasePart?): (boolean, string)
	if loteParaComprar(tipo, parte) then
		return true, ""
	end
	return false, if parte then "Este terreno já é de vocês." else "Todos já foram comprados."
end

function Fazenda.comprarNivel(tipo: string, paraAmanha: boolean, parte: BasePart?)
	local lote = loteParaComprar(tipo, parte)
	if not lote then
		return
	end
	if paraAmanha then
		lote.encomenda += 1
		publicarEncomendas()
		desenharLote(lote) -- a placa avisa o que vai chegar
		return
	end
	lote.nivel += 1
	if tipo ~= "pasto" then
		-- o campo comprado nasce plantado e cresce como os outros
		replantar(lote, Config.Terrenos[tipo].rendePorNivel)
	end
	desenharLote(lote)
	atualizarNiveis()
end

function Fazenda.podeComprarBezerro(parte: BasePart?): (boolean, string)
	if vagaLivre(parte) then
		return true, ""
	end
	if niveisEncomendados("pasto") > 0 then
		return false, "O pasto novo só chega amanhã. Compre o bezerro depois."
	end
	return false, "Sem vaga no pasto. Compre mais pasto ou leve vacas ao caminhão."
end

-- O bezerro chega na hora e começa a crescer assim que comer.
function Fazenda.comprarBezerro(parte: BasePart?)
	criarVaca(0, parte)
end

------------------------------------------------------------------ Para os funcionários

-- Um campo com o que colher.
function Fazenda.campoComColheita(tipo: string): BasePart?
	for _, lote in lotes[tipo] do
		if lote.disponivel > 0 then
			return lote.parte
		end
	end
	return nil
end

-- Colhe até `maximo` do campo e devolve quanto saiu.
function Fazenda.colherDe(parte: BasePart, maximo: number): number
	for tipo, lista in lotes do
		for _, lote in lista do
			if lote.parte == parte and tipo ~= "pasto" then
				local quantidade = math.min(maximo, lote.disponivel)
				if quantidade > 0 then
					lote.disponivel -= quantidade
					replantar(lote, quantidade)
					desenharLote(lote)
				end
				return quantidade
			end
		end
	end
	return 0
end

function Fazenda.vacaPronta(): BasePart?
	for _, vaca in vacas do
		if not vaca.escolhida and pronta(vaca) then
			return vaca.corpo
		end
	end
	return nil
end

------------------------------------------------------------------ Atualização

local function plano(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Anda um pedaço do caminho. Devolve true quando não falta mais nada.
local function andar(vaca: Vaca, dt: number): boolean
	local atual = vaca.corpo.Position
	local alvo = vaca.caminho[1]
	if not alvo then
		animarPernas(vaca, 0, dt)
		return true
	end
	local falta = alvo - atual
	local passo = Config.Caminhoes.andarDaVaca * dt
	local nova = if falta.Magnitude <= passo then alvo else atual + falta.Unit * passo
	if falta.Magnitude <= passo then
		table.remove(vaca.caminho, 1)
	end
	local frente = plano(falta)
	local cf = if frente.Magnitude > 0.05 then CFrame.lookAt(nova, nova + frente) else vaca.corpo.CFrame.Rotation + nova
	vaca.modelo:PivotTo(cf)
	animarPernas(vaca, (nova - atual).Magnitude, dt)
	return false
end

-- As escolhidas vão até o curral e, com o caminhão lá, sobem pela rampa.
-- Devolve se ainda há vaca esperando para subir.
local function levarAoCaminhao(dt: number): boolean
	local esperando = false
	for i = #vacas, 1, -1 do
		local vaca = vacas[i]
		if not vaca.escolhida then
			continue
		end
		local chegou = andar(vaca, dt)
		if vaca.vagaNoCaminhao then
			if chegou then
				table.remove(vacas, i)
				Transporte.embarcar(vaca.modelo, vaca.vagaNoCaminhao, Config.Gado.carnePorVaca)
				contarVacas()
			end
			continue
		end
		esperando = true
		if chegou then
			local caminho, vaga = Transporte.reservarVaga()
			if caminho then
				vaca.vagaNoCaminhao = vaga
				for _, ponto in caminho do
					table.insert(vaca.caminho, ponto + Vector3.new(0, CENTRO_DO_CORPO, 0))
				end
			end
		end
	end
	return esperando
end

-- As levas do campo que terminaram de crescer voltam a poder ser colhidas.
local function crescerCampos(dt: number)
	for tipo, lista in lotes do
		if tipo == "pasto" then
			continue
		end
		for _, lote in lista do
			local mudou = false
			for i = #lote.crescendo, 1, -1 do
				local leva = lote.crescendo[i]
				leva.falta -= dt
				if leva.falta <= 0 then
					lote.disponivel += leva.quantos
					table.remove(lote.crescendo, i)
					mudou = true
				end
			end
			if mudou then
				desenharLote(lote)
			elseif lote.disponivel <= 0 and #lote.crescendo > 0 then
				rotularLote(lote)
			end
		end
	end
end

-- Cada bezerro tira uma porção do cocho quando a anterior acaba e cresce enquanto come.
local function crescerGado(dt: number)
	-- com pouco milho, come primeiro quem está mais perto de ficar pronta
	for _, lote in lotes.pasto do
		local reservado = 0
		for _, vaca in crescendo(lote) do
			vaca.servida = lote.porcoes > reservado
			reservado += porcoesQueFaltam(vaca)
		end
	end
	for _, vaca in vacas do
		if pronta(vaca) then
			continue
		end
		local antes = estagio(vaca)
		local falta = dt -- o que sobra de um bocado já vale para o seguinte
		while falta > 0 and not pronta(vaca) do
			if vaca.energia <= 0 then
				if not vaca.servida or vaca.lote.porcoes <= 0 then
					break
				end
				vaca.lote.porcoes -= 1
				vaca.energia = POR_BOCADO
			end
			local passo = math.min(falta, vaca.energia, PARA_CRESCER - vaca.crescido)
			vaca.crescido += passo
			vaca.energia -= passo
			falta -= passo
		end
		if estagio(vaca) ~= antes then
			redesenharVaca(vaca)
			if pronta(vaca) then
				contarVacas()
				mugir(vaca.corpo)
			end
		elseif marca(vaca) ~= vaca.mostrado then
			rotularVaca(vaca)
		end
	end
end

function Fazenda.atualizar(dt: number)
	-- só cresce quando dá para trabalhar: o relatório e a abertura param o relógio
	local crescendo = Estado.podeTrabalhar()
	for tipo, lista in lotes do
		for _, lote in lista do
			for _, planta in lote.plantas do
				Plantas.atualizar(tipo, planta, if crescendo or planta.madura then dt else 0)
			end
		end
	end

	if crescendo then
		crescerCampos(dt)
		crescerGado(dt)
	end

	-- de vez em quando uma vaca muge
	proximoMuu -= dt
	if proximoMuu <= 0 then
		proximoMuu = sorteio:NextNumber(Config.Muu.minimo, Config.Muu.maximo)
		if #vacas > 0 then
			mugir(vacas[sorteio:NextInteger(1, #vacas)].corpo)
		end
	end

	-- os caminhões e as vacas escolhidas não param entre um dia e outro
	Transporte.atualizar(dt, levarAoCaminhao(dt))
	rotularEstacoes()
end

return Fazenda
