-- Melhorias permanentes e classes, pagas com Fichas, e tudo o que se vende por Robux.
-- O servidor decide tudo.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Perfil = require(script.Parent.Perfil)
local Seguranca = require(script.Parent.Seguranca)

local Oficina = {}

local NOMES = {
	carne = "Força para carne",
	pao = "Força para pão",
	trigo = "Força para trigo",
	milho = "Força para milho",
	velocidade = "Velocidade",
	marketing = "Marketing",
	preco = "Preço do sanduíche",
}

-- A partida preenche para entregar o dinheiro comprado com Robux (no lobby fica nil).
Oficina.entregarDinheiro = nil :: ((jogador: Player, valor: number) -> ())?
-- O mesmo para continuar depois da derrota; `pode` diz se há partida para receber.
Oficina.reviver = nil :: { pode: () -> boolean, entregar: (jogador: Player) -> () }?

local ocupado: { [Player]: boolean } = {}
-- engrenagem: o que ainda não foi gravado (grava depois de uns segundos sem mexer)
local ajustesPendentes: { [Player]: { [string]: any } } = {}

local function ajustarVelocidade(jogador: Player)
	local personagem = jogador.Character
	local humanoide = personagem and personagem:FindFirstChildOfClass("Humanoid")
	if humanoide then
		humanoide.WalkSpeed = Formulas.velocidade(jogador)
	end
end

local function comprar(jogador: Player, nome: any)
	if type(nome) ~= "string" or not NOMES[nome] or ocupado[jogador] then
		return
	end
	if ReplicatedStorage:GetAttribute("Papel") == "partida" then
		return
	end
	ocupado[jogador] = true
	local recusa = "Você já tem o nível máximo."
	local resultado = Perfil.mudar(jogador.UserId, function(dados)
		local nivel = dados.niveis[nome] or 0
		local custo = Formulas.custoDaMelhoria(nome, nivel + 1)
		if not custo then
			return false
		end
		if dados.fichas < custo then
			recusa = "Fichas insuficientes."
			return false
		end
		dados.fichas -= custo
		dados.niveis[nome] = nivel + 1
		return true
	end)
	ocupado[jogador] = nil

	if resultado == "mudou" then
		ajustarVelocidade(jogador)
		Remotos.avisar(jogador, `{NOMES[nome]} melhorada!`)
	elseif resultado == "igual" then
		Remotos.avisar(jogador, recusa)
	else
		Remotos.avisar(jogador, "Não consegui salvar. Tente de novo.")
	end
end

-- A classe só se escolhe no lobby. A primeira vez custa Fichas; depois é só trocar.
-- `semComprar` é o botão no boneco da escola, que não pode gastar nada sem a pessoa ver o preço.
function Oficina.escolherClasse(jogador: Player, papel: any, semComprar: boolean?)
	if type(papel) ~= "string" or not Config.Classes.papeis[papel] or ocupado[jogador] then
		return
	end
	if ReplicatedStorage:GetAttribute("Papel") == "partida" then
		return
	end
	if semComprar and not jogador:GetAttribute("C_" .. papel) then
		return -- a janela das classes abre no aparelho, com o preço
	end
	ocupado[jogador] = true
	local custo = Config.Classes.custo
	local faltam, comprou = 0, false
	local resultado = Perfil.mudar(jogador.UserId, function(dados)
		faltam, comprou = 0, false
		if dados.classe == papel then
			return false
		end
		if not dados.classes[papel] then
			if dados.fichas < custo then
				faltam = custo - dados.fichas
				return false
			end
			dados.fichas -= custo
			dados.classes[papel] = true
			comprou = true
		end
		dados.classe = papel
		return true
	end)
	ocupado[jogador] = nil

	local classe = Config.Classes.papeis[papel]
	if resultado == "erro" then
		Remotos.avisar(jogador, "Não consegui salvar. Tente de novo.")
	elseif faltam > 0 then
		Remotos.avisar(jogador, `Faltam {faltam} Fichas para {classe.nome}.`)
	else
		ajustarVelocidade(jogador)
		local inicio = if comprou then "Classe comprada" else "Sua classe"
		Remotos.avisar(jogador, `{inicio}: {classe.nome}. {classe.bonus}.`)
	end
end

-- O presente da Mimosa se pega uma vez, no lobby.
function Oficina.pegarPresente(jogador: Player)
	if ocupado[jogador] or ReplicatedStorage:GetAttribute("Papel") == "partida" then
		return
	end
	ocupado[jogador] = true
	local resultado = Perfil.mudar(jogador.UserId, function(dados)
		if dados.presente then
			return false
		end
		dados.presente = true
		return true
	end)
	ocupado[jogador] = nil

	if resultado == "mudou" then
		Remotos.avisar(jogador, `Presente pego! Crie uma equipe e comece com +${Config.Presente.dinheiro}.`)
	elseif resultado == "erro" then
		Remotos.avisar(jogador, "Não consegui salvar. Tente de novo.")
	end
end

-- Fichas ganhas jogando e, ao fim de um dia, o recorde. (Espera a nuvem: chame com task.spawn.)
-- `semRanking`: a partida teve movimento impossível; as Fichas valem, o ranking não muda.
function Oficina.premiar(jogador: Player, fichas: number, dia: number?, semRanking: boolean?)
	Perfil.mudar(jogador.UserId, function(dados)
		dados.fichas += fichas
		if not semRanking then
			dados.ganhas += fichas
			dados.recorde = math.max(dados.recorde, dia or 0)
		end
		return true
	end)
end

-- Compra usada na partida em andamento: anota o número dela antes, para entregar uma vez só.
local function entregarNaPartida(recibo, entregar: () -> ()): Enum.ProductPurchaseDecision
	local resultado = Perfil.mudar(recibo.PlayerId, function(dados)
		if table.find(dados.compras, recibo.PurchaseId) then
			return false
		end
		Perfil.anotarCompra(dados, recibo.PurchaseId)
		return true
	end)
	if resultado == "erro" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if resultado == "mudou" then
		entregar()
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- O Roblox chama de novo até a resposta ser "entregue"; o número da compra evita entregar duas vezes.
local function receberCompra(recibo): Enum.ProductPurchaseDecision
	for _, pacote in Config.Melhorias.pacotes do
		if pacote.id ~= 0 and pacote.id == recibo.ProductId then
			local resultado = Perfil.mudar(recibo.PlayerId, function(dados)
				if table.find(dados.compras, recibo.PurchaseId) then
					return false
				end
				dados.fichas += pacote.fichas
				Perfil.anotarCompra(dados, recibo.PurchaseId)
				return true
			end)
			if resultado ~= "erro" then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
	end
	local jogador = Players:GetPlayerByUserId(recibo.PlayerId)
	if not jogador then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, pacote in Config.Dinheiro.pacotes do
		local entregar = Oficina.entregarDinheiro
		if pacote.id ~= 0 and pacote.id == recibo.ProductId and entregar then
			return entregarNaPartida(recibo, function()
				entregar(jogador, pacote.valor)
			end)
		end
	end
	local reviver = Oficina.reviver
	if Config.Reviver.id ~= 0 and recibo.ProductId == Config.Reviver.id and reviver and reviver.pode() then
		return entregarNaPartida(recibo, function()
			reviver.entregar(jogador)
		end)
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Som, qualidade e idioma escolhidos na engrenagem. Valem já; a gravação espera a pessoa parar de mexer.
local function gravarAjustes(jogador: Player)
	local ajustes = ajustesPendentes[jogador]
	ajustesPendentes[jogador] = nil
	if ajustes then
		Perfil.mudar(jogador.UserId, function(dados)
			dados.ajustes = ajustes
			return true
		end)
	end
end

function Oficina.salvarAjustes(jogador: Player, pedido: any)
	if type(pedido) ~= "table" then
		return
	end
	local ajustes: { [string]: any } = {}
	if type(pedido.som) == "number" and pedido.som == pedido.som then
		ajustes.som = math.clamp(math.floor(pedido.som + 0.5), 0, Config.Ajustes.niveisDeSom)
	end
	if table.find(Config.Ajustes.qualidades, pedido.qualidade) then
		ajustes.qualidade = pedido.qualidade
	end
	if pedido.idioma == "pt" or pedido.idioma == "en" then
		ajustes.idioma = pedido.idioma
	end
	jogador:SetAttribute("AjusteSom", ajustes.som)
	jogador:SetAttribute("AjusteQualidade", ajustes.qualidade)
	if ajustes.idioma then
		jogador:SetAttribute("Idioma", ajustes.idioma)
	end
	ajustesPendentes[jogador] = ajustes
	task.delay(Config.Ajustes.esperaParaSalvar, function()
		if ajustesPendentes[jogador] == ajustes then
			gravarAjustes(jogador)
		end
	end)
end

function Oficina.iniciar()
	local function entrou(jogador: Player)
		jogador.CharacterAdded:Connect(function(personagem)
			personagem:WaitForChild("Humanoid")
			ajustarVelocidade(jogador)
		end)
		Perfil.carregar(jogador.UserId)
		ajustarVelocidade(jogador)
	end
	Players.PlayerAdded:Connect(entrou)
	for _, jogador in Players:GetPlayers() do
		task.spawn(entrou, jogador)
	end
	Players.PlayerRemoving:Connect(function(jogador)
		ocupado[jogador] = nil
		gravarAjustes(jogador) -- saiu antes de gravar
	end)

	Seguranca.ouvir("Melhorar", comprar)
	Seguranca.ouvir("Classe", Oficina.escolherClasse)
	Seguranca.ouvir("Presente", Oficina.pegarPresente)
	Seguranca.ouvir("Ajustes", Oficina.salvarAjustes)
	MarketplaceService.ProcessReceipt = receberCompra
end

return Oficina
