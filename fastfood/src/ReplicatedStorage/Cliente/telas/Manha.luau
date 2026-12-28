-- Loja (previsão e compras) e a oferta de empréstimo. No planejamento (noite) abre sozinha;
-- com o restaurante aberto, pelo botão "Loja": tudo na hora, menos o pasto, que chega amanhã.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Manha = {}

local LARGURA, ALTURA = 441, 432 -- três colunas e duas abas: cabe deitado no celular

function Manha.criar(gui: ScreenGui)
	local aberta = true

	local painel = Ui.painel(gui, UDim2.fromOffset(LARGURA, ALTURA), UDim2.new(1, -10, 0.5, 48), Vector2.new(1, 0.5)) -- abaixo do botão Equipe
	Ui.toldo(painel, LARGURA)

	-- no alto da direita, embaixo do botão Equipe
	local reabrir = Ui.grupo(gui, UDim2.fromOffset(76, 76), UDim2.new(1, -10, 0, 90), Vector2.new(1, 0))
	Ui.botaoDeVidro(reabrir, "loja", "Loja", 76, UDim2.new(), function()
		aberta = true
	end)

	local titulo = Ui.titulo(painel, "", UDim2.fromOffset(LARGURA - 60, 30), UDim2.fromOffset(12, 20), 19)
	Ui.fechar(painel, UDim2.fromOffset(LARGURA - 42, 20), function()
		aberta = false
	end)

	-- previsão: uma linha por dia
	Ui.tracejado(painel, 12, 54, LARGURA - 24)
	local dias = {}
	for i, nome in { "Hoje", "Amanhã", "Depois" } do
		local y = 60 + (i - 1) * 18
		local rotulo = Ui.texto(painel, nome, UDim2.fromOffset(66, 18), UDim2.fromOffset(12, y), 13)
		rotulo.TextXAlignment = Enum.TextXAlignment.Left
		local pedidos = Ui.texto(painel, "", UDim2.fromOffset(120, 18), UDim2.fromOffset(78, y), 13)
		pedidos.TextXAlignment = Enum.TextXAlignment.Left
		pedidos.FontFace = Ui.fontes.forte
		local contas = Ui.texto(painel, "", UDim2.fromOffset(88, 18), UDim2.fromOffset(LARGURA - 100, y), 12)
		contas.TextXAlignment = Enum.TextXAlignment.Right
		contas.TextTransparency = 0.3
		dias[i] = { pedidos = pedidos, contas = contas }
	end
	Ui.tracejado(painel, 12, 116, LARGURA - 24)

	local carne = Ui.texto(painel, "", UDim2.fromOffset(LARGURA - 24, 34), UDim2.fromOffset(12, 121), 12)
	carne.TextXAlignment = Enum.TextXAlignment.Left

	local function compra(item: string, icone: string, x: number, y: number): Ui.Cartao
		return Ui.cartao(painel, icone, Vector2.new(135, 108), Vector2.new(x, y), function()
			Remotos.pegar("Comprar"):FireServer(item)
		end)
	end
	-- duas abas: o que se compra na fazenda e o que se compra para o restaurante
	local aba = "fazenda"
	local abas: { [string]: TextButton } = {}
	local fazenda: { Ui.Cartao } = {}
	local restaurante: { Ui.Cartao } = {}
	local function pintarAbas()
		for nome, botao in abas do
			botao.BackgroundColor3 = if nome == aba then Ui.cores.principal else Ui.cores.chip
		end
		for _, cartao in fazenda do
			cartao.botao.Visible = aba == "fazenda"
		end
		for _, cartao in restaurante do
			cartao.botao.Visible = aba == "restaurante"
		end
	end
	for i, dados in { { "fazenda", "FAZENDA" }, { "restaurante", "RESTAURANTE" } } do
		abas[dados[1]] = Ui.botao(painel, dados[2], Ui.cores.chip, UDim2.fromOffset(130, 28), UDim2.fromOffset(12 + (i - 1) * 138, 160), function()
			aba = dados[1]
			pintarAbas()
		end)
		abas[dados[1]].TextSize = 15
	end

	local function compraEm(lista: { Ui.Cartao }, item: string, icone: string, x: number, y: number): Ui.Cartao
		local cartao = compra(item, icone, x, y)
		table.insert(lista, cartao)
		return cartao
	end
	local trigo = compraEm(fazenda, "trigo", "trigo", 12, 196)
	local milho = compraEm(fazenda, "milho", "milho", 153, 196)
	local pasto = compraEm(fazenda, "pasto", "pasto", 294, 196)
	local bezerro = compraEm(fazenda, "bezerro", "bezerro", 12, 310)

	local mesa = compraEm(restaurante, "mesa", "mesa", 12, 196)
	local forno = compraEm(restaurante, "forno", "forno", 153, 196)
	local moedor = compraEm(restaurante, "moedor", "moedor", 294, 196)
	local refri = compraEm(restaurante, "refrigerante", "copo", 12, 310)
	local autoatendimento = compraEm(restaurante, "autoatendimento", "maquina", 153, 310)
	pintarAbas()

	-- não há botão para abrir antes da hora: a noite é o tempo de preparo
	local aviso = Ui.texto(painel, "Abre quando o relógio zerar", UDim2.fromOffset(LARGURA - 230, 18), UDim2.fromOffset(176, 26), 12)
	aviso.TextXAlignment = Enum.TextXAlignment.Right
	aviso.TextColor3 = Ui.cores.fraco

	local banco = Ui.painel(gui, UDim2.fromOffset(360, 190), UDim2.fromScale(0.5, 0.55), Vector2.new(0.5, 0.5))
	banco.ZIndex = 5
	Ui.toldo(banco, 360)
	Ui.texto(
		banco,
		`Caixa negativo (tira fama).\nO banco oferece ${Config.Emprestimo.valor} agora e cobra ${Config.Emprestimo.devolve} em {Config.Emprestimo.prazo} dias. Só uma vez!`,
		UDim2.fromOffset(336, 96),
		UDim2.fromOffset(12, 24),
		16
	)
	Ui.botao(banco, "ACEITAR", Ui.cores.principal, UDim2.fromOffset(160, 50), UDim2.fromOffset(12, 126), function()
		Remotos.pegar("Emprestimo"):FireServer(true)
	end)
	Ui.botao(banco, "RECUSAR", Ui.cores.apagado, UDim2.fromOffset(160, 50), UDim2.fromOffset(188, 126), function()
		Remotos.pegar("Emprestimo"):FireServer(false)
	end)

	-- no toque, a loja fica à esquerda do botão de pular
	local camera = workspace.CurrentCamera
	local function posicionar()
		if UserInputService.TouchEnabled then
			local recuo = if camera.ViewportSize.Y <= 500 then 110 else 180
			painel.Position = UDim2.new(1, -recuo, 0.5, 8)
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(posicionar)
	posicionar()

	local momentoMostrado = ""
	local comGuia = false

	return function(estado: Instance)
		local function v(nome: string): any
			return estado:GetAttribute(nome)
		end
		local fase = v("fase")
		local manha = fase == "Manha"
		local loja = Formulas.podeTrabalhar(fase, v("fama"))
		local momento = `{fase} {v("dia")}`
		if momento ~= momentoMostrado then
			momentoMostrado = momento
			aberta = manha
		end
		-- o guia do dia 1 começa com a loja fechada, para se ver o caminho
		local guia = Players.LocalPlayer:GetAttribute("GuiaAtivo") == true
		if guia and not comGuia then
			aberta = false
		end
		comGuia = guia

		-- a oferta do banco aparece sozinha; a loja volta depois da resposta
		local oferta = v("emprestimoOferta") == true
		painel.Visible = loja and aberta and not oferta and Ui.janela == nil
		reabrir.Visible = loja and not aberta and not oferta and Ui.janela == nil
		banco.Visible = manha and oferta and Ui.janela == nil
		reabrir.Position = UDim2.new(1, -10, 0, 16 + math.floor(76 * Ui.escala()))
		Ui.bordaDaLoja = if painel.Visible then -painel.Position.X.Offset + LARGURA * Ui.escala() else 0
		if not loja then
			return
		end

		aviso.Visible = manha
		titulo.Text = if manha then `PLANEJE O DIA {v("dia")}` else "LOJA DO DIA"
		local dinheiro = v("dinheiro") or 0
		local json = v("previsao")
		if json then
			local p = HttpService:JSONDecode(json)
			for i, linha in dias do
				linha.pedidos.Text = `{p.dias[i].pedidos} pedidos`
				linha.contas.Text = `contas ${p.dias[i].contas}`
			end
			carne.Text = `Carne para os pedidos de hoje: {p.carneHoje} de {p.faltaHoje}\nCarne para depois de amanhã: {p.carneDepois} de {p.dias[3].pedidos}`
			carne.TextColor3 = if p.carneHoje < p.faltaHoje or p.carneDepois < p.dias[3].pedidos
				then Ui.cores.perigo
				else Ui.cores.bom
		end
		if manha and (v("divida") or 0) > 0 then
			carne.Text ..= `\nBanco: $ {v("divida")} no dia {v("dividaDia")}`
		end

		local terrenos = Config.Terrenos
		-- o pasto comprado de dia só chega amanhã: a linha do meio conta e avisa
		local function meio(chave: string, normal: string): string
			if chave ~= "pasto" then
				return normal
			end
			local n = v("encomendaPasto") or 0
			return if n > 0 then `+{n} amanhã ✔` elseif manha then normal else "chega amanhã"
		end
		local function tempo(segundos: number): string
			return `{math.round(segundos / 6) / 10} min`
		end
		local function terreno(cartao: Ui.Cartao, nome: string, chave: string, ganho: string)
			local custo = terrenos[chave].custo
			local sufixo = string.upper(string.sub(chave, 1, 1)) .. string.sub(chave, 2)
			cartao.definir({
				nome = nome,
				ganho = meio(chave, ganho),
				estado = `tem {v("nivel" .. sufixo)} de {v("maxNivel" .. sufixo)}`,
				preco = `${custo}`,
				disponivel = dinheiro >= custo,
			})
		end
		terreno(trigo, "Trigo", "trigo", `{terrenos.trigo.rendePorNivel} a cada {tempo(terrenos.trigo.segundosParaCrescer)}`)
		terreno(milho, "Milho", "milho", `{terrenos.milho.rendePorNivel} a cada {tempo(terrenos.milho.segundosParaCrescer)}`)
		terreno(pasto, "Pasto", "pasto", `cabem {terrenos.pasto.rendePorNivel} vacas`)
		bezerro.definir({
			nome = "Bezerro",
			ganho = `{Config.Gado.carnePorVaca} carnes em {tempo(Config.Gado.segundosParaCrescer)}`,
			estado = `{v("vacas")}/{v("vagas")} vagas`,
			preco = `${Config.Gado.custoBezerro}`,
			disponivel = dinheiro >= Config.Gado.custoBezerro,
		})

		mesa.definir({
			nome = "Mesa",
			ganho = "+4 lugares",
			estado = `{v("mesas")}/{v("maxMesas")} mesas`,
			preco = `${v("custoMesa") or Config.Salao.custoMesa}`,
			disponivel = dinheiro >= (v("custoMesa") or Config.Salao.custoMesa) and (v("mesas") or 0) < (v("maxMesas") or 0),
		})

		-- aparelhos: preço 0 = não há mais o que comprar
		local caben = Config.Producao.capacidadeForno
		local tempos = Config.Producao.segundosPorCarneMoida
		local nf, nm = v("nivelForno") or 1, v("nivelMoedor") or 1
		local cf, cm = v("custoForno") or 0, v("custoMoedor") or 0
		forno.definir({
			nome = "Forno",
			ganho = if cf > 0 then `{caben[nf]} → {caben[nf + 1]} pães por fornada` else `{caben[nf]} pães por fornada`,
			estado = if cf > 0 then `nível {nf} de {#caben}` else "✔ no máximo",
			preco = if cf > 0 then `${cf}` else nil,
			disponivel = cf > 0 and dinheiro >= cf,
			escolhido = cf == 0,
		})
		moedor.definir({
			nome = "Moedor",
			ganho = if cm > 0 then `{tempos[nm]}s → {tempos[nm + 1]}s por carne` else `{tempos[nm]}s por carne`,
			estado = if cm > 0 then `nível {nm} de {#tempos}` else "✔ no máximo",
			preco = if cm > 0 then `${cm}` else nil,
			disponivel = cm > 0 and dinheiro >= cm,
			escolhido = cm == 0,
		})
		local tem, custoRefri = (v("refri") or 0) > 0, v("custoRefri") or 0
		refri.definir({
			nome = "Refrigerante",
			ganho = `+${Config.Aparelhos.refrigerante.copo} por copo`,
			estado = if tem then "✔ comprado" else "máquina nova",
			preco = if tem then nil else `${custoRefri}`,
			disponivel = not tem and dinheiro >= custoRefri,
			escolhido = tem,
		})
		local auto, custoAuto = (v("autoatend") or 0) > 0, v("custoAuto") or 0
		autoatendimento.definir({
			nome = "Autoatendimento",
			ganho = "os clientes se servem",
			estado = if auto then "✔ comprado" elseif not tem then "compre antes o refri" else "todo pedido leva copo",
			preco = if auto or not tem then nil else `${custoAuto}`,
			disponivel = tem and not auto and dinheiro >= custoAuto,
			escolhido = auto,
		})
	end
end

return Manha
