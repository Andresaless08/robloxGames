-- Botão e janela das classes, só no lobby. Também abre pelos bonecos da escola.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)
local Melhorias = require(script.Parent.Melhorias)

local Classes = {}

local ICONES = {
	trigo = "trigo",
	milho = "milho",
	vaqueiro = "vaca",
	chapeiro = "frigideira",
	padeiro = "rolo",
	montador = "hamburguer",
	atendente = "bandeja",
	limpeza = "vassoura",
}

local CARTAO, VAO, COLUNAS = Vector2.new(140, 150), 8, 4
local LARGURA = 10 * 2 + COLUNAS * CARTAO.X + (COLUNAS - 1) * VAO

function Classes.criar(gui: ScreenGui)
	local jogador = Players.LocalPlayer

	-- à direita, embaixo da pilha de botões (o ponto de exclamação lembra de escolher uma)
	local abrir = Ui.grupo(gui, UDim2.fromOffset(76, 76), Ui.colunaDaDireita(2), Vector2.new(1, 0))
	Ui.aoMudarTela(function()
		abrir.Position = Ui.colunaDaDireita(2)
	end)
	local _, selo = Ui.botaoDeVidro(abrir, "chapeu", "Classe", 76, UDim2.new(), function()
		Ui.janela = "classe"
	end)

	local filas = math.ceil(#Config.Classes.ordem / COLUNAS)
	local fimDosCartoes = 76 + filas * (CARTAO.Y + VAO)
	local altura = fimDosCartoes + (if #Melhorias.vendidos() > 0 then 56 else 4)
	local confirmando: string? = nil -- comprar pede um segundo toque
	local painel = Ui.painel(gui, UDim2.fromOffset(LARGURA, altura), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	painel.Visible = false
	painel.ZIndex = 9
	Ui.toldo(painel, LARGURA)
	local titulo = Ui.titulo(painel, "ESCOLHA SUA CLASSE", UDim2.fromOffset(LARGURA - 70, 30), UDim2.fromOffset(12, 20), 19)
	titulo.TextWrapped = false
	Ui.fechar(painel, UDim2.fromOffset(LARGURA - 42, 20), function()
		Ui.janela = nil
	end)
	local explica = Ui.texto(
		painel,
		"Compre uma vez e troque quando quiser. O bônus vale para o que você faz.",
		UDim2.fromOffset(LARGURA - 24, 20),
		UDim2.fromOffset(12, 50),
		13
	)
	explica.TextXAlignment = Enum.TextXAlignment.Left

	local cartoes = {}
	for i, papel in Config.Classes.ordem do
		local coluna, fila = (i - 1) % COLUNAS, (i - 1) // COLUNAS
		local posicao = Vector2.new(10 + coluna * (CARTAO.X + VAO), 76 + fila * (CARTAO.Y + VAO))
		cartoes[papel] = Ui.cartao(painel, ICONES[papel], CARTAO, posicao, function()
			local comprada = jogador:GetAttribute("C_" .. papel)
			local daParaPagar = (jogador:GetAttribute("Fichas") or 0) >= Config.Classes.custo
			if not comprada and daParaPagar and confirmando ~= papel then
				confirmando = papel
				return
			end
			confirmando = nil
			Remotos.pegar("Classe"):FireServer(papel) -- sem Fichas, o servidor diz quanto falta
		end)
	end
	Melhorias.botoesDeFichas(painel, LARGURA, fimDosCartoes + 2)

	return function()
		local escolhida = jogador:GetAttribute("Classe") or ""
		local classe = Config.Classes.papeis[escolhida]
		abrir.Visible = Ui.janela == nil and (jogador:GetAttribute("Equipe") or 0) == 0
		painel.Visible = Ui.janela == "classe"
		selo(if classe then "" else "!")
		if not painel.Visible then
			confirmando = nil
			return
		end
		local fichas = jogador:GetAttribute("Fichas") or 0
		titulo.Text = `SUAS CLASSES • {fichas} FICHAS`
		for papel, cartao in cartoes do
			local dados = Config.Classes.papeis[papel]
			local comprada = jogador:GetAttribute("C_" .. papel) == true
			cartao.definir({
				nome = dados.nome,
				ganho = if papel == escolhida
					then "SUA CLASSE ✔"
					elseif comprada then "toque para usar"
					elseif papel == confirmando then "TOQUE DE NOVO"
					else "",
				estado = dados.bonus,
				preco = if comprada then nil else `{Config.Classes.custo} F`,
				disponivel = fichas >= Config.Classes.custo,
				escolhido = papel == escolhida,
			})
		end
	end
end

return Classes
