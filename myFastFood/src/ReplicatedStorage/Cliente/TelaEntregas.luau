-- Delivery: a janela com os pedidos e um cartão por veículo, e o botão no menu. Só mostra e pede.
-- Quem desenha os veículos, o quadro e a prateleira é Frota.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Regras = require(Compartilhado:WaitForChild("RegrasEntregas"))
local Frota = require(script.Parent:WaitForChild("Frota"))

local TelaEntregas = {}

function TelaEntregas.iniciar(ctx: any)
	local t, Ui, Janela = ctx.t, ctx.Ui, ctx.Janela
	local COR = Ui.COR
	Frota.iniciar()

	local janela = Janela.criar("delivery", "delivery.title", { alturaCartao = 108 })
	local botao = ctx.hud.botao("delivery", "caixa", 1, function()
		Janela.abrir("delivery")
	end)
	botao.mostrar(false)

	local function meu(): any
		local e = ctx.cozinha()
		return e and e.entregas
	end
	local function minutos(s: number): string
		return Ui.tempo(math.max(0, math.ceil(s)))
	end

	local resumo = janela.cartao(1, "caixa")
	local cartoes = {}
	local desenhar
	for i, q in Regras.VEICULOS do
		local c = janela.cartao(i + 1, "caixa", function()
			local s = meu()
			if s then
				ctx.pedir(if s.v[q.chave] then "entregas_mandar" else "entregas_comprar", q.chave)
				desenhar()
			end
		end)
		c.figura.Image = ""
		c.titulo.Text = t("item." .. q.id)
		task.spawn(function()
			Ui.vitrine(ReplicatedStorage:WaitForChild("Moldes"):WaitForChild(q.molde), c.figura)
		end)
		cartoes[q.chave] = c
	end

	local function cartao(q: any, v: any, estado: any)
		local c = cartoes[q.chave]
		-- o segundo caminhão só aparece para quem já pode pensar nele
		c.quadro.Visible = v ~= nil or q.preco ~= nil or Progresso.liberou(estado.fama, Regras.porChave.truck.fama)
		c.botao.Visible = if v then v.s == nil and not v.vai and v.n > 0 else q.preco ~= nil
		if not v then
			c.linha1.Text = t("delivery.stats", { n = q.leva, m = q.viagem / 60 })
			c.linha2.Text = if q.preco then t("delivery.more", { n = q.porMinuto }) else t("delivery.factory")
			if q.preco then
				Janela.oferta(c.botao, q, t("delivery.buy"))
			end
		elseif v.s then
			c.linha1.Text = t("delivery.away", { n = v.n })
			c.linha2.Text = t("delivery.back_in", { t = minutos(v.f - workspace:GetServerTimeNow()) })
		else
			c.linha1.Text = t("delivery.parked", { n = v.n, m = q.leva })
			c.linha2.Text = if v.vai or v.n >= q.leva then t("delivery.leaving") else t("delivery.left", { n = q.leva - v.n })
			c.botao.Text, c.botao.BackgroundColor3 = t("delivery.send"), COR.verdeAgua
		end
	end

	local naRua: { [string]: boolean } = {}
	function desenhar()
		local estado, s = ctx.estado(), meu()
		botao.mostrar(s ~= nil)
		if not s or not estado or not estado.lote then
			table.clear(naRua)
			if Janela.aberta == "delivery" then
				Janela.fechar()
			end
			return
		end
		local compra = 0
		for _, q in Regras.VEICULOS :: { any } do
			local v = s.v[q.chave]
			if not v and q.preco and Progresso.liberou(estado.fama, q.fama) and estado.dinheiro >= q.preco then
				compra += 1
			end
			if v and naRua[q.chave] and not v.s then
				ctx.som("comprarVaca") -- o sino: voltou com o dinheiro
			end
			naRua[q.chave] = v ~= nil and v.s ~= nil
		end
		botao.selo(compra)
		if Janela.aberta ~= "delivery" then
			return
		end
		resumo.titulo.Text = t("delivery.orders", { n = s.ped })
		resumo.linha1.Text = t("delivery.shelf", { n = s.pac })
		resumo.linha2.Text = if next(s.v) then t("delivery.rate", { n = (Regras.ritmo(s.v, ctx.cozinha().robos)) }) else t("delivery.first")
		for _, q in Regras.VEICULOS do
			cartao(q, s.v[q.chave], estado)
		end
	end
	janela.aoAbrir = function()
		task.defer(desenhar) -- depois de Janela.aberta mudar e as medidas saírem
	end
	ctx.ouvir(desenhar)
	while true do
		task.wait(0.5)
		desenhar()
	end
end

return TelaEntregas
