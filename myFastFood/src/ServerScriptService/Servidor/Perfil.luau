-- Fala com a nuvem da Roblox (DataStore): lê e grava o que Salvo prepara.
-- Regra principal: sem ter lido, nunca grava. Uma falha na nuvem não pode apagar o restaurante de ninguém.
-- Um servidor por vez é o dono dos dados de cada jogador ("sessao"): quem troca de servidor espera o
-- anterior terminar de gravar, e um servidor atrasado não grava por cima do novo.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Perfil = {}

local VENCE = 180 -- segundos sem gravar: o outro servidor caiu, e a vez passa
local ESTE = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)

local deposito: any = nil
local soNaMemoria = false -- no Studio sem acesso à nuvem: vale só até fechar o teste
local memoria: { [string]: any } = {}

do -- no Studio os dados ficam à parte: o que se ganha testando não vai para o jogo de verdade
	local ok, resultado = pcall(function()
		return DataStoreService:GetDataStore("Restaurante_v1" .. (if RunService:IsStudio() then "_Studio" else ""))
	end)
	if ok then
		deposito = resultado
	elseif RunService:IsStudio() then
		soNaMemoria = true
		warn("Salvamento só na memória neste teste: " .. tostring(resultado))
	end
end

-- Como UpdateAsync, com a reserva do Studio. Devolve se a nuvem respondeu.
local function mudar(userId: number, muda: (any) -> any): boolean
	local chave = tostring(userId)
	if deposito and not soNaMemoria then
		local ok, erro = pcall(function()
			deposito:UpdateAsync(chave, muda)
		end)
		if ok then
			return true
		end
		warn("Nuvem: " .. tostring(erro))
		if not RunService:IsStudio() then
			return false
		end
		soNaMemoria = true
		warn("Salvamento só na memória neste teste")
	end
	if not soNaMemoria then
		return false
	end
	local novo = muda(memoria[chave])
	if novo ~= nil then
		memoria[chave] = novo
	end
	return true
end

-- Uma tentativa. Devolve "ok" e os dados ({} na primeira vez), "ocupado" (outro servidor ainda grava) ou "erro".
function Perfil.ler(userId: number): (string, any)
	local resposta, dados = "erro", nil
	local ok = mudar(userId, function(antigo)
		antigo = if type(antigo) == "table" then antigo else {}
		local s = antigo.sessao
		if type(s) == "table" and s.id ~= ESTE and os.time() - (tonumber(s.hora) or 0) < VENCE then
			resposta = "ocupado"
			return nil
		end
		resposta, dados = "ok", antigo
		antigo.sessao = { id = ESTE, hora = os.time() }
		return antigo
	end)
	return if ok then resposta else "erro", dados
end

-- Uma tentativa. `sair` = libera para outro servidor. Devolve "ok", "perdeu" (outro servidor assumiu) ou "erro".
function Perfil.gravar(userId: number, dados: any, sair: boolean): string
	local resposta = "erro"
	local ok = mudar(userId, function(antigo)
		local s = type(antigo) == "table" and antigo.sessao
		if type(s) ~= "table" or s.id ~= ESTE then
			resposta = "perdeu"
			return nil
		end
		resposta = "ok"
		dados.sessao = if sair then nil else { id = ESTE, hora = os.time() }
		return dados
	end)
	return if ok then resposta else "erro"
end

return Perfil
