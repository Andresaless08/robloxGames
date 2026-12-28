-- Trigo e milho no campo. O que pode ser colhido aparece maduro (igual ao que vai nas costas);
-- o que já foi colhido vira muda e vai crescendo até ficar pronto de novo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Modelos = require(script.Parent.Modelos)
local Canteiros = require(script.Parent.Canteiros)

local Plantas = {}

-- uma Planta é uma unidade de colheita, desenhada com alguns pés juntos para o campo ficar cheio
export type Planta = {
	pes: { { modelo: Model, chao: CFrame, tamanho: number } },
	textura: string,
	madura: boolean,
	idade: number, -- segundos desde a colheita
	fase: number, -- em qual desenho está (0 = madura)
	surgindo: number, -- segundos que faltam do "brotar" da manhã
}

local MOLDES = { trigo = "PeDeTrigo", milho = "PeDeMilho" }

Plantas.COLUNAS = { trigo = 5, milho = 4 } -- fileiras do canteiro
-- quantos pés desenhar por unidade de colheita
local PES_POR_UNIDADE = { trigo = 4, milho = 2 }
local PORTE = { trigo = 1.2, milho = 1 } -- ajuste do tamanho dos pés no campo

-- fases da muda: a partir de que parte do tempo de crescer, tamanho e cor (só visual)
local MUDAS = {
	trigo = {
		{ apos = 0, tamanho = 0.25, cor = Color3.fromRGB(86, 156, 56) },
		{ apos = 0.2, tamanho = 0.45, cor = Color3.fromRGB(108, 168, 60) },
		{ apos = 0.45, tamanho = 0.62, cor = Color3.fromRGB(140, 172, 62) },
		{ apos = 0.75, tamanho = 0.8, cor = Color3.fromRGB(176, 176, 70) },
	},
	milho = {
		{ apos = 0, tamanho = 0.2, cor = Color3.fromRGB(96, 170, 60) },
		{ apos = 0.2, tamanho = 0.38, cor = Color3.fromRGB(84, 160, 54) },
		{ apos = 0.45, tamanho = 0.56, cor = Color3.fromRGB(74, 150, 50) },
		{ apos = 0.75, tamanho = 0.74, cor = Color3.fromRGB(68, 142, 48) },
	},
}

local BROTAR = 1.5 -- segundos para crescer na manhã
local PASSOS = 5

-- sem a arte no lugar, um bloco simples
local function bloco(tipo: string): Model
	local modelo = Instance.new("Model")
	local caixa = Instance.new("Part")
	caixa.Name = "Caixa"
	caixa.Size = if tipo == "trigo" then Vector3.new(0.8, 1.8, 0.8) else Vector3.new(0.7, 3.4, 0.7)
	caixa.Color = if tipo == "trigo" then Color3.fromRGB(232, 193, 90) else Color3.fromRGB(150, 190, 60)
	caixa.Anchored = true
	caixa.CanCollide = false
	caixa.CanQuery = false
	caixa.CanTouch = false
	caixa.Parent = modelo
	modelo.PrimaryPart = caixa
	return modelo
end

local function desenhar(tipo: string, planta: Planta, tamanho: number, cor: Color3?)
	for _, pe in planta.pes do
		local modelo = pe.modelo
		modelo:ScaleTo(tamanho * pe.tamanho)
		local altura = (modelo.PrimaryPart :: BasePart).Size.Y
		modelo:PivotTo(pe.chao * CFrame.new(0, altura / 2, 0))
		for _, parte in modelo:GetChildren() do
			if parte.Name == "Haste" and parte:IsA("MeshPart") then
				-- muda: a mesma forma, sem a pintura, toda verde
				parte.TextureID = if cor then "" else planta.textura
				parte.Color = cor or Color3.new(1, 1, 1)
			elseif parte.Name == "Espiga" then
				(parte :: BasePart).Transparency = if cor then 1 else 0
			end
		end
	end
end

local function criar(tipo: string, pasta: Instance, lugares: { { chao: CFrame, tamanho: number } }): Planta
	local pes = {}
	local textura = ""
	for _, lugar in lugares do
		local modelo = Modelos.criar(MOLDES[tipo]) or bloco(tipo)
		local haste = modelo:FindFirstChild("Haste")
		if haste and haste:IsA("MeshPart") then
			textura = haste.TextureID
		end
		table.insert(pes, { modelo = modelo, chao = lugar.chao, tamanho = lugar.tamanho })
	end
	local planta: Planta = { pes = pes, textura = textura, madura = true, idade = 0, fase = 0, surgindo = 0 }
	desenhar(tipo, planta, 1, nil)
	for _, pe in pes do
		pe.modelo.Parent = pasta
	end
	return planta
end

-- Planta um lote inteiro: `unidades` colheitas espalhadas em fileiras por todo o canteiro.
function Plantas.semear(tipo: string, unidades: number, lote: BasePart, pasta: Instance): { Planta }
	local porUnidade = PES_POR_UNIDADE[tipo]
	local colunas = Plantas.COLUNAS[tipo]
	local linhas = math.ceil(unidades * porUnidade / colunas)
	local largura = lote.Size.X - Canteiros.MARGEM * 2
	local fundo = lote.Size.Z - Canteiros.MARGEM * 2
	local centro = lote.CFrame * CFrame.new(0, lote.Size.Y / 2 + Canteiros.ALTURA_DO_SULCO, 0)
	-- sorteio fixo por lote: o campo não muda de cara a cada redesenho
	local sorteio = Random.new(math.floor(lote.Position.X * 31 + lote.Position.Z))

	local lista = {}
	local i = 0
	for _ = 1, unidades do
		local lugares = {}
		for _ = 1, porUnidade do
			-- segue fileira por fileira, indo e voltando
			local coluna = i // linhas
			local linha = i % linhas
			if coluna % 2 == 1 then
				linha = linhas - 1 - linha
			end
			local x = -largura / 2 + largura / colunas * (coluna + 0.5) + sorteio:NextNumber(-0.12, 0.12)
			local z = -fundo / 2 + fundo / linhas * (linha + 0.5) + sorteio:NextNumber(-0.15, 0.15)
			local giro = CFrame.Angles(0, sorteio:NextNumber(0, 2 * math.pi), 0)
			table.insert(lugares, { chao = centro * CFrame.new(x, 0, z) * giro, tamanho = PORTE[tipo] * sorteio:NextNumber(0.9, 1.1) })
			i += 1
		end
		table.insert(lista, criar(tipo, pasta, lugares))
	end
	return lista
end

function Plantas.remover(planta: Planta)
	for _, pe in planta.pes do
		pe.modelo:Destroy()
	end
end

-- Faz a planta madura aparecer crescendo de pequena até o tamanho final.
function Plantas.brotar(planta: Planta)
	planta.madura = true
	planta.surgindo = BROTAR
end

function Plantas.amadurecer(tipo: string, planta: Planta)
	planta.madura = true
	planta.fase = 0
	planta.surgindo = 0
	desenhar(tipo, planta, 1, nil)
end

function Plantas.colher(tipo: string, planta: Planta)
	planta.madura = false
	planta.surgindo = 0
	planta.idade = 0
	planta.fase = 1
	desenhar(tipo, planta, MUDAS[tipo][1].tamanho, MUDAS[tipo][1].cor)
end

-- Só redesenha quando muda de fase, para não pesar na rede.
function Plantas.atualizar(tipo: string, planta: Planta, dt: number)
	if not planta.madura then
		planta.idade += dt
		local proxima = MUDAS[tipo][planta.fase + 1]
		if proxima and planta.idade >= proxima.apos * Config.Terrenos[tipo].segundosParaCrescer then
			planta.fase += 1
			desenhar(tipo, planta, proxima.tamanho, proxima.cor)
		end
	elseif planta.surgindo > 0 then
		planta.surgindo = math.max(0, planta.surgindo - dt)
		local passo = math.ceil((1 - planta.surgindo / BROTAR) * PASSOS)
		-- fase negativa guarda o último passo desenhado
		if planta.surgindo == 0 then
			planta.fase = 0
			desenhar(tipo, planta, 1, nil)
		elseif planta.fase ~= -passo then
			planta.fase = -passo
			desenhar(tipo, planta, 0.3 + 0.7 * passo / PASSOS, nil)
		end
	end
end

return Plantas
