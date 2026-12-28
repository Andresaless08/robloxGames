-- Fim do dia: um resumo pequeno no canto, que não atrapalha quem trabalha (o tempo não para),
-- com um botão para as contas completas. E a tela de fim de partida.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Relatorio = {}

local MOTIVOS_DE_DERROTA = {
	fama = "A fama chegou a zero. Os clientes sumiram.",
}

function Relatorio.criar(gui: ScreenGui)
	local painel = Ui.painel(gui, UDim2.fromOffset(400, 430), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	painel.Visible = false
	painel.ZIndex = 8
	Ui.toldo(painel, 400)
	local titulo = Ui.titulo(painel, "", UDim2.fromOffset(336, 30), UDim2.fromOffset(12, 20), 21)
	-- enquanto está aberto, a loja e os botões da direita esperam (Ui.janela)
	local function esconder()
		painel.Visible = false
		if Ui.janela == "relatorio" then
			Ui.janela = nil
		end
	end
	Ui.fechar(painel, UDim2.fromOffset(358, 20), esconder)

	-- o resumo some sozinho quando a noite começa
	local resumo = Ui.vidro(gui, UDim2.fromOffset(212, 100), UDim2.new(1, -10, 0, 2), Vector2.new(1, 0), 14)
	resumo.Visible = false
	local diaDoResumo = Ui.texto(resumo, "", UDim2.fromOffset(120, 20), UDim2.fromOffset(14, 6), 15)
	diaDoResumo.FontFace = Ui.fontes.numero
	diaDoResumo.TextColor3 = Ui.cores.laranja
	diaDoResumo.TextXAlignment = Enum.TextXAlignment.Left
	local function linhaDoResumo(posicao: number, figura: string, nome: string): TextLabel
		local y = 28 + (posicao - 1) * 22
		Ui.figura(resumo, figura, 20, UDim2.fromOffset(12, y))
		local rotulo = Ui.texto(resumo, nome, UDim2.fromOffset(80, 22), UDim2.fromOffset(42, y), 14)
		rotulo.TextColor3 = Ui.cores.fraco
		rotulo.TextXAlignment = Enum.TextXAlignment.Left
		local valor = Ui.texto(resumo, "", UDim2.fromOffset(84, 22), UDim2.fromOffset(114, y), 17)
		valor.FontFace = Ui.fontes.numero
		valor.TextColor3 = Ui.cores.branco
		valor.TextXAlignment = Enum.TextXAlignment.Right
		return valor
	end
	local vendidosNoResumo = linhaDoResumo(1, "hamburguer", "Vendidos")
	local lucroNoResumo = linhaDoResumo(2, "moeda", "Lucro")
	local famaNoResumo = linhaDoResumo(3, "fama", "Fama")
	-- o cartão inteiro é o botão
	local verTudo = Instance.new("TextButton")
	verTudo.BackgroundTransparency = 1
	verTudo.Size = UDim2.fromScale(1, 1)
	verTudo.Text = ""
	verTudo.Parent = resumo
	local convite = Ui.texto(verTudo, "ver tudo ›", UDim2.fromOffset(80, 20), UDim2.fromOffset(118, 6), 13)
	convite.TextXAlignment = Enum.TextXAlignment.Right
	convite.TextColor3 = Ui.cores.branco
	verTudo.Activated:Connect(function()
		painel.Visible = true
		Ui.janela = "relatorio"
	end)

	-- se alguém foi embora, em destaque
	local selo = Ui.forma(painel, UDim2.fromOffset(376, 30), UDim2.fromOffset(12, 54), Ui.cores.bomEscuro, UDim.new(0.5, 0))
	local textoSelo = Ui.texto(selo, "", UDim2.fromScale(1, 1), UDim2.new(), 14)
	textoSelo.FontFace = Ui.fontes.forte
	textoSelo.TextColor3 = Ui.cores.creme

	-- contas do dia: nome à esquerda, valor à direita
	local contas = Ui.forma(painel, UDim2.fromOffset(376, 160), UDim2.fromOffset(12, 92), Ui.cores.painel)
	contas.BackgroundTransparency = 1
	local ordem = Instance.new("UIListLayout")
	ordem.SortOrder = Enum.SortOrder.LayoutOrder
	ordem.Parent = contas
	local function conta(posicao: number, nome: string)
		local fila = Ui.forma(contas, UDim2.fromOffset(376, 22), UDim2.new(), Ui.cores.painel)
		fila.BackgroundTransparency = 1
		fila.LayoutOrder = posicao
		local rotulo = Ui.texto(fila, nome, UDim2.fromScale(0.6, 1), UDim2.new(), 14)
		rotulo.TextXAlignment = Enum.TextXAlignment.Left
		local valor = Ui.texto(fila, "", UDim2.fromScale(0.4, 1), UDim2.fromScale(0.6, 0), 16)
		valor.FontFace = Ui.fontes.titulo
		valor.TextXAlignment = Enum.TextXAlignment.Right
		Ui.tracejado(fila, 0, 21, 376)
		return fila, valor
	end
	local _, vendas = conta(1, "Vendas")
	local _, despesas = conta(2, "Contas")
	local filaSalarios, salarios = conta(3, "Salários")
	local filaBanco, banco = conta(4, "Banco")
	local _, lucro = conta(5, "Lucro do dia")
	local _, caixa = conta(6, "Caixa")
	local _, fama = conta(7, "Fama")

	local corpo = Ui.texto(painel, "", UDim2.fromOffset(376, 70), UDim2.fromOffset(12, 256), 13)
	corpo.TextXAlignment = Enum.TextXAlignment.Left
	corpo.TextYAlignment = Enum.TextYAlignment.Top

	local quadroDaDica = Ui.forma(painel, UDim2.fromOffset(376, 88), UDim2.fromOffset(12, 330), Ui.cores.principal, 12)
	local dica = Ui.texto(quadroDaDica, "", UDim2.new(1, -20, 1, -10), UDim2.fromOffset(10, 5), 14)
	dica.TextColor3 = Ui.cores.creme

	local fim = Ui.painel(gui, UDim2.fromOffset(420, if Config.Reviver.id ~= 0 then 354 else 286), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	fim.Visible = false
	fim.ZIndex = 10
	Ui.toldo(fim, 420)
	local tituloFim = Ui.titulo(fim, "", UDim2.fromOffset(396, 50), UDim2.fromOffset(12, 24), 27)
	tituloFim.TextXAlignment = Enum.TextXAlignment.Center
	local textoFim = Ui.texto(fim, "", UDim2.fromOffset(390, 120), UDim2.fromOffset(15, 80), 17)
	local deNovo = Ui.botao(fim, "JOGAR DE NOVO", Ui.cores.destaque, UDim2.fromOffset(250, 56), UDim2.fromOffset(14, 216), function()
		Remotos.pegar("JogarDeNovo"):FireServer()
	end)
	Ui.botao(fim, "LOBBY", Ui.cores.principal, UDim2.fromOffset(130, 56), UDim2.fromOffset(276, 216), function()
		Remotos.pegar("IrLobby"):FireServer()
	end)

	-- continuar de onde parou: só com Robux
	local reviver = Config.Reviver
	if reviver.id ~= 0 then
		Ui.botao(fim, "CONTINUAR COM ROBUX", Ui.cores.bomEscuro, UDim2.fromOffset(392, 56), UDim2.fromOffset(14, 282), function()
			Remotos.pegar("Reviver"):FireServer("robux")
		end)
		MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, produto, comprou)
			if produto == reviver.id and not comprou then
				Remotos.pegar("Reviver"):FireServer("desisti")
			end
		end)
	end

	Remotos.pegar("Relatorio").OnClientEvent:Connect(function(r)
		titulo.Text = `FIM DO DIA {r.dia}`
		local p = r.perdidos
		local foram = p.pao + p.carne + p.demora
		selo.BackgroundColor3 = if foram == 0 then Ui.cores.bomEscuro else Ui.cores.destaque
		textoSelo.Text = if foram == 0
			then `Ninguém foi embora! {r.atendidos} vendidos`
			else `Vendidos {r.atendidos} • {foram} foram embora`

		vendas.Text = `+$ {r.vendas}`
		despesas.Text = `-$ {r.contas}`
		filaSalarios.Visible = (r.salarios or 0) > 0
		salarios.Text = `-$ {r.salarios or 0}`
		filaBanco.Visible = r.banco > 0
		banco.Text = `-$ {r.banco}`
		lucro.Text = `$ {r.lucro}`
		lucro.TextColor3 = if r.lucro < 0 then Ui.cores.perigo else Ui.cores.bom
		caixa.Text = `$ {r.dinheiro}`
		fama.Text = `{r.famaAntes} → {r.famaDepois}`

		local linhas = {}
		if foram > 0 then
			table.insert(linhas, `Foram embora: sem pão {p.pao} • sem carne {p.carne} • demora {p.demora}`)
		end
		local fames = `Fama: atendidos +{r.famaGanha} • foram embora -{r.famaPerdida}`
		if r.famaDivida > 0 then
			fames ..= ` • caixa negativo -{r.famaDivida}`
		end
		table.insert(linhas, fames)
		if r.dinheiro < 0 and r.famaDivida == 0 then
			table.insert(linhas, "Caixa negativo: se continuar, perde fama.")
		end
		if (r.fichas or 0) > 0 then
			table.insert(linhas, `Você ganhou {r.fichas} Fichas para as melhorias.`)
		end
		corpo.Text = table.concat(linhas, "\n")
		dica.Text = `Dica: {r.dica}`

		diaDoResumo.Text = `FIM DO DIA {r.dia}`
		vendidosNoResumo.Text = `{r.atendidos}/{r.atendidos + foram}`
		vendidosNoResumo.TextColor3 = if foram == 0 then Ui.cores.verde else Ui.cores.alerta
		lucroNoResumo.Text = if r.lucro < 0 then `-${-r.lucro}` else `${r.lucro}`
		lucroNoResumo.TextColor3 = if r.lucro < 0 then Ui.cores.alerta else Ui.cores.verde
		local mudou = r.famaDepois - r.famaAntes
		famaNoResumo.Text = if mudou >= 0 then `{r.famaDepois} (+{mudou})` else `{r.famaDepois} ({mudou})`
		famaNoResumo.TextColor3 = if mudou < 0 then Ui.cores.alerta else Ui.cores.verde
		resumo:SetAttribute("Ligado", true)
	end)

	Remotos.pegar("FimDeJogo").OnClientEvent:Connect(function(r)
		tituloFim.Text = `VOCÊ SOBREVIVEU {Formulas.emDias(r.dias)}`
		local recorde = Players.LocalPlayer:GetAttribute("Recorde") or 0
		textoFim.Text = `{MOTIVOS_DE_DERROTA[r.motivo] or ""}\nSeu recorde: {Formulas.emDias(recorde)}\n\n`
			.. `Continuar dá +{reviver.fama} de fama e ${reviver.dinheiro} para a equipe`
			.. (if reviver.contaNoRanking then "." else ", mas a partida sai do ranking.")
		fim.Visible = true
	end)

	return function(estado: Instance)
		local fase = estado:GetAttribute("fase")
		if fase ~= "Fechamento" then
			resumo:SetAttribute("Ligado", nil)
			if painel.Visible then
				esconder()
			end
		end
		resumo.Visible = resumo:GetAttribute("Ligado") == true and Ui.janela == nil
		if fase ~= "Fim" then
			fim.Visible = false
		end
		local presentes = estado:GetAttribute("presentes") or 1
		local votos = estado:GetAttribute("votos") or 0
		deNovo.Text = if presentes > 1 and votos > 0 then `JOGAR DE NOVO ({votos}/{presentes})` else "JOGAR DE NOVO"
	end
end

return Relatorio
