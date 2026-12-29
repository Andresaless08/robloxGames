-- Um servidor de mentira para os testes: roda o Lotes.server de verdade fora do Studio, com relógio próprio, vários
-- jogadores e uma nuvem na memória. É de enfeite só o desenho (Obra, Figurantes), o veículo no mundo (Garagem) e o ranking.
--   local S = require("./teste-servidor").novo()
--   local ana = S.entrar("Ana", 1)      -- { Name, UserId, estado (o que o aparelho dela recebeu), recados }
--   S.pegar(ana, 2); S.ir(ana, 2, x, z); S.pedir(ana, "usar", uid); S.passar(segundos); S.sair(ana)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local B = require("./teste-base")
local Caminho, Mapa, Planta, Tarefas = B.carregar("Caminho"), B.carregar("Mapa"), B.carregar("Planta"), B.carregar("Tarefas")

local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."

local M = {}

local function sinal()
	local ouvem = {}
	return {
		Connect = function(_, f)
			table.insert(ouvem, f)
		end,
	}, function(...)
		for _, f in ouvem do
			M.tempo.spawn(f, ...)
		end
	end
end

function M.novo(semente)
	local S = { agora = 1767225600, nuvem = {}, cozinhas = {} } -- 1/1/2026, 0h UTC
	for n = 1, Mapa.LOTES do
		S.cozinhas[n] = {} -- a tabela `e` de cada lote, como o aparelho recebe
	end
	local prontas = {} -- [corrotina] = quando acorda

	local function seguir(co, ...)
		local ok, erro = coroutine.resume(co, ...)
		if not ok then
			error(`{erro}\n{debug.traceback(co)}`)
		end
	end
	local tempo = B.tempo
	M.tempo = tempo
	function tempo.agora()
		return S.agora
	end
	function tempo.spawn(f, ...)
		seguir(coroutine.create(f), ...)
	end
	function tempo.wait(s)
		prontas[coroutine.running()] = S.agora + math.max(s or 0, 0.03)
		coroutine.yield()
		return s
	end
	function tempo.delay(s, f, ...)
		local dados = { ... }
		tempo.spawn(function()
			tempo.wait(s)
			f(table.unpack(dados))
		end)
	end
	function S.passar(segundos)
		local fim = S.agora + segundos
		while true do
			local quem, quando = nil, math.huge
			for co, t in prontas do
				if t < quando then
					quem, quando = co, t
				end
			end
			if not quem or quando > fim then
				break
			end
			S.agora = math.max(S.agora, quando)
			prontas[quem] = nil
			seguir(quem)
		end
		S.agora = fim
	end

	-- objetos do Roblox: o que o Lotes usa deles
	local function coisa(nome)
		local o = { Name = nome, atributos = {}, filhos = {} }
		function o:SetAttribute(chave, valor)
			self.atributos[chave] = valor
		end
		function o:GetAttribute(chave)
			return self.atributos[chave]
		end
		function o:GetDescendants()
			return {}
		end
		function o:FindFirstChild(outro)
			return self.filhos[outro]
		end
		function o:WaitForChild(outro)
			return self.filhos[outro]
		end
		return setmetatable(o, { __index = o.filhos })
	end
	local remotos = {}
	local function novaCoisa(classe)
		local o = coisa(classe)
		if classe == "RemoteEvent" then
			function o:FireClient(jogador, dados)
				if o.Name ~= "Estado" then
					return
				elseif dados.recado then
					table.insert(jogador.recados, dados.recado[1])
				elseif dados.tudo then -- como em Jogo.client
					for _, nome in { "visita", "ajudas", "ajudantes" } do
						dados[nome] = jogador.estado[nome]
					end
					jogador.estado = dados
				else
					for chave, valor in dados do
						jogador.estado[chave] = valor
					end
				end
			end
			function o:FireAllClients(_, pacote)
				for _, q in if o.Name == "Cozinha" then pacote else {} do -- como em Canal
					S.cozinhas[q[1]][q[2]] = q[3] or nil
				end
			end
		end
		table.insert(remotos, o)
		return o
	end

	local mapa, pegaram = coisa("Map"), {}
	for n = 1, Mapa.LOTES do
		local lote, placa = coisa("Lot" .. n), coisa("FreeSign")
		local ouvir, avisar = sinal()
		pegaram[n] = avisar
		function placa:FindFirstChildWhichIsA()
			return { Triggered = ouvir }
		end
		lote.filhos.FreeSign = placa
		mapa.filhos["Lot" .. n] = lote
	end
	local entrou, avisarEntrou = sinal()
	local saiu, avisarSaiu = sinal()
	local servicos = {
		Players = { PlayerAdded = entrou, PlayerRemoving = saiu, GetPlayers = function()
			return {}
		end },
		ReplicatedStorage = { WaitForChild = function(_, nome)
			return if nome == "Compartilhado" then B.pasta else setmetatable({}, { __index = function()
				return coisa("molde")
			end })
		end },
	}
	local jogo = { BindToClose = function(_, f)
		S.fechar = f
	end }
	function jogo:GetService(nome)
		return servicos[nome]
	end
	local mundo = coisa("workspace")
	mundo.Map, mundo.filhos.Map = mapa, mapa
	function mundo:GetServerTimeNow()
		return S.agora
	end
	local nada = setmetatable({}, { __index = function()
		return function() end
	end })
	local sorte = semente or 7
	local enfeite = {
		Obra = { nova = function()
			return setmetatable({ modelos = {} }, getmetatable(nada))
		end },
		Figurantes = { iniciar = function() end, sortear = function()
			return 1
		end },
		ModuloRanking = { nome = "ranking" }, -- testar-veiculos e testar-ranking cuidam deles
		Perfil = { ler = function(id)
			return "ok", serde.decode("json", S.nuvem[id] or "{}")
		end, gravar = function(id, dados)
			S.nuvem[id] = serde.encode("json", dados)
			return "ok"
		end },
	}
	for _, nome in fs.readDir(RAIZ .. "/src/ServerScriptService/Servidor") do -- antes: carregar não funciona dentro de uma corrotina
		nome = nome:match("^(%w+)%.luau$")
		if nome and not enfeite[nome] then
			B.carregar(nome)
		end
	end
	local garagem = B.carregar("Garagem") -- já está dentro de ModuloVeiculos: esvazia no lugar
	for nome in garagem do
		garagem[nome] = function() end
	end
	tempo.spawn(luau.load(fs.readFile(RAIZ .. "/src/ServerScriptService/Servidor/Lotes.server.luau"), { debugName = "Lotes", environment = {
		game = jogo, workspace = mundo, task = tempo, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
		script = { Parent = B.pasta }, Instance = { new = novaCoisa },
		os = { clock = function()
			return S.agora
		end },
		math = setmetatable({ random = function()
			sorte = (sorte * 16807) % 2147483647
			return sorte / 2147483647
		end }, { __index = math }),
		warn = function(texto)
			B.confere("servidor sem avisos", false, texto)
		end,
		require = function(nome)
			return enfeite[nome] or B.carregar(nome)
		end,
	} }))
	local pedir
	for _, o in remotos do
		pedir = if o.Name == "Pedir" then o else pedir
	end

	function S.entrar(nome, id, amigos)
		local j = coisa(nome)
		j.UserId, j.DisplayName, j.LocaleId, j.estado, j.recados, j.amigos = id, nome, "pt-br", {}, {}, amigos or {}
		j.CharacterAdded = sinal()
		j.raiz = { Position = roblox.Vector3.new(0, 3, 0) }
		j.Character = { FindFirstChild = function()
			return j.raiz
		end, WaitForChild = function()
			return {}
		end, SetAttribute = function() end, GetAttribute = function() end }
		function j:IsFriendsWith(outro)
			return table.find(self.amigos, outro) ~= nil
		end
		function j:Kick() end
		avisarEntrou(j)
		S.passar(0.2)
		return j
	end
	function S.sair(j)
		avisarSaiu(j)
	end
	function S.pegar(j, lote)
		pegaram[lote](j)
		S.passar(0.2)
	end
	-- põe a pessoa num ponto do lote (medidas do lote)
	function S.ir(j, lote, x, z)
		j.raiz.Position = Mapa.lote(lote) * roblox.Vector3.new(x, 3, z)
	end
	-- devolve o que o servidor respondeu; se demora, passa o tempo
	function S.pedir(j, ...)
		local resposta
		tempo.spawn(function(...)
			resposta = { pedir.OnServerInvoke(j, ...) }
		end, ...)
		for _ = 1, 200 do -- a tarefa mais demorada leva 6 s
			if resposta then
				break
			end
			S.passar(0.05)
		end
		return table.unpack(resposta)
	end
	-- O jogador robô: segue a seta do jogo (também no lote do amigo em que está), andando de verdade, e pensa `pensa`
	-- segundos antes de cada coisa. Para em `ate` (hora) ou quando `parar(codigo)` devolve true.
	local andando, preso
	function S.jogar(j, pensa, ate, parar)
		while S.agora < ate do
			local v = j.estado.visita
			local lote, p = if v then v.lote else j.estado.lote, if v then v.planta else j.estado.planta
			local e = S.cozinhas[lote]
			local item = j:GetAttribute("Item")
			local mao = { item = if item ~= "" then item else nil, n = j:GetAttribute("Quantidade") or 0 }
			local codigo, id, uid = Tarefas.guia(e, mao, if v then -1 else j.estado.dinheiro, false)
			if parar and parar(codigo) then
				return
			elseif not id then -- nada a fazer, ou é coisa da tela
				S.passar(0.5)
				continue
			end
			local x, z = Tarefas.fixo(e, id)
			if x then
				uid = id
			else
				for outro, o in p.objetos do
					uid = uid or (if o.id == id then outro else nil)
				end
			end
			local aqui = Mapa.noLote(lote, j.raiz.Position)
			if not x then
				x, z = Planta.maisPerto(p.objetos[uid], aqui.X, aqui.Z)
			end
			local dx, dz = x - aqui.X, z - aqui.Z
			local longe = math.sqrt(dx * dx + dz * dz)
			if longe > 3 then
				if p ~= andando then
					andando, preso = p, Planta.grade(p)
				end
				local rota = if id ~= "dock" and p.objetos[uid] then Caminho.achar(p, preso, aqui.X, aqui.Z, Caminho.pertoDoObjeto(p, preso, uid)) else nil
				S.passar(pensa + (if rota then Caminho.comprimento(rota) else longe * 1.3) / 16) -- 1.3: desvia de paredes e móveis
				S.ir(j, lote, x - dx / longe * 2, z - dz / longe * 2)
			end
			if not S.pedir(j, "usar", uid) then
				S.passar(0.5)
			end
		end
	end
	return S
end

return M
