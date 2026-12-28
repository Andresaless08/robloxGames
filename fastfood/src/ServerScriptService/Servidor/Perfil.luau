-- O que cada jogador guarda entre as partidas: Fichas, melhorias, classes compradas, recorde
-- de dias e as compras já entregues.Toda mudança é feita direto na nuvem com UpdateAsync,
-- que lê o valor atual antes de escrever: trocar de servidor não apaga nada.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Ranking = require(script.Parent.Ranking)

local Perfil = {}

export type Dados = { fichas: number, niveis: { [string]: number }, compras: { string }, recorde: number, ganhas: number, classe: string, classes: { [string]: boolean }, presente: boolean, ajustes: { som: number?, qualidade: string?, idioma: string? } }

local COMPRAS_GUARDADAS = 100

local deposito: DataStore? = nil
local soNaMemoria = false -- no Studio sem acesso à nuvem: vale só até fechar o teste
local memoria: { [number]: Dados } = {}

-- No Studio os perfis ficam à parte: o que se ganha testando não vai para o jogo de verdade.
local sufixo = if RunService:IsStudio() then "_Studio" else ""

local ok, resultado = pcall(function()
	return DataStoreService:GetDataStore("Perfil_v1" .. sufixo)
end)
if ok then
	deposito = resultado
end

local function normalizar(dados: any): Dados
	local d: Dados = if type(dados) == "table" then dados else {} :: any
	d.fichas = d.fichas or 0
	d.niveis = d.niveis or {}
	d.compras = d.compras or {}
	d.recorde = d.recorde or 0
	d.classe = d.classe or ""
	d.classes = d.classes or {}
	d.presente = d.presente == true
	d.ajustes = if type(d.ajustes) == "table" then d.ajustes else {}
	if d.classe ~= "" then
		d.classes[d.classe] = true -- escolhida quando ainda era de graça
	end
	-- total ganho na vida (é o que vai para o ranking). Perfil antigo: saldo mais o já gasto.
	if not d.ganhas then
		local total = d.fichas
		for nome, nivel in d.niveis do
			for n = 1, nivel do
				total += Formulas.custoDaMelhoria(nome, n) or 0
			end
		end
		d.ganhas = total
	end
	return d
end

-- só com dados lidos de verdade: uma falha de leitura não pode zerar o ranking
local function anotarNoRanking(userId: number, dados: Dados)
	Ranking.anotar(userId, { dias = dados.recorde, fichas = dados.ganhas })
end

local function publicar(userId: number, dados: Dados)
	local jogador = game:GetService("Players"):GetPlayerByUserId(userId)
	if not jogador then
		return
	end
	jogador:SetAttribute("Fichas", dados.fichas)
	jogador:SetAttribute("Recorde", dados.recorde)
	jogador:SetAttribute("Classe", dados.classe)
	jogador:SetAttribute("Presente", dados.presente) -- já pegou o da Mimosa?
	-- engrenagem: o que a pessoa escolheu (vazio = o aparelho decide)
	jogador:SetAttribute("AjusteSom", dados.ajustes.som)
	jogador:SetAttribute("AjusteQualidade", dados.ajustes.qualidade)
	if dados.ajustes.idioma then
		jogador:SetAttribute("Idioma", dados.ajustes.idioma)
	end
	for _, papel in Config.Classes.ordem do
		jogador:SetAttribute("C_" .. papel, dados.classes[papel] == true) -- comprada?
	end
	for _, nome in Config.Melhorias.ordem do
		jogador:SetAttribute("M_" .. nome, dados.niveis[nome] or 0)
	end
end

local function semNuvem(erro: any)
	if RunService:IsStudio() and not soNaMemoria then
		soNaMemoria = true
		warn("Perfil só na memória (ligue o acesso do Studio à nuvem para salvar): " .. tostring(erro))
	elseif not RunService:IsStudio() then
		warn("Falha ao acessar os dados salvos: " .. tostring(erro))
	end
end

function Perfil.carregar(userId: number)
	local dados: any = nil
	local lido = false
	if deposito and not soNaMemoria then
		local leu, valor = pcall(function()
			return deposito:GetAsync(tostring(userId))
		end)
		if leu then
			dados, lido = valor, true
		else
			semNuvem(valor)
		end
	end
	local perfil = normalizar(dados or memoria[userId])
	publicar(userId, perfil)
	if lido or soNaMemoria then
		anotarNoRanking(userId, perfil)
	end
end

-- `mudanca` altera os dados e devolve true para gravar (false desiste).
-- Resultado: "mudou", "igual" (desistiu) ou "erro" (não deu para gravar).
function Perfil.mudar(userId: number, mudanca: (Dados) -> boolean): string
	local mudou = false
	if deposito and not soNaMemoria then
		local final: Dados? = nil
		local gravou, erro = pcall(function()
			deposito:UpdateAsync(tostring(userId), function(antigo)
				local dados = normalizar(antigo)
				mudou = mudanca(dados)
				final = dados
				return if mudou then dados else nil
			end)
		end)
		if gravou then
			if final then
				publicar(userId, final)
				anotarNoRanking(userId, final)
			end
			return if mudou then "mudou" else "igual"
		end
		semNuvem(erro)
		if not soNaMemoria then
			return "erro"
		end
	end
	if not soNaMemoria then
		return "erro"
	end
	local dados = normalizar(memoria[userId])
	memoria[userId] = dados
	mudou = mudanca(dados)
	publicar(userId, dados)
	anotarNoRanking(userId, dados)
	return if mudou then "mudou" else "igual"
end

-- Guarda o número de uma compra em Robux para não entregar duas vezes.
function Perfil.anotarCompra(dados: Dados, compra: string)
	table.insert(dados.compras, compra)
	while #dados.compras > COMPRAS_GUARDADAS do
		table.remove(dados.compras, 1)
	end
end

return Perfil
