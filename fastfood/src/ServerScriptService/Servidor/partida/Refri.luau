-- As máquinas de refrigerante. A primeira (comprada em partida/Aparelhos) tem os copos que o
-- garçom enche e entrega junto do pedido; a segunda é o autoatendimento, onde cada cliente se
-- serve e paga o copo na hora. Só o servidor decide: os copos ficam em `Estado.v.copos`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Estado = require(script.Parent.Estado)
local Aparelhos = require(script.Parent.Aparelhos)
local Pecas = require(script.Parent.Pecas)
local Rotulos = require(script.Parent.Rotulos)

local Refri = {}

local rgb, v3 = Color3.fromRGB, Vector3.new
local METAL = Enum.Material.Metal
local BRANCO = rgb(236, 236, 240)
local VERMELHO = rgb(200, 52, 52)
local ESCURO = rgb(48, 48, 54)
local INOX = rgb(190, 194, 200)

-- onde ficam (giro em volta de Y: 0 olha para +Z). A primeira junto da cozinha, do lado do
-- salão; a segunda na parede do fundo do salão.
local LUGARES = {
	garcom = { v3(-15.9, 0, 33), math.rad(-90) },
	auto = { v3(-66.2, 0, 41.3), math.rad(90) },
}

local pasta: Folder?
local feitas: { [string]: Model? } = {}
local vendas: { [string]: Model? } = {}

-- Desenha uma máquina com o chão em `base` (a frente olha para +Z). Também usada pela cozinha
-- de brincar do lobby.
function Refri.montarEm(pai: Instance, base: CFrame, titulo: string, cor: Color3): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Refrigerante"
	local corpo = Pecas.bloco(modelo, v3(3.2, 5.4, 2.2), base * CFrame.new(0, 2.7, 0), BRANCO, METAL)
	corpo.CanCollide = true
	corpo.Name = "Corpo"
	Pecas.bloco(modelo, v3(3.4, 0.3, 2.4), base * CFrame.new(0, 0.15, 0), ESCURO, METAL)
	-- letreiro luminoso em cima
	local letreiro = Pecas.bloco(modelo, v3(3.4, 1.3, 2.4), base * CFrame.new(0, 6, 0), cor, Enum.Material.SmoothPlastic)
	Pecas.escrever(letreiro, Enum.NormalId.Back, titulo, BRANCO)
	-- nicho onde o copo fica, com três bicos
	Pecas.bloco(modelo, v3(2.6, 1.7, 0.4), base * CFrame.new(0, 2.9, 1.1), ESCURO)
	for i, cores in { rgb(224, 90, 60), rgb(250, 190, 70), rgb(120, 170, 90) } do
		local x = (i - 2) * 0.85
		Pecas.empe(modelo, 0.28, 0.6, base * CFrame.new(x, 3.5, 1.2), INOX, METAL)
		Pecas.bloco(modelo, v3(0.5, 0.5, 0.12), base * CFrame.new(x, 4.35, 1.14), cores)
	end
	-- bandeja de apoio
	Pecas.bloco(modelo, v3(2.8, 0.14, 1.2), base * CFrame.new(0, 2.05, 1.5), INOX, METAL)
	for i = 0, 2 do
		Pecas.empe(modelo, 0.5, 0.7, base * CFrame.new((i - 1) * 0.85, 2.5, 1.5), rgb(250, 250, 250))
		Pecas.empe(modelo, 0.52, 0.2, base * CFrame.new((i - 1) * 0.85, 2.55, 1.5), cor)
	end
	modelo.Parent = pai
	return modelo
end

local function montar(nome: string, titulo: string, cor: Color3): Model
	local lugar = LUGARES[nome]
	local modelo = Refri.montarEm(pasta :: Folder, CFrame.new(lugar[1]) * CFrame.Angles(0, lugar[2], 0), titulo, cor)
	modelo.Name = "Refrigerante_" .. nome
	return modelo
end

local function corpoDe(modelo: Model): BasePart
	return modelo:FindFirstChild("Corpo") :: BasePart
end

function Refri.preparar(visual: Instance)
	pasta = Instance.new("Folder")
	pasta.Name = "Refrigerantes"
	pasta.Parent = visual
	table.clear(feitas)
	table.clear(vendas)
	Estado.v.copos = 0
end

function Refri.reiniciar()
	for nome, modelo in feitas do
		modelo:Destroy()
		feitas[nome] = nil
	end
	for nome, modelo in vendas do
		modelo:Destroy()
		vendas[nome] = nil
	end
	Estado.v.copos = 0
end

-- O garçom enche copos na máquina (cada clique, um punhado).
function Refri.encher(jogador: Player)
	if Aparelhos.nivel("refrigerante") < 1 then
		return
	end
	local c = Config.Aparelhos.refrigerante
	if Estado.v.copos >= c.maximo then
		Remotos.avisar(jogador, "Os copos já estão cheios.")
		return
	end
	Estado.v.copos = math.min(c.maximo, Estado.v.copos + c.porClique)
end

-- Antes de comprar, o lugar da máquina tem uma plaquinha com o preço; segurando o botão
-- dela compra-se a máquina (também dá na Loja).
local function plaquinhaDeVenda(nome: string, item: string, titulo: string, custo: number)
	local modelo = vendas[nome]
	if not modelo then
		local lugar = LUGARES[nome]
		local chao = CFrame.new(lugar[1]) * CFrame.Angles(0, lugar[2], 0)
		modelo = Instance.new("Model")
		modelo.Name = "RefriAVenda_" .. nome
		Pecas.empe(modelo, 1.4, 0.2, chao * CFrame.new(0, 0.1, 0), ESCURO, METAL)
		Pecas.empe(modelo, 0.25, 3, chao * CFrame.new(0, 1.5, 0), ESCURO, METAL)
		local quadro = Pecas.bloco(modelo, v3(2.2, 1.3, 0.2), chao * CFrame.new(0, 3.5, 0), BRANCO)
		quadro.Name = "Quadro"
		quadro:SetAttribute("Compra", item)
		quadro:SetAttribute("Oferta", true)
		local comprar = Rotulos.prompt(quadro, "comprarLote", "Comprar", 9, Config.Compras.segurar)
		comprar.Name = "ComprarAqui"
		modelo.Parent = pasta
		vendas[nome] = modelo
	end
	local quadro = modelo:FindFirstChild("Quadro") :: BasePart
	local prompt = quadro:FindFirstChild("ComprarAqui") :: ProximityPrompt
	prompt.ActionText = `Segure: comprar {titulo} (${custo})`
	Rotulos.placa(quadro, `{string.upper(titulo)}\n${custo}`, { largura = 170, altura = 44, subir = 2.2 })
end

local function tirarPlaquinha(nome: string)
	if vendas[nome] then
		vendas[nome]:Destroy()
		vendas[nome] = nil
	end
end

-- Põe cada máquina no salão quando é comprada e mantém as placas.
function Refri.atualizar()
	if not pasta then
		return
	end
	local nivelGarcom = Aparelhos.nivel("refrigerante")
	local nivelAuto = Aparelhos.nivel("autoatendimento")
	if nivelGarcom == 0 then
		plaquinhaDeVenda("garcom", "refrigerante", "máquina de refri", Aparelhos.custo("refrigerante") or 0)
	else
		tirarPlaquinha("garcom")
	end
	if nivelGarcom >= 1 and nivelAuto == 0 then
		plaquinhaDeVenda("auto", "autoatendimento", "autoatendimento", Aparelhos.custo("autoatendimento") or 0)
	else
		tirarPlaquinha("auto")
	end
	if nivelGarcom >= 1 and not feitas.garcom then
		local modelo = montar("garcom", "REFRI", VERMELHO)
		feitas.garcom = modelo
		Rotulos.prompt(corpoDe(modelo), "refri", "Encher copos", 9, 0)
	end
	if nivelAuto >= 1 and not feitas.auto then
		feitas.auto = montar("auto", "SIRVA-SE", rgb(31, 138, 132))
	end
	if feitas.garcom then
		Rotulos.placa(corpoDe(feitas.garcom), `REFRIGERANTE\n{Estado.v.copos} copos`, { largura = 200, subir = 5.5 })
	end
	if feitas.auto then
		Rotulos.placa(corpoDe(feitas.auto), "AUTOATENDIMENTO\no cliente se serve", { largura = 220, subir = 5.5 })
	end
end

return Refri
