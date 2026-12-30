-- Trabalhar no próprio restaurante, ou no do amigo que se visita: um botão só, que vai para o lugar mais perto onde há algo a fazer,
-- etiquetas com o estoque em cima das máquinas e uma seta no próximo passo. Quem decide é o servidor.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))
local Textos = require(Compartilhado:WaitForChild("Textos"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local jogador = Players.LocalPlayer

local Trabalho = {}

Trabalho.pausado = false -- construindo: nada de botão, etiqueta nem seta
Trabalho.dica = nil :: string? -- código do texto do próximo passo
Trabalho.alvo = nil :: Vector3? -- onde está a seta
Trabalho.aoMudar = function() end
Trabalho.aoMirar = function(_icone: string?, _texto: string?) end -- o que o botão da tela faz agora; nil = nada
Trabalho.aoErrar = function(_codigo: string, _valores: any) end

local estado: any = nil
local onde: any = nil -- { lote, planta } de onde se trabalha agora: estado.visita, enquanto se está no lote de um amigo; ou o próprio estado
local pedir: RemoteFunction
local traduzir: (string, any?) -> string
local cozinhas = Canal.cozinhas()
local fazendo = false

-- peça invisível que leva o botão, as etiquetas e a seta de um lugar para outro
local function ponto(nome: string): Attachment
	local p = Instance.new("Attachment")
	p.Name = nome
	p.Parent = workspace.Terrain
	return p
end

local function mao(): Tarefas.Mao
	local item = jogador:GetAttribute("Item")
	return { item = if item and item ~= "" then item else nil, n = jogador:GetAttribute("Quantidade") or 0 }
end

------------------------------------------------------------------ o botão

local ondeBotao = ponto("WorkSpot")
local botao = Instance.new("ProximityPrompt") -- só a tecla E e o controle: quem desenha é a tela (Hud)
botao.Style = Enum.ProximityPromptStyle.Custom
botao.HoldDuration = 0
botao.RequiresLineOfSight = false
botao.MaxActivationDistance = 60 -- a distância certa é conferida aqui, até a borda do lugar
botao.Enabled = false
botao.Parent = ondeBotao
-- No celular não há tecla E: cada lugar ao alcance onde há algo a fazer mostra o seu próprio botão, para tocar nele.
local baloes: { [string]: { onde: Attachment, gui: BillboardGui, texto: TextLabel } } = {}
local alvo: string? = nil
local daSeta: string? = nil -- o lugar do próximo passo

local function area(uid: string): (string, number, number, number, number)
	local o = onde.planta.objetos[uid]
	if o then
		return o.id, Planta.areaObjeto(o)
	end
	local x, z = Tarefas.fixo(cozinhas[onde.lote], uid)
	return uid, x or 0, x or 0, z or 0, z or 0
end

-- altura do botão e da etiqueta em cima de cada coisa
local ALTO = { oven = 6.6, rack = 6.8, fridge = 7.9, mill = 8, pen = 5, checkout = 6 }
local function altura(id: string): number
	local _, _, alto = Tarefas.fixo(cozinhas[onde.lote], id)
	return ALTO[id] or alto or 5.4
end

local FIGURA = {
	colher_trigo = "trigo", colher_milho = "milho", guardar_trigo = "moinho", pegar_farinha = "farinha", por_farinha = "farinha", sovar = "rolo", tirar_pao = "forno",
	por_milho = "cocho", comprar_bezerro = "bezerro", pegar_carne = "caixa_carne", moer = "moedor", fritar = "frigideira", montar = "hamburguer",
	servir = "bandeja",
}
local mostrado = ""
local function mostrarAcao(tarefa: string?, texto: string)
	local chave = if tarefa then tarefa .. texto else ""
	if chave ~= mostrado then
		mostrado = chave
		Trabalho.aoMirar(if tarefa then FIGURA[tarefa] or Tarefas.LISTA[tarefa].figura or "seta" else nil, texto)
	end
end

-- onde fica o botão de um lugar: no meio; em campo e curral, na beirada mais perto
local function lugarDoBotao(uid: string, aqui: Vector3): (string, Vector3)
	local id, x1, x2, z1, z2 = area(uid)
	local x, z = (x1 + x2) / 2, (z1 + z2) / 2
	if x2 - x1 > 8 and id ~= "table" then
		x, z = math.clamp(aqui.X, x1 + 1.5, x2 - 1.5), math.clamp(aqui.Z, z1 + 1.5, z2 - 1.5)
	end
	return id, Mapa.lote(onde.lote) * Vector3.new(x, 3.6, z)
end
local function nomeDaAcao(e: any, tarefa: string): string
	local gratis = tarefa == "comprar_bezerro" and e.k.gratis
	return traduzir(if gratis then "job.bezerro_gratis" else "job." .. tarefa, { n = Numeros.precoBezerro })
end

-- `perto` = { [uid] = { tarefa, onde } }
local function mostrarBaloes(e: any, perto: { [string]: { any } })
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		perto = {}
	end
	for uid, q in perto do
		local b = baloes[uid]
		if not b then
			local lugar = ponto("TouchSpot")
			local gui = Ui.criar("BillboardGui", { Name = "TouchAction", Size = UDim2.fromOffset(150, 46), Adornee = lugar, AlwaysOnTop = true, LightInfluence = 0, Active = true, ResetOnSpawn = false })
			local toque = Ui.criar("TextButton", { Name = "Tap", Text = "", AutoButtonColor = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.COR.verdeAgua, BorderSizePixel = 0 }, gui)
			Ui.canto(toque, 23)
			b = { onde = lugar, gui = gui, texto = Ui.texto({ Position = UDim2.fromScale(0.08, 0.2), Size = UDim2.fromScale(0.84, 0.6) }, toque) }
			toque.Activated:Connect(function()
				Trabalho.agir(uid)
			end)
			gui.Parent = jogador.PlayerGui
			baloes[uid] = b
		end
		b.onde.WorldPosition = q[2]
		b.texto.Text = nomeDaAcao(e, q[1])
	end
	for uid, b in baloes do
		if not perto[uid] then
			b.gui:Destroy()
			b.onde:Destroy()
			baloes[uid] = nil
		end
	end
end

local function mirar(e: any, m: Tarefas.Mao)
	local perto: { [string]: { any } } = {}
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart")
	local melhor, menor, tarefa = nil, Tarefas.ALCANCE, nil
	local cabe = Progresso.carrega(estado.forca)
	if raiz and not fazendo then
		local aqui = Mapa.noLote(onde.lote, (raiz :: BasePart).Position)
		local olha = Mapa.lote(onde.lote):VectorToObjectSpace((raiz :: BasePart).CFrame.LookVector)
		local function tentar(uid: string)
			local o = onde.planta.objetos[uid]
			local id = uid
			local px, pz = Tarefas.fixo(e, uid)
			if o then
				id = o.id
				px, pz = Planta.maisPerto(o, aqui.X, aqui.Z)
			end
			if not px or not pz then
				return
			end
			local dx, dz = px - aqui.X, pz - aqui.Z
			local longe = math.sqrt(dx * dx + dz * dz)
			local alcanca = longe < Tarefas.ALCANCE
			-- a máquina para onde a pessoa está virada vem antes da que está ao lado
			longe -= if alcanca and longe > 0.1 and (dx * olha.X + dz * olha.Z) / longe > 0.7 then 2.5 else 0
			-- quem já está escolhido leva vantagem, para o botão não ficar pulando
			longe -= if uid == alvo then 0.6 else 0
			-- e o lugar da seta, mais ainda
			longe -= if uid == daSeta and longe < Tarefas.ALCANCE then 4 else 0
			if alcanca then
				local t = Tarefas.qual(e, id, uid, m, cabe)
				if t and not (estado.visita and t == "comprar_bezerro") then -- só o dono compra
					perto[uid] = { t }
					if longe < menor then
						melhor, menor, tarefa = uid, longe, t
					end
				end
			end
		end
		for uid in onde.planta.objetos do
			tentar(uid)
		end
		for _, uid in Tarefas.FIXOS do
			tentar(uid)
		end
		for uid, q in perto do
			local _, lugar = lugarDoBotao(uid, aqui)
			q[2] = lugar
		end
		if melhor then
			local id = area(melhor)
			ondeBotao.WorldPosition = perto[melhor][2]
			botao.ActionText = nomeDaAcao(e, tarefa :: string)
			local nome, chave = if Textos.tem("item." .. id) then traduzir("item." .. id) else "", Progresso.doItem[id]
			botao.ObjectText = if chave then traduzir("job.level", { item = nome, n = Progresso.nivel(e.k.niv, chave) }) else nome
		end
	end
	alvo = melhor
	botao.Enabled = melhor ~= nil
	mostrarBaloes(e, perto)
	mostrarAcao(if melhor then tarefa else nil, botao.ActionText)
end

function Trabalho.agir(este: string?)
	local uid = este or alvo
	if fazendo or not uid then
		return
	end
	fazendo = true
	botao.Enabled = false
	mostrarBaloes(nil, {})
	local ok, foi, codigo, valores = pcall(pedir.InvokeServer, pedir, "usar", uid)
	fazendo = false
	if ok and not foi and codigo then
		Trabalho.aoErrar(codigo, valores)
	end
end
botao.Triggered:Connect(function()
	Trabalho.agir()
end)

function Trabalho.largar()
	pedir:InvokeServer("largar")
end

------------------------------------------------------------------ etiquetas de estoque

-- ícone e quantidade de cada lugar; `sempre` mostra também o zero
local function numeros(e: any, id: string, uid: string): ({ { any } }, boolean)
	local k = e.k
	if id == "mill" then
		return { { "trigo", k.trigo + k.moe }, { "farinha", k.farinha } }, false
	elseif id == "dough" then
		return { { "farinha", k.massa + k.sova + k.pronta } }, false
	elseif id == "oven" then
		return { { "pao", k.assado } }, false
	elseif id == "rack" then
		return { { "pao", k.pao } }, true
	elseif id == "pen" then
		local curral = e["p" .. uid]
		return if curral then { { "milho", curral.milho } } else {}, true
	elseif id == "grinder" then
		return { { "carne", k.cru + k.moi } }, false
	elseif id == "fridge" then
		return { { "carne", k.moida } }, true
	elseif id == "fryer" then
		return { { "carne", Tarefas.dentro(k, if k.tem.fryer2 == uid then "fryer2" else "fryer") } }, false
	elseif id == "assembly" and #k.balcoes == 0 then
		return { { "pao", k.pao }, { "carne", k.fritas }, { "hamburguer", k.lanches } }, true
	elseif id == "assembly" then
		return { { "pao", k.pao }, { "carne", k.fritas } }, true
	elseif k.balcoes[1] == uid then
		return { { "hamburguer", k.lanches } }, true
	elseif id == "dock" then
		return { { "carne", k.doca } }, false
	end
	return {}, false
end

local etiquetas: { [string]: any } = {}
local function etiquetar(e: any?)
	local vivas = {}
	local function por(uid: string)
		local id, x1, x2, z1, z2 = area(uid)
		local lista, sempre = numeros(e, id, uid)
		local texto = id
		local soma = 0
		for _, q in lista do
			texto ..= " " .. q[1] .. q[2]
			soma += q[2]
		end
		if #lista == 0 or (soma == 0 and not sempre) then
			return
		end
		vivas[uid] = true
		local t = etiquetas[uid]
		if not t then
			t = { onde = ponto("StockSpot"), textos = {} }
			t.gui = Ui.criar("BillboardGui", { Name = "Stock", Size = UDim2.fromScale(1.7 * #lista + 0.2, 1.15), Adornee = t.onde, MaxDistance = 48, LightInfluence = 0, ResetOnSpawn = false }, jogador.PlayerGui)
			local fundo = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.COR.vidro, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, t.gui)
			Ui.criar("UICorner", { CornerRadius = UDim.new(0.35, 0) }, fundo)
			for i, q in lista do
				local parte = 1 / #lista
				Ui.icone(q[1], { Position = UDim2.fromScale(parte * (i - 1) + parte * 0.06, 0.08), Size = UDim2.fromScale(parte * 0.5, 0.84) }, fundo)
				t.textos[i] = Ui.texto({ Position = UDim2.fromScale(parte * (i - 1) + parte * 0.56, 0.14), Size = UDim2.fromScale(parte * 0.38, 0.72) }, fundo)
			end
			etiquetas[uid] = t
		end
		if t.texto ~= texto then
			t.texto = texto
			for i, q in lista do
				t.textos[i].Text = tostring(q[2])
				t.textos[i].TextColor3 = if q[2] == 0 then Ui.COR.perigo else Ui.COR.texto
			end
		end
		t.onde.WorldPosition = Mapa.lote(onde.lote) * Vector3.new((x1 + x2) / 2, altura(id), (z1 + z2) / 2)
	end
	if e then
		for uid in onde.planta.objetos do
			por(uid)
		end
		por("dock")
	end
	for uid, t in etiquetas do
		if not vivas[uid] then
			t.gui:Destroy()
			t.onde:Destroy()
			etiquetas[uid] = nil
		end
	end
end

------------------------------------------------------------------ seta do próximo passo

local ondeSeta = ponto("GuideSpot")
local seta = Ui.criar("BillboardGui", { Name = "Guide", Size = UDim2.fromOffset(52, 52), Adornee = ondeSeta, AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false })
local desenho = Ui.texto({ Text = "▼", Size = UDim2.fromScale(1, 1), TextColor3 = Ui.COR.laranja }, seta)
Ui.criar("UIStroke", { Color = Ui.COR.vidro, Thickness = 3 }, desenho)
RunService.RenderStepped:Connect(function()
	if seta.Enabled then
		seta.StudsOffsetWorldSpace = Vector3.new(0, 1.9 + math.abs(math.sin(os.clock() * 3.2)) * 1.1, 0)
	end
end)

local function guiar(e: any, m: Tarefas.Mao): string?
	local codigo, id, uid = Tarefas.guia(e, m, if estado.visita then -1 else estado.dinheiro, estado.bezerros and Progresso.liberou(Progresso.fama(estado.passo), Progresso.FAMA_BEZERRO))
	daSeta, Trabalho.alvo = nil, nil
	if codigo and not id then
		return codigo -- é na tela: quem aponta é TelaAmigos
	end
	local fixo = id ~= nil and Tarefas.fixo(e, id) ~= nil
	if codigo and not fixo and not uid then
		for outro, o in onde.planta.objetos do
			uid = if o.id == id then outro else uid
		end
	end
	uid = if fixo then id else uid
	if not codigo or not uid or (not fixo and not onde.planta.objetos[uid]) then
		return nil
	end
	daSeta = uid
	local _, x1, x2, z1, z2 = area(uid)
	ondeSeta.WorldPosition = Mapa.lote(onde.lote) * Vector3.new((x1 + x2) / 2, altura(id :: string), (z1 + z2) / 2)
	Trabalho.alvo = ondeSeta.WorldPosition
	return codigo
end

------------------------------------------------------------------

function Trabalho.atualizar(novo: any)
	estado = novo
end

function Trabalho.iniciar(comoPedir: RemoteFunction, t: (string, any?) -> string)
	pedir, traduzir = comoPedir, t
	seta.Parent = jogador:WaitForChild("PlayerGui")
	jogador:GetAttributeChangedSignal("Quantidade"):Connect(function()
		Trabalho.aoMudar()
	end)
	jogador:GetAttributeChangedSignal("Item"):Connect(function()
		Trabalho.aoMudar()
	end)
	-- A tecla E do Roblox só vale com o lugar aparecendo na câmera. De costas para ele, vale por aqui.
	local naTela = 0
	ProximityPromptService.PromptShown:Connect(function()
		naTela += 1
	end)
	ProximityPromptService.PromptHidden:Connect(function()
		naTela = math.max(0, naTela - 1)
	end)
	UserInputService.InputBegan:Connect(function(entrada, naInterface)
		if entrada.KeyCode == botao.KeyboardKeyCode and not naInterface and naTela == 0 and botao.Enabled and ProximityPromptService.Enabled then
			Trabalho.agir()
		end
	end)
	local function olhar()
		onde = estado and (estado.visita or estado)
		local e = onde and onde.lote and cozinhas[onde.lote]
		if e and (not e.k or not e.m) then
			e = nil -- ainda chegando
		end
		if e and not Trabalho.pausado then
			local m = mao()
			mirar(e, m)
			etiquetar(e)
			local codigo = guiar(e, m)
			seta.Enabled = Trabalho.alvo ~= nil
			if codigo ~= Trabalho.dica then
				Trabalho.dica = codigo
				Trabalho.aoMudar()
			end
		elseif botao.Enabled or seta.Enabled or mostrado ~= "" or next(etiquetas) then
			botao.Enabled, seta.Enabled = false, false
			mostrarBaloes(nil, {})
			Trabalho.alvo = nil
			mostrarAcao(nil, "")
			etiquetar(nil)
		end
	end
	-- um erro numa volta (a planta e a cozinha do amigo chegam em momentos diferentes) não pode acabar com o botão
	local avisou = false
	task.spawn(function()
		while true do
			local ok, erro = pcall(olhar)
			if not ok and not avisou then
				avisou = true
				warn("Botão de trabalho: " .. tostring(erro))
			end
			task.wait(0.1)
		end
	end)
end

return Trabalho
