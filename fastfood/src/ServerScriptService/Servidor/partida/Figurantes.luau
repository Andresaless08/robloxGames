-- Aparência dos clientes: avatares de amigos dos jogadores, sem nome na tela.
-- Quem está jogando nesta partida nunca aparece como cliente.
-- Se não der (amigos privados, sem internet, Studio sem amigos), Clientes usa as silhuetas de blocos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Figurantes = {}

-- Modelos prontos, guardados fora do mundo. Cada cliente recebe um clone.
local modelos: { { id: number, modelo: Model } } = {}
local sorteio = Random.new()

-- O script "Animate" do avatar diz quais animações o amigo usa. Guardamos antes de apagar.
local function guardarAnimacoes(modelo: Model)
	local animate = modelo:FindFirstChild("Animate")
	if not animate then
		return
	end
	for atributo, pasta in { AnimAndar = "walk", AnimParado = "idle", AnimSentar = "sit" } do
		local grupo = animate:FindFirstChild(pasta)
		local animacao = grupo and grupo:FindFirstChildOfClass("Animation")
		if animacao then
			modelo:SetAttribute(atributo, animacao.AnimationId)
		end
	end
end

local function limpar(modelo: Model)
	guardarAnimacoes(modelo)
	for _, item in modelo:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			-- só o centro do corpo é travado; o resto precisa ficar solto para animar
			item.Anchored = item.Name == "HumanoidRootPart"
			item.Massless = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.EvaluateStateMachine = false -- não cai, não morre, não liga colisão sozinho
			item.RequiresNeck = false
		end
	end
end

-- Lista os amigos de um jogador, página por página. Falha em silêncio: o jogo segue sem eles.
local function amigosDe(jogador: Player): { number }
	local ids = {}
	local okPaginas, paginas = pcall(function()
		return Players:GetFriendsAsync(jogador.UserId)
	end)
	if not okPaginas then
		return ids
	end
	while true do
		local okPagina, pagina = pcall(function()
			return paginas:GetCurrentPage()
		end)
		if not okPagina then
			break
		end
		for _, amigo in pagina do
			table.insert(ids, amigo.Id)
		end
		if paginas.IsFinished then
			break
		end
		if not pcall(function()
			paginas:AdvanceToNextPageAsync()
		end) then
			break
		end
	end
	return ids
end

-- Se outra chegada pedir de novo, a preparação anterior para no meio.
local geracao = 0

-- Chamada a cada chegada, em segundo plano (monta avatares, o que demora).
function Figurantes.preparar(jogadores: { Player })
	geracao += 1
	local minha = geracao
	if not Config.Clientes.aparenciaAmigos then
		table.clear(modelos)
		return
	end

	local naPartida = {}
	for _, jogador in Players:GetPlayers() do
		naPartida[jogador.UserId] = true
	end

	local candidatos: { number } = {}
	local vistos: { [number]: boolean } = {}
	for _, jogador in jogadores do
		for _, id in amigosDe(jogador) do
			if not naPartida[id] and not vistos[id] then
				vistos[id] = true
				table.insert(candidatos, id)
			end
		end
	end

	-- embaralha para não repetir sempre os mesmos
	for i = #candidatos, 2, -1 do
		local j = sorteio:NextInteger(1, i)
		candidatos[i], candidatos[j] = candidatos[j], candidatos[i]
	end

	if minha ~= geracao then
		return
	end
	table.clear(modelos)

	for i = 1, math.min(#candidatos, Config.Clientes.amigosMaximo) do
		local id = candidatos[i]
		local ok, modelo = pcall(function()
			local descricao = Players:GetHumanoidDescriptionFromUserIdAsync(id)
			return Players:CreateHumanoidModelFromDescriptionAsync(descricao, Enum.HumanoidRigType.R15)
		end)
		if minha ~= geracao then
			return
		end
		if ok and modelo then
			limpar(modelo)
			modelo:SetAttribute("UserId", id)
			table.insert(modelos, { id = id, modelo = modelo })
		end
	end
end

-- Devolve um clone de um amigo que NÃO esteja jogando agora, ou nil se não houver.
-- Prefere quem não está em `usados` (o resto do grupo).
function Figurantes.pegar(usados: { [number]: boolean }?): Model?
	local livres, novos = {}, {}
	for _, item in modelos do
		if not Players:GetPlayerByUserId(item.id) then
			table.insert(livres, item)
			if not (usados and usados[item.id]) then
				table.insert(novos, item)
			end
		end
	end
	if #novos > 0 then
		livres = novos
	end
	if #livres == 0 then
		return nil
	end
	return livres[sorteio:NextInteger(1, #livres)].modelo:Clone()
end

return Figurantes
