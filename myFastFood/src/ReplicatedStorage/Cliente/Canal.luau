-- O que o servidor conta de cada lote (ver novoCanal em Servidor/Lotes): "Gente" ou "Cozinha".
-- Cada pacote tem um número: o retrato inicial não apaga o que chegou depois dele.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Canal = {}

-- `receber(lote, chave, valor)`; valor false = acabou.
function Canal.ouvir(nome: string, receber: (number, string, any) -> ())
	local remotos = ReplicatedStorage:WaitForChild("Remotos")
	local ultimo: { [string]: number } = {}
	;(remotos:WaitForChild(nome) :: RemoteEvent).OnClientEvent:Connect(function(numero, pacote)
		for _, q in pacote do
			ultimo[q[1] .. q[2]] = numero
			receber(q[1], q[2], q[3])
		end
	end)
	local numero, retrato = (remotos:WaitForChild("Pedir") :: RemoteFunction):InvokeServer("retrato", nome)
	if type(retrato) == "table" then
		for _, q in retrato do
			if (ultimo[q[1] .. q[2]] or -1) <= numero then
				receber(q[1], q[2], q[3])
			end
		end
	end
end

-- A cozinha de cada lote, sempre em dia: Canal.cozinhas()[lote] é a tabela `e` de Compartilhado/Tarefas.
local cozinhas: { [number]: any }? = nil
function Canal.cozinhas(): { [number]: any }
	if not cozinhas then
		local todas = {}
		cozinhas = todas
		task.spawn(Canal.ouvir, "Cozinha", function(lote, chave, valor)
			local e = todas[lote] or {}
			e[chave] = valor or nil
			todas[lote] = if next(e) then e else nil
		end)
	end
	return cozinhas :: any
end

return Canal
