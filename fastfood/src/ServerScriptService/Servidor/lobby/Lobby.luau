-- Caminhonetes, equipes, contagem e envio para a partida.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Servidor = script.Parent.Parent
local Envio = require(Servidor.Envio)
local Cenario = require(script.Parent.Cenario)
local Mapas = require(Servidor.Mapas)
local Reservas = require(Servidor.Reservas)
local Seguranca = require(Servidor.Seguranca)
local Rotulos = require(Servidor.partida.Rotulos)

local Lobby = {}

type Equipe = {
	indice: number,
	cacamba: BasePart,
	membros: { Player }, -- o primeiro é o líder
	soAmigos: boolean,
	contagem: number?,
	prazo: number?, -- quanto o líder ainda tem para apertar Começar
	enviando: number?, -- há quantos segundos está sendo enviada
	dados: Configuration,
}

local ativo = false
local equipes: { Equipe } = {}
local equipeDe: { [Player]: Equipe } = {}
local conferindoAmizade: { [Player]: boolean } = {}
local volta: { [Player]: string } = {}
local conexoes: { RBXScriptConnection } = {}
local mapa: Instance
local pasta: Folder
local aoComecarNoStudio: () -> ()
local acumulado = 0

------------------------------------------------------------------ Caçamba

local function raizDe(jogador: Player): BasePart?
	return jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function estaNaCacamba(cacamba: BasePart, posicao: Vector3, folga: number): boolean
	local p = cacamba.CFrame:PointToObjectSpace(posicao)
	return math.abs(p.X) <= cacamba.Size.X / 2 + folga
		and math.abs(p.Z) <= cacamba.Size.Z / 2 + folga
		and p.Y >= 0
		and p.Y <= 12
end

-- Coloca a pessoa no chão, atrás da caminhonete.
local function tirarDaCacamba(jogador: Player, equipe: Equipe)
	local personagem = jogador.Character
	if personagem then
		personagem:PivotTo(equipe.cacamba.CFrame * CFrame.new(math.random(-3, 3), 3, equipe.cacamba.Size.Z / 2 + 5))
	end
end

------------------------------------------------------------------ Equipes

local function avisarEquipe(equipe: Equipe, texto: string)
	for _, jogador in equipe.membros do
		Remotos.avisar(jogador, texto)
	end
end

local function publicar(equipe: Equipe)
	local lista = {}
	local nomes = {}
	for i, jogador in equipe.membros do
		lista[i] = { id = jogador.UserId, nome = jogador.DisplayName }
		table.insert(nomes, (if i == 1 then "👑 " else "") .. jogador.DisplayName)
	end
	local d = equipe.dados
	d:SetAttribute("Membros", HttpService:JSONEncode(lista))
	d:SetAttribute("SoAmigos", equipe.soAmigos)
	d:SetAttribute("Contagem", if equipe.contagem then math.ceil(equipe.contagem) else 0)
	local prazo = if equipe.prazo and not equipe.contagem and not equipe.enviando then math.ceil(equipe.prazo) else 0
	d:SetAttribute("Prazo", prazo)
	d:SetAttribute("Enviando", equipe.enviando ~= nil)

	local modo = if equipe.soAmigos then "só amigos" else "aberta"
	local situacao = `{#equipe.membros}/{Config.Lobby.vagas} • {modo}`
	if equipe.enviando then
		situacao = "partindo..."
	elseif equipe.contagem then
		situacao = `saindo em {math.ceil(equipe.contagem)}`
	elseif prazo > 0 then
		situacao ..= ` • {prazo}s`
	end
	local texto = `CAMINHONETE {equipe.indice} ({situacao})`
	if #nomes > 0 then
		texto ..= "\n" .. table.concat(nomes, "  ")
	end
	Rotulos.placa(equipe.cacamba, texto, { largura = 250, altura = 52, subir = 8, distancia = Config.Placas.caminhonete })
end

local function sair(jogador: Player)
	local equipe = equipeDe[jogador]
	if not equipe then
		return
	end
	equipeDe[jogador] = nil
	jogador:SetAttribute("Equipe", 0)
	local posicao = table.find(equipe.membros, jogador)
	if posicao then
		table.remove(equipe.membros, posicao)
	end
	if equipe.contagem then
		equipe.contagem = nil
		-- quem ficou ganha um tempo para apertar de novo
		equipe.prazo = math.max(equipe.prazo or 0, Config.Lobby.esperaComecar / 2)
		avisarEquipe(equipe, "Alguém saiu. Contagem cancelada.")
	end
	if #equipe.membros == 0 then
		equipe.soAmigos = false
		equipe.enviando = nil
		equipe.prazo = nil
	end
	publicar(equipe)
end

local function entrar(jogador: Player, equipe: Equipe)
	table.insert(equipe.membros, jogador)
	if #equipe.membros == 1 then
		equipe.prazo = Config.Lobby.esperaComecar
	end
	equipeDe[jogador] = equipe
	jogador:SetAttribute("Equipe", equipe.indice)
	publicar(equipe)
end

local function recusar(jogador: Player, equipe: Equipe, motivo: string)
	tirarDaCacamba(jogador, equipe)
	Remotos.avisar(jogador, motivo)
end

local function tentarEntrar(jogador: Player, equipe: Equipe)
	if equipe.enviando then
		recusar(jogador, equipe, "Essa equipe já está partindo.")
	elseif #equipe.membros >= Config.Lobby.vagas then
		recusar(jogador, equipe, "Caminhonete cheia!")
	elseif equipe.soAmigos and #equipe.membros > 0 then
		local lider = equipe.membros[1]
		conferindoAmizade[jogador] = true
		task.spawn(function()
			local ok, amigo = pcall(function()
				return jogador:IsFriendsWithAsync(lider.UserId)
			end)
			conferindoAmizade[jogador] = nil
			local raiz = raizDe(jogador)
			-- tudo pode ter mudado enquanto a resposta não vinha
			if not ativo or equipeDe[jogador] or not raiz or not estaNaCacamba(equipe.cacamba, raiz.Position, 0) then
				return
			end
			if equipe.enviando or #equipe.membros >= Config.Lobby.vagas then
				recusar(jogador, equipe, "Essa caminhonete não está disponível.")
			elseif equipe.soAmigos and not (ok and amigo) then
				recusar(jogador, equipe, "Essa equipe é só para amigos do líder.")
			else
				entrar(jogador, equipe)
			end
		end)
	else
		entrar(jogador, equipe)
	end
end

-- Ninguém apertou Começar a tempo: todos descem, para o caminhão não ficar travado.
local function esvaziar(equipe: Equipe)
	for _, jogador in table.clone(equipe.membros) do
		tirarDaCacamba(jogador, equipe)
		sair(jogador)
		Remotos.avisar(jogador, "O caminhão não saiu. Suba de novo quando quiser começar.")
	end
end

------------------------------------------------------------------ Envio

local function enviar(equipe: Equipe)
	equipe.contagem = nil
	equipe.enviando = 0
	publicar(equipe)

	-- no Studio não há outro servidor: este aqui troca o lobby pela partida
	if RunService:IsStudio() then
		aoComecarNoStudio()
		return
	end

	local jogadores = table.clone(equipe.membros)
	local ids = {}
	for i, jogador in jogadores do
		ids[i] = jogador.UserId
	end
	local id = HttpService:GenerateGUID(false)

	task.spawn(function()
		-- a partida lê estes dados do MemoryStore (o que vai no teleporte pode ser falsificado)
		Reservas.gravarPartida(id, { jogadores = ids, lider = ids[1], soAmigos = equipe.soAmigos })
		local opcoes = Instance.new("TeleportOptions")
		opcoes.ReservedServerId = id

		local foi = Envio.enviar(jogadores, opcoes, function(jogador)
			-- os outros já foram: oferece o caminho de volta para quem ficou
			oferecerVolta(jogador, id)
			Remotos.avisar(jogador, "Não consegui te levar. Use o botão para tentar de novo.")
		end)
		if not foi then
			equipe.enviando = nil
			avisarEquipe(equipe, "Não consegui levar a equipe. Tentem de novo.")
			publicar(equipe)
		end
	end)
end

------------------------------------------------------------------ Pedidos

local function pedidoDeEquipe(jogador: Player, pedido: any)
	local equipe = equipeDe[jogador]
	if not ativo or not equipe or equipe.enviando then
		return
	end
	if pedido == "sair" then
		tirarDaCacamba(jogador, equipe)
		sair(jogador)
		return
	end
	if equipe.membros[1] ~= jogador then
		Remotos.avisar(jogador, "Só o líder decide isso.")
		return
	end
	if pedido == "modo" then
		equipe.soAmigos = not equipe.soAmigos
		publicar(equipe)
	elseif pedido == "comecar" and not equipe.contagem then
		equipe.contagem = Config.Lobby.contagem
		publicar(equipe)
	end
end

-- Mostra o botão "Voltar para a partida"; sem id, esconde.
local function oferecerVolta(jogador: Player, id: string?)
	volta[jogador] = id
	jogador:SetAttribute("PodeVoltar", id ~= nil)
end

local function voltarParaPartida(jogador: Player)
	local id = volta[jogador]
	if not ativo or not id then
		return
	end
	-- a partida pode ter acabado depois de o botão aparecer
	local dados, falhou = Reservas.lerPartida(id)
	if not ativo or not jogador.Parent then
		return
	end
	if falhou then
		Remotos.avisar(jogador, "Não consegui voltar. Tente de novo.")
		return
	end
	if not dados then
		oferecerVolta(jogador, nil)
		Remotos.avisar(jogador, "Essa partida já acabou.")
		return
	end
	local opcoes = Instance.new("TeleportOptions")
	opcoes.ReservedServerId = id
	Remotos.avisar(jogador, "Voltando para a partida...")
	if not Envio.enviar({ jogador }, opcoes) then
		Remotos.avisar(jogador, "Não consegui voltar. Tente de novo.")
	end
end

-- Quem caiu de uma partida que ainda está no ar pode voltar.
local function conferirVolta(jogador: Player)
	local id = Reservas.lerVolta(jogador.UserId)
	if not id then
		return
	end
	local dados = Reservas.lerPartida(id)
	if dados and table.find(dados.jogadores, jogador.UserId) and jogador.Parent then
		oferecerVolta(jogador, id)
	end
end

-- Tira o botão de quem ficou no lobby depois de a partida acabar.
local function conferirBotoes()
	while ativo do
		task.wait(Config.Reconexao.batida)
		for jogador, id in table.clone(volta) do
			local dados, falhou = Reservas.lerPartida(id)
			if not dados and not falhou and volta[jogador] == id and jogador.Parent then
				oferecerVolta(jogador, nil)
			end
		end
	end
end

------------------------------------------------------------------ Ciclo

local function atualizar(dt: number)
	acumulado += dt
	if acumulado < 0.2 then
		return
	end
	local passo = acumulado
	acumulado = 0

	for _, jogador in Players:GetPlayers() do
		local raiz = raizDe(jogador)
		local humanoide = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
		local vivo = raiz ~= nil and humanoide ~= nil and humanoide.Health > 0
		local equipe = equipeDe[jogador]

		if equipe then
			if not equipe.enviando and (not vivo or not estaNaCacamba(equipe.cacamba, (raiz :: BasePart).Position, 2)) then
				sair(jogador)
			end
		elseif vivo and not conferindoAmizade[jogador] then
			for _, candidata in equipes do
				if estaNaCacamba(candidata.cacamba, (raiz :: BasePart).Position, 0) then
					tentarEntrar(jogador, candidata)
					break
				end
			end
		end
	end

	for _, equipe in equipes do
		if equipe.contagem then
			equipe.contagem -= passo
			if equipe.contagem <= 0 then
				enviar(equipe)
				if not ativo then
					return
				end
			else
				publicar(equipe)
			end
		elseif not equipe.enviando and equipe.prazo and #equipe.membros > 0 then
			local antes = math.ceil(equipe.prazo)
			equipe.prazo -= passo
			if equipe.prazo <= 0 then
				esvaziar(equipe)
			elseif math.ceil(equipe.prazo) ~= antes then
				publicar(equipe)
			end
		elseif equipe.enviando then
			equipe.enviando += passo
			if equipe.enviando >= Config.Lobby.esperaEnvio then
				equipe.enviando = nil
				equipe.prazo = Config.Lobby.esperaComecar
				publicar(equipe)
			end
		end
	end
end

function Lobby.iniciar(comecarNoStudio: () -> ())
	ativo = true
	aoComecarNoStudio = comecarNoStudio
	mapa = Mapas.carregar("MapaLobby")
	Cenario.iniciar(mapa)

	pasta = Instance.new("Folder")
	pasta.Name = "Lobby"

	local cacambas = CollectionService:GetTagged("Caminhonete")
	table.sort(cacambas, function(a, b)
		return a:GetAttribute("Indice") < b:GetAttribute("Indice")
	end)
	for _, cacamba in cacambas do
		if not cacamba:IsDescendantOf(mapa) then
			continue
		end
		local indice = cacamba:GetAttribute("Indice") :: number
		local dados = Instance.new("Configuration")
		dados.Name = "Equipe" .. indice
		dados.Parent = pasta
		local equipe: Equipe = {
			indice = indice,
			cacamba = cacamba :: BasePart,
			membros = {},
			soAmigos = false,
			contagem = nil,
			prazo = nil,
			enviando = nil,
			dados = dados,
		}
		table.insert(equipes, equipe)
		publicar(equipe)
	end
	pasta.Parent = ReplicatedStorage

	Seguranca.ouvir("Equipe", pedidoDeEquipe)
	Seguranca.ouvir("VoltarPartida", voltarParaPartida)

	local function entrou(jogador: Player)
		jogador:SetAttribute("Equipe", 0)
		if not RunService:IsStudio() then
			task.spawn(conferirVolta, jogador)
		end
	end
	table.insert(conexoes, Players.PlayerAdded:Connect(entrou))
	for _, jogador in Players:GetPlayers() do
		entrou(jogador)
	end
	table.insert(
		conexoes,
		Players.PlayerRemoving:Connect(function(jogador)
			sair(jogador)
			volta[jogador] = nil
		end)
	)
	table.insert(conexoes, RunService.Heartbeat:Connect(atualizar))
	task.spawn(conferirBotoes)
end

-- Desmonta o lobby (só usado quando o Studio troca para a partida).
function Lobby.parar()
	ativo = false
	for _, conexao in conexoes do
		conexao:Disconnect()
	end
	table.clear(conexoes)
	for jogador in equipeDe do
		jogador:SetAttribute("Equipe", 0)
	end
	table.clear(equipeDe)
	table.clear(equipes)
	pasta:Destroy()
	Cenario.parar()
	Mapas.guardar(mapa)
end

return Lobby
