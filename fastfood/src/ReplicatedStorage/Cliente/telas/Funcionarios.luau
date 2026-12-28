-- Botão "Equipe" e a tela de contratar funcionários.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Funcionarios = {}

local ICONES = {
	campo = "trigo",
	gado = "vaca",
	cozinha = "chefe",
	salao = "bandeja",
}

local CARTAO, VAO, COLUNAS = Vector2.new(132, 128), 8, 4
local BOTAO = 30 -- altura de cada botão de melhorar um funcionário, com o vão, embaixo do cartão
local LARGURA = 10 * 2 + COLUNAS * CARTAO.X + (COLUNAS - 1) * VAO

function Funcionarios.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer
	local regras = Config.Funcionarios

	-- no alto da direita, em cima do botão da loja
	local abrir = Ui.grupo(gui, UDim2.fromOffset(76, 76), UDim2.new(1, -10, 0, 8), Vector2.new(1, 0))
	local _, contagem = Ui.botaoDeVidro(abrir, "equipe", "Equipe", 76, UDim2.new(), function()
		Ui.janela = "equipe"
	end)
	local vendidos = {}
	for _, pacote in Config.Dinheiro.pacotes do
		if pacote.id ~= 0 then
			table.insert(vendidos, pacote)
		end
	end
	local maisGente = 0
	for _, dados in regras.areas do
		maisGente = math.max(maisGente, dados.max)
	end
	local fimDosCartoes = 76 + CARTAO.Y + 4 + maisGente * BOTAO + VAO
	local altura = fimDosCartoes + (if #vendidos > 0 then 56 else 4)

	local painel = Ui.painel(gui, UDim2.fromOffset(LARGURA, altura), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	painel.Visible = false
	painel.ZIndex = 9
	Ui.toldo(painel, LARGURA)
	Ui.titulo(painel, "FUNCIONÁRIOS", UDim2.fromOffset(LARGURA - 70, 30), UDim2.fromOffset(12, 20), 19)
	Ui.fechar(painel, UDim2.fromOffset(LARGURA - 42, 20), function()
		Ui.janela = nil
	end)
	local explica = Ui.texto(painel, "", UDim2.fromOffset(LARGURA - 24, 20), UDim2.fromOffset(12, 50), 13)
	explica.TextXAlignment = Enum.TextXAlignment.Left

	-- um cartão por área (contrata mais um) e, embaixo, um botão para cada funcionário dela
	local linhas = {}
	for i, area in regras.ordem do
		local posicao = Vector2.new(10 + (i - 1) * (CARTAO.X + VAO), 76)
		local dados = regras.areas[area]
		local linha = { quantos = 0, cartao = nil :: Ui.Cartao?, botoes = {} :: { TextButton } }
		linha.cartao = Ui.cartao(painel, ICONES[area], CARTAO, posicao, function()
			Remotos.pegar("Funcionario"):FireServer(area)
		end)
		for n = 1, dados.max do
			local botao = Ui.botao(painel, "", Ui.cores.destaque, UDim2.fromOffset(CARTAO.X, BOTAO - 4), UDim2.fromOffset(posicao.X, posicao.Y + CARTAO.Y + 4 + (n - 1) * BOTAO), function()
				Remotos.pegar("Promover"):FireServer(`{area}:{n}`)
			end)
			botao.TextSize = 13
			botao.Visible = false
			linha.botoes[n] = botao
		end
		linhas[area] = linha
	end

	for i, pacote in vendidos do
		local largura = math.floor((LARGURA - 20 - (#vendidos - 1) * VAO) / #vendidos)
		local x = 10 + (i - 1) * (largura + VAO)
		Ui.botao(painel, `+${pacote.valor} no caixa (Robux)`, Ui.cores.destaque, UDim2.fromOffset(largura, 44), UDim2.fromOffset(x, fimDosCartoes + 2), function()
			MarketplaceService:PromptProductPurchase(jogador, pacote.id)
		end)
	end

	return function(estado: Instance)
		local fase = estado:GetAttribute("fase")
		local pode = Formulas.podeTrabalhar(fase, estado:GetAttribute("fama"))
		if not pode and Ui.janela == "equipe" then
			Ui.janela = nil
		end
		abrir.Visible = pode and Ui.janela == nil
		painel.Visible = pode and Ui.janela == "equipe"
		local quantos, total = 0, 0
		for _, area in regras.ordem do
			quantos += estado:GetAttribute("fn_" .. area) or 0
			total += regras.areas[area].max
		end
		contagem(`{quantos}/{total}`)
		if not painel.Visible then
			return
		end
		local dia = estado:GetAttribute("dia") or 1
		local liberado = dia >= regras.liberaNoDia
		local dinheiro = estado:GetAttribute("dinheiro") or 0
		explica.Text = if liberado
			then `Contratou, fica até o fim! Diária toda manhã; cada um a mais encarece. Caixa: $ {dinheiro}`
			else `Os funcionários chegam a partir do dia {regras.liberaNoDia}.`
		for area, linha in linhas do
			local dados = regras.areas[area]
			local tem = estado:GetAttribute("fn_" .. area) or 0
			local cheia = tem >= dados.max
			-- preço do próximo contratado (antes de eles chegarem, o do primeiro dia possível)
			local diaria = Formulas.diaria(area, math.max(dia, regras.liberaNoDia), 1, tem + 1)
			local cartao = linha.cartao :: Ui.Cartao
			cartao.definir({
				nome = dados.nome,
				ganho = dados.faz,
				estado = if cheia then `✔ {tem}/{dados.max}` else `Contratar {tem}/{dados.max}`,
				preco = if cheia then "" else `${diaria}`,
				disponivel = not cheia and liberado and dinheiro >= diaria,
				escolhido = cheia,
			})
			for n, botao in linha.botoes do
				local nivel = estado:GetAttribute(`fnivel_{area}_{n}`) or 0
				botao.Visible = nivel > 0
				if nivel > 0 then
					local proximo = regras.niveis[nivel + 1]
					if proximo then
						botao.Text = `{n}º nível {nivel} → {nivel + 1}  ${proximo.custo}`
						botao.BackgroundColor3 = if dinheiro >= proximo.custo then Ui.cores.destaque else Ui.cores.apagado
					else
						botao.Text = `{n}º nível {nivel} (máximo)`
						botao.BackgroundColor3 = Ui.cores.apagado
					end
				end
			end
		end
	end
end

return Funcionarios
