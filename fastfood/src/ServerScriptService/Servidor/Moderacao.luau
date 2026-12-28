-- Comandos de chat só do dono do jogo. Quem mais digitar não recebe resposta.
--   /apagarrank nome   zera o recorde de dias e as Fichas ganhas e tira dos quadros.
-- As Fichas e melhorias que a pessoa tem continuam. Não impede de voltar ao ranking:
-- para isso é preciso banir pelo Roblox.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserService = game:GetService("UserService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Perfil = require(script.Parent.Perfil)
local Ranking = require(script.Parent.Ranking)

local Moderacao = {}

type Pessoa = { id: number, usuario: string }

local function ehDono(userId: number): boolean
	if game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId then
		return true
	end
	return table.find(Config.Moderacao.donos, userId) ~= nil
end

-- Os quadros mostram o nome de exibição, que pode se repetir: devolve todos os que batem.
local function procurar(nome: string): { Pessoa }
	local procurado = string.lower((string.gsub(nome, "^@", "")))
	local achados: { [number]: string } = {}

	local candidatos: { number } = {}
	for _, tipo in { "dias", "fichas" } do
		for _, posicao in Ranking.topo(tipo, Config.Ranking.linhas) do
			if posicao.id > 0 and not table.find(candidatos, posicao.id) then
				table.insert(candidatos, posicao.id)
			end
		end
	end
	for _, jogador in Players:GetPlayers() do
		if string.lower(jogador.Name) == procurado or string.lower(jogador.DisplayName) == procurado then
			achados[jogador.UserId] = jogador.Name
		end
	end
	if #candidatos > 0 then
		pcall(function()
			for _, info in UserService:GetUserInfosByUserIdsAsync(candidatos) do
				if string.lower(info.Username) == procurado or string.lower(info.DisplayName) == procurado then
					achados[info.Id] = info.Username
				end
			end
		end)
	end
	-- ninguém entre os que estão à vista: tenta como nome de usuário do Roblox
	if not next(achados) then
		local ok, id = pcall(function()
			return Players:GetUserIdFromNameAsync(procurado)
		end)
		if ok then
			achados[id] = procurado
		end
	end

	local lista = {}
	for id, usuario in achados do
		table.insert(lista, { id = id, usuario = usuario })
	end
	return lista
end

local function apagarDoRanking(dono: Player, nome: string)
	local pessoas = procurar(nome)
	if #pessoas == 0 then
		Remotos.avisar(dono, `Não achei ninguém chamado {nome}.`)
		return
	end
	if #pessoas > 1 then
		local usuarios = {}
		for _, pessoa in pessoas do
			table.insert(usuarios, pessoa.usuario)
		end
		Remotos.avisar(dono, `Mais de um. Use o usuário: {table.concat(usuarios, ", ")}`)
		return
	end

	local pessoa = pessoas[1]
	local dias, fichas = 0, 0
	local resultado = Perfil.mudar(pessoa.id, function(dados)
		if dados.recorde == 0 and dados.ganhas == 0 then
			return false
		end
		dias, fichas = dados.recorde, dados.ganhas
		dados.recorde = 0
		dados.ganhas = 0
		return true
	end)
	if resultado == "erro" then
		Remotos.avisar(dono, "Não consegui salvar. Tente de novo.")
		return
	end
	Ranking.apagar(pessoa.id)
	print(`[Moderacao] {dono.Name} apagou do ranking {pessoa.usuario} ({pessoa.id}): {dias} dias, {fichas} Fichas ganhas`)
	Remotos.avisar(dono, `{pessoa.usuario} saiu do ranking (tinha {Formulas.emDias(dias)} e {fichas} Fichas ganhas).`)
end

function Moderacao.iniciar()
	local comando = Instance.new("TextChatCommand")
	comando.Name = "ApagarDoRanking"
	comando.PrimaryAlias = "/apagarrank"
	comando.AutocompleteVisible = false
	comando.Triggered:Connect(function(origem: TextSource, texto: string)
		local jogador = Players:GetPlayerByUserId(origem.UserId)
		if not jogador or not ehDono(jogador.UserId) then
			return
		end
		local nome = string.match(texto, "^%S+%s+(.-)%s*$")
		if not nome or nome == "" then
			Remotos.avisar(jogador, "Escreva: /apagarrank nome")
			return
		end
		apagarDoRanking(jogador, nome)
	end)
	comando.Parent = TextChatService

	-- Para testar no Studio, onde não dá para digitar no chat pelo conector.
	if game:GetService("RunService"):IsStudio() then
		local teste = Instance.new("BindableFunction")
		teste.Name = "ApagarDoRankingTeste"
		teste.OnInvoke = function(nome: string)
			apagarDoRanking(Players:GetPlayers()[1], nome)
			return true
		end
		teste.Parent = game:GetService("ServerStorage")
	end
end

return Moderacao
