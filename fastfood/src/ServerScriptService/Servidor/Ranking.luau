-- Ranking entre todos os servidores: recorde de dias e total de Fichas ganhas.
-- Quem grava é o Perfil, sempre que lê ou muda os dados de alguém. No Studio as listas
-- ficam separadas (os testes não entram no ranking de verdade); sem acesso à nuvem,
-- o ranking mostra só quem está neste servidor.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Ranking = {}

export type Posicao = { id: number, valor: number }

local sufixo = if RunService:IsStudio() then "_Studio" else ""
local NOMES = { dias = "RankDias_v1", fichas = "RankFichas_v1" }

local depositos: { [string]: OrderedDataStore } = {}
local daqui: { [string]: { [number]: number } } = { dias = {}, fichas = {} }
local avisou = false

-- muda a cada valor novo, para o mural saber que precisa se redesenhar
Ranking.versao = 0

for tipo, nome in NOMES do
	local ok, deposito = pcall(function()
		return DataStoreService:GetOrderedDataStore(nome .. sufixo)
	end)
	if ok then
		depositos[tipo] = deposito
	end
end

local function falhou(erro: any)
	if not avisou then
		avisou = true
		warn("Ranking só deste servidor (sem acesso aos dados salvos): " .. tostring(erro))
	end
end

local function gravar(tipo: string, userId: number, valor: number)
	local deposito = depositos[tipo]
	if not deposito then
		return
	end
	local ok, erro = pcall(function()
		if valor > 0 then
			deposito:SetAsync(tostring(userId), valor)
		else
			deposito:RemoveAsync(tostring(userId))
		end
	end)
	if not ok then
		falhou(erro)
	end
end

function Ranking.anotar(userId: number, valores: { dias: number, fichas: number })
	for tipo, valor in valores :: { [string]: number } do
		local antes = daqui[tipo][userId]
		if antes == valor then
			continue
		end
		daqui[tipo][userId] = valor
		Ranking.versao += 1
		-- quem nunca teve nada não precisa ocupar lugar na lista
		if valor > 0 or antes then
			task.spawn(gravar, tipo, userId, valor)
		end
	end
end

-- Tira alguém das listas, mesmo que não tenha passado por este servidor. Espera a nuvem.
function Ranking.apagar(userId: number)
	for tipo in NOMES do
		daqui[tipo][userId] = 0
		gravar(tipo, userId, 0)
	end
	Ranking.versao += 1
end

-- Os primeiros colocados, do maior para o menor. Espera a nuvem.
function Ranking.topo(tipo: string, quantos: number): { Posicao }
	local valores: { [number]: number } = {}
	local deposito = depositos[tipo]
	if deposito then
		local ok, erro = pcall(function()
			for _, item in deposito:GetSortedAsync(false, quantos):GetCurrentPage() do
				local id = tonumber(item.key)
				if id then
					valores[id] = item.value
				end
			end
		end)
		if not ok then
			falhou(erro)
		end
	end
	-- quem passou por este servidor vale o número mais novo, mesmo antes de a nuvem atualizar
	for id, valor in daqui[tipo] do
		valores[id] = valor
	end

	local lista: { Posicao } = {}
	for id, valor in valores do
		if valor > 0 then
			table.insert(lista, { id = id, valor = valor })
		end
	end
	table.sort(lista, function(a, b)
		if a.valor == b.valor then
			return a.id < b.id
		end
		return a.valor > b.valor
	end)
	while #lista > quantos do
		table.remove(lista)
	end
	return lista
end

return Ranking
