-- Os botões do mapa: cada um só aparece quando dá para usar, com o texto certo.
-- É só o que o jogador vê; quem decide se a ação vale é o servidor.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)

local Interacao = {}

local iniciado = false

function Interacao.iniciar()
	if iniciado then
		return
	end
	iniciado = true

	local jogador = Players.LocalPlayer
	local estado = ReplicatedStorage:WaitForChild("Estado")

	-- o anel do botão do cocho dura o tempo de despejar tudo o que se leva
	local segurando: { [ProximityPrompt]: boolean } = {}
	local ProximityPromptService = game:GetService("ProximityPromptService")
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		segurando[prompt] = true
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		segurando[prompt] = nil
	end)

	local function atualizar()
		local fase = estado:GetAttribute("fase")
		local trabalhando = Formulas.podeTrabalhar(fase, estado:GetAttribute("fama"))
		local item = jogador:GetAttribute("Item") or ""
		local quantidade = jogador:GetAttribute("Quantidade") or 0
		-- colhendo ou limpando: nenhum botão até terminar
		local personagem = jogador.Character
		local ocupado = personagem ~= nil and personagem:GetAttribute("Ocupado") == true

		-- dá para pegar mais deste item?
		local function cabe(tipo: string): boolean
			return item == "" or (item == tipo and quantidade < Formulas.capacidade(jogador, tipo))
		end
		local function quanto(nome: string): number
			return estado:GetAttribute(nome) or 0
		end

		for _, prompt in CollectionService:GetTagged("Botao") do
			local parte = prompt.Parent
			if not prompt:IsA("ProximityPrompt") or not parte then
				continue
			end
			local acao = prompt:GetAttribute("Acao")
			local pode = true
			if acao == "colher" then
				pode = (parte:GetAttribute("Disponivel") or 0) > 0 and cabe(parte:GetAttribute("Tipo"))
			elseif acao == "vaca" then
				pode = parte:GetAttribute("Pronta") == true
			elseif acao == "cocho" then
				pode = item == "milho" and parte:GetAttribute("Comprado") == true
				if pode and not segurando[prompt] then
					prompt.HoldDuration = math.max(1, quantidade) * Config.Gado.segundosPorMilhoDespejado
				end
			elseif acao == "caminhao" then
				pode = quanto("carneNoCaminhao") > 0 and cabe("carne")
			elseif acao == "moinho" then
				if item == "trigo" then
					prompt.ActionText = "Guardar trigo"
				else
					prompt.ActionText = "Pegar farinha"
					pode = quanto("farinha") > 0 and cabe("farinha")
				end
			elseif acao == "comprarLote" then
				pode = parte:GetAttribute("Oferta") == true
			elseif acao == "forno" then
				-- o pão sai do forno direto para o armário
				prompt.ActionText = "Tirar pão"
				pode = quanto("paoNoForno") > 0
			elseif acao == "fritadeira" then
				pode = quanto("carneNaDoca") > 0 and (quanto("carne1") == 0 or quanto("carne2") == 0)
			elseif acao == "massa" then
				if item == "farinha" then
					prompt.ActionText = "Pôr farinha"
				else
					prompt.ActionText = "Sovar a massa"
					-- com pão no forno (assando ou pronto) não cabe massa nova
					pode = quanto("farinhaNaMesa") > 0 and quanto("paoNoForno") == 0 and quanto("farinhaNoForno") == 0
				end
			elseif acao == "moedor" then
				pode = item == "carne"
			elseif acao == "refri" then
				pode = quanto("copos") < Config.Aparelhos.refrigerante.maximo
			elseif acao == "montar" then
				pode = quanto("pao") > 0 and quanto("carneFrita") > 0
			elseif acao == "balcao" then
				pode = estado:GetAttribute("podeEntregar") == true
			elseif acao == "mesa" then
				pode = parte:GetAttribute("Suja") == true
			end
			-- `Cheia`: todos os lugares do aparelho estão ocupados
			prompt.Enabled = trabalhando and pode and not ocupado and parte:GetAttribute("Cheia") ~= true
		end
	end

	task.spawn(function()
		while true do
			atualizar()
			task.wait(0.1)
		end
	end)
end

return Interacao
