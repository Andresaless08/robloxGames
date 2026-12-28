-- Servidor de uma partida: liga o mapa, recebe a equipe e ouve os pedidos.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Servidor = script.Parent.Parent
local Envio = require(Servidor.Envio)
local Mapas = require(Servidor.Mapas)
local Reservas = require(Servidor.Reservas)
local Seguranca = require(Servidor.Seguranca)
local Estado = require(script.Parent.Estado)
local Partida = require(script.Parent.Partida)
local Fazenda = require(script.Parent.Fazenda)
local Cozinha = require(script.Parent.Cozinha)
local Refri = require(script.Parent.Refri)
local Clientes = require(script.Parent.Clientes)
local Salao = require(script.Parent.Salao)
local Carregar = require(script.Parent.Carregar)
local Transporte = require(script.Parent.Transporte)
local Vigia = require(script.Parent.Vigia)
local Gestos = require(script.Parent.Gestos)
local Vagas = require(script.Parent.Vagas)
local Sons = require(script.Parent.Sons)
local Oficina = require(Servidor.Oficina)

local Servico = {}

local ACOES = {
	colher = Fazenda.colher,
	vaca = Fazenda.escolher,
	caminhao = Transporte.pegarCarne,
	cocho = Fazenda.despejar, -- um milho (segurando o botão, ver `despejando`)
	doca = Fazenda.pegarCarne,
	forno = Cozinha.usarForno,
	fritadeira = Cozinha.fritar,
	montar = Cozinha.montar,
	mesa = Salao.limpar,
	balcao = Clientes.atender,
	moinho = Cozinha.usarDeposito,
	massa = Cozinha.usarMesaDeMassa,
	moedor = Cozinha.usarMoedor,
	refri = Refri.encher,
	-- comprar no próprio lugar (botão de segurar)
	comprarLote = function(jogador: Player, parte: BasePart)
		Partida.comprar(jogador, parte:GetAttribute("Compra"), parte)
	end,
}

-- ações que usam o gesto de outra (o aparelho do jogador só conhece estes)
local GESTO = { massa = "moinho", moedor = "moinho", refri = "moinho" }

-- o que muda quando uma ação dá certo: o que se leva e o que há em cada aparelho
local function retrato(jogador: Player): string
	local v = Estado.v
	return `{jogador:GetAttribute("Item")}|{jogador:GetAttribute("Quantidade")}|{v.sanduiche}|{v.farinhaNaMesa}|{v.farinhaNoForno}|{v.paoNoForno}|{v.pao}|{v.carneNoMoedor}|{v.trigoNoMoinho}|{v.carne1}|{v.carne2}|{v.farinha}`
end

-- Faz a ação do botão com o gesto do boneco. Colher e limpar só valem no fim dele.
local function executar(nome: string, jogador: Player, parte: BasePart)
	local acao = ACOES[nome]
	local personagem = jogador.Character
	if not personagem or Gestos.ocupado(personagem) then
		return
	end
	-- um lugar no aparelho (ver Config.Vagas); é devolvido quando o gesto acaba
	local liberar = Vagas.pegar(parte, nome)
	if not liberar then
		Remotos.avisar(jogador, "Tem alguém usando. Espere um instante.")
		return
	end
	local function noFim()
		if Estado.podeTrabalhar() then
			acao(jogador, parte)
		end
	end
	if nome == "colher" then
		local tipo = parte:GetAttribute("Tipo")
		Sons.tocar(parte, tipo)
		local segundos = Config.Colheita.segundos * Formulas.tempoDaClasse(jogador, "colher_" .. tipo)
		Gestos.demorar(personagem, "colher_" .. tipo, parte, segundos, noFim, Config.Parado.colher, liberar)
	elseif nome == "mesa" then
		local segundos = Config.Salao.segundosParaLimpar * Formulas.tempoDaClasse(jogador, "mesa")
		Gestos.demorar(personagem, "mesa", parte, segundos, noFim, nil, liberar)
	elseif nome == "montar" and Estado.v.pao > 0 and Estado.v.carneFrita > 0 then
		-- sem pão ou carne cai no caso de baixo, que avisa o que falta
		Gestos.demorar(personagem, "montar", parte, Config.Gestos.montar, noFim, Config.Parado.montar, liberar)
	else
		local antes, levava = retrato(jogador), jogador:GetAttribute("Item")
		acao(jogador, parte)
		-- sem gesto se não aconteceu nada (mãos cheias, coisa errada)
		local tempo = Config.Gestos[nome]
		if tempo and (nome == "vaca" or retrato(jogador) ~= antes) then
			local item = if levava and levava ~= "" then levava else jogador:GetAttribute("Item")
			Gestos.mostrar(personagem, GESTO[nome] or nome, parte, tempo, item)
			if Config.Parado[nome] then
				Gestos.segurar(personagem, tempo, liberar)
			else
				task.delay(tempo, liberar)
			end
		else
			liberar()
		end
	end
end

-- reservado = servidor criado para uma equipe (só no jogo publicado)
-- O chão da fazenda é terreno (grama e terra pintada), guardado no mapa por
-- ferramentas/montar-fazenda. O piso liso desce um pouco para não brigar com ele.
local function relevo(mapa: Instance)
	local regiao = mapa:FindFirstChild("Relevo")
	if not regiao or not regiao:IsA("TerrainRegion") then
		return
	end
	local canto = regiao:GetAttribute("Canto") :: Vector3
	workspace.Terrain:PasteRegion(regiao, Vector3int16.new(canto.X, canto.Y, canto.Z), true)
	local liso = workspace:FindFirstChild("Baseplate")
	if liso and liso:IsA("BasePart") then
		liso.Position -= Vector3.new(0, 0.5, 0)
	end
end

function Servico.iniciar(reservado: boolean)
	local mapa = Mapas.carregar("MapaPartida")
	relevo(mapa)
	Estado.iniciar()
	Partida.preparar(mapa)

	local id = if reservado then game.PrivateServerId else nil
	local dados = if id then Reservas.lerPartida(id) else nil
	if dados then
		Partida.definirCriador(dados.lider)
		Partida.esperarEquipe(#dados.jogadores)
	end

	---------------------------------------------------------------- Jogadores

	local function personagemNovo(jogador: Player, _: Model)
		task.defer(Carregar.redesenhar, jogador)
	end

	local function entrou(jogador: Player)
		-- quem não é da equipe volta para o lobby
		if dados and not table.find(dados.jogadores, jogador.UserId) then
			Envio.enviar({ jogador })
			return
		end
		jogador.CharacterAdded:Connect(function(personagem)
			personagemNovo(jogador, personagem)
		end)
		if jogador.Character then
			task.spawn(personagemNovo, jogador, jogador.Character)
		end
		if id and dados then
			task.spawn(Reservas.marcarVolta, jogador.UserId, id)
		end
		Partida.chegou(jogador)
	end

	Players.PlayerAdded:Connect(entrou)
	for _, jogador in Players:GetPlayers() do
		task.spawn(entrou, jogador)
	end

	Players.PlayerRemoving:Connect(Partida.saiu)

	---------------------------------------------------------------- Pedidos

	-- No cocho não se espera o botão encher: enquanto segura, o milho vai saindo.
	local despejando: { [Player]: number } = {}

	local function podeDespejar(jogador: Player, prompt: ProximityPrompt, parte: BasePart): boolean
		return Estado.podeTrabalhar()
			and Seguranca.perto(jogador, parte, prompt.MaxActivationDistance)
			and Carregar.de(jogador) == "milho"
	end

	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, jogador)
		local parte = prompt.Parent
		if prompt:GetAttribute("Acao") ~= "cocho" or not parte or not parte:IsA("BasePart") then
			return
		end
		local personagem = jogador.Character
		if not personagem or Gestos.ocupado(personagem) or not Seguranca.noRitmo(jogador) then
			return
		end
		if not podeDespejar(jogador, prompt, parte) or not Vigia.conferir(jogador) then
			return
		end
		local vez = (despejando[jogador] or 0) + 1
		despejando[jogador] = vez
		Partida.trabalhou(jogador)
		local intervalo = Config.Gado.segundosPorMilhoDespejado
		local _, quantos = Carregar.de(jogador)
		Gestos.mostrar(personagem, "cocho", parte, quantos * intervalo, "milho")
		task.spawn(function()
			while despejando[jogador] == vez and podeDespejar(jogador, prompt, parte) do
				if not Fazenda.despejar(jogador, parte) then
					break
				end
				task.wait(intervalo)
			end
			if despejando[jogador] == vez and personagem.Parent then
				Gestos.parar(personagem)
			end
		end)
	end)

	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, jogador)
		if prompt:GetAttribute("Acao") == "cocho" and despejando[jogador] then
			despejando[jogador] += 1
			if jogador.Character then
				Gestos.parar(jogador.Character)
			end
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt, jogador)
		local nome = prompt:GetAttribute("Acao")
		local parte = prompt.Parent
		if nome == "cocho" or not ACOES[nome] or not parte or not parte:IsA("BasePart") then
			return
		end
		if not Seguranca.noRitmo(jogador) or not Estado.podeTrabalhar() then
			return
		end
		if not prompt.Enabled or not Seguranca.perto(jogador, parte, prompt.MaxActivationDistance) then
			return
		end
		if not Vigia.conferir(jogador) then
			return -- chegou ali de um jeito impossível
		end
		Partida.trabalhou(jogador)
		executar(nome, jogador, parte)
	end)

	Seguranca.ouvir("Comprar", function(jogador, item)
		if type(item) == "string" then
			Partida.comprar(jogador, item)
		end
	end)
	Seguranca.ouvir("Funcionario", function(jogador, papel)
		if type(papel) == "string" and Config.Funcionarios.areas[papel] then
			Partida.funcionario(jogador, papel)
		end
	end)
	Seguranca.ouvir("Promover", function(jogador, papel)
		if type(papel) == "string" and #papel < 20 and string.match(papel, "^%a+:%d+$") then
			Partida.melhorarFuncionario(jogador, papel)
		end
	end)
	Oficina.entregarDinheiro = function(jogador: Player, valor: number)
		Estado.v.dinheiro += valor
		Estado.publicar()
		Remotos.avisar(nil, `{jogador.DisplayName} trouxe ${valor} para o caixa.`)
	end
	Oficina.reviver = { pode = Partida.podeReceberReviver, entregar = Partida.reviver }
	Seguranca.ouvir("Reviver", function(jogador, pedido)
		if pedido == "robux" then
			Partida.comprarReviver(jogador)
		elseif pedido == "desisti" then
			Partida.desistiuDaCompra()
		end
	end)
	Seguranca.ouvir("GuiaFeito", function(jogador)
		Partida.fezGuia(jogador)
	end)
	Seguranca.ouvir("Pronto", function(jogador)
		Partida.pronto(jogador)
	end)
	Seguranca.ouvir("Emprestimo", function(_, aceitou)
		if type(aceitou) == "boolean" then
			Partida.responderEmprestimo(aceitou)
		end
	end)
	Seguranca.ouvir("JogarDeNovo", function(jogador)
		Partida.jogarDeNovo(jogador)
	end)
	Seguranca.ouvir("IrLobby", function(jogador)
		if Estado.v.fase ~= "Fim" then
			return
		end
		if RunService:IsStudio() then
			Remotos.avisar(jogador, "Voltar ao lobby só funciona no jogo publicado.")
			return
		end
		Remotos.avisar(jogador, "Voltando ao lobby...")
		if id then
			-- para o lobby não oferecer a volta a uma partida que já acabou
			Reservas.apagarPartida(id)
		end
		if not Envio.enviar({ jogador }) then
			Remotos.avisar(jogador, "Não consegui voltar. Tente de novo.")
		end
	end)

	---------------------------------------------------------------- Testes (só no Studio)

	if RunService:IsStudio() and Config.Teste.ComandosNoStudio then
		Seguranca.ouvir("Teste", function(_, comando)
			if type(comando) == "string" then
				Partida.teste(comando)
			end
		end)

		-- Para comandar a partida pela barra de comandos ou pelo conector.
		local comando = Instance.new("BindableFunction")
		comando.Name = "ComandoTeste"
		comando.OnInvoke = function(nome: string, argumento: any)
			if nome == "usar" then
				-- faz o que o botão do mapa faria, sem precisar andar até ele
				executar(argumento:GetAttribute("Acao"), Players:GetPlayers()[1], argumento.Parent)
			elseif nome == "comprar" then
				Partida.comprar(Players:GetPlayers()[1], argumento)
			elseif nome == "contratar" then
				Partida.funcionario(Players:GetPlayers()[1], argumento)
			elseif nome == "promover" then
				Partida.melhorarFuncionario(Players:GetPlayers()[1], argumento)
			else
				Partida.teste(nome)
			end
			Estado.publicar()
			return true
		end
		comando.Parent = ServerStorage
	end

	RunService.Heartbeat:Connect(Partida.atualizar)
	RunService.Heartbeat:Connect(Vigia.atualizar)

	---------------------------------------------------------------- Aviso de partida viva

	-- Enquanto a partida está no ar, quem é da equipe e caiu pode voltar.
	if id and dados then
		task.spawn(function()
			while true do
				if Estado.v.fase == "Fim" then
					Reservas.apagarPartida(id)
				else
					Reservas.gravarPartida(id, dados)
					for _, userId in dados.jogadores do
						Reservas.renovarVolta(userId, id)
					end
				end
				task.wait(Config.Reconexao.batida)
			end
		end)
		game:BindToClose(function()
			Reservas.apagarPartida(id)
		end)
	end
end

return Servico
