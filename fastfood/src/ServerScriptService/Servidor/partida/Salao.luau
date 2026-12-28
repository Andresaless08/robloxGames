-- As mesas do salão: quantas estão compradas, quem está sentado onde e quais estão
-- sujas. Mesa nova é comprada na loja; mesa usada só recebe gente depois de limpa.
-- O lugar de cada mesa vem dos pontos "Mesa1", "Mesa2"... do mapa.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Estado = require(script.Parent.Estado)
local Rotulos = require(script.Parent.Rotulos)
local Pecas = require(script.Parent.Pecas)

local Salao = {}

local peca, empe = Pecas.bloco, Pecas.empe
local rgb, v3 = Color3.fromRGB, Vector3.new

local MADEIRA = rgb(176, 122, 72)
local MADEIRA_ESCURA = rgb(104, 70, 46)
local ESTOFADO = rgb(31, 138, 132)
local METAL_ESCURO = rgb(58, 56, 58)
local CREME = rgb(255, 246, 229)
local VINHO = rgb(186, 74, 60)

local LISA = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric
local METAL = Enum.Material.Metal

local DISTANCIA_DA_CADEIRA = 2.9
local DIAMETRO = 4.4
local ALTURA_DA_MESA = 2.4 -- centro do tampo

export type Assento = { cadeira: BasePart, mesa: BasePart, ocupado: boolean, dono: any }
type Mesa = {
	comprada: boolean,
	marcador: Model?, -- a placa de "mesa nova", enquanto não é comprada
	lugar: Vector3, -- no chão
	fora: boolean, -- na calçada
	suja: boolean,
	assentos: { Assento },
	modelo: Model?,
	tampo: BasePart?,
	sujeira: Folder?,
}

local mesas: { Mesa } = {}
local compradas = 0
local pasta: Folder
local sorteio = Random.new()

-- Cada lugar de mesa ainda não comprado tem uma plaquinha com o preço (a compra é na Loja).
local function mostrarMarcadores()
	for _, mesa in mesas do
		if mesa.marcador then
			mesa.marcador:Destroy()
			mesa.marcador = nil
		end
	end
	if not pasta then
		return
	end
	local custo = Salao.custo()
	for i, mesa in mesas do
		if mesa.comprada then
			continue
		end
		local modelo = Instance.new("Model")
		modelo.Name = "MesaAVenda"
		local chao = CFrame.new(mesa.lugar)
		empe(modelo, 1.4, 0.2, chao * CFrame.new(0, 0.3, 0), METAL_ESCURO, METAL)
		empe(modelo, 0.25, 2, chao * CFrame.new(0, 1.3, 0), METAL_ESCURO, METAL)
		local quadro = peca(modelo, v3(1.8, 1.1, 0.2), chao * CFrame.new(0, 2.7, 0), CREME, LISA)
		peca(modelo, v3(2, 0.14, 0.28), chao * CFrame.new(0, 3.3, 0), ESTOFADO, LISA)
		peca(modelo, v3(2, 0.14, 0.28), chao * CFrame.new(0, 2.1, 0), ESTOFADO, LISA)
		quadro:SetAttribute("Indice", i)
		-- também se compra aqui, segurando o botão (ou na Loja)
		quadro:SetAttribute("Compra", "mesa")
		quadro:SetAttribute("Oferta", true)
		local comprar = Rotulos.prompt(quadro, "comprarLote", "Comprar", 9, Config.Compras.segurar)
		comprar.Name = "ComprarAqui"
		comprar.ActionText = `Segure: comprar mesa (${custo})`
		Rotulos.placa(quadro, `MESA NOVA\n${custo}`, { largura = 120, altura = 40, subir = 2 })
		modelo.Parent = pasta
		mesa.marcador = modelo
	end
end

-- Quanto custa a próxima mesa: sobe um pouco a cada compra.
function Salao.custo(): number
	return Config.Salao.custoMesa + Config.Salao.custoPasso * math.max(0, compradas - Config.Salao.mesasIniciais)
end

local function publicar()
	Estado.v.mesas = compradas
	Estado.v.maxMesas = #mesas
	Estado.v.custoMesa = Salao.custo()
end

------------------------------------------------------------------ Desenho

local function cadeira(modelo: Model, cf: CFrame)
	-- o assento fica a 1,2 do chão; o encosto é do lado oposto à mesa (+Z)
	peca(modelo, v3(1.55, 0.18, 1.55), cf * CFrame.new(0, 0.95, 0), MADEIRA_ESCURA, LISA)
	peca(modelo, v3(1.4, 0.22, 1.4), cf * CFrame.new(0, 1.11, 0), ESTOFADO, TECIDO)
	for _, x in { -0.64, 0.64 } do
		for _, z in { -0.64, 0.64 } do
			peca(modelo, v3(0.18, 0.9, 0.18), cf * CFrame.new(x, 0.45, z), MADEIRA_ESCURA, LISA)
		end
		peca(modelo, v3(0.2, 1.75, 0.2), cf * CFrame.new(x, 1.9, 0.72), MADEIRA_ESCURA, LISA)
	end
	peca(modelo, v3(1.5, 0.55, 0.22), cf * CFrame.new(0, 2.45, 0.72), ESTOFADO, TECIDO)
	peca(modelo, v3(1.62, 0.14, 0.28), cf * CFrame.new(0, 2.8, 0.72), MADEIRA, LISA)
	peca(modelo, v3(1.2, 0.14, 0.14), cf * CFrame.new(0, 1.7, 0.72), MADEIRA, LISA)
end

local function desenharMesa(mesa: Mesa)
	local modelo = Instance.new("Model")
	modelo.Name = "Mesa"
	local chao = CFrame.new(mesa.lugar)

	-- tampo redondo de madeira com borda escura, pé central de ferro
	empe(modelo, DIAMETRO, 0.22, chao * CFrame.new(0, ALTURA_DA_MESA + 0.09, 0), MADEIRA, LISA)
	empe(modelo, DIAMETRO + 0.16, 0.14, chao * CFrame.new(0, ALTURA_DA_MESA - 0.06, 0), MADEIRA_ESCURA, LISA)
	empe(modelo, 0.55, 2.2, chao * CFrame.new(0, 1.2, 0), METAL_ESCURO, METAL)
	empe(modelo, 2.3, 0.18, chao * CFrame.new(0, 0.29, 0), METAL_ESCURO, METAL)

	-- porta-guardanapo e um vasinho no meio
	local topo = chao * CFrame.new(0, ALTURA_DA_MESA + 0.2, 0)
	peca(modelo, v3(0.55, 0.4, 0.25), topo * CFrame.new(-0.25, 0.2, 0), METAL_ESCURO, METAL)
	peca(modelo, v3(0.42, 0.3, 0.16), topo * CFrame.new(-0.25, 0.36, 0), CREME)
	empe(modelo, 0.34, 0.45, topo * CFrame.new(0.28, 0.23, 0), ESTOFADO)
	for i, cor in { VINHO, rgb(244, 166, 58), CREME } do
		local angulo = i * 2.1
		local flor = peca(modelo, v3(0.24, 0.24, 0.24), topo * CFrame.new(0.28 + math.cos(angulo) * 0.14, 0.72 + i * 0.04, math.sin(angulo) * 0.14), cor)
		flor.Shape = Enum.PartType.Ball
		peca(modelo, v3(0.05, 0.3, 0.05), topo * CFrame.new(0.28 + math.cos(angulo) * 0.1, 0.55, math.sin(angulo) * 0.1), rgb(80, 130, 60))
	end

	-- peça invisível: dá a posição do prato, a colisão e o botão de limpar
	local tampo = peca(modelo, v3(4, 0.4, 4), chao * CFrame.new(0, ALTURA_DA_MESA, 0), MADEIRA)
	tampo.Name = "Mesa"
	tampo.Transparency = 1
	tampo.CanCollide = true
	tampo:SetAttribute("Suja", false)
	mesa.tampo = tampo
	local pe = peca(modelo, v3(0.8, 2.2, 0.8), chao * CFrame.new(0, 1.1, 0), MADEIRA)
	pe.Transparency = 1
	pe.CanCollide = true

	table.clear(mesa.assentos)
	for _, lado in { v3(-1, 0, 0), v3(1, 0, 0), v3(0, 0, -1), v3(0, 0, 1) } do
		local posicao = mesa.lugar + lado * DISTANCIA_DA_CADEIRA
		cadeira(modelo, CFrame.lookAt(posicao, mesa.lugar))
		local assento = peca(modelo, v3(1.6, 1.2, 1.6), CFrame.new(posicao + v3(0, 0.6, 0)), MADEIRA)
		assento.Name = "Cadeira"
		assento.Transparency = 1
		table.insert(mesa.assentos, { cadeira = assento, mesa = tampo, ocupado = false, dono = mesa })
	end

	Rotulos.prompt(tampo, "mesa", "Limpar mesa", 9, 0) -- quem demora é o gesto
	modelo.Parent = pasta
	mesa.modelo = modelo
end

-- Pratos usados, migalhas, guardanapo amassado e um copo caído.
local function sujar(mesa: Mesa, assentos: { Assento })
	local folha = mesa.sujeira
	if not folha then
		folha = Instance.new("Folder")
		folha.Name = "Sujeira"
		folha.Parent = mesa.modelo
		mesa.sujeira = folha
	end
	local topo = mesa.lugar + v3(0, ALTURA_DA_MESA + 0.2, 0)
	for _, assento in assentos do
		if assento.dono ~= mesa then
			continue
		end
		local rumo = ((assento.cadeira.Position - mesa.lugar) * v3(1, 0, 1)).Unit
		local centro = topo + rumo * 1.35
		empe(folha, 1.15, 0.08, CFrame.new(centro + v3(0, 0.04, 0)), rgb(236, 238, 240))
		for _ = 1, 3 do
			local canto = v3(sorteio:NextNumber(-0.45, 0.45), 0.12, sorteio:NextNumber(-0.45, 0.45))
			peca(folha, v3(0.2, 0.1, 0.14), CFrame.new(centro + canto) * CFrame.Angles(0, sorteio:NextNumber(0, 6), 0), rgb(196, 138, 70))
		end
		peca(folha, v3(0.4, 0.04, 0.3), CFrame.new(centro + v3(0.15, 0.11, -0.1)) * CFrame.Angles(0, sorteio:NextNumber(0, 6), 0), VINHO)
	end
	local guardanapo = peca(folha, v3(0.42, 0.34, 0.42), CFrame.new(topo + v3(sorteio:NextNumber(-0.8, 0.8), 0.17, sorteio:NextNumber(0.5, 0.9))), CREME)
	guardanapo.Shape = Enum.PartType.Ball
	Pecas.deitado(folha, 0.4, 0.75, CFrame.new(topo + v3(sorteio:NextNumber(-0.6, 0.6), 0.22, -0.7)) * CFrame.Angles(0, sorteio:NextNumber(0, 6), 0), VINHO)
end

local function limpar(mesa: Mesa)
	mesa.suja = false
	if mesa.tampo then
		mesa.tampo:SetAttribute("Suja", false)
	end
	if mesa.sujeira then
		mesa.sujeira:Destroy()
		mesa.sujeira = nil
	end
end

-- Deixa desenhadas só as mesas compradas.
local function acertarMesas()
	for _, mesa in mesas do
		if mesa.comprada and not mesa.modelo then
			desenharMesa(mesa)
		end
	end
	publicar()
	mostrarMarcadores()
end

------------------------------------------------------------------ Partida

function Salao.preparar(mapa: Instance, visual: Instance)
	pasta = Instance.new("Folder")
	pasta.Name = "Mesas"
	pasta.Parent = visual
	table.clear(mesas)
	local pontos = mapa:WaitForChild("Pontos")
	local i = 1
	while pontos:FindFirstChild("Mesa" .. i) do
		local ponto = pontos:FindFirstChild("Mesa" .. i) :: BasePart
		table.insert(mesas, {
			comprada = false,
			lugar = v3(ponto.Position.X, 0, ponto.Position.Z),
			fora = ponto:GetAttribute("Fora") == true,
			suja = false,
			assentos = {},
		})
		i += 1
	end
end

function Salao.reiniciar()
	for _, mesa in mesas do
		limpar(mesa)
		if mesa.modelo then
			mesa.modelo:Destroy()
			mesa.modelo = nil
			mesa.tampo = nil
		end
		table.clear(mesa.assentos)
	end
	compradas = math.min(Config.Salao.mesasIniciais, #mesas)
	for i, mesa in mesas do
		mesa.comprada = i <= compradas
	end
	acertarMesas()
end

-- O salão amanhece limpo.
function Salao.novaManha()
	for _, mesa in mesas do
		limpar(mesa)
	end
	acertarMesas()
end

function Salao.podeComprar(_: BasePart?): (boolean, string)
	if compradas < #mesas then
		return true, ""
	end
	return false, "O salão já está com todas as mesas."
end

-- A mesa nova é montada na hora, mesmo com o restaurante aberto.
function Salao.comprar(parte: BasePart?)
	local indice = if parte then parte:GetAttribute("Indice") else nil
	local mesa = if type(indice) == "number" then mesas[indice] else nil
	if not mesa or mesa.comprada then
		mesa = nil
		for _, candidata in mesas do
			if not candidata.comprada then
				mesa = candidata
				break
			end
		end
	end
	if mesa then
		mesa.comprada = true
		compradas += 1
	end
	acertarMesas()
end

------------------------------------------------------------------ Lugares

local function vagos(mesa: Mesa): { Assento }
	local lista = {}
	for _, assento in mesa.assentos do
		if not assento.ocupado then
			table.insert(lista, assento)
		end
	end
	return lista
end

-- Cada mesa é de um grupo só: assim ninguém senta numa mesa que outro acabou de
-- sujar. De dentro antes da calçada; grupo grande junta mais de uma mesa livre.
-- Mesa suja só entra na conta quando não há nenhuma limpa.
local function livre(mesa: Mesa, aceitaSuja: boolean): boolean
	return mesa.comprada and (aceitaSuja or not mesa.suja) and #vagos(mesa) == #mesa.assentos
end

local function tentar(quantos: number, aceitaSuja: boolean): { Assento }?
	local melhor: { Assento }?
	local nota = -1
	for _, mesa in mesas do
		if livre(mesa, aceitaSuja) and #mesa.assentos >= quantos then
			local pontos = (if mesa.fora then 0 else 4) + sorteio:NextNumber()
			if pontos > nota then
				melhor, nota = vagos(mesa), pontos
			end
		end
	end
	if not melhor then
		local juntos = {}
		for _, naCalcada in { false, true } do
			for _, mesa in mesas do
				if livre(mesa, aceitaSuja) and mesa.fora == naCalcada then
					for _, assento in vagos(mesa) do
						table.insert(juntos, assento)
					end
				end
			end
		end
		if #juntos < quantos then
			return nil
		end
		melhor = juntos
	end
	return { table.unpack(melhor :: { Assento }, 1, quantos) }
end

-- Devolve os lugares e se alguma das mesas está suja.
function Salao.escolher(quantos: number): ({ Assento }?, boolean)
	local limpa = tentar(quantos, false)
	if limpa then
		return limpa, false
	end
	local suja = tentar(quantos, true)
	return suja, suja ~= nil
end

-- Guarda (ou devolve) a mesa inteira de cada lugar usado.
local function marcarMesas(assentos: { Assento }, ocupado: boolean): { [Mesa]: boolean }
	local usadas: { [Mesa]: boolean } = {}
	for _, assento in assentos do
		usadas[assento.dono] = true
	end
	for mesa in usadas do
		for _, assento in mesa.assentos do
			assento.ocupado = ocupado
		end
	end
	return usadas
end

function Salao.ocupar(assentos: { Assento })
	marcarMesas(assentos, true)
end

-- `comeu` suja as mesas usadas.
function Salao.liberar(assentos: { Assento }, comeu: boolean)
	local usadas = marcarMesas(assentos, false)
	if not comeu then
		return
	end
	for mesa in usadas do
		if mesa.tampo then
			mesa.suja = true
			mesa.tampo:SetAttribute("Suja", true)
			sujar(mesa, assentos)
		end
	end
end

function Salao.mesaSuja(): BasePart?
	for _, mesa in mesas do
		if mesa.suja and mesa.tampo then
			return mesa.tampo
		end
	end
	return nil
end

function Salao.limpar(_: Player?, parte: BasePart)
	for _, mesa in mesas do
		if mesa.tampo == parte and mesa.suja then
			limpar(mesa)
			return
		end
	end
end

return Salao
