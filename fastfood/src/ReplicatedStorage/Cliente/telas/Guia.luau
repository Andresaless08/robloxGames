-- Guia rápido do dia 1: uma frase no alto e a setinha até o lugar de cada passo. Os passos
-- (Config.Guia) passam sozinhos conforme o que a pessoa pega e larga. É só ajuda na tela:
-- não muda nada no jogo. Volta em toda partida; quem termina ou pula só o vê de novo na próxima.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Seta = require(script.Parent.Parent.Seta)
local Ui = require(script.Parent.Parent.Ui)

local Guia = {}

local TAGS = {
	milho = "LoteMilho",
	trigo = "LoteTrigo",
	cocho = "Cocho",
	moinho = "DepositoDeTrigo",
	forno = "Forno",
	massa = "MesaDeMassa",
	armario = "Armario",
}

-- a peça para onde apontar; a mais perto, quando há várias
local function procurar(alvo: string, perto: Vector3): BasePart?
	local candidatos = {}
	if alvo == "vaca" then
		for _, prompt in CollectionService:GetTagged("Botao") do
			local parte = prompt.Parent
			if prompt:GetAttribute("Acao") == "vaca" and parte and parte:GetAttribute("Pronta") == true then
				table.insert(candidatos, parte)
			end
		end
	else
		for _, parte in CollectionService:GetTagged(TAGS[alvo]) do
			local serve = parte:IsDescendantOf(workspace)
			if alvo == "milho" or alvo == "trigo" then
				serve = serve and (parte:GetAttribute("Disponivel") or 0) > 0
			elseif alvo == "cocho" then
				serve = serve and parte:GetAttribute("Comprado") == true
			end
			if serve then
				table.insert(candidatos, parte)
			end
		end
	end
	local melhor: BasePart? = nil
	for _, parte in candidatos do
		if not melhor or (parte.Position - perto).Magnitude < (melhor.Position - perto).Magnitude then
			melhor = parte
		end
	end
	return melhor
end

function Guia.criar(gui: ScreenGui): (estado: Instance) -> ()
	local jogador = Players.LocalPlayer
	local passos = Config.Guia.passos

	local faixa = Ui.vidro(gui, UDim2.fromOffset(470, 52), UDim2.new(0.5, 0, 0, 12), Vector2.new(0.5, 0), 16)
	faixa.Visible = false
	Ui.figura(faixa, "chefe", 30, UDim2.fromOffset(12, 9))
	local frase = Ui.texto(faixa, "", UDim2.fromOffset(312, 44), UDim2.fromOffset(52, 0), 16)
	frase.FontFace = Ui.fontes.forte
	frase.TextXAlignment = Enum.TextXAlignment.Left
	frase.TextColor3 = Ui.cores.branco
	-- quanto do guia já foi
	local trilho = Ui.forma(faixa, UDim2.fromOffset(312, 4), UDim2.fromOffset(52, 42), Ui.cores.branco, 2)
	trilho.BackgroundTransparency = 0.8
	local feito = Ui.forma(trilho, UDim2.fromScale(0, 1), UDim2.new(), Ui.cores.laranja, 2)

	local passo = 0 -- 0 = desligado; #passos + 1 = mensagem do fim
	local prontas = 0 -- vacas prontas quando o passo da vaca começou
	local paes = 0 -- pães no armário quando o passo começou
	local fimEm = 0
	local passoDesde = 0 -- quando o passo atual começou (o estado do servidor chega um instante depois)
	local seta: Seta.Seta? = nil
	local conexao: RBXScriptConnection? = nil
	local alvo: BasePart? = nil

	local function desligar()
		passo = 0
		faixa.Visible = false
		jogador:SetAttribute("GuiaAtivo", false)
		if conexao then
			conexao:Disconnect()
			conexao = nil
		end
		if seta then
			seta.destruir()
			seta = nil
		end
	end

	local function concluir()
		-- vale já neste aparelho; o servidor lembra até o fim da partida
		jogador:SetAttribute("FezGuia", true)
		Remotos.pegar("GuiaFeito"):FireServer()
	end

	Ui.botao(faixa, "PULAR", Ui.cores.apagado, UDim2.fromOffset(82, 34), UDim2.fromOffset(378, 9), function()
		concluir()
		desligar()
	end)

	local function ligar()
		passo = 1
		alvo = nil
		jogador:SetAttribute("GuiaAtivo", true)
		local nova = Seta.criar()
		seta = nova
		conexao = RunService.RenderStepped:Connect(function()
			nova.apontar(if faixa.Visible then alvo else nil)
		end)
	end

	local function avancar(estado: Instance, quantos: number?)
		passo += quantos or 1
		passoDesde = os.clock()
		prontas = estado:GetAttribute("vacasProntas") or 0
		paes = estado:GetAttribute("pao") or 0
		if passo > #passos then
			fimEm = os.clock() + Config.Guia.segundosDoFim
			concluir()
		end
	end

	return function(estado: Instance)
		local fase = estado:GetAttribute("fase")
		local naPartida = estado:GetAttribute("dia") == 1 and Formulas.podeTrabalhar(fase, estado:GetAttribute("fama"))
		if passo == 0 then
			-- FezGuia fica vazio até a pessoa entrar na partida
			if naPartida and jogador:GetAttribute("FezGuia") == false then
				ligar()
			else
				return
			end
		elseif not naPartida then
			desligar()
			return
		end

		faixa.Visible = Ui.janela == nil
		if passo > #passos then
			frase.Text = Config.Guia.fim
			alvo = nil
			if os.clock() >= fimEm then
				desligar()
			end
			return
		end

		local dados = passos[passo]
		local item = jogador:GetAttribute("Item") or ""
		local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		alvo = procurar(dados.alvo, if raiz then raiz.Position else Vector3.zero)
		frase.Text = dados.texto
		feito.Size = UDim2.fromScale(passo / #passos, 1)

		if dados.pega then
			if item == dados.pega then
				avancar(estado)
			elseif not alvo and dados.semColheita then
				avancar(estado, dados.semColheita)
			end
		elseif dados.larga then
			if item ~= dados.larga then
				avancar(estado)
			end
		elseif dados.vaca then
			if not alvo or (estado:GetAttribute("vacasProntas") or 0) < prontas then
				avancar(estado)
			end
		elseif dados.tira then
			if (estado:GetAttribute("pao") or 0) > paes then
				avancar(estado)
			end
		elseif dados.sova then
			if os.clock() - passoDesde > 1 and (estado:GetAttribute("farinhaNaMesa") or 0) <= 0 then
				avancar(estado)
			end
		end
	end
end

return Guia
